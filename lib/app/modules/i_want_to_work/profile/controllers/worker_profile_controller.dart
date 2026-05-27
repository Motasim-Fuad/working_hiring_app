import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../data/repositories/user_repository.dart';
import '../../../../data/models/user_model.dart';
import '../../../../service/api_service.dart';
import '../../../../service/shared_prefs_helper.dart';
import '../../../../core/constants/app_images.dart';
import '../../../../routes/app_pages.dart';

class WorkerProfileController extends GetxController {
  final UserRepository _userRepo;

  WorkerProfileController(this._userRepo);

  final nameController = TextEditingController();
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final cityController = TextEditingController();

  var avatar = AppImages.profilePlaceholder.obs;
  var strikes = 1.obs;
  var completionRate = 98.obs;
  var isVerified = false.obs;
  final RxBool isLoading = false.obs;

  UserModel? _user;

  @override
  void onInit() {
    super.onInit();
    loadProfile();
  }

  Future<void> loadProfile() async {
    isLoading.value = true;
    try {
      _user = await _userRepo.getCurrentUser(profileType: 'provider');
      isVerified.value =
          _user!.providerVerificationStatus == 'APPROVED';
      nameController.text =
          '${_user!.firstName ?? ''} ${_user!.lastName ?? ''}'.trim();
      firstNameController.text = _user!.firstName ?? '';
      lastNameController.text = _user!.lastName ?? '';
      emailController.text = _user!.email ?? '';
      phoneController.text = _user!.phone ?? '';
      cityController.text = _user!.address?.city ?? '';
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
      // Silently use defaults
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateName() async {
    try {
      await _userRepo.updateCurrentUser({
        'first_name': firstNameController.text.trim(),
        'last_name': lastNameController.text.trim(),
      }, profileType: 'provider');
      nameController.text =
          '${firstNameController.text} ${lastNameController.text}'.trim();
      Get.back();
      Get.snackbar("Success", "Name updated");
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
      Get.snackbar("Error", "Something went wrong");
    }
  }

  Future<void> updatePhone() async {
    try {
      await _userRepo.updateCurrentUser({
        'phone': phoneController.text.trim(),
      }, profileType: 'provider');
      Get.back();
      Get.snackbar("Success", "Phone updated");
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
      Get.snackbar("Error", "Something went wrong");
    }
  }

  Future<void> updateCity() async {
    try {
      await _userRepo.updateCurrentUser({
        'address': {
          'city': cityController.text.trim(),
        },
      }, profileType: 'provider');
      Get.back();
      Get.snackbar("Success", "City updated");
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
      Get.snackbar("Error", "Something went wrong");
    }
  }

  Future<void> updateEmail() async {
    try {
      await _userRepo.updateCurrentUser({
        'email': emailController.text.trim(),
      }, profileType: 'provider');
      Get.back();
      Get.snackbar("Success", "Email updated");
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
      Get.snackbar("Error", "Something went wrong");
    }
  }

  Future<void> pickImage(bool fromCamera) async {
    Get.back();
    Get.snackbar("Success", "Photo updated (Simulation)");
  }

  void updatePhoto() {
    Get.back();
    Get.snackbar("Success", "Photo saved");
  }

  Future<void> signOut() async {
    await SharedPrefsHelper.clearAll();
    Get.offAllNamed(Routes.SIGN_IN);
  }

  @override
  void onClose() {
    nameController.dispose();
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    cityController.dispose();
    super.onClose();
  }
}
