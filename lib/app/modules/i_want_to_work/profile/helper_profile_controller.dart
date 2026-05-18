import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'helper_profile_model.dart';

class HelperProfileController extends GetxController {
  Rx<HelperProfileModel?> profileData = Rx<HelperProfileModel?>(null);
  RxBool isLoading = false.obs;
  RxBool isAvailable = false.obs;

  final companyNameController = TextEditingController();
  final hourlyRateController = TextEditingController();
  final minBookingHoursController = TextEditingController();
  final detailsController = TextEditingController();
  final serviceCategoryController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    fetchProfile();
  }

  @override
  void onClose() {
    companyNameController.dispose();
    hourlyRateController.dispose();
    minBookingHoursController.dispose();
    detailsController.dispose();
    serviceCategoryController.dispose();
    super.onClose();
  }

  Future<void> fetchProfile() async {
    try {
      isLoading.value = true;
      await Future.delayed(const Duration(milliseconds: 500));
      isLoading.value = false;
    } catch (e) {
      Get.snackbar('Error', 'An error occurred while fetching profile.');
    } finally {
      isLoading.value = false;
    }
  }

  void populateEditFields() {
    if (profileData.value != null) {
      final profile = profileData.value!;
      companyNameController.text = profile.companyName ?? '';
      hourlyRateController.text = '';
      minBookingHoursController.text = '';
      detailsController.text = profile.details ?? '';
      isAvailable.value = profile.availabilityStatus ?? false;
      serviceCategoryController.text = '';
    }
  }

  Future<void> createProfile() async {
    try {
      isLoading.value = true;
      await Future.delayed(const Duration(seconds: 1));
      Get.snackbar('Success', 'Profile created successfully');
      Get.back();
    } catch (e) {
      Get.snackbar('Error', 'An error occurred while creating profile.');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateProfile() async {
    try {
      isLoading.value = true;
      await Future.delayed(const Duration(seconds: 1));
      Get.snackbar('Success', 'Profile updated successfully');
      Get.back();
    } catch (e) {
      Get.snackbar('Error', 'An error occurred while updating profile.');
    } finally {
      isLoading.value = false;
    }
  }
}
