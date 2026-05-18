import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../routes/app_pages.dart';
import '../views/otp_verify_view.dart';

class LoginController extends GetxController {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  final loginFormKey = GlobalKey<FormState>();
  final emailEntryFormKey = GlobalKey<FormState>();

  final List<TextEditingController> otpControllers = List.generate(
    6,
    (index) => TextEditingController(),
  );

  final RxBool isPasswordLoginLoading = false.obs;
  final RxBool isOtpVerifyLoading = false.obs;
  final RxBool isOtpRequestLoading = false.obs;
  final RxBool isGoogleLoginLoading = false.obs;
  final RxBool isPasswordVisible = false.obs;

  final RxBool isEmailValid = false.obs;
  final RxString passwordStrength = ''.obs;
  final Rx<Color> strengthColor = Colors.grey.obs;

  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  void validateEmailRealTime(String value) {
    if (GetUtils.isEmail(value)) {
      isEmailValid.value = true;
    } else {
      isEmailValid.value = false;
    }
  }

  void updatePasswordStrength(String value) {
    if (value.isEmpty) {
      passwordStrength.value = '';
      strengthColor.value = Colors.grey;
    } else if (value.length < 6) {
      passwordStrength.value = 'Very Weak';
      strengthColor.value = Colors.red;
    } else if (value.length < 8) {
      passwordStrength.value = 'Weak';
      strengthColor.value = Colors.orange;
    } else if (value.contains(RegExp(r'[a-zA-Z]')) &&
        value.contains(RegExp(r'[0-9]')) &&
        !value.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) {
      passwordStrength.value = 'Good';
      strengthColor.value = Colors.blue;
    } else if (value.length >= 8 &&
        value.contains(RegExp(r'[A-Z]')) &&
        value.contains(RegExp(r'[a-z]')) &&
        value.contains(RegExp(r'[0-9]')) &&
        value.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) {
      passwordStrength.value = 'Strong';
      strengthColor.value = Colors.green;
    } else {
      passwordStrength.value = 'Good';
      strengthColor.value = Colors.blue;
    }
  }

  Future<void> loginWithPassword() async {
    if (!loginFormKey.currentState!.validate()) return;

    isPasswordLoginLoading.value = true;
    await Future.delayed(const Duration(seconds: 1));
    isPasswordLoginLoading.value = false;

    Get.snackbar("Success", "Logged in successfully");
    Get.offAllNamed(Routes.ROLE_SELECTION);
  }

  Future<void> requestLoginOtp() async {
    if (!emailEntryFormKey.currentState!.validate()) return;

    isOtpRequestLoading.value = true;
    await Future.delayed(const Duration(seconds: 1));
    isOtpRequestLoading.value = false;

    Get.snackbar("Success", "OTP sent successfully");
    Get.to(
      () => const OtpVerifyView(),
      arguments: {'email': emailController.text.trim()},
    );
  }

  Future<void> verifyLoginOtp() async {
    String otp = otpControllers.map((c) => c.text).join();
    if (otp.length < 6) {
      Get.snackbar("Error", "Please enter the complete 6-digit OTP");
      return;
    }

    isOtpVerifyLoading.value = true;
    await Future.delayed(const Duration(seconds: 1));
    isOtpVerifyLoading.value = false;

    Get.snackbar("Success", "Verified and logged in successfully");
    Get.offAllNamed(Routes.ROLE_SELECTION);
  }

  void loginWithGoogle() {
    isGoogleLoginLoading.value = true;
    Future.delayed(const Duration(seconds: 1), () {
      isGoogleLoginLoading.value = false;
      Get.snackbar("Success", "Logged in with Google");
      Get.offAllNamed(Routes.ROLE_SELECTION);
    });
  }

  void onAppleSignIn() {
    Get.snackbar("Info", "Apple Sign in clicked");
  }

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    for (var c in otpControllers) {
      c.dispose();
    }
    super.onClose();
  }
}
