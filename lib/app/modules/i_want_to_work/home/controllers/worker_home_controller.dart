import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:intl/intl.dart';
import '../../../../data/repositories/order_repository.dart';
import '../../../../data/repositories/availability_repository.dart';
import '../../../../data/repositories/user_repository.dart';
import '../../../../data/models/order_model.dart';
import '../../../../data/models/availability_model.dart';
import '../../../../service/api_service.dart';
import '../../../../routes/app_pages.dart';
import '../widgets/task_detail_sheet.dart';
import '../widgets/filter_modal.dart';
import '../widgets/proposal_modal.dart';

enum SlotState { available, booked, unset }

class WorkerHomeController extends GetxController {
  final OrderRepository _orderRepo;
  final AvailabilityRepository _availabilityRepo;
  final UserRepository _userRepo;
  final _storage = GetStorage();

  WorkerHomeController(this._orderRepo, this._availabilityRepo, this._userRepo);

  final selectedRole = 'I want to work'.obs;
  final isVerified = false.obs;
  final isVerifyBannerVisible = true.obs;

  // Availability state
  final RxInt selectedYear = DateTime.now().year.obs;
  final RxInt selectedMonth = DateTime.now().month.obs;
  final RxString selectedHour = ''.obs;
  final Rxn<DateTime> selectedDate = Rxn<DateTime>();

  // Daily Available Time state
  final RxString startTime = '09:00 AM'.obs;
  final RxString endTime = '05:00 PM'.obs;
  final RxList<String> selectedDaysOfWeek = <String>['Mon'].obs;

  static const List<String> weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  void toggleDayOfWeek(String day) {
    if (selectedDaysOfWeek.contains(day)) {
      selectedDaysOfWeek.remove(day);
    } else {
      selectedDaysOfWeek.add(day);
    }
  }

  final RxMap<DateTime, Map<String, SlotState>> slotStates = <DateTime, Map<String, SlotState>>{}.obs;
  final RxBool isLoadingAvailability = false.obs;
  final RxList<WeeklyDayAvailability> weeklyAvailability = <WeeklyDayAvailability>[].obs;

  final List<String> allTimeSlots = [
    '08:00 AM - 09:00 AM',
    '09:00 AM - 10:00 AM',
    '10:00 AM - 11:00 AM',
    '11:00 AM - 12:00 PM',
    '12:00 PM - 01:00 PM',
    '01:00 PM - 02:00 PM',
    '02:00 PM - 03:00 PM',
    '03:00 PM - 04:00 PM',
    '04:00 PM - 05:00 PM',
    '05:00 PM - 06:00 PM',
    '06:00 PM - 07:00 PM',
    '07:00 PM - 08:00 PM',
  ];

  // Provider jobs
  final RxList<OrderModel> jobs = <OrderModel>[].obs;
  final RxBool isLoadingJobs = false.obs;

  // Next job
  final RxList<OrderModel> nextJobs = <OrderModel>[].obs;

  int get totalAvailableDays {
    return slotStates.keys.where((date) {
      if (date.year != selectedYear.value || date.month != selectedMonth.value) return false;
      return slotStates[date]!.values.any((s) => s == SlotState.available);
    }).length;
  }

  int get totalAvailableSlots {
    int count = 0;
    for (var date in slotStates.keys) {
      if (date.year == selectedYear.value && date.month == selectedMonth.value) {
        count += slotStates[date]!.values.where((s) => s == SlotState.available).length;
      }
    }
    return count;
  }

  @override
  void onInit() {
    super.onInit();
    final now = DateTime.now();
    final normalizedToday = DateTime(now.year, now.month, now.day);
    selectedDate.value = normalizedToday;
    selectedYear.value = now.year;
    selectedMonth.value = now.month;

    ever(selectedYear, (_) => _populateMonthFromWeeklyPattern());
    ever(selectedMonth, (_) => _populateMonthFromWeeklyPattern());

    loadInitialData();
  }

