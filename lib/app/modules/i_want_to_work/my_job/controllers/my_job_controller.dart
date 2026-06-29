import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../../../../../app/data/repositories/order_repository.dart';
import '../../../../../app/data/models/order_model.dart';
import '../../../../../app/data/models/order_event.dart';
import '../../../../../app/service/api_service.dart';
import '../../../../../app/service/order_event_bus.dart';
import '../../../../../app/service/reviewed_orders.dart';
import '../widgets/finish_work_sheet.dart';
import '../widgets/task_detail_sheet.dart';

class MyJobController extends GetxController {
  final OrderRepository _orderRepo;

  MyJobController(this._orderRepo);

  final RxList<OrderModel> pendingJobs = <OrderModel>[].obs;
  final RxList<OrderModel> acceptedJobs = <OrderModel>[].obs;
  final RxList<OrderModel> completedJobs = <OrderModel>[].obs;
  final RxBool isLoading = false.obs;
  StreamSubscription<OrderEvent>? _busSub;

  /// ✅ Session-based counter tracking.
  /// API may not always return changes_requests in the list endpoint,
  /// so we track locally: once sendCounterOffer() succeeds for an orderId,
  /// that id goes here and the Counter button disappears immediately.
  final Set<int> _counterSentIds = {};

  /// Returns true if provider has already sent a counter for this order.
  /// Checks both the session Set AND the API changes_requests list.
  bool hasCountered(int orderId) {
    if (_counterSentIds.contains(orderId)) return true;
    // Also check API data if available
    final allJobs = [...pendingJobs, ...acceptedJobs, ...completedJobs];
    final job = allJobs.where((j) => j.id == orderId).firstOrNull;
    return job?.providerAlreadyCountered ?? false;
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
      // ✅ PENDING = new requests awaiting provider response (Accept/Counter/Decline)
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
      // ✅ Mark immediately so Counter button hides right away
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

  // ── Decline (uses cancel endpoint with a reason) ───────────────────────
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

  // ── Propose new time ───────────────────────────────────────────────────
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
      await loadJobs();
      Get.snackbar('Success', 'New time proposed.');
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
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