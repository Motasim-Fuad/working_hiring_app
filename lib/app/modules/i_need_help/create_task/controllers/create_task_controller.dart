import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/constants/app_images.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../data/repositories/order_repository.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../../data/models/category_model.dart';
import '../../../../service/api_service.dart';

class CreateTaskController extends GetxController {
  final OrderRepository _orderRepo;
  final CategoryRepository _categoryRepo;

  final taskTitleController = TextEditingController();
  final addressController = TextEditingController();
  final detailsController = TextEditingController();
  final budgetController = TextEditingController();

  final RxString selectedCategory = ''.obs;
  final Rx<DateTime?> selectedDate = Rx<DateTime?>(null);
  final Rx<TimeOfDay?> selectedTime = Rx<TimeOfDay?>(null);
  final RxString selectedSubCategory = ''.obs;
  final RxInt selectedCategoryId = 0.obs;
  final RxInt selectedSubCategoryId = 0.obs;

  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  final RxBool isLoadingCategories = false.obs;
  final RxBool isSubmitting = false.obs;

  List<SubCategoryModel> get subCategories {
    if (selectedCategoryId.value == 0) return [];
    final cat = categories.firstWhereOrNull((c) => c.id == selectedCategoryId.value);
    return cat?.subcategories ?? [];
  }

  bool isEdit = false;

  CreateTaskController(this._orderRepo, this._categoryRepo);

  @override
  void onInit() {
    super.onInit();
    loadCategories();
    if (Get.arguments != null && Get.arguments is Map) {
      final args = Get.arguments as Map;
      if (args['isEdit'] == true && args['order'] != null) {
        isEdit = true;
        _populateFields(args['order']);
      }
      if (args['category'] != null && args['category'] != '') {
        selectedCategory.value = args['category'];
      }
    }
  }

  Future<void> loadCategories() async {
    isLoadingCategories.value = true;
    try {
      categories.value = await _categoryRepo.getCategories();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {}
    isLoadingCategories.value = false;
  }

  void _populateFields(dynamic order) {
    try {
      taskTitleController.text = order.title ?? '';
      detailsController.text = order.description ?? '';
      budgetController.text = order.amount?.toString() ?? '';
      selectedCategory.value = order.categoryName ?? '';
      addressController.text = order.address ?? '';
    } catch (e) {
      debugPrint("Error populating fields: $e");
    }
  }

  void selectCategory(String categoryName, int categoryId) {
    selectedCategory.value = categoryName;
    selectedCategoryId.value = categoryId;
    selectedSubCategory.value = '';
    selectedSubCategoryId.value = 0;
    Get.back();
  }

  void selectSubCategory(String subCat, int subCatId) {
    selectedSubCategory.value = subCat;
    selectedSubCategoryId.value = subCatId;
    Get.back();
  }

  Future<void> onPostTask() async {
    if (taskTitleController.text.trim().isEmpty) {
      Get.snackbar("Validation", "Please enter a task title");
      return;
    }
    if (selectedCategoryId.value == 0) {
      Get.snackbar("Validation", "Please select a category");
      return;
    }
    if (addressController.text.trim().isEmpty) {
      Get.snackbar("Validation", "Please enter an address");
      return;
    }

    isSubmitting.value = true;
    try {
      final payload = <String, dynamic>{
        'title': taskTitleController.text.trim(),
        'description': detailsController.text.trim(),
        'category': selectedCategoryId.value,
        'sub_category': selectedSubCategoryId.value,
        'amount': double.tryParse(budgetController.text.trim()) ?? 0,
        'area': addressController.text.trim(),
        'lat': 0.0,
        'lng': 0.0,
      };

      if (selectedDate.value != null) {
        payload['working_date'] =
            '${selectedDate.value!.year}-${selectedDate.value!.month.toString().padLeft(2, '0')}-${selectedDate.value!.day.toString().padLeft(2, '0')}';
      }
      if (selectedTime.value != null) {
        final t = selectedTime.value!;
        payload['working_start_time'] =
            '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
      }

      await _orderRepo.createOrder(payload);

      if (isEdit) {
        Get.back();
        Get.snackbar("Success", "Task updated successfully");
      } else {
        Get.offNamed('/helper-list', arguments: {
          'category': selectedCategory.value,
          'date': selectedDate.value,
        });
      }
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
      Get.snackbar("Error", "Could not create task. Please try again.");
    }
    isSubmitting.value = false;
  }

  @override
  void onClose() {
    taskTitleController.dispose();
    addressController.dispose();
    detailsController.dispose();
    budgetController.dispose();
    super.onClose();
  }
}
