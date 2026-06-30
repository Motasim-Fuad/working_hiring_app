import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../../../../../app/data/repositories/order_repository.dart';
import '../../../../../app/data/repositories/availability_repository.dart';
import '../../../../../app/data/models/order_model.dart';
import '../../../../../app/data/models/availability_model.dart';
import '../../../../../app/data/models/order_event.dart';
import '../../../../../app/service/api_service.dart';
import '../../../../../app/service/order_event_bus.dart';
import '../../../../../app/service/reviewed_orders.dart';

class MyJobController extends GetxController {
  final OrderRepository _orderRepo;
  final AvailabilityRepository _availabilityRepo;

  MyJobController(this._orderRepo, this._availabilityRepo);

  final RxList<OrderModel> pendingJobs = <OrderModel>[].obs;
  final RxList<OrderModel> acceptedJobs = <OrderModel>[].obs;
  final RxList<OrderModel> completedJobs = <OrderModel>[].obs;
  final RxBool isLoading = false.obs;
  StreamSubscription<OrderEvent>? _busSub;

  /// Session-based counter tracking.
  final Set<int> _counterSentIds = {};

  bool hasCountered(int orderId) {
    if (_counterSentIds.contains(orderId)) return true;
    final allJobs = [...pendingJobs, ...acceptedJobs, ...completedJobs];
    final job = allJobs.where((j) => j.id == orderId).firstOrNull;
    return job?.providerAlreadyCountered ?? false;
  }

  /// ✅ NEW: Session-based "Propose New Time" tracking, mirroring the
  /// existing counter-offer pattern above. Once the provider sends a
  /// time-change request for an order, they cannot send another one for
  /// the SAME order until the client responds (accept/decline) — at
  /// which point loadJobs() refreshes the order and, if the backend
  /// reports the previous request as resolved, the provider would be
  /// proposing against a fresh state again.
  ///
  /// We key this purely on orderId, in-memory for this session — same
  /// approach as _counterSentIds — because the order list API doesn't
  /// reliably return changes_requests, so we can't derive "already
  /// proposed" from fetched data alone.
  final Set<int> _proposeTimeSentIds = {};

  bool hasProposedTime(int orderId) => _proposeTimeSentIds.contains(orderId);

  /// Call this when a fresh load shows the order moved to a status where
  /// a new proposal cycle could reasonably start again (e.g. provider
  /// proposed, client declined, order is still CONFIRM — provider should
  /// be able to try again). We clear the flag whenever job status data
  /// changes meaningfully on reload, see loadJobs().
  void _resetProposeTimeFlagIfStale(List<OrderModel> orders) {
    // If an order no longer exists in any active list (cancelled,
    // completed, etc.) there's no reason to keep blocking it.
    final activeIds = orders
        .where((o) => o.status == 'CONFIRM')
        .map((o) => o.id)
        .toSet();
    _proposeTimeSentIds.removeWhere((id) => !activeIds.contains(id));
  }

  @override
  void onInit() {
    super.onInit();
    loadJobs();
    _subscribeToBus();
  }

  @override
  void onClose() {
    _busSub?.cancel();
    super.onClose();
  }

  void _subscribeToBus() {
    if (!Get.isRegistered<OrderEventBus>()) return;
    final bus = Get.find<OrderEventBus>();
    _busSub = bus.events.listen((event) {
      if (event.order?.id == null) return;
      loadJobs();
    });
  }

  Future<void> loadJobs() async {
    isLoading.value = true;
    try {
      final orders = await _orderRepo.getProviderOrders();
      // PENDING = new requests awaiting provider response
      pendingJobs.value =
          orders.where((o) => o.status == 'PENDING').toList();
      // Accepted tab: ACCEPT, CONFIRM, IN_PROGRESS
      acceptedJobs.value = orders
          .where((o) =>
      o.status == 'ACCEPT' ||
          o.status == 'CONFIRM' ||
          o.status == 'IN_PROGRESS')
          .toList();
      completedJobs.value =
          orders.where((o) => o.status == 'COMPLETED').toList();

      _resetProposeTimeFlagIfStale(orders);
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    } catch (_) {
      // keep empty
    } finally {
      isLoading.value = false;
    }
  }

  // ── Accept ─────────────────────────────────────────────────────────────
  Future<void> acceptJob(int id) async {
    try {
      await _orderRepo.acceptProviderOrder(id);
      await loadJobs();
      Get.snackbar('Accepted', 'Job accepted successfully.',
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900);
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    }
  }

