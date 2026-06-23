// ================================================================
// FILE: custom_offer_controller.dart  (FIXED — sends real lat/lng)
// ================================================================

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../data/models/category_model.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../../data/models/order_event.dart';
import '../../../../data/repositories/chat_repository.dart';
import '../../../../data/repositories/order_repository.dart';
import '../../../../data/repositories/user_repository.dart';
import '../../../../service/api_service.dart';
import '../../../../service/order_event_bus.dart';
import '../../../message/controllers/message_controller.dart';
import '../../../message/views/chat_view.dart';

class CustomOfferController extends GetxController {
  final OrderRepository _orderRepo;
  final ChatRepository _chatRepo;
  final CategoryRepository _categoryRepo;
  final UserRepository _userRepo; // ✅ নতুন: current user-এর address থেকে lat/lng নিতে

  CustomOfferController(
      this._orderRepo,
      this._chatRepo,
      this._categoryRepo,
      this._userRepo, // ✅ নতুন
      );

  // Arguments
  String workerID = '';
  String workerName = '';
  String workerAvatar = '';
  String categoryID = '';

  // Form Controllers
  final taskTitleController = TextEditingController();
  final addressController = TextEditingController();
  final detailsController = TextEditingController();
  final budgetController = TextEditingController(text: "50");

  // Observable Options
  final RxString selectedCategory = ''.obs;
  final RxString selectedSubCategory = ''.obs;
  final Rx<DateTime?> selectedDate = Rx<DateTime?>(null);
  final Rx<TimeOfDay?> selectedTime = Rx<TimeOfDay?>(null);
  final RxDouble budget = 50.0.obs;
  final RxInt workingHour = 1.obs;
  final RxList<String> photos = <String>[].obs;

  // ✅ নতুন: selected location coordinates (default 0.0, current-user থেকে fill হবে)
  final RxDouble selectedLat = 0.0.obs;
  final RxDouble selectedLng = 0.0.obs;

  // Category picker
  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  final Rx<CategoryModel?> selectedCategoryModel = Rx<CategoryModel?>(null);

  final RxList<String> subCategories = [
    'Furniture Assembly',
    'TV Mounting',
    'Wall Hanging',
    'General Repairs'
  ].obs;

  @override
  void onInit() {
    super.onInit();
    if (Get.arguments != null) {
      workerID = Get.arguments['workerID'] ?? '';
      workerName = Get.arguments['workerName'] ?? 'Unknown Worker';
      workerAvatar = Get.arguments['workerAvatar'] ?? '';
      categoryID = Get.arguments['categoryID'] ?? '';
      selectedCategory.value = categoryID;
    }

    budgetController.addListener(() {
      final val = double.tryParse(budgetController.text);
      if (val != null && val != budget.value) {
        budget.value = val.clamp(0, 500);
      }
    });

    _loadCategories();
    _loadUserLocation(); // ✅ নতুন: app খুললেই customer-এর saved location নিয়ে রাখি
  }

  Future<void> _loadCategories() async {
    try {
      final list = await _categoryRepo.getCategories();
      categories.value = list;
      if (categoryID.isNotEmpty) {
        final intId = int.tryParse(categoryID);
        if (intId != null) {
          selectedCategoryModel.value =
              list.firstWhereOrNull((c) => c.id == intId);
        } else {
          selectedCategoryModel.value = list.firstWhereOrNull(
                (c) => c.title?.toLowerCase() == categoryID.toLowerCase(),
          );
        }
      }
    } catch (_) {}
  }

  /// ✅ নতুন: current user-এর default address থেকে lat/lng নাও।
  /// log অনুযায়ী /current-user/ response-এ address.lat ও address.lng থাকে।
  Future<void> _loadUserLocation() async {
    try {
      final user = await _userRepo.getCurrentUser(profileType: 'customer');
      final lat = user.address?.lat;
      final lng = user.address?.lng;
      if (lat != null && lng != null) {
        selectedLat.value = lat is num ? lat.toDouble() : (double.tryParse(lat.toString()) ?? 0.0);
        selectedLng.value = lng is num ? lng.toDouble() : (double.tryParse(lng.toString()) ?? 0.0);
      }
      debugPrint('[CustomOffer] loaded location lat=${selectedLat.value}, lng=${selectedLng.value}');
    } catch (e) {
      debugPrint('[CustomOffer] _loadUserLocation failed: $e');
    }
  }

  /// LocationPickerDialog থেকে আসল lat/lng পেলে এটা call করো।
  /// (এখন dialog শুধু text বসায়; পরে Google Map বসালে এখানে আসল মান পাঠাবে।)
  void setSelectedLocation(double lat, double lng, {String? addressText}) {
    selectedLat.value = lat;
    selectedLng.value = lng;
    if (addressText != null && addressText.isNotEmpty) {
      addressController.text = addressText;
    }
  }

