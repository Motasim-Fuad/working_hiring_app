import 'dart:io';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'verification_model.dart';

class VerificationController extends GetxController {
  Rx<VerificationModel?> verificationData = Rx<VerificationModel?>(null);
  RxBool isLoading = false.obs;

  RxString selectedDocType = 'NID'.obs;
  final List<String> documentTypes = ['NID', 'PASSPORT', 'DRIVING LICENSE'];

  RxList<File> selectedFiles = <File>[].obs;
  final ImagePicker _picker = ImagePicker();

  @override
  void onInit() {
    super.onInit();
    fetchStatus();
  }

  Future<void> fetchStatus() async {
    try {
      isLoading.value = true;
      await Future.delayed(const Duration(milliseconds: 500));
      isLoading.value = false;
    } catch (e) {
      Get.snackbar('Error', 'An error occurred while fetching verification status.');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> pickImages() async {
    try {
      final List<XFile>? images = await _picker.pickMultiImage();
      if (images != null && images.isNotEmpty) {
        for (var image in images) {
          selectedFiles.add(File(image.path));
        }
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to pick images: $e');
    }
  }

  void removeImage(int index) {
    selectedFiles.removeAt(index);
  }

  Future<void> submitDocuments() async {
    if (selectedFiles.isEmpty) {
      Get.snackbar('Error', 'Please select at least one document to upload.');
      return;
    }

    try {
      isLoading.value = true;
      await Future.delayed(const Duration(seconds: 1));
      Get.snackbar('Success', 'Documents submitted successfully!');
      selectedFiles.clear();
      await fetchStatus();
    } catch (e) {
      Get.snackbar('Error', 'An error occurred while submitting documents.');
    } finally {
      isLoading.value = false;
    }
  }
}
