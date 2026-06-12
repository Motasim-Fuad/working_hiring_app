import 'package:get/get.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../data/repositories/helper_repository.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../service/api_service.dart';
import '../../../service/shared_prefs_helper.dart';
import '../../../core/constants/app_constants.dart';
import '../../../routes/app_pages.dart';

class SplashController extends GetxController {
  final UserRepository _userRepo;
  final AuthRepository _authRepo;
  final ApiClient _apiClient;

  SplashController(this._userRepo, this._authRepo, this._apiClient);

  @override
  void onInit() {
    super.onInit();
    _navigateToNext();
  }

  Future<void> _navigateToNext() async {
    await Future.delayed(const Duration(seconds: 2));

    if (Get.currentRoute != Routes.SPLASH) return;

    final token = await SharedPrefsHelper.getString(AppConstants.token);

    if (token.isEmpty) {
      Get.offAllNamed(Routes.ONBOARDING);
      return;
    }

    try {
      final user = await _userRepo.getCurrentUser();
      final profile = user.defaultProfile ??
          await SharedPrefsHelper.getString(AppConstants.defaultProfile);

      if (profile == 'PROVIDER') {
        if (!user.hasProviderProfile) {
          // The /current-user/ endpoint may report hasProviderProfile=false
          // even when a profile exists (backend inconsistency). Double-check
          // by fetching the helper profile directly before redirecting.
          bool profileExists = false;
          try {
            final helperRepo = HelperRepository(_apiClient);
            await helperRepo.getMyHelperProfile();
            profileExists = true;
          } catch (_) {
            // No helper profile found — really needs creation.
          }
          if (!profileExists) {
            Get.offAllNamed(Routes.CREATE_HELPER_PROFILE);
            return;
          }
          // Profile exists despite hasProviderProfile=false — fall through
          // to the verification check below.
        }
        if (user.providerVerificationStatus != 'APPROVED') {
          // The /current-user/ endpoint may report a stale verification status.
          // Double-check by fetching the provider verification record directly.
          bool isActuallyVerified = false;
          try {
            final verification = await _userRepo.getVerificationStatus();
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
      }
      Get.offAllNamed(Routes.MAIN);
    } catch (_) {
      try {
        final refreshToken =
            await SharedPrefsHelper.getString(AppConstants.refreshToken);
        if (refreshToken.isNotEmpty) {
          final authResp = await _authRepo.refreshToken(refreshToken);
          await SharedPrefsHelper.setString(
              AppConstants.token, authResp.access);
          await SharedPrefsHelper.setString(
              AppConstants.refreshToken, authResp.refresh);
          if (authResp.defaultProfile != null) {
            await SharedPrefsHelper.setString(
                AppConstants.defaultProfile, authResp.defaultProfile!);
          }
          Get.offAllNamed(Routes.MAIN);
          return;
        }
      } catch (_) {
        await SharedPrefsHelper.clearAll();
      }
      Get.offAllNamed(Routes.ONBOARDING);
    }
  }
}
