import 'package:flutter/material.dart';
import 'package:get/get.dart';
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

/// A slot can be in one of three states.
enum SlotState { available, booked, unavailable }

/// Calendar day colour, derived from the weekly pattern + any per-date
/// exceptions that have been set/loaded.
enum DayColor { available, booked, none }

class WorkerHomeController extends GetxController {
  final OrderRepository _orderRepo;
  final AvailabilityRepository _availabilityRepo;
  final UserRepository _userRepo;

  WorkerHomeController(this._orderRepo, this._availabilityRepo, this._userRepo);

  final isVerified = false.obs;
  final isVerifyBannerVisible = true.obs;

  // Calendar / month
  final RxInt selectedYear = DateTime.now().year.obs;
  final RxInt selectedMonth = DateTime.now().month.obs;
  final RxString selectedHour = ''.obs;
  final Rxn<DateTime> selectedDate = Rxn<DateTime>();

  // Daily available time form (the recurring weekly pattern)
  final RxString startTime = '09:00 AM'.obs;
  final RxString endTime = '05:00 PM'.obs;
  final RxList<String> selectedDaysOfWeek = <String>[].obs;

  static const List<String> weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  // Per-date slots from backend. key = normalized date, value = (slotLabel -> state)
  // NOTE: only the BOOKED entries here are trusted for the UI. Availability is
  // decided by the weekly pattern + the override sets below, never by a backend
  // "available" flag (the backend returns this inconsistently per day).
  final RxMap<DateTime, Map<String, SlotState>> slotStates =
      <DateTime, Map<String, SlotState>>{}.obs;

  // Manual per-slot edits the user made on a specific date (fine control).
  final RxMap<DateTime, Map<String, SlotState>> _customSlots =
      <DateTime, Map<String, SlotState>>{}.obs;

  // (Kept for backward compat — no longer drives the UI. Colours/summary are
  // derived live from the weekly pattern + slotStates via colorForDate().)
  final RxSet<DateTime> availableDays = <DateTime>{}.obs;

  // Per-date user overrides (exceptions). These win over the weekly pattern
  // AND survive a backend reload, so "Unavailable" sticks even when the
  // backend returns no per-date data for that day. (Session-local: they reset
  // on app restart, after which the backend's own data is shown.)
  final RxSet<DateTime> _forcedUnavailable = <DateTime>{}.obs;
  final RxSet<DateTime> _forcedAvailable = <DateTime>{}.obs;

  final RxBool isLoadingAvailability = false.obs;
  final RxBool isSavingTime = false.obs;

  // Months that have already been bulk-set with the weekly pattern.
  // key = "year-month" (e.g. "2026-6"). When the current month is in here the
  // "Set Daily Available Time" button is inactive.
  final RxSet<String> _setMonths = <String>{}.obs;

  String get _monthKey => '${selectedYear.value}-${selectedMonth.value}';
  bool get isMonthSet => _setMonths.contains(_monthKey);
  String get monthLabel =>
      DateFormat('MMMM yyyy').format(DateTime(selectedYear.value, selectedMonth.value));

  // 24 hourly slots (matches what the API returns)
  final List<String> allTimeSlots = const [
    '12:00 AM - 01:00 AM', '01:00 AM - 02:00 AM', '02:00 AM - 03:00 AM',
    '03:00 AM - 04:00 AM', '04:00 AM - 05:00 AM', '05:00 AM - 06:00 AM',
    '06:00 AM - 07:00 AM', '07:00 AM - 08:00 AM', '08:00 AM - 09:00 AM',
    '09:00 AM - 10:00 AM', '10:00 AM - 11:00 AM', '11:00 AM - 12:00 PM',
    '12:00 PM - 01:00 PM', '01:00 PM - 02:00 PM', '02:00 PM - 03:00 PM',
    '03:00 PM - 04:00 PM', '04:00 PM - 05:00 PM', '05:00 PM - 06:00 PM',
    '06:00 PM - 07:00 PM', '07:00 PM - 08:00 PM', '08:00 PM - 09:00 PM',
    '09:00 PM - 10:00 PM', '10:00 PM - 11:00 PM', '11:00 PM - 12:00 AM',
  ];

  // Hour dropdown options for the form
  final List<String> hoursList = const [
    '06:00 AM', '07:00 AM', '08:00 AM', '09:00 AM', '10:00 AM', '11:00 AM',
    '12:00 PM', '01:00 PM', '02:00 PM', '03:00 PM', '04:00 PM', '05:00 PM',
    '06:00 PM', '07:00 PM', '08:00 PM', '09:00 PM', '10:00 PM',
  ];

