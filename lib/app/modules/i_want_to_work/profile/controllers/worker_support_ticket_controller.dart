// lib/modules/worker/profile/support_ticket/controllers/worker_support_ticket_controller.dart
import 'dart:io';
import 'package:collection/collection.dart'; // ✅ add this import
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:working_hiring/app/service/api_service.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../data/models/order_model.dart';
import '../../../../data/models/ticket_model.dart';
import '../../../../data/repositories/ticket_repository.dart';

class WorkerSupportTicketController extends GetxController {
  final TicketRepository _ticketRepo;

  WorkerSupportTicketController(this._ticketRepo);

  final RxBool isTermsAccepted = false.obs;
  final RxBool isLoading = false.obs;
  final RxList<TicketModel> ticketHistory = <TicketModel>[].obs;
  final RxList<OrderModel> orders = <OrderModel>[].obs;
  final Rx<OrderModel?> selectedOrder = Rx<OrderModel?>(null);
  final RxString attachedFileName = ''.obs;
  final RxString attachedFilePath = ''.obs;

  final TextEditingController subjectController = TextEditingController();
  final TextEditingController summaryController = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  @override
  void onInit() {
    super.onInit();
    loadTickets();
    loadOrders();
  }

  @override
  void onClose() {
    subjectController.dispose();
    summaryController.dispose();
    super.onClose();
  }

  // ----- Get order title by ID -----
  String getOrderTitle(int? orderId) {
    if (orderId == null) return '';
    final order = orders.firstWhereOrNull((o) => o.id == orderId);
    return order?.title ?? 'Order #$orderId';
  }

  // ----- Orders -----
  Future<void> loadOrders() async {
    try {
      final orderList = await _ticketRepo.getProviderOrders(profileType: 'PROVIDER');
      orders.assignAll(orderList);
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message, snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      debugPrint('loadOrders error: $e');
    }
  }

  void selectOrder(OrderModel order) {
    selectedOrder.value = order;
    Get.back();
  }

  // ----- Tickets -----
  Future<void> loadTickets() async {
    isLoading.value = true;
    try {
      final tickets = await _ticketRepo.getTickets(profileType: 'PROVIDER');
      ticketHistory.assignAll(tickets);
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message, snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      debugPrint('loadTickets error: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // ----- Attachments -----
  Future<void> pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(source: source);
      if (image != null) {
        attachedFileName.value = image.name;
        attachedFilePath.value = image.path;
        if (Get.isBottomSheetOpen ?? false) Get.back();
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  Future<void> pickDocument() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles();
      if (result != null) {
        attachedFileName.value = result.files.single.name;
        attachedFilePath.value = result.files.single.path ?? '';
        if (Get.isBottomSheetOpen ?? false) Get.back();
      }
    } catch (e) {
      debugPrint('Error picking document: $e');
    }
  }

  void showAttachmentOptions() {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.black87),
              title: Text(AppStrings.camera.tr),
              onTap: () => pickImage(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.black87),
              title: Text(AppStrings.photoGallery.tr),
              onTap: () => pickImage(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.insert_drive_file, color: Colors.black87),
              title: Text(AppStrings.document.tr),
              onTap: () => pickDocument(),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
    );
  }

  void toggleTermsAccepted() {
    isTermsAccepted.value = !isTermsAccepted.value;
  }

  // ----- Submit -----
  Future<void> submitTicket() async {
    if (!isTermsAccepted.value) {
      Get.snackbar(
        AppStrings.attention.tr,
        AppStrings.acceptTermsWarning.tr,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    final subject = subjectController.text.trim();
    final summary = summaryController.text.trim();
    final order = selectedOrder.value;

    if (subject.isEmpty) {
      Get.snackbar('Error', 'Please enter a subject.', snackPosition: SnackPosition.BOTTOM);
      return;
    }
    if (summary.isEmpty) {
      Get.snackbar('Error', 'Please describe your issue.', snackPosition: SnackPosition.BOTTOM);
      return;
    }
    if (order == null) {
      Get.snackbar('Error', 'Please select a job.', snackPosition: SnackPosition.BOTTOM);
      return;
    }

    isLoading.value = true;
    try {
      await _ticketRepo.createTicket(
        subject: subject,
        summary: summary,
        orderId: order.id,
        attachmentPath: attachedFilePath.value.isNotEmpty ? attachedFilePath.value : null,
        profileType: 'PROVIDER',
      );
      subjectController.clear();
      summaryController.clear();
      attachedFileName.value = '';
      attachedFilePath.value = '';
      selectedOrder.value = null;
      isTermsAccepted.value = false;
      Get.back();
      Get.snackbar(
        AppStrings.success.tr,
        AppStrings.ticketSubmitted.tr,
        snackPosition: SnackPosition.BOTTOM,
      );
      await loadTickets();
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message, snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      debugPrint('submitTicket error: $e');
      Get.snackbar('Error', 'Failed to submit ticket.', snackPosition: SnackPosition.BOTTOM);
    } finally {
      isLoading.value = false;
    }
  }
}