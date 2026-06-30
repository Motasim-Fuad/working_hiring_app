// ================================================================
// FILE: custom_offer_controller.dart
//   - sends real lat/lng
//   - supports image + PDF attachments (multipart)
// ================================================================

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

import '../../../../data/models/category_model.dart';
import '../../../../data/models/availability_model.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../../data/models/order_event.dart';
import '../../../../data/repositories/availability_repository.dart';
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
  final UserRepository _userRepo;
  final AvailabilityRepository _availabilityRepo;

  CustomOfferController(
      this._orderRepo,
      this._chatRepo,
      this._categoryRepo,
      this._userRepo,
      this._availabilityRepo,
      );

  // Arguments
  String workerID = '';
  String workerName = '';
  String workerAvatar = '';
  String categoryID = '';

  // ✅ NEW: from helper detail — used to enforce minimum hours + auto price.
  int minBookingHours = 1;
  double hourlyRate = 0.0;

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

  // ✅ NEW: availability slots for the selected date (only AVAILABLE shown).
  final RxList<DateSlot> availableSlots = <DateSlot>[].obs;
  final Rx<DateSlot?> selectedSlot = Rx<DateSlot?>(null);
  final RxBool isLoadingSlots = false.obs;
  // ✅ Hours-wise availability check result for the chosen start + hours.
  final Rx<HourSlotCheck?> slotCheck = Rx<HourSlotCheck?>(null);
  final RxBool isCheckingSlot = false.obs;
  final RxDouble budget = 50.0.obs;
  final RxInt workingHour = 1.obs;
  final RxList<String> photos = <String>[].obs;

  // selected location coordinates
  final RxDouble selectedLat = 0.0.obs;
  final RxDouble selectedLng = 0.0.obs;

  // ✅ NEW: attachments (images and/or PDFs) sent with the order as multipart.
  final RxList<File> attachments = <File>[].obs;
  final ImagePicker _picker = ImagePicker();
  static const int _maxFiles = 5;
  static const int _maxFileMb = 25;
  final RxBool isSending = false.obs;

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

      // ✅ minimum booking hours + hourly rate from helper detail
      minBookingHours = (Get.arguments['minBookingHours'] as num?)?.toInt() ?? 1;
      if (minBookingHours < 1) minBookingHours = 1;
      hourlyRate = (Get.arguments['hourlyRate'] as num?)?.toDouble() ?? 0.0;

      // Start at the minimum allowed hours and pre-fill the budget with the
      // computed total (rate × hours) so the proposal starts sensibly.
      workingHour.value = minBookingHours;
      if (hourlyRate > 0) {
        final initial = hourlyRate * minBookingHours;
        budget.value = initial;
        budgetController.text = initial.toInt().toString();
      }
    }

    budgetController.addListener(() {
      final val = double.tryParse(budgetController.text);
      if (val != null && val != budget.value) {
        budget.value = val.clamp(0, 500);
      }
    });

    _loadCategories();
    _loadUserLocation();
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

  // ─── Working hours (respects the provider's minimum) ────────

  /// Selectable hours: from the minimum up to minimum + 9 (10 choices).
  List<int> get hoursOptions =>
      List<int>.generate(10, (i) => minBookingHours + i);

  /// Estimated total for the current hours at the provider's hourly rate.
  double get estimatedTotal => hourlyRate * workingHour.value;

  /// Client picked a number of hours (never below the minimum). The
  /// "Optional Budget" is refreshed to rate × hours; the client can still
  /// adjust it afterwards since it's their proposal.
  void selectHours(int hours) {
    workingHour.value = hours < minBookingHours ? minBookingHours : hours;
    if (hourlyRate > 0) {
      updateBudget(hourlyRate * workingHour.value);
    }
    _verifyHourSlot();
  }

  // ─── Availability (date → available time slots) ─────────────

  /// Call when the client picks a date. Resets any chosen time and fetches
  /// the provider's slots for that date.
  Future<void> onDateSelected(DateTime date) async {
    selectedDate.value = date;
    selectedTime.value = null;
    selectedSlot.value = null;
    slotCheck.value = null;
    availableSlots.clear();
    await _loadAvailability(date);
  }

  Future<void> _loadAvailability(DateTime date) async {
    final pid = int.tryParse(workerID) ?? 0;
    if (pid == 0) return;
    isLoadingSlots.value = true;
    try {
      // Existing repo + new method: a SPECIFIC helper's slots for this date.
      // It formats DD-MM-YYYY internally and returns the day's slots; we keep
      // only the available ones.
      final all = await _availabilityRepo.getHelperDateSlots(
        pid,
        date,
        profileType: 'customer',
      );
      availableSlots.value = all.where((s) => s.isAvailable).toList();
      if (availableSlots.isEmpty) {
        Get.snackbar(
          'No slots',
          'This helper has no available time on the selected date.',
        );
      }
    } catch (e) {
      debugPrint('[CustomOffer] availability load failed: $e');
      Get.snackbar('Error', 'Could not load available times. Try again.');
    } finally {
      isLoadingSlots.value = false;
    }
  }

  /// Client picked one of the available slots.
  void selectSlot(DateSlot slot) {
    selectedSlot.value = slot;
    // DateSlot has no startTime field — derive it from the slot label,
    // e.g. "09:00 AM - 10:00 AM" → "09:00 AM".
    final start = slot.slot.split('-').first.trim();
    selectedTime.value = _parseTime12(start);
    _verifyHourSlot();
  }

  /// When BOTH a start slot and hours are chosen, ask the backend whether
  /// that block is free: GET .../?working_hour=H&start_time=09:00 AM
  Future<void> _verifyHourSlot() async {
    final slot = selectedSlot.value;
    final date = selectedDate.value;
    final pid = int.tryParse(workerID) ?? 0;
    if (slot == null || date == null || pid == 0) {
      slotCheck.value = null;
      return;
    }
    final start = slot.slot.split('-').first.trim(); // "12:00 PM"
    isCheckingSlot.value = true;
    slotCheck.value = null;
    try {
      slotCheck.value = await _availabilityRepo.checkHelperSlot(
        pid,
        date,
        workingHour: workingHour.value,
        startTime: start,
        profileType: 'customer',
      );
    } catch (e) {
      debugPrint('[CustomOffer] slot check failed: $e');
      slotCheck.value = null;
    } finally {
      isCheckingSlot.value = false;
    }
  }


  /// Parse "09:00 AM" → TimeOfDay so the payload's working_start_time
  /// (HH:mm) stays correct.
  TimeOfDay? _parseTime12(String s) {
    try {
      final dt = DateFormat('hh:mm a').parse(s.trim());
      return TimeOfDay(hour: dt.hour, minute: dt.minute);
    } catch (_) {
      return null;
    }
  }

  void selectSubCategory(String subCategory) {
    selectedSubCategory.value = subCategory;
    Get.back();
  }

  // ─── Attachments ────────────────────────────────────────────

  Future<void> pickImageFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
      );
      if (image != null) _addFile(File(image.path));
    } catch (e) {
      debugPrint('[CustomOffer] gallery pick failed: $e');
    }
  }

  Future<void> pickImageFromCamera() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 70,
      );
      if (image != null) _addFile(File(image.path));
    } catch (e) {
      debugPrint('[CustomOffer] camera pick failed: $e');
    }
  }

  Future<void> pickPdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      final path = result?.files.single.path;
      if (path != null) _addFile(File(path));
    } catch (e) {
      debugPrint('[CustomOffer] pdf pick failed: $e');
    }
  }

  void _addFile(File f) {
    if (attachments.length >= _maxFiles) {
      Get.snackbar('Limit reached', 'You can attach up to $_maxFiles files.');
      return;
    }
    int bytes = 0;
    try {
      bytes = f.lengthSync();
    } catch (_) {}
    if (bytes > _maxFileMb * 1024 * 1024) {
      Get.snackbar('File too large', 'Each file must be under $_maxFileMb MB.');
      return;
    }
    attachments.add(f);
  }

  void removeAttachment(File f) => attachments.remove(f);

  bool isPdf(File f) => f.path.toLowerCase().endsWith('.pdf');

  String fileName(File f) => f.path.split('/').last;

  // ─── Send ───────────────────────────────────────────────────

  Future<void> onSendOffer() async {
    if (isSending.value) return;

    if (taskTitleController.text.isEmpty) {
      Get.snackbar("Error", "Please fill out the task title", colorText: Colors.red);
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

    // ✅ If a time slot is chosen, it must pass the hours-wise availability check.
    if (selectedSlot.value != null) {
      final check = slotCheck.value;
      if (check == null || !check.isAvailable) {
        Get.snackbar("Slot unavailable",
            "Please choose a start time and hours the helper is available for.");
        return;
      }
    }

    if (selectedLat.value == 0.0 && selectedLng.value == 0.0) {
      await _loadUserLocation();
    }

    isSending.value = true;
    try {
      // ─── 1. Build the payload ────────────────────────────────
      final payload = <String, dynamic>{
        'title': taskTitleController.text.trim(),
        'description': detailsController.text.trim(),
        'category': category.id,
        'amount': budget.value.toStringAsFixed(2),
        'working_hour': workingHour.value,
        'area': addressController.text.trim(),
        'lat': selectedLat.value,
        'lng': selectedLng.value,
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

      // ─── 2. Create the chat room FIRST ───────────────────────
      final room = await _chatRepo.startChat(int.tryParse(workerID) ?? 0);

      // ✅ FIX: MessageController now requires AvailabilityRepository as
      // a third constructor argument (powers "Propose New Time" in
      // ChatView, using the same repository pattern MyJobController
      // already uses successfully). This controller already has
      // _availabilityRepo injected, so we pass it straight through —
      // no new dependency, just wiring the existing one to the right
      // place.
      if (!Get.isRegistered<MessageController>()) {
        Get.put(MessageController(_chatRepo, _orderRepo, _availabilityRepo));
      }
      final msgCtrl = Get.find<MessageController>();
      await msgCtrl.loadRooms();

      // ─── 3. Create the order (with attachments if any) ───────
      final created = await _orderRepo.createOrder(
        payload,
        attachments: attachments.isEmpty ? null : attachments.toList(),
      );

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

      // ─── 4. Find or create the chat ──────────────────────────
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

      // ─── 5. Add the offer card locally with the order id ─────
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
      msgCtrl.sortChatMessages(chat);
      chat.messages.refresh();

      // ─── 6. Close sheet + navigate ───────────────────────────
      if (Get.isBottomSheetOpen == true) {
        Get.back();
      }

      Get.off(() => ChatView(chat: chat));
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (e) {
      debugPrint('CustomOfferController.onSendOffer error: $e');
      Get.snackbar("Error", "Failed to send offer. Please try again.");
    } finally {
      isSending.value = false;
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