  void updateBudget(double value) {
    budget.value = value;
    budgetController.text = value.toInt().toString();
  }

  void selectSubCategory(String subCategory) {
    selectedSubCategory.value = subCategory;
    Get.back();
  }

  Future<void> onSendOffer() async {
    if (taskTitleController.text.isEmpty) {
      Get.snackbar("Error", "Please fill out the task title",
          colorText: Colors.red);
      return;
    }

    if (workerID.isEmpty) {
      Get.snackbar("Error", "Worker not selected", colorText: Colors.red);
      return;
    }

    final category = selectedCategoryModel.value;
    if (category == null) {
      Get.snackbar("Error", "Please select a category", colorText: Colors.red);
      return;
    }

    // ✅ যদি কোনো কারণে location এখনো load না হয়, শেষবার চেষ্টা করি
    if (selectedLat.value == 0.0 && selectedLng.value == 0.0) {
      await _loadUserLocation();
    }

    try {
      // ─── 1. Build the payload ────────────────────────────────────
      final payload = <String, dynamic>{
        'title': taskTitleController.text.trim(),
        'description': detailsController.text.trim(),
        'category': category.id,
        'amount': budget.value.toStringAsFixed(2),
        'working_hour': workingHour.value,
        'area': addressController.text.trim(),
        'lat': selectedLat.value, // ✅ আসল lat (আগে hardcode 0.0 ছিল)
        'lng': selectedLng.value, // ✅ আসল lng (আগে hardcode 0.0 ছিল)
        'provider_id': int.tryParse(workerID) ?? 0,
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

      // ─── 2. Create the chat room FIRST ────────────────────────
      final room = await _chatRepo.startChat(int.tryParse(workerID) ?? 0);

      // Ensure MessageController exists
      if (!Get.isRegistered<MessageController>()) {
        Get.put(MessageController(_chatRepo, _orderRepo));
      }
      final msgCtrl = Get.find<MessageController>();
      await msgCtrl.loadRooms();

      // ─── 3. Create the order ────────────────────────────────────
      final created = await _orderRepo.createOrder(payload);

      // Broadcast to OrderEventBus
      if (Get.isRegistered<OrderEventBus>()) {
        Get.find<OrderEventBus>().emit(OrderEvent(
          id: 0,
          eventType: OrderEventType.orderCreated,
          order: OrderSnapshot(
            id: created.id,
            title: created.title,
            amount: created.amount,
            status: created.status,
            paymentStatus: created.paymentStatus,
            workingDate: created.workingDate,
            workingStartTime: created.workingStartTime,
            workingHour: created.workingHour,
            createdAt: created.createdAt,
          ),
        ));
      }

      // ─── 4. Find or create the chat in MessageController ────────
      ChatModel chat;
      try {
        chat = msgCtrl.chats.firstWhere((c) => c.roomUuid == room.uuid);
      } catch (_) {
        chat = ChatModel(
          name: workerName,
          avatar: workerAvatar.isNotEmpty ? workerAvatar : '',
          lastMessage: taskTitleController.text,
          timeAgo: 'Just now',
          roomUuid: room.uuid,
          roomId: room.id,
        );
        msgCtrl.chats.add(chat);
      }

      // ─── 5. Add the offer message locally WITH the order ID ────
      final tempId = -DateTime.now().millisecondsSinceEpoch;
      final offerMsg = MessageModel(
        id: tempId,
        text: 'Request Form',
        isMe: true,
        time: 'Now',
        type: MessageType.offer,
        taskTitle: taskTitleController.text,
        category: selectedCategory.value,
        address: addressController.text,
        date: selectedDate.value,
        timeSlot: selectedTime.value != null
            ? "${selectedTime.value!.hour}:${selectedTime.value!.minute.toString().padLeft(2, '0')}"
            : '',
        proposedBudget: budget.value,
        offerStatus: 'sent',
        jobState: 'sent',
        description: detailsController.text,
        orderId: created.id,
      );

      chat.messages.add(offerMsg);
      // ✅ Use the public method to sort messages
      msgCtrl.sortChatMessages(chat);
      chat.messages.refresh();

      // ─── 6. Close bottom sheet and navigate ─────────────────────
      if (Get.isBottomSheetOpen == true) {
        Get.back();
      }

      Get.off(() => ChatView(chat: chat));
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (e) {
      debugPrint('CustomOfferController.onSendOffer error: $e');
      Get.snackbar("Error", "Failed to send offer. Please try again.");
    }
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