  // Provider jobs
  final RxList<OrderModel> jobs = <OrderModel>[].obs;
  final RxBool isLoadingJobs = false.obs;
  final RxList<OrderModel> nextJobs = <OrderModel>[].obs;

  // ---------- Summary (derived live) ----------

  int get totalAvailableDays {
    final y = selectedYear.value, mo = selectedMonth.value;
    final daysInMonth = DateTime(y, mo + 1, 0).day;
    int c = 0;
    for (int d = 1; d <= daysInMonth; d++) {
      if (_availableSlotCount(DateTime(y, mo, d)) > 0) c++;
    }
    return c;
  }

  int get totalAvailableSlots {
    final y = selectedYear.value, mo = selectedMonth.value;
    final daysInMonth = DateTime(y, mo + 1, 0).day;
    int c = 0;
    for (int d = 1; d <= daysInMonth; d++) {
      c += _availableSlotCount(DateTime(y, mo, d));
    }
    return c;
  }

  /// How many available slots a date has. Exceptions (slotStates) win;
  /// The single source of truth for a slot's state on a date.
  /// Priority: booking (backend) > manual per-slot edit > day-level override
  /// (Available/Unavailable) > weekly pattern. A day NOT in the weekly pattern
  /// is OFF — backend "available" flags are ignored on purpose.
  SlotState effectiveSlotState(DateTime date, String slot) {
    final norm = DateTime(date.year, date.month, date.day);

    // 1. A real booking can never be overridden.
    if (slotStates[norm]?[slot] == SlotState.booked) return SlotState.booked;

    // 2. Manual single-slot edit wins next.
    final custom = _customSlots[norm]?[slot];
    if (custom != null) return custom;

    // 3. Day-level override (Special Date buttons).
    if (_forcedUnavailable.contains(norm)) return SlotState.unavailable;
    if (_forcedAvailable.contains(norm)) {
      return _slotsInRange(startTime.value, endTime.value).contains(slot)
          ? SlotState.available
          : SlotState.unavailable;
    }

    // 4. Default = weekly pattern. Unselected day => OFF.
    final dayName = weekDays[norm.weekday - 1];
    if (selectedDaysOfWeek.contains(dayName) &&
        _slotsInRange(startTime.value, endTime.value).contains(slot)) {
      return SlotState.available;
    }
    return SlotState.unavailable;
  }

  int _availableSlotCount(DateTime date) {
    int c = 0;
    for (final slot in allTimeSlots) {
      if (effectiveSlotState(date, slot) == SlotState.available) c++;
    }
    return c;
  }

  /// The colour a calendar cell should show.
  DayColor colorForDate(DateTime date) {
    bool anyAvailable = false;
    bool anyBooked = false;
    for (final slot in allTimeSlots) {
      final s = effectiveSlotState(date, slot);
      if (s == SlotState.available) {
        anyAvailable = true;
      } else if (s == SlotState.booked) {
        anyBooked = true;
      }
    }
    if (anyAvailable) return DayColor.available;
    if (anyBooked) return DayColor.booked;
    return DayColor.none;
  }

  @override
  void onInit() {
    super.onInit();
    final now = DateTime.now();
    selectedDate.value = DateTime(now.year, now.month, now.day);
    selectedYear.value = now.year;
    selectedMonth.value = now.month;

    ever(selectedYear, (_) => loadMonthAvailability());
    ever(selectedMonth, (_) => loadMonthAvailability());

    // Re-enable the "Set Daily Available Time" button for the current month
    // whenever the pattern (days / start / end) changes, so the user can
    // re-apply with the new values.
    ever(selectedDaysOfWeek, (_) => _setMonths.remove(_monthKey));
    ever(startTime, (_) => _setMonths.remove(_monthKey));
    ever(endTime, (_) => _setMonths.remove(_monthKey));

    loadInitialData();
  }

  Future<void> loadInitialData() async {
    await loadWeeklyDayList();
    await Future.wait([
      loadJobs(),
      loadNextJobs(),
      loadVerificationStatus(),
    ]);
    await loadMonthAvailability();
    if (selectedDate.value != null) {
      await loadSlotsForDate(selectedDate.value!);
    }
  }

  void toggleDayOfWeek(String day) {
    if (selectedDaysOfWeek.contains(day)) {
      selectedDaysOfWeek.remove(day);
    } else {
      selectedDaysOfWeek.add(day);
    }
  }

