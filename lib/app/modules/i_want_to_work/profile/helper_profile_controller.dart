import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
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
  RxBool isLocating = false.obs;

  final companyNameController = TextEditingController();
  final hourlyRateController = TextEditingController();
  final minBookingHoursController = TextEditingController();
  final detailsController = TextEditingController();
  final serviceCategoryController = TextEditingController();
  final addressLineController = TextEditingController();
  final cityController = TextEditingController();
  final latController = TextEditingController();
  final lngController = TextEditingController();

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
      // If we're on the create profile page but a profile already exists,
      // redirect to the main dashboard instead of showing the create form.
      if (Get.currentRoute == Routes.CREATE_HELPER_PROFILE) {
        Get.offAllNamed(Routes.MAIN);
        return;
      }
    } on ApiException catch (_) {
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
      final loc = profile.officeLocation;
      addressLineController.text = loc?.addressLine ?? '';
      cityController.text = loc?.city ?? '';
      latController.text = loc?.lat?.toString() ?? '';
      lngController.text = loc?.lng?.toString() ?? '';
    }
  }

  Future<void> getCurrentLocation() async {
    try {
      isLocating.value = true;

      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        final requested = await Geolocator.requestPermission();
        if (requested == LocationPermission.denied) {
          Get.snackbar('Permission Denied', 'Location permission is required to auto-fill your address.');
          return;
        }
        if (requested == LocationPermission.deniedForever) {
          Get.snackbar('Permission Denied', 'Location permission is permanently denied. Please enable it in Settings.');
          return;
        }
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      latController.text = position.latitude.toStringAsFixed(6);
      lngController.text = position.longitude.toStringAsFixed(6);

      try {
        final placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          final street = place.street ?? '';
          addressLineController.text = street;
          cityController.text = place.locality ?? '';
        }
      } catch (_) {
        // Reverse geocoding is best-effort — lat/lng are already filled
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to get current location. Please check your GPS settings.');
    } finally {
      isLocating.value = false;
    }
  }

  Future<void> createProfile() async {
    // If a profile was already fetched (profileData is not null), the user
    // already has a helper profile. Redirect to the main dashboard instead
    // of trying to create a duplicate (which would fail with 500).
    if (profileData.value != null) {
      Get.snackbar(
        'Profile Exists',
        'You already have a helper profile. Redirecting to dashboard.',
        snackPosition: SnackPosition.BOTTOM,
      );
      Get.offAllNamed(Routes.MAIN);
      return;
    }

    try {
      isLoading.value = true;

      final lat = double.tryParse(latController.text.trim());
      final lng = double.tryParse(lngController.text.trim());
      if (lat == null || lng == null) {
        Get.snackbar('Error', 'Office location is required. Please provide a valid address or use current location.');
        return;
      }
      final addressLine = addressLineController.text.trim();
      final city = cityController.text.trim();
      if (addressLine.isEmpty || city.isEmpty) {
        Get.snackbar('Error', 'Address line and city are required for office location.');
        return;
      }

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

      try {
        final address = await _helperRepo.createAddress({
          'address_line': addressLine,
          'city': city,
          'lat': lat,
          'lng': lng,
        });
        final addressId = address['id'] as int;
        await _helperRepo.setOfficeLocation(addressId);
      } on ApiException catch (e) {
        Get.snackbar('Warning', 'Profile created but office location failed: ${e.message}');
      } catch (_) {
        Get.snackbar('Warning', 'Profile created but office location could not be saved. You can update it later in Edit Profile.');
      }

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

      final lat = double.tryParse(latController.text.trim());
      final lng = double.tryParse(lngController.text.trim());
      if (lat == null || lng == null) {
        Get.snackbar('Error', 'Office location is required. Please provide a valid address or use current location.');
        return;
      }
      final addressLine = addressLineController.text.trim();
      final city = cityController.text.trim();
      if (addressLine.isEmpty || city.isEmpty) {
        Get.snackbar('Error', 'Address line and city are required for office location.');
        return;
      }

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

      try {
        final address = await _helperRepo.createAddress({
          'address_line': addressLine,
          'city': city,
          'lat': lat,
          'lng': lng,
        });
        final addressId = address['id'] as int;
        await _helperRepo.setOfficeLocation(addressId);
      } on ApiException catch (e) {
        Get.snackbar('Warning', 'Profile updated but office location failed: ${e.message}');
      } catch (_) {
        Get.snackbar('Warning', 'Profile updated but office location could not be saved. Please try again.');
      }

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
