import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../data/repositories/user_repository.dart';
import '../../../../data/models/user_model.dart';
import '../../../../service/api_service.dart';
import '../../../../service/shared_prefs_helper.dart';
import '../../../../core/constants/app_images.dart';
import '../../../../routes/app_pages.dart';

class ProfileController extends GetxController {
  final UserRepository _userRepo;

  ProfileController(this._userRepo);

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final cityController = TextEditingController();

  var avatar = AppImages.alexSmith.obs;
  final RxBool isLoading = false.obs;
  UserModel? _user;

  final RxString referralCode = ''.obs;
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
      nameController.text = '${_user!.firstName ?? ''} ${_user!.lastName ?? ''}'.trim();
      emailController.text = _user!.email ?? '';
      phoneController.text = _user!.phone ?? '';
      cityController.text = _user!.address?.city ?? '';
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (e) {
      // Silently fail — use defaults
    } finally {
      isLoading.value = false;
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
      Get.back();
      Get.snackbar("Success", "Profile updated");
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (e) {
      Get.snackbar("Error", "Something went wrong");
    }
  }

  Future<void> signOut() async {
    await SharedPrefsHelper.clearAll();
    Get.offAllNamed(Routes.SIGN_IN);
  }

  Future<void> loadReferralData() async {
    try {
      referralCode.value = await _userRepo.getReferralCode() ?? '';
      myReferrals.value = await _userRepo.getMyReferrals();
    } catch (_) {}
  }

  Future<void> loadMyReviews() async {
    try {
      myReviews.value = await _userRepo.getCustomerReviews();
    } catch (_) {}
  }

  void updateLanguage(String langCode) {
    try {
      _userRepo.setLanguage(langCode);
    } catch (_) {}
  }

  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    cityController.dispose();
    super.onClose();
  }
}
