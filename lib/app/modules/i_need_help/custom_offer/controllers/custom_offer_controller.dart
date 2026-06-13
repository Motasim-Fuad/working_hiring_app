import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../../data/models/order_event.dart';
import '../../../../data/repositories/chat_repository.dart';
import '../../../../data/repositories/order_repository.dart';
import '../../../../service/api_service.dart';
import '../../../../service/order_event_bus.dart';
import '../../../message/controllers/message_controller.dart';
import '../../../message/views/chat_view.dart';

class CustomOfferController extends GetxController {
  final OrderRepository _orderRepo;
  final ChatRepository _chatRepo;
  final CategoryRepository _categoryRepo;

  CustomOfferController(this._orderRepo, this._chatRepo, this._categoryRepo);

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
  /// Estimated job hours — sent to backend as `working_hour` (spec §7.2).
  final RxInt workingHour = 1.obs;
  final RxList<String> photos = <String>[].obs;

  // Category picker
  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  final Rx<CategoryModel?> selectedCategoryModel = Rx<CategoryModel?>(null);

  // Lists matching CreateTaskController structure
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

    // Sync budget controller and observable
    budgetController.addListener(() {
      final val = double.tryParse(budgetController.text);
      if (val != null && val != budget.value) {
        budget.value = val.clamp(0, 500);
      }
    });

    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final list = await _categoryRepo.getCategories();
      categories.value = list;
      // Pre-select category by matching the name passed as argument
      if (categoryID.isNotEmpty) {
        final intId = int.tryParse(categoryID);
        if (intId != null) {
          selectedCategoryModel.value = list.firstWhereOrNull((c) => c.id == intId);
        } else {
          selectedCategoryModel.value = list.firstWhereOrNull(
            (c) => c.title?.toLowerCase() == categoryID.toLowerCase(),
          );
        }
      }
    } catch (_) {}
  }

  void updateBudget(double value) {
    budget.value = value;
    budgetController.text = value.toInt().toString();
  }

  void selectSubCategory(String subCategory) {
    selectedSubCategory.value = subCategory;
    Get.back(); // close bottom sheet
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
      Get.snackbar("Error", "Please select a category",
          colorText: Colors.red);
      return;
    }

    try {
      final payload = <String, dynamic>{
        'title': taskTitleController.text.trim(),
        'description': detailsController.text.trim(),
        'category': category.id,
        // Spec §2.2: DecimalField must be sent as a string.
        'amount': budget.value.toStringAsFixed(2),
        // Spec §7.2: working_hour is required.
        'working_hour': workingHour.value,
        'area': addressController.text.trim(),
        'lat': 0.0,
        'lng': 0.0,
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

      // 1. Create / fetch the chat room FIRST. Spec §8 race: `/order-create/`
      //    broadcasts `ORDER_CREATED` to chat_{roomUUID} immediately, so the
      //    room needs to exist before we post the order — otherwise the
      //    broadcast lands in a room the client never sees over WS. (History
      //    fetch via GET /room/{id}/message/ in ChatView.initState is the
      //    fallback that picks it up anyway.)
      final room = await _chatRepo.startChat(int.tryParse(workerID) ?? 0);

      // 2. Ensure MessageController exists and is ready to receive frames.
      if (!Get.isRegistered<MessageController>()) {
        Get.put(MessageController(_chatRepo, _orderRepo));
      }
      final msgCtrl = Get.find<MessageController>();
      await msgCtrl.loadRooms();

      // 3. Now create the order — the ORDER_CREATED frame will either land on
      //    the live WS (if ChatView is already mounted) or come through the
      //    history fetch when ChatView mounts. The customer's Order list
      //    refreshes via the bus emission below so the user isn't left
      //    waiting on whichever delivery path wins.
      final created = await _orderRepo.createOrder(payload);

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

      // 4. Find or create the chat in MessageController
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

      // 5. Add offer message locally for immediate feedback
      final offerMsg = MessageModel(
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
      );

      chat.messages.add(offerMsg);

      // Close bottom sheet if any
      if (Get.isBottomSheetOpen == true) {
        Get.back();
      }

      // Navigate to ChatView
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
