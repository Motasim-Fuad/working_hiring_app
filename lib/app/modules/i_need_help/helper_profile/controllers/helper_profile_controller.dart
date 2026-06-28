import 'package:get/get.dart';

import '../../../../../app/data/models/availability_model.dart';
import '../../../../../app/data/repositories/availability_repository.dart';
import '../../../../../app/data/repositories/helper_repository.dart';
import '../../../../../app/service/api_service.dart';

class HelperDetailController extends GetxController {
  final HelperRepository _helperRepo;

  HelperDetailController(this._helperRepo);

  // Resolved lazily so the existing binding (which only passes
  // HelperRepository) keeps working. Registered in main/app bindings.
  AvailabilityRepository? get _availabilityRepo =>
      Get.isRegistered<AvailabilityRepository>()
          ? Get.find<AvailabilityRepository>()
          : null;

  HelperDetailModel? helper;
  final RxBool isLoading = false.obs;

  // ── Availability (today by default; user can tap another day) ──
  /// The next 7 days the user can glance at (today + 6).
  late final List<DateTime> availabilityDays = List.generate(
    7,
        (i) => DateTime.now().add(Duration(days: i)),
  );
  final Rx<DateTime> selectedDay = DateTime.now().obs;
  final RxList<DateSlot> daySlots = <DateSlot>[].obs;
  final RxBool isLoadingSlots = false.obs;

  int? _helperId;

  @override
  void onInit() {
    super.onInit();
    if (Get.arguments is HelperListModel) {
      final helperData = Get.arguments as HelperListModel;
      loadHelperDetail(helperData.id);
    } else if (Get.arguments is int) {
      loadHelperDetail(Get.arguments as int);
    }
  }

  Future<void> loadHelperDetail(int id) async {
    _helperId = id;
    isLoading.value = true;
    try {
      helper = await _helperRepo.getHelperDetail(id, profileType: 'customer');
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
      // keep null
    } finally {
      isLoading.value = false;
    }
    // Once we know the helper, load today's availability.
    loadAvailability(selectedDay.value);
  }

  /// Loads the helper's slots for [day].
  Future<void> loadAvailability(DateTime day) async {
    final id = _helperId;
    final repo = _availabilityRepo;
    if (id == null || repo == null) return;
    selectedDay.value = day;
    isLoadingSlots.value = true;
    daySlots.clear();
    try {
      final all = await repo.getHelperDateSlots(
        id,
        day,
        profileType: 'customer',
      );
      daySlots.value = all;
    } catch (_) {
      daySlots.clear();
    } finally {
      isLoadingSlots.value = false;
    }
  }

  bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  double get rating => helper?.rating ?? 0.0;
  int get totalTasks => helper?.totalTasks ?? 0;
  int get reviewCount => helper?.reviews?.length ?? 0;
}