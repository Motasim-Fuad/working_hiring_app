import 'dart:async';
import 'dart:core';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:working_hiring/app/service/websocket_service.dart';
import '../../../../../app/data/repositories/order_repository.dart';
import '../../../../../app/data/repositories/availability_repository.dart';
import '../../../../../app/data/models/order_model.dart';
import '../../../../../app/data/models/availability_model.dart';
import '../../../../../app/data/models/order_event.dart';
import '../../../../../app/service/api_service.dart';
import '../../../../../app/service/order_event_bus.dart';
import '../../../../../app/service/reviewed_orders.dart';
import '../../../../../app/service/notification_dispatcher.dart';

class MyJobController extends GetxController {
  final OrderRepository _orderRepo;
  final AvailabilityRepository _availabilityRepo;

  MyJobController(this._orderRepo, this._availabilityRepo);

  final RxList<OrderModel> pendingJobs = <OrderModel>[].obs;
  final RxList<OrderModel> acceptedJobs = <OrderModel>[].obs;
  final RxList<OrderModel> completedJobs = <OrderModel>[].obs;
  final RxBool isLoading = false.obs;
  StreamSubscription<OrderEvent>? _busSub;
  VoidCallback? _notifyUnsub;

  /// Session-based counter tracking for provider.
  final Map<int, DateTime> _counterSentTimes = {};

  /// ✅ Track client counters via notification.
  final Set<int> _clientCounteredIds = {};

  bool hasCountered(int orderId) {
    if (_counterSentTimes.containsKey(orderId)) return true;
    final allJobs = [...pendingJobs, ...acceptedJobs, ...completedJobs];
    final job = allJobs.where((j) => j.id == orderId).firstOrNull;
    return job?.providerAlreadyCountered ?? false;
  }

  /// ✅ Check if client has countered this order.
  bool hasClientCountered(int orderId) {
    debugPrint('[MyJob] hasClientCountered($orderId): _clientCounteredIds=$_clientCounteredIds');
    if (_clientCounteredIds.contains(orderId)) {
      debugPrint('[MyJob] ✅ Client counter found in session set for order $orderId');
      return true;
    }
    // Fallback to API data if changes_requests exists (though it usually doesn't)
    final allJobs = [...pendingJobs, ...acceptedJobs, ...completedJobs];
    final job = allJobs.where((j) => j.id == orderId).firstOrNull;
    if (job?.changesRequests == null) return false;
    final result = job!.changesRequests!.any((r) =>
    r.isCounter && (r.sender ?? '').toUpperCase() == 'CUSTOMER');
    debugPrint('[MyJob] hasClientCountered($orderId) from API: $result');
    return result;
  }

  /// Session-based "Propose New Time" tracking.
  final Set<int> _proposeTimeSentIds = {};

  bool hasProposedTime(int orderId) => _proposeTimeSentIds.contains(orderId);

  void _resetProposeTimeFlagIfStale(List<OrderModel> orders) {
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
    _subscribeToNotifications();
  }

  @override
  void onClose() {
    _busSub?.cancel();
    _notifyUnsub?.call();
    super.onClose();
  }

  void _subscribeToBus() {
    if (!Get.isRegistered<OrderEventBus>()) return;
    final bus = Get.find<OrderEventBus>();
    _busSub = bus.events.listen((event) {
      final orderId = event.order?.id;
      if (orderId == null) return;

      if (event.eventType == OrderEventType.orderCounter) {
        final sender = (event.sender ?? '').toUpperCase().trim();
        debugPrint('[MyJob] ORDER_COUNTER via bus: sender=$sender, orderId=$orderId');
        if (sender == 'CUSTOMER') {
          _clientCounteredIds.add(orderId);
          debugPrint('[MyJob] ✅ Client counter added (bus) for order $orderId');
          pendingJobs.refresh();
          acceptedJobs.refresh();
          completedJobs.refresh();
        }
      }
      loadJobs();
    });
  }

  /// ✅ Listen to notifications and detect client counters using timestamp trick.
  void _subscribeToNotifications() {
    final ws = Get.find<WebSocketService>();
    _notifyUnsub = NotificationDispatcher.instance.addListener((data) {
      final entityType = (data['entity_type'] as String?)?.toLowerCase();
      final entityId = data['entity'];
      final notifyText = data['notify_text'] as String?;

      debugPrint('[MyJob] Notification received: type=$entityType, id=$entityId, text=$notifyText');

      if (entityType == 'order' && entityId is int && notifyText != null) {
        // Detect counter notifications
        if (notifyText.contains('COUNTER OFFER SEND')) {
          // Check if this is our own counter echo
          final bool isOurOwn = _isOwnCounterEcho(entityId);
          if (!isOurOwn) {
            // It must be the client's counter
            _clientCounteredIds.add(entityId);
            debugPrint('[MyJob] ✅ Client counter detected via notification for order $entityId');
            // Force UI refresh
            pendingJobs.refresh();
            acceptedJobs.refresh();
            completedJobs.refresh();
          } else {
            debugPrint('[MyJob] Skipping own counter echo for order $entityId');
          }
        }
        // Always reload orders to keep data fresh
        loadJobs();
      }
    });
  }

  /// Returns true if this notification is the echo of our own counter.
  bool _isOwnCounterEcho(int orderId) {
    final sendTime = _counterSentTimes[orderId];
    if (sendTime == null) return false; // we didn't send a counter for this order
    // If the notification arrived within 2 seconds of our send, it's our own echo.
    final diff = DateTime.now().difference(sendTime);
    final isEcho = diff.inSeconds < 2;
    debugPrint('[MyJob] _isOwnCounterEcho: order=$orderId, diff=${diff.inSeconds}s, isEcho=$isEcho');
    return isEcho;
  }

  Future<void> loadJobs() async {
    isLoading.value = true;
    try {
      final orders = await _orderRepo.getProviderOrders();
      pendingJobs.value =
          orders.where((o) => o.status == 'PENDING').toList();
      acceptedJobs.value = orders
          .where((o) =>
      o.status == 'ACCEPT' ||
          o.status == 'CONFIRM' ||
          o.status == 'IN_PROGRESS')
          .toList();
      completedJobs.value =
          orders.where((o) => o.status == 'COMPLETED').toList();

      // Clean up stale client‑counter flags for non‑PENDING orders.
      final pendingIds = pendingJobs.map((o) => o.id).toSet();
      _clientCounteredIds.removeWhere((id) => !pendingIds.contains(id));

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
      // Store the time we sent the counter to later filter out our own echo.
      _counterSentTimes[id] = DateTime.now();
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