import 'package:get/get.dart';
import '../../../../data/repositories/user_repository.dart';
import '../../../../data/repositories/helper_repository.dart';
import '../../../../service/api_service.dart';
import '../../../../routes/app_pages.dart';
import '../../my_job/controllers/my_job_controller.dart';
import '../../../message/controllers/message_controller.dart';

class WorkerDashboardController extends GetxController {
  final RxInt tabIndex = 0.obs;

  @override
  void onInit() {
    super.onInit();
    _checkAccess();
    if (Get.arguments != null && Get.arguments is Map) {
      if (Get.arguments['initialIndex'] != null) {
        tabIndex.value = Get.arguments['initialIndex'];
      }
    }
  }

  Future<void> _checkAccess() async {
    try {
      final userRepo = UserRepository(Get.find<ApiClient>());
      final user = await userRepo.getCurrentUser();
      if (!user.hasProviderProfile) {
        // The /current-user/ endpoint may report hasProviderProfile=false even
        // when a profile exists (backend inconsistency). Double-check by
        // fetching the helper profile directly before redirecting.
        try {
          final helperRepo = HelperRepository(Get.find<ApiClient>());
          await helperRepo.getMyHelperProfile();
          // Profile exists — hasProviderProfile was wrong, don't redirect.
        } catch (_) {
          // No helper profile found — redirect to create one.
         // Get.offAllNamed(Routes.CREATE_HELPER_PROFILE);
          Get.toNamed(Routes.CREATE_HELPER_PROFILE);
          return;
        }
      }
      if (user.providerVerificationStatus != 'APPROVED') {
        // The /current-user/ endpoint may report a stale verification status.
        // Double-check by fetching the provider verification record directly.
        bool isActuallyVerified = false;
        try {
          final verification = await userRepo.getVerificationStatus();
          if (verification != null &&
              verification['is_verified'] == true &&
              verification['status'] == 'APPROVED') {
            isActuallyVerified = true;
          }
        } catch (_) {
          // Can't double-check — trust the /current-user/ value.
        }
        if (!isActuallyVerified) {
          Get.offAllNamed(Routes.WORKER_ACCOUNT_VERIFICATION);
          return;
        }
        // Verified according to the source of truth — don't redirect.
      }
    } catch (_) {
      // If we can't verify, let the user through — splash screen will catch it on next launch
    }
  }

  void changeTabIndex(int index) {
    tabIndex.value = index;
    // Refresh data whenever the user switches to My Jobs (1) or Messages (2)
    // so they always see up-to-date requests without restarting the app.
    if (index == 1 && Get.isRegistered<MyJobController>()) {
      Get.find<MyJobController>().loadJobs();
    } else if (index == 2 && Get.isRegistered<MessageController>()) {
      Get.find<MessageController>().loadRooms();
    }
  }
}
