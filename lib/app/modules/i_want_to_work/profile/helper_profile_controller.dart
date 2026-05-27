import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'helper_profile_model.dart';
import '../../../data/repositories/helper_repository.dart';
import '../../../service/api_service.dart';
import '../../../routes/app_pages.dart';

class HelperProfileController extends GetxController {
  final HelperRepository _helperRepo;

  HelperProfileController(this._helperRepo);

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
    // Don't dispose TextEditingControllers here — GetX may dispose the
    // controller during a route transition while the text fields are still
    // briefly in the widget tree, causing "used after disposed" errors.
    super.onClose();
  }

  Future<void> fetchProfile() async {
    try {
      isLoading.value = true;
      final data = await _helperRepo.getMyHelperProfile();
      profileData.value = HelperProfileModel.fromJson(data);
      populateEditFields();
    } on ApiException catch (e) {
      // Profile may not exist yet — that's OK for new users
      profileData.value = null;
    } catch (_) {
      profileData.value = null;
    } finally {
      isLoading.value = false;
    }
  }

  void populateEditFields() {
    if (profileData.value != null) {
      final profile = profileData.value!;
      companyNameController.text = profile.companyName ?? '';
      hourlyRateController.text = profile.hourlyRate ?? '';
      minBookingHoursController.text = profile.minBookingHours ?? '';
      detailsController.text = profile.details ?? '';
      isAvailable.value = profile.availabilityStatus ?? false;
      serviceCategoryController.text = profile.serviceCategory
              ?.map((c) => c.id.toString())
              .join(',') ??
          '';
    }
  }

  Future<void> createProfile() async {
    try {
      isLoading.value = true;
      final categoryIds = serviceCategoryController.text
          .split(',')
          .map((s) => int.tryParse(s.trim()))
          .where((i) => i != null)
          .toList();

      final data = await _helperRepo.createHelperProfile({
        'company_name': companyNameController.text.trim(),
        'hourly_rate': hourlyRateController.text.trim(),
        'min_booking_hours': minBookingHoursController.text.trim(),
        'details': detailsController.text.trim(),
        'service_category': categoryIds,
      });
      profileData.value = HelperProfileModel.fromJson(data);
      Get.offAllNamed(Routes.WORKER_ACCOUNT_VERIFICATION);
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    } catch (_) {
      Get.snackbar('Error', 'An error occurred while creating profile.');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateProfile() async {
    try {
      isLoading.value = true;
      final categoryIds = serviceCategoryController.text
          .split(',')
          .map((s) => int.tryParse(s.trim()))
          .where((i) => i != null)
          .toList();

      final data = await _helperRepo.updateHelperProfile({
        'company_name': companyNameController.text.trim(),
        'hourly_rate': hourlyRateController.text.trim(),
        'min_booking_hours': minBookingHoursController.text.trim(),
        'details': detailsController.text.trim(),
        'service_category': categoryIds,
      });
      profileData.value = HelperProfileModel.fromJson(data);
      Get.back();
      Get.snackbar('Success', 'Profile updated successfully');
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    } catch (_) {
      Get.snackbar('Error', 'An error occurred while updating profile.');
    } finally {
      isLoading.value = false;
    }
  }
}
