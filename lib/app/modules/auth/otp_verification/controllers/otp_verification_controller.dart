import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../routes/app_pages.dart';

class OtpVerificationController extends GetxController {
  late final String email;
  late final String flowType;

  final List<TextEditingController> otpControllers = List.generate(6, (index) => TextEditingController());

  final RxBool isLoading = false.obs;
  final RxInt countdown = 60.obs;
  Timer? _timer;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments as Map<String, dynamic>?;
    email = args?['email'] ?? '';
    flowType = args?['flowType'] ?? 'signup';
    startTimer();
  }

  void startTimer() {
    countdown.value = 60;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (countdown.value > 0) {
        countdown.value--;
      } else {
        _timer?.cancel();
      }
    });
  }

  Future<void> verifyOtp() async {
    String otp = otpControllers.map((c) => c.text).join();
    if (otp.length != 6) {
      Get.snackbar('Error', 'Please enter a valid 6-digit OTP',
          backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    isLoading.value = true;
    await Future.delayed(const Duration(seconds: 1));
    isLoading.value = false;

    Get.snackbar(
      'Success',
      'OTP Verified successfully!',
      backgroundColor: Colors.green,
      colorText: Colors.white,
    );

    if (flowType == 'login') {
      Get.offAllNamed(Routes.ROLE_SELECTION);
    } else {
      Get.offAllNamed(Routes.ROLE_SELECTION);
    }
  }

  Future<void> resendOtp() async {
    if (countdown.value > 0) return;

    isLoading.value = true;
    await Future.delayed(const Duration(seconds: 1));
    isLoading.value = false;

    Get.snackbar(
      'Success',
      'OTP resent successfully!',
      backgroundColor: Colors.green,
      colorText: Colors.white,
    );
    startTimer();
  }

  @override
  void onClose() {
    _timer?.cancel();
    for (var controller in otpControllers) {
      controller.dispose();
    }
    super.onClose();
  }
}
