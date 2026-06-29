import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../../app/data/repositories/order_repository.dart';
import '../../../../../app/data/models/order_model.dart';
import '../../../../../app/data/models/order_event.dart';
import '../../../../../app/service/api_service.dart';
import '../../../../../app/service/order_event_bus.dart';
import '../../../../../app/service/reviewed_orders.dart';

class OrderController extends GetxController {
  final OrderRepository _orderRepo;

  OrderController(this._orderRepo);

  final RxList<OrderModel> allOrders = <OrderModel>[].obs;
  final RxBool isLoading = false.obs;
  StreamSubscription<OrderEvent>? _busSub;

  final Set<int> _orderIds = {};

  /// ✅ Tracks orders where provider has sent a counter.
  /// Populated from OrderEventBus ORDER_COUNTER events (real-time)
  /// and from API changes_requests when available.
  final Set<int> _providerCounteredIds = {};

  /// ✅ Session-based client counter tracking.
  final Set<int> _clientCounterSentIds = {};

  /// True if provider has countered this order.
  /// Checks: (1) real-time event bus Set, (2) API changes_requests
  bool hasProviderCountered(int orderId) {
    if (_providerCounteredIds.contains(orderId)) return true;
    final order = allOrders.where((o) => o.id == orderId).firstOrNull;
    return order?.providerAlreadyCountered ?? false;
  }

  /// True if client has already sent a counter for this order.
  bool hasClientCountered(int orderId) {
    if (_clientCounterSentIds.contains(orderId)) return true;
    final order = allOrders.where((o) => o.id == orderId).firstOrNull;
    if (order?.changesRequests == null) return false;
    return order!.changesRequests!.any((r) =>
    r.isCounter && (r.sender ?? '').toUpperCase() == 'CUSTOMER');
  }

  List<OrderModel> get createdOrders =>
      allOrders.where((o) => o.status == 'PENDING').toList();
  List<OrderModel> get inProgressOrders =>
      allOrders
          .where((o) =>
      o.status == 'IN_PROGRESS' ||
          o.status == 'ACCEPT' ||
          o.status == 'CONFIRM')
          .toList();
  List<OrderModel> get completedOrders =>
      allOrders.where((o) => o.status == 'COMPLETED').toList();
  List<OrderModel> get cancelledOrders =>
      allOrders.where((o) => o.status == 'CANCELLED').toList();
  List<OrderModel> get confirmOrders =>
      allOrders
          .where((o) => o.status == 'CONFIRM' || o.status == 'ACCEPT')
          .toList();

  final Rx<OrderModel?> selectedOrder = Rx<OrderModel?>(null);
  final RxBool isDetailLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadOrders();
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
      final orderId = event.order!.id!;

      // ✅ When provider sends a counter, mark it immediately.
      // This updates the UI before the next loadOrders() call.
      if (event.eventType == OrderEventType.orderCounter) {
        // In client mode, any incoming counter is from provider
        _providerCounteredIds.add(orderId);
        allOrders.refresh(); // trigger Obx rebuild right away
      }

      _reloadOrdersWithDedup();
    });
  }

  Future<void> _reloadOrdersWithDedup() async {
    isLoading.value = true;
    try {
      final freshOrders = await _orderRepo.getCustomerOrders();
      final existingIds = allOrders.map((o) => o.id).toSet();
      final newOrders = <OrderModel>[];

      for (final order in freshOrders) {
        if (existingIds.contains(order.id)) {
          final index = allOrders.indexWhere((o) => o.id == order.id);
          if (index != -1) {
            allOrders[index] = order;
          } else {
            newOrders.add(order);
          }
        } else {
          newOrders.add(order);
        }
      }

      if (newOrders.isNotEmpty) {
        allOrders.addAll(newOrders);
      }

      _orderIds.clear();
      _orderIds.addAll(allOrders.map((o) => o.id));
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    } catch (_) {}
    finally {
      isLoading.value = false;
    }
  }

  Future<void> loadOrders() async {
    isLoading.value = true;
    try {
      final freshOrders = await _orderRepo.getCustomerOrders();
      allOrders.value = freshOrders;
      _orderIds.clear();
      _orderIds.addAll(freshOrders.map((o) => o.id));
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    } catch (_) {}
    finally {
      isLoading.value = false;
    }
  }

  Future<void> loadOrderDetail(int id) async {
    isDetailLoading.value = true;
    try {
      final detail = await _orderRepo.getCustomerOrderDetail(id);
      selectedOrder.value = detail;
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    } catch (_) {}
    finally {
      isDetailLoading.value = false;
    }
  }

  Future<void> acceptOrder(int id) async {
    try {
      await _orderRepo.acceptOrder(id);
      await _reloadOrdersWithDedup();
      Get.snackbar('Accepted', 'Order accepted!',
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900);
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    }
  }

  /// ✅ Client sends counter offer back to provider.
  Future<void> sendCounterOffer(
      int id, double budget, String message) async {
    try {
      await _orderRepo.sendCounterOffer(id, budget, message);
      // Mark immediately so Counter button hides right away
      _clientCounterSentIds.add(id);
      await _reloadOrdersWithDedup();
      Get.snackbar('Sent', 'Counter offer sent to provider.',
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900);
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    } catch (_) {
      Get.snackbar('Error', 'Failed to send counter offer.');
    }
  }

  Future<void> cancelOrder(int id, String message) async {
    try {
      await _orderRepo.cancelOrder(id, message);
      await _reloadOrdersWithDedup();
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    }
  }

  Future<void> payAndConfirm(int id) async {
    try {
      await _orderRepo.payAndConfirm(id);
      await _reloadOrdersWithDedup();
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    }
  }

  Future<void> giveFeedback(int id, int rating, String review) async {
    try {
      await _orderRepo.giveFeedback(id, rating, review);
      ReviewedOrders.mark(id);
      await _reloadOrdersWithDedup();
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    }
  }

  Future<void> proposeNewTime(
      int id, String date, String time, String message) async {
    try {
      await _orderRepo.customerProposeNewTime(
        id,
        action: 'create',
        date: date,
        time: time,
        message: message,
      );
      await _reloadOrdersWithDedup();
      Get.snackbar('Success', 'New time proposed successfully!',
          backgroundColor: const Color(0xFF6CA34D),
          colorText: Colors.white);
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    }
  }

  Future<void> cancelAcceptOrder(
      int orderId, int changesRequestId, String action) async {
    try {
      await _orderRepo.cancelAcceptCustomer(
          orderId, changesRequestId, action);
      await _reloadOrdersWithDedup();
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    }
  }
}