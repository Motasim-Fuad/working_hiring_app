import 'package:get/get.dart';
import '../../../../data/repositories/user_repository.dart';
import '../../../../service/api_service.dart';
import '../../../../routes/app_pages.dart';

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
        Get.offAllNamed(Routes.CREATE_HELPER_PROFILE);
        return;
      }
      if (user.providerVerificationStatus != 'APPROVED') {
        Get.offAllNamed(Routes.WORKER_ACCOUNT_VERIFICATION);
        return;
      }
    } catch (_) {
      // If we can't verify, let the user through — splash screen will catch it on next launch
    }
  }

  void changeTabIndex(int index) {
    tabIndex.value = index;
  }
}