  // ---------- Jobs ----------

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
      if (status != null) isVerified.value = status['is_verified'] == true;
    } catch (_) {}
  }

  // ---------- Weekly pattern (form) ----------

  Future<void> loadWeeklyDayList() async {
    try {
      final days = await _availabilityRepo.getWeeklyDayList();
      if (days.isNotEmpty) {
        selectedDaysOfWeek.value =
            days.map((d) => d.day).whereType<String>().toList();
        final first = days.first;
        if (first.startTime != null) startTime.value = _to12h(first.startTime!);
        if (first.endTime != null) endTime.value = _to12h(first.endTime!);
      }
    } catch (_) {}
  }

  /// Applies the weekly pattern (selected days + start/end time) to the whole
  /// CURRENT month. Backend wants 12h format (log: "Expected format like
  /// '09:00 AM'"). After a successful save the button locks for this month.
  Future<void> setDailyAvailableTime() async {
    if (selectedDaysOfWeek.isEmpty) {
      Get.snackbar("Select days", "Please pick at least one day.");
      return;
    }
    isSavingTime.value = true;
    try {
      await _availabilityRepo.setWeeklyAvailability({
        'days': selectedDaysOfWeek.toList(),
        'start_time': startTime.value,
        'end_time': endTime.value,
      });

      await loadWeeklyDayList();
      await loadMonthAvailability();
      if (selectedDate.value != null) {
        await loadSlotsForDate(selectedDate.value!);
      }

      // Lock this month. MUST be last: loadWeeklyDayList() reassigns the
      // day/time observables which fires the reactivation listeners above.
      _setMonths.add(_monthKey);

      Get.snackbar(
        "Saved", "$monthLabel availability is set.",
        snackPosition: SnackPosition.TOP,
        backgroundColor: const Color(0xFF6CA34D),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
      );
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
      Get.snackbar("Error", "Could not save. Please try again.");
    } finally {
      isSavingTime.value = false;
    }
  }

  // ---------- Month calendar (pattern colours) ----------

  Future<void> loadMonthAvailability() async {
    final year = selectedYear.value;
    final month = selectedMonth.value;
    final daysInMonth = DateTime(year, month + 1, 0).day;

    final newAvailable = <DateTime>{};
    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(year, month, day);
      final dayName = weekDays[date.weekday - 1];
      if (selectedDaysOfWeek.contains(dayName)) {
        newAvailable.add(date);
      }
    }
    availableDays.assignAll(newAvailable);
  }

  // ---------- Per-date slots ----------

  Future<void> loadSlotsForDate(DateTime date) async {
    final normalized = DateTime(date.year, date.month, date.day);
    isLoadingAvailability.value = true;
    try {
      final dateStr = DateFormat('dd-MM-yyyy').format(normalized);
      final slots = await _availabilityRepo.getDateSlotList(dateStr);

      // The backend returns every slot as UNAVAILABLE regardless of the weekly
      // pattern, so we only trust it for real BOOKINGS. Availability is decided
      // by the pattern + local overrides in effectiveSlotState().
      final map = <String, SlotState>{};
      for (final s in slots) {
        if (s.isBooked) map[s.slot] = SlotState.booked;
      }
      slotStates[normalized] = map;
      slotStates.refresh();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
    } finally {
      isLoadingAvailability.value = false;
    }
  }

  void selectDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    if (selectedDate.value == normalized) {
      selectedDate.value = null;
    } else {
      selectedDate.value = normalized;
      loadSlotsForDate(normalized);
    }
  }

  /// Toggle a single hour slot for the selected date (fine control).
  Future<void> toggleTimeSlot(String slot) async {
    final date = selectedDate.value;
    if (date == null) return;
    final norm = DateTime(date.year, date.month, date.day);

    final current = effectiveSlotState(norm, slot);
    if (current == SlotState.booked) return; // can't touch a booking

    final makeAvailable = current != SlotState.available;

    final map = Map<String, SlotState>.from(_customSlots[norm] ?? {});
    map[slot] = makeAvailable ? SlotState.available : SlotState.unavailable;
    _customSlots[norm] = map;
    _customSlots.refresh();

    try {
      final dateStr = DateFormat('dd-MM-yyyy').format(norm);
      final parts = slot.split(' - ');
      await _availabilityRepo.setSlotException(dateStr, {
        'start_time': parts[0].trim(),
        'end_time': parts.length > 1 ? parts[1].trim() : '',
        'is_available': makeAvailable,
      });
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {}
  }

  /// Per-date EXCEPTION:
  ///  - Available  -> fill the date with the daily start..end range.
  ///  - Unavailable -> clear the date (booked slots are kept).
  /// Stored as a local override so it wins over the weekly pattern and is not
  /// undone by a backend reload that returns no per-date data.
  Future<void> setSpecialDate(DateTime date,
      {required bool isAvailable, String? startTime, String? endTime}) async {
    final norm = DateTime(date.year, date.month, date.day);

    if (isAvailable) {
      _forcedAvailable.add(norm);
      _forcedUnavailable.remove(norm);
    } else {
      _forcedUnavailable.add(norm);
      _forcedAvailable.remove(norm);
    }
    _customSlots.remove(norm); // a day-level decision resets per-slot edits
    _forcedAvailable.refresh();
    _forcedUnavailable.refresh();
    _customSlots.refresh();

    try {
      final dateStr = DateFormat('dd-MM-yyyy').format(norm);
      // Backend requires start_time AND end_time even for UNAVAILABLE
      // ("Date, start time and end time are required."). Default to the
      // daily working range when the caller doesn't pass explicit times.
      final st = startTime ?? this.startTime.value;
      final et = endTime ?? this.endTime.value;
      await _availabilityRepo.setSpecialDate(dateStr, {
        'date_status': isAvailable ? 'AVAILABLE' : 'UNAVAILABLE',
        'start_time': st,
        'end_time': et,
      });
      Get.snackbar(
        "Updated",
        isAvailable ? "Date marked available." : "Date cleared.",
        snackPosition: SnackPosition.TOP,
        backgroundColor: const Color(0xFF6CA34D),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
      );
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
      Get.snackbar("Error", "Could not update. Please try again.");
    }
  }

  // ---------- Time helpers ----------

  /// Returns the hourly slot labels that fall inside [start]..[end] (12h).
  List<String> _slotsInRange(String start, String end) {
    final startMin = _toMinutes(start);
    var endMin = _toMinutes(end);
    if (endMin <= startMin) endMin = 1440; // guard for midnight wrap
    return allTimeSlots.where((slot) {
      final parts = slot.split(' - ');
      final sMin = _toMinutes(parts[0].trim());
      var eMin = parts.length > 1 ? _toMinutes(parts[1].trim()) : sMin + 60;
      if (eMin == 0) eMin = 1440; // "12:00 AM" as an END means midnight
      return sMin >= startMin && eMin <= endMin;
    }).toList();
  }

  /// "09:00 AM" -> minutes since midnight.
  int _toMinutes(String t) {
    try {
      final m = RegExp(r'(\d{1,2}):(\d{2})\s*(AM|PM)', caseSensitive: false)
          .firstMatch(t.trim());
      if (m == null) return 0;
      var h = int.parse(m.group(1)!);
      final min = int.parse(m.group(2)!);
      final period = m.group(3)!.toUpperCase();
      if (period == 'PM' && h != 12) h += 12;
      if (period == 'AM' && h == 12) h = 0;
      return h * 60 + min;
    } catch (_) {
      return 0;
    }
  }

  // ---------- Proposal / filter ----------

  final proposedBudget = ''.obs;
  final Rxn<OrderModel> activeJobForProposal = Rxn<OrderModel>();
  double get clientPays => double.tryParse(proposedBudget.value) ?? 0.0;
  double get serviceFee => clientPays * 0.20;
  double get workerRevenue => clientPays * 0.80;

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
              const Text("Verify your account to continue",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black)),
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
                      child: const Text("Cancel",
                          style: TextStyle(color: Color(0xFF6DA54B), fontWeight: FontWeight.bold)),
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
                      child: const Text("Verify now",
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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

  void navigateToVerification() => Get.toNamed(Routes.WORKER_ACCOUNT_VERIFICATION);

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

  void openFilter() => Get.bottomSheet(const FilterModal(), isScrollControlled: true);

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
      Get.snackbar("Success", "Your proposal has been submitted.",
          snackPosition: SnackPosition.TOP);
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    }
  }

  /// 24h ("09:00:00" / "09:00") -> 12h ("09:00 AM") for display only.
  String _to12h(String t) {
    try {
      final parts = t.split(':');
      final hour = int.parse(parts[0]);
      final minute = parts.length > 1 ? parts[1].substring(0, 2) : '00';
      final period = hour >= 12 ? 'PM' : 'AM';
      final h12 = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
      return '${h12.toString().padLeft(2, '0')}:$minute $period';
    } catch (_) {
      return t;
    }
  }
}