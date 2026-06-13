import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../../app/data/repositories/order_repository.dart';
import '../../../../../app/data/models/order_model.dart';
import '../../../../../app/data/models/order_event.dart';
import '../../../../../app/service/api_service.dart';
import '../../../../../app/service/order_event_bus.dart';

class OrderController extends GetxController {
  final OrderRepository _orderRepo;

  OrderController(this._orderRepo);

  final RxList<OrderModel> allOrders = <OrderModel>[].obs;
  final RxBool isLoading = false.obs;
  StreamSubscription<OrderEvent>? _busSub;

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
      // Any event coming through the bus is a real server-confirmed transition
      // (chat WS or notification WS). Reloading is cheap; under-fetching is
      // dangerous (we miss brand-new orders on the notification path).
      loadOrders();
    });
  }

  Future<void> loadOrders() async {
    isLoading.value = true;
    try {
      allOrders.value = await _orderRepo.getCustomerOrders();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
      // keep empty
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> acceptOrder(int id) async {
    try {
      await _orderRepo.acceptOrder(id);
      await loadOrders();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  Future<void> cancelOrder(int id, String message) async {
    try {
      await _orderRepo.cancelOrder(id, message);
      await loadOrders();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  Future<void> payAndConfirm(int id) async {
    try {
      await _orderRepo.payAndConfirm(id);
      await loadOrders();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  Future<void> giveFeedback(int id, int rating, String review) async {
    try {
      await _orderRepo.giveFeedback(id, rating, review);
      await loadOrders();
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
      await loadOrders();
      Get.snackbar("Success", "New time proposed successfully!",
          backgroundColor: const Color(0xFF6CA34D), colorText: const Color(0xFFFFFFFF));
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  Future<void> cancelAcceptOrder(int orderId, int changesRequestId, String action) async {
    try {
      await _orderRepo.cancelAcceptCustomer(orderId, changesRequestId, action);
      await loadOrders();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }
}
