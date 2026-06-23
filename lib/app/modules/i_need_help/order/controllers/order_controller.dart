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

  // ✅ একটি সেট রাখি যাতে ডুপ্লিকেট অর্ডার শনাক্ত করা যায়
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
      // ✅ ইভেন্ট এলে অর্ডার রিলোড করি, কিন্তু ডুপ্লিকেট যাতে না হয় সেদিকে খেয়াল রাখি
      _reloadOrdersWithDedup();
    });
  }

  /// ✅ ডুপ্লিকেট চেক সহ অর্ডার রিলোড
  Future<void> _reloadOrdersWithDedup() async {
    isLoading.value = true;
    try {
      final freshOrders = await _orderRepo.getCustomerOrders();

      // ডুপ্লিকেট চেক: যদি আগের অর্ডারগুলোর মধ্যে নতুন অর্ডার থাকে, তাহলে সেটা রিপ্লেস করি
      // অথবা নতুন অর্ডার লিস্ট পুরোপুরি রিপ্লেস করি
      final existingIds = allOrders.map((o) => o.id).toSet();
      final newOrders = <OrderModel>[];

      for (final order in freshOrders) {
        // যদি অর্ডার আইডি আগে থেকেই থাকে, তাহলে পুরানোটা রিপ্লেস করি
        // অথবা যদি নতুন হয়, তাহলে যোগ করি
        if (existingIds.contains(order.id)) {
          // পুরানো অর্ডার রিপ্লেস করি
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

      // নতুন অর্ডারগুলো যোগ করি
      if (newOrders.isNotEmpty) {
        allOrders.addAll(newOrders);
      }

      // ✅ _orderIds সেট আপডেট করি
      _orderIds.clear();
      _orderIds.addAll(allOrders.map((o) => o.id));

    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
      // keep empty
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadOrders() async {
    isLoading.value = true;
    try {
      final freshOrders = await _orderRepo.getCustomerOrders();
      allOrders.value = freshOrders;
      // ✅ _orderIds সেট আপডেট করি
      _orderIds.clear();
      _orderIds.addAll(freshOrders.map((o) => o.id));

    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
      // keep empty
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadOrderDetail(int id) async {
    isDetailLoading.value = true;
    try {
      final detail = await _orderRepo.getCustomerOrderDetail(id);
      selectedOrder.value = detail;
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
      // keep empty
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