  Future<void> loadInitialData() async {
    await loadWeeklyDayList();
    await Future.wait([
      loadJobs(),
      loadNextJobs(),
      loadVerificationStatus(),
      loadWeeklyAvailability(),
    ]);
    // Always populate calendar, even if API calls failed
    _populateMonthFromWeeklyPattern();
  }

  Future<void> loadJobs() async {
    isLoadingJobs.value = true;
    try {
      jobs.value = await _orderRepo.getProviderOrders();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {}
    isLoadingJobs.value = false;
  }

  Future<void> loadNextJobs() async {
    try {
      nextJobs.value = await _orderRepo.getNextJobOrders();
    } catch (_) {}
  }

  Future<void> loadVerificationStatus() async {
    try {
      final status = await _userRepo.getVerificationStatus(profileType: 'provider');
      if (status != null) {
        isVerified.value = status['is_verified'] == true;
      }
    } on ApiException catch (_) {
    } catch (_) {}
  }

  Future<void> loadWeeklyAvailability() async {
    try {
      weeklyAvailability.value = await _availabilityRepo.getWeeklyAvailability();
      // Only set times if weekly-day-list didn't already set them
      if (weeklyAvailability.isNotEmpty && selectedDaysOfWeek.isEmpty) {
        final first = weeklyAvailability.first;
        if (first.startTime != null && startTime.value == '09:00 AM') {
          startTime.value = _time24hTo12h(first.startTime!);
        }
        if (first.endTime != null && endTime.value == '05:00 PM') {
          endTime.value = _time24hTo12h(first.endTime!);
        }
      }
    } on ApiException catch (_) {
    } catch (_) {}
  }

  Future<void> loadWeeklyDayList() async {
    try {
      final days = await _availabilityRepo.getWeeklyDayList();
      if (days.isNotEmpty) {
        selectedDaysOfWeek.value = days.map((d) => d.day).toList();
        final first = days.first;
        if (first.startTime != null) {
          startTime.value = _time24hTo12h(first.startTime!);
        }
        if (first.endTime != null) {
          endTime.value = _time24hTo12h(first.endTime!);
        }
      }
      _populateMonthFromWeeklyPattern();
    } on ApiException catch (_) {
    } catch (_) {}
  }

  /// Pre-populates slotStates for the visible month based on configured weekdays
  /// so the calendar shows availability without needing to tap each date.
  void _populateMonthFromWeeklyPattern() {
    if (selectedDaysOfWeek.isEmpty) return;
    final year = selectedYear.value;
    final month = selectedMonth.value;
    final daysInMonth = DateTime(year, month + 1, 0).day;

    final configuredSlots = _slotsInRange(startTime.value, endTime.value);
    if (configuredSlots.isEmpty) return;

    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(year, month, day);
      final dayName = weekDays[date.weekday - 1];
      if (!selectedDaysOfWeek.contains(dayName)) continue;

      // Only populate if we haven't loaded real data for this date yet
      if (!slotStates.containsKey(date)) {
        final dateSlots = <String, SlotState>{};
        for (final slot in allTimeSlots) {
          dateSlots[slot] = configuredSlots.contains(slot) ? SlotState.available : SlotState.unset;
        }
        slotStates[date] = dateSlots;
      }
    }
    slotStates.refresh();
  }

  /// Returns the subset of [allTimeSlots] that fall within the given time range.
  List<String> _slotsInRange(String start12h, String end12h) {
    final startHour = _time12hToHour(start12h);
    final endHour = _time12hToHour(end12h);
    if (startHour == null || endHour == null) return [];

    return allTimeSlots.where((slot) {
      final slotStart = _slotStartHour(slot);
      if (slotStart == null) return false;
      // A slot starting at 5 PM means 5:00-6:00 PM, which is within range if endHour == 17
      return slotStart >= startHour && slotStart < endHour;
    }).toList();
  }

  /// Parses "09:00 AM" → 9, "05:00 PM" → 17. Returns null on failure.
  int? _time12hToHour(String time12h) {
    try {
      final parts = time12h.trim().split(' ');
      if (parts.length != 2) return null;
      final timeParts = parts[0].split(':');
      var hour = int.parse(timeParts[0]);
      final period = parts[1].toUpperCase();
      if (period == 'PM' && hour != 12) hour += 12;
      if (period == 'AM' && hour == 12) hour = 0;
      return hour;
    } catch (_) {
      return null;
    }
  }

