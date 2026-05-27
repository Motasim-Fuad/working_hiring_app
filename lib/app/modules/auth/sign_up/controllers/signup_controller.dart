import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:geocoding/geocoding.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../service/api_service.dart';
import '../../../../routes/app_pages.dart';

class SignupController extends GetxController {
  final AuthRepository _authRepo;

  SignupController(this._authRepo);

  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();
  final referralCodeController = TextEditingController();
  final addressLineController = TextEditingController();
  final cityController = TextEditingController();

  final RxBool isLoading = false.obs;

  final RxBool isPasswordHidden = true.obs;
  final RxString passwordStrength = ''.obs;
  final Rx<Color> strengthColor = Colors.grey.obs;

  final RxBool isEmailValid = false.obs;

  void togglePasswordVisibility() {
    isPasswordHidden.value = !isPasswordHidden.value;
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
    } else if (value.contains(RegExp(r'[a-zA-Z]')) && value.contains(RegExp(r'[0-9]')) && !value.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) {
      passwordStrength.value = 'Good';
      strengthColor.value = Colors.blue;
    } else if (value.length >= 8 && value.contains(RegExp(r'[A-Z]')) && value.contains(RegExp(r'[a-z]')) && value.contains(RegExp(r'[0-9]')) && value.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) {
      passwordStrength.value = 'Strong';
      strengthColor.value = Colors.green;
    } else {
      passwordStrength.value = 'Good';
      strengthColor.value = Colors.blue;
    }
  }

  final RxString lat = "".obs;
  final RxString lng = "".obs;

  final signupFormKey = GlobalKey<FormState>();

  String? validateEmail(String? value) {
    if (value == null || value.isEmpty) return 'Email is required'.tr;
    if (!GetUtils.isEmail(value)) return 'Enter a valid email'.tr;
    return null;
  }

  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required'.tr;
    if (value.length < 6) return 'Password must be at least 6 characters'.tr;
    return null;
  }

  String? validateRequired(String? value, String fieldName) {
    if (value == null || value.isEmpty) return '$fieldName is required'.tr;
    return null;
  }

  Future<void> updateLocation(double latitude, double longitude) async {
    lat.value = latitude.toString();
    lng.value = longitude.toString();

    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(latitude, longitude);
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        cityController.text = place.locality ?? place.subAdministrativeArea ?? "";
        addressLineController.text = "${place.street}, ${place.subLocality}, ${place.locality}, ${place.country}";
      }
    } catch (e) {
      Get.snackbar("Error", "Could not fetch address details.");
    }
  }

  Future<void> signupUser() async {
    if (!signupFormKey.currentState!.validate()) return;

    if (lat.isEmpty || lng.isEmpty) {
      Get.snackbar("Error", "Please select a location on map".tr);
      return;
    }

    isLoading.value = true;
    try {
      final body = <String, dynamic>{
        'first_name': firstNameController.text.trim(),
        'last_name': lastNameController.text.trim(),
        'email': emailController.text.trim(),
        'phone': phoneController.text.trim(),
        'password': passwordController.text,
        'address': {
          'address_line': addressLineController.text.trim(),
          'city': cityController.text.trim(),
          'lat': double.tryParse(lat.value) ?? 0.0,
          'lng': double.tryParse(lng.value) ?? 0.0,
        },
      };

      final refCode = referralCodeController.text.trim();
      if (refCode.isNotEmpty) {
        body['referral_code'] = refCode;
      }

      await _authRepo.signUp(body);
      Get.toNamed(Routes.OTP, arguments: {
        'email': emailController.text.trim(),
        'flowType': 'signup',
      });
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message,
          backgroundColor: Colors.red, colorText: Colors.white);
    } catch (e) {
      Get.snackbar("Error", "Something went wrong. Please try again.",
          backgroundColor: Colors.red, colorText: Colors.white);
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    referralCodeController.dispose();
    addressLineController.dispose();
    cityController.dispose();
    super.onClose();
  }
}
