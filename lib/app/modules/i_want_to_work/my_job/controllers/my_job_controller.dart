import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:intl/intl.dart';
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
      // Any event coming through the bus is a real server-confirmed transition
      // (chat WS or notification WS). Reload unconditionally so brand-new jobs
      // arriving over the notification path don't get filtered out.
      loadJobs();
    });
  }

  Future<void> loadJobs() async {
    isLoading.value = true;
    try {
      final orders = await _orderRepo.getProviderOrders();
      pendingJobs.value = orders.where((o) => o.status == 'PENDING').toList();
      acceptedJobs.value = orders.where((o) => o.status == 'ACCEPT' || o.status == 'CONFIRM' || o.status == 'IN_PROGRESS').toList();
      completedJobs.value = orders.where((o) => o.status == 'COMPLETED').toList();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
      // keep empty
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> acceptJob(int id) async {
    try {
      await _orderRepo.acceptProviderOrder(id);
      await loadJobs();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  Future<void> cancelJob(int id, String message) async {
    try {
      await _orderRepo.cancelProviderOrder(id, message);
      await loadJobs();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  Future<void> startWork(int id) async {
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude, position.longitude,
      );
      String address = placemarks.isNotEmpty
          ? '${placemarks[0].street}, ${placemarks[0].locality}'
          : 'Current Location';
      await _orderRepo.startWork(id, address, position.latitude, position.longitude);
      await loadJobs();
      Get.snackbar("Success", "Work started. OTP sent to customer.");
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
      Get.snackbar("Error", "Could not start work. Check location services.");
    }
  }

  Future<void> completeWork(int id, String otp) async {
    try {
      await _orderRepo.completeWork(id, otp);
      await loadJobs();
      Get.snackbar("Success", "Work completed!");

    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  Future<void> giveFeedback(int id, int rating, String review) async {
    try {
      await _orderRepo.giveProviderFeedback(id, rating, review);
      // ✅ remember this order is reviewed so the feedback button hides
      // everywhere (MyJob, Order, ChatView) for this session.
      ReviewedOrders.mark(id);
      await loadJobs();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  Future<void> setWorkHour(int id, int hours, {String? message}) async {
    try {
      await _orderRepo.setWorkHour(id, hours, message: message);
      await loadJobs();
      Get.snackbar("Success", "$hours hours set for the job.");
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  Future<void> proposeNewTime(int id, String date, String time, String message) async {
    try {
      await _orderRepo.providerProposeNewTime(
        id,
        action: 'create',
        date: date,
        time: time,
        message: message,
      );
      await loadJobs();
      Get.snackbar("Success", "New time proposed.");
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  Future<void> cancelAcceptJob(int orderId, int changesRequestId, String action) async {
    try {
      await _orderRepo.cancelAcceptProvider(orderId, changesRequestId, action);
      await loadJobs();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }
}