  /// Extracts the start hour from a slot string like "08:00 AM - 09:00 AM" → 8.
  int? _slotStartHour(String slot) {
    try {
      final startPart = slot.split(' - ').first;
      return _time12hToHour(startPart);
    } catch (_) {
      return null;
    }
  }

  Future<void> loadSlotsForDate(DateTime date) async {
    if (date.isBefore(DateTime.now().subtract(const Duration(days: 1)))) return;
    isLoadingAvailability.value = true;
    try {
      final dateStr = DateFormat('dd-MM-yyyy').format(date);
      final slots = await _availabilityRepo.getDateSlotList(dateStr);
      final normalizedDate = DateTime(date.year, date.month, date.day);
      final dateSlots = <String, SlotState>{};
      for (final slot in slots) {
        dateSlots[slot.slot] = slot.isBooked
            ? SlotState.booked
            : (slot.isAvailable ? SlotState.available : SlotState.unset);
      }
      slotStates[normalizedDate] = dateSlots;
      slotStates.refresh();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } finally {
      isLoadingAvailability.value = false;
    }
  }

  Future<void> setDailyAvailableTime() async {
    try {
      await _availabilityRepo.setWeeklyAvailability({
        'days': selectedDaysOfWeek.toList(),
        'start_time': startTime.value,
        'end_time': endTime.value,
      });
      await loadWeeklyDayList();
      Get.snackbar(
        "Success",
        "Work time updated successfully!",
        snackPosition: SnackPosition.TOP,
        backgroundColor: const Color(0xFF6CA34D),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
      );
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  Future<void> setSpecialDate(DateTime date, {required bool isAvailable, String? startTime, String? endTime}) async {
    try {
      final dateStr = DateFormat('dd-MM-yyyy').format(date);
      await _availabilityRepo.setSpecialDate(dateStr, {
        'date_status': isAvailable ? 'AVAILABLE' : 'UNAVAILABLE',
        if (startTime != null) 'start_time': startTime,
        if (endTime != null) 'end_time': endTime,
      });
      await loadSlotsForDate(date);
      Get.snackbar(
        "Success",
        "Date availability updated.",
        snackPosition: SnackPosition.TOP,
        backgroundColor: const Color(0xFF6CA34D),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
      );
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  Future<void> updateDayAvailability(String day) async {
    try {
      await _availabilityRepo.updateDayAvailability(day, {
        'start_time': startTime.value,
        'end_time': endTime.value,
      });
      await loadWeeklyDayList();
      Get.snackbar(
        "Success",
        "$day availability updated.",
        snackPosition: SnackPosition.TOP,
        backgroundColor: const Color(0xFF6CA34D),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
      );
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  void selectDate(DateTime date) {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    if (selectedDate.value == normalizedDate) {
      selectedDate.value = null;
    } else {
      selectedDate.value = normalizedDate;
      if (!slotStates.containsKey(normalizedDate)) {
        loadSlotsForDate(normalizedDate);
      }
    }
  }

  void toggleTimeSlot(String slot) async {
    if (selectedDate.value == null) return;
    final date = selectedDate.value!;
    if (!slotStates.containsKey(date)) {
      slotStates[date] = {};
    }
    final states = slotStates[date]!;
    final currentState = states[slot] ?? SlotState.unset;
    if (currentState == SlotState.unset) {
      states[slot] = SlotState.available;
    } else if (currentState == SlotState.available) {
      states[slot] = SlotState.unset;
    }
    slotStates[date] = Map.from(states);

    try {
      final dateStr = DateFormat('dd-MM-yyyy').format(date);
      final slotParts = slot.split(' - ');
      await _availabilityRepo.setSlotException(dateStr, {
        'start_time': slotParts[0].trim(),
        'end_time': slotParts.length > 1 ? slotParts[1].trim() : '',
        'is_available': states[slot] == SlotState.available,
      });
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  // Proposal modal
  final proposedBudget = ''.obs;
  final Rxn<OrderModel> activeJobForProposal = Rxn<OrderModel>();
  double get clientPays => double.tryParse(proposedBudget.value) ?? 0.0;
  double get serviceFee => clientPays * 0.20;
  double get workerRevenue => clientPays * 0.80;

  void bookJobWithBuffer(DateTime date, String timeSlot) {
    if (!slotStates.containsKey(date)) {
      slotStates[date] = {};
    }
    final states = slotStates[date]!;
    states[timeSlot] = SlotState.booked;
    int currentIndex = allTimeSlots.indexOf(timeSlot);
    if (currentIndex != -1 && currentIndex + 1 < allTimeSlots.length) {
      String nextSlot = allTimeSlots[currentIndex + 1];
      states[nextSlot] = SlotState.booked;
    }
    slotStates[date] = Map.from(states);
  }

  // Filter
  final filterCategory = 'Furniture assembly'.obs;
  final filterBudget = 'Highest to Lowest'.obs;
  final filterDate = 'Newest to Oldest'.obs;

  void showVerificationUi() {
    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Verify your account to continue",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
              ),
              const SizedBox(height: 16),
              const Text(
                "Your account isn't verified yet.\nTo send work requests and get hired,\nplease complete your verification.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey, height: 1.5),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Get.back(),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFF6DA54B)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text("Cancel", style: TextStyle(color: Color(0xFF6DA54B), fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Get.back();
                        navigateToVerification();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6DA54B),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        elevation: 0,
                      ),
                      child: const Text("Verify now", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void navigateToVerification() {
    Get.toNamed(Routes.WORKER_ACCOUNT_VERIFICATION);
  }

  void openTaskDetails(OrderModel job) {
    Get.bottomSheet(
      TaskDetailSheet(
        job: {
          'title': job.title ?? '',
          'category': job.categoryName ?? '',
          'location': job.address ?? '',
          'price': job.amount ?? 0,
          'date': job.workingDate ?? '',
          'time': job.workingStartTime ?? '',
          'postedBy': job.customerName ?? '',
        },
        onPressedBtn: () => openProposalModal(job),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  void setRole(String role) {
    if (role == 'I need help') {
      _storage.write('userRole', role);
      Get.offAllNamed(Routes.SERVICE_SELECTION);
    }
  }

  void openFilter() {
    Get.bottomSheet(const FilterModal(), isScrollControlled: true);
  }

  Future<void> applyFilter() async {
    try {
      isLoadingJobs.value = true;
      jobs.value = await _orderRepo.getProviderOrders(
        query: filterCategory.value != 'All' ? filterCategory.value : null,
      );
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } finally {
      isLoadingJobs.value = false;
    }
    Get.back();
  }

  void resetFilter() {
    filterCategory.value = 'Furniture assembly';
    filterBudget.value = 'Highest to Lowest';
    filterDate.value = 'Newest to Oldest';
    loadJobs();
  }

  void openProposalModal(OrderModel job) {
    proposedBudget.value = '';
    activeJobForProposal.value = job;
    Get.dialog(const ProposalModal());
  }

  Future<void> submitProposal(String shortBio) async {
    final job = activeJobForProposal.value;
    if (job == null) return;

    final budget = double.tryParse(proposedBudget.value);
    if (budget == null || budget <= 0) {
      Get.snackbar("Error", "Please enter a valid budget.");
      return;
    }

    try {
      await _orderRepo.sendProviderCounterOffer(job.id, budget, shortBio);
      Get.back();
      Get.snackbar(
        "Success",
        "Your proposal has been submitted.",
        snackPosition: SnackPosition.TOP,
      );
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  String _time24hTo12h(String time24h) {
    try {
      final parts = time24h.split(':');
      final hour = int.parse(parts[0]);
      final minute = parts[1];
      final period = hour >= 12 ? 'PM' : 'AM';
      final hour12 = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
      return '${hour12.toString().padLeft(2, '0')}:$minute $period';
    } catch (_) {
      return time24h;
    }
  }
}
