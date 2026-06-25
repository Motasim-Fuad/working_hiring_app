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

  // Set to track order IDs and avoid duplicates
  final Set<int> _orderIds = {};

  List<OrderModel> get createdOrders =>
      allOrders.where((o) => o.status == 'PENDING').toList();
  List<OrderModel> get inProgressOrders =>
      allOrders.where((o) => o.status == 'IN_PROGRESS' || o.status == 'ACCEPT' || o.status == 'CONFIRM').toList();
  List<OrderModel> get completedOrders =>
      allOrders.where((o) => o.status == 'COMPLETED').toList();
  List<OrderModel> get cancelledOrders =>
      allOrders.where((o) => o.status == 'CANCELLED').toList();
  List<OrderModel> get confirmOrders =>
      allOrders.where((o) => o.status == 'CONFIRM' || o.status == 'ACCEPT').toList();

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
      _reloadOrdersWithDedup();
    });
  }

  /// Reload orders with duplicate checking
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
      Get.snackbar("Error", e.message);
    } catch (_) {
      // ignore
    } finally {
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
      Get.snackbar("Error", e.message);
    } catch (_) {
      // ignore
    } finally {
      isLoading.value = false;
    }
  }

  /// Load order detail – used both for initial load and refresh
  Future<void> loadOrderDetail(int id) async {
    isDetailLoading.value = true;
    try {
      final detail = await _orderRepo.getCustomerOrderDetail(id);
      selectedOrder.value = detail;
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
      // ignore
    } finally {
      isDetailLoading.value = false;
    }
  }

  Future<void> acceptOrder(int id) async {
    try {
      await _orderRepo.acceptOrder(id);
      await _reloadOrdersWithDedup();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  Future<void> cancelOrder(int id, String message) async {
    try {
      await _orderRepo.cancelOrder(id, message);
      await _reloadOrdersWithDedup();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  Future<void> payAndConfirm(int id) async {
    try {
      await _orderRepo.payAndConfirm(id);
      await _reloadOrdersWithDedup();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  Future<void> giveFeedback(int id, int rating, String review) async {
    try {
      await _orderRepo.giveFeedback(id, rating, review);
      // ✅ remember this order is reviewed so the feedback button hides
      // everywhere (Order list, Completed tab, ChatView) for this session.
      ReviewedOrders.mark(id);
      await _reloadOrdersWithDedup();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  Future<void> proposeNewTime(int id, String date, String time, String message) async {
    try {
      await _orderRepo.customerProposeNewTime(
        id,
        action: 'create',
        date: date,
        time: time,
        message: message,
      );
      await _reloadOrdersWithDedup();
      Get.snackbar("Success", "New time proposed successfully!",
          backgroundColor: const Color(0xFF6CA34D), colorText: const Color(0xFFFFFFFF));
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  Future<void> cancelAcceptOrder(int orderId, int changesRequestId, String action) async {
    try {
      await _orderRepo.cancelAcceptCustomer(orderId, changesRequestId, action);
      await _reloadOrdersWithDedup();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }
}