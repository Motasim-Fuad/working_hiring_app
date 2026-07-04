// lib/modules/i_need_help/profile/controllers/profile_controller.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../data/repositories/user_repository.dart';
import '../../../../data/models/user_model.dart';
import '../../../../service/api_service.dart';
import '../../../../service/shared_prefs_helper.dart';
import '../../../../service/websocket_service.dart';
import '../../../../core/constants/app_images.dart';
import '../../../../routes/app_pages.dart';
import '../../../message/controllers/message_controller.dart';

class ProfileController extends GetxController {
  final UserRepository _userRepo;

  ProfileController(this._userRepo);

  final nameController = TextEditingController();
  final phoneController = TextEditingController();

  final RxString userName = ''.obs;
  final RxString userEmail = ''.obs;

  var avatar = AppImages.alexSmith.obs;
  final RxString networkPhotoUrl = ''.obs;
  final Rx<File?> pickedPhoto = Rx<File?>(null);
  final RxBool isUploadingPhoto = false.obs;
  final ImagePicker _picker = ImagePicker();
  final RxBool isLoading = false.obs;
  UserModel? _user;


  final RxString referralCode = ''.obs;
  final RxBool isLoadingReferral = false.obs;
  /// Avatar to show in the UI: picked file → server photo → asset fallback.
  ImageProvider get displayPhoto {
    if (pickedPhoto.value != null) return FileImage(pickedPhoto.value!);
    if (networkPhotoUrl.value.isNotEmpty) {
      return NetworkImage(networkPhotoUrl.value);
    }
    return AssetImage(avatar.value);
  }

  final RxList<Map<String, dynamic>> myReferrals = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> myReviews = <Map<String, dynamic>>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadProfile();
    loadReferralData();
    loadMyReviews();
  }

  Future<void> loadProfile() async {
    isLoading.value = true;
    try {
      _user = await _userRepo.getCurrentUser(profileType: 'customer');
      final fullName =
      '${_user!.firstName ?? ''} ${_user!.lastName ?? ''}'.trim();
      nameController.text = fullName;
      phoneController.text = _user!.phone ?? '';
      networkPhotoUrl.value = _user!.photo ?? '';
      userName.value = fullName;
      userEmail.value = _user!.email ?? '';
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (e) {
      // Silently fail – use defaults
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> pickImage(bool fromCamera) async {
    if (Get.isBottomSheetOpen ?? false) Get.back();
    try {
      final picked = await _picker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 85,
      );
      if (picked == null) return;
      pickedPhoto.value = File(picked.path);
    } catch (_) {
      Get.snackbar('Error', 'Could not pick image');
    }
  }

  Future<void> updatePhoto() async {
    if (pickedPhoto.value == null) {
      Get.snackbar('No photo selected', 'Pick an image first');
      return;
    }
    isUploadingPhoto.value = true;
    try {
      final updated = await _userRepo.updateCurrentUser(
        <String, dynamic>{},
        profileType: 'customer',
        photoFile: pickedPhoto.value,
      );
      networkPhotoUrl.value = updated.photo ?? networkPhotoUrl.value;
      pickedPhoto.value = null;
      Get.back();
      Get.snackbar('Success', 'Profile photo updated');
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    } catch (_) {
      Get.snackbar('Error', 'Something went wrong');
    } finally {
      isUploadingPhoto.value = false;
    }
  }

  Future<void> onUpdateProfile() async {
    try {
      final parts = nameController.text.trim().split(' ');
      final firstName = parts.isNotEmpty ? parts.first : '';
      final lastName = parts.length > 1 ? parts.sublist(1).join(' ') : '';

      await _userRepo.updateCurrentUser({
        'first_name': firstName,
        'last_name': lastName,
        'phone': phoneController.text.trim(),
      }, profileType: 'customer');

      userName.value = '$firstName $lastName'.trim();
      Get.back();
      Get.snackbar("Success", "Profile updated");
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (e) {
      Get.snackbar("Error", "Something went wrong");
    }
  }

  // ---------- Referral ----------
  Future<void> loadReferralData() async {
    isLoadingReferral.value = true;
    try {
      final code = await _userRepo.getReferralCode();
      referralCode.value = code ?? '';
    } catch (e) {
      referralCode.value = '';
    } finally {
      isLoadingReferral.value = false;
    }
  }

  // ---------- Reviews ----------
  Future<void> loadMyReviews() async {
    try {
      myReviews.value = await _userRepo.getCustomerReviews();
    } catch (_) {}
  }

  // ---------- Sign Out ----------
  Future<void> signOut() async {
    if (Get.isRegistered<WebSocketService>()) {
      final ws = Get.find<WebSocketService>();
      await ws.disconnectChat();
      await ws.disconnectNotifications();
    }
    if (Get.isRegistered<MessageController>()) {
      Get.delete<MessageController>(force: true);
    }
    await SharedPrefsHelper.clearAll();
    Get.offAllNamed(Routes.SIGN_IN);
  }

  void updateLanguage(String langCode) {
    try {
      _userRepo.setLanguage(langCode);
    } catch (_) {}
  }

  @override
  void onClose() {
    nameController.dispose();
    phoneController.dispose();
    super.onClose();
  }
}