  // ── Counter offer ──────────────────────────────────────────────────────
  Future<void> sendCounterOffer(
      int id, double budget, String message) async {
    try {
      await _orderRepo.sendProviderCounterOffer(id, budget, message);
      _counterSentIds.add(id);
      await loadJobs();
      Get.snackbar('Sent', 'Counter offer sent to client.',
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900);
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    } catch (_) {
      Get.snackbar('Error', 'Failed to send counter offer.');
    }
  }

  // ── Decline ────────────────────────────────────────────────────────────
  Future<void> declineJob(int id, String reason) async {
    try {
      await _orderRepo.cancelProviderOrder(id, reason);
      await loadJobs();
      Get.snackbar('Declined', 'Job request declined.');
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    }
  }

  // ── Cancel (after acceptance) ──────────────────────────────────────────
  Future<void> cancelJob(int id, String message) async {
    try {
      await _orderRepo.cancelProviderOrder(id, message);
      await loadJobs();
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    }
  }

  // ── Start work ─────────────────────────────────────────────────────────
  Future<void> startWork(int id) async {
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final placemarks = await placemarkFromCoordinates(
          position.latitude, position.longitude);
      final address = placemarks.isNotEmpty
          ? '${placemarks[0].street}, ${placemarks[0].locality}'
          : 'Current Location';
      await _orderRepo.startWork(
          id, address, position.latitude, position.longitude);
      await loadJobs();
      Get.snackbar('Success', 'Work started. OTP sent to customer.');
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    } catch (_) {
      Get.snackbar(
          'Error', 'Could not start work. Check location services.');
    }
  }

  // ── Complete work (OTP) ────────────────────────────────────────────────
  Future<bool> completeWork(int id, String otp) async {
    try {
      await _orderRepo.completeWork(id, otp);
      await loadJobs();
      Get.snackbar('Success', 'Work completed!',
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900);
      return true;
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message,
          backgroundColor: Colors.redAccent,
          colorText: Colors.white);
      return false;
    }
  }

  // ── Feedback ───────────────────────────────────────────────────────────
  Future<void> giveFeedback(int id, int rating, String review) async {
    try {
      await _orderRepo.giveProviderFeedback(id, rating, review);
      ReviewedOrders.mark(id);
      await loadJobs();
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    }
  }

  // ── Set work hours ─────────────────────────────────────────────────────
  Future<void> setWorkHour(int id, int hours, {String? message}) async {
    try {
      await _orderRepo.setWorkHour(id, hours, message: message);
      await loadJobs();
      Get.snackbar('Success', '$hours hours set for the job.');
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    }
  }

  // ── Propose new time: available slots ──────────────────────────────────
  Future<List<DateSlot>> fetchAvailableSlots(DateTime date) async {
    try {
      final all = await _availabilityRepo.getDateSlotList(
        date,
        profileType: 'provider',
      );
      return all.where((s) => s.isAvailable).toList();
    } catch (e) {
      debugPrint('[MyJob][ProposeTime] fetchAvailableSlots error: $e');
      return [];
    }
  }

  // ── Propose new time: submit ────────────────────────────────────────────
  // ✅ Backend rejects propose-new-time with "Provider unavailable" when
  // the provider's GLOBAL availability_status toggle is OFF (in their
  // profile), regardless of whether the specific date/slot is free.
  Future<void> proposeNewTime(
      int id, String date, String time, String message) async {
    try {
      await _orderRepo.providerProposeNewTime(
        id,
        action: 'create',
        date: date,
        time: time,
        message: message,
      );
      // ✅ Mark immediately so the button hides/disables right away,
      // before the next loadJobs() round-trip even completes.
      _proposeTimeSentIds.add(id);
      await loadJobs();
      Get.snackbar('Sent', 'New time proposed to client.',
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900);
    } on ApiException catch (e) {
      final isAvailabilityError =
          e.message.toLowerCase().contains('unavailable') ||
              e.message.toLowerCase().contains('unavailasble');
      Get.snackbar(
        isAvailabilityError ? 'Availability Off' : 'Cannot Propose Time',
        isAvailabilityError
            ? 'Your availability is currently set to OFF.\n'
            'Go to Profile → turn ON your availability, then try again.'
            : e.message,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 7),
        backgroundColor: Colors.orange.shade100,
        colorText: Colors.orange.shade900,
      );
    } catch (_) {
      Get.snackbar('Error', 'Failed to propose new time. Please try again.');
    }
  }

  // ── Respond to cancellation request ───────────────────────────────────
  Future<void> cancelAcceptJob(
      int orderId, int changesRequestId, String action) async {
    try {
      await _orderRepo.cancelAcceptProvider(
          orderId, changesRequestId, action);
      await loadJobs();
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    }
  }
}