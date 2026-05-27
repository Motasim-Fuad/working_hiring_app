import 'package:get/get.dart';
import '../../../service/shared_prefs_helper.dart';
import '../../../core/constants/app_constants.dart';
import '../../i_want_to_work/dashboard/bindings/worker_dashboard_binding.dart';
import '../../i_need_help/dashboard/bindings/dashboard_binding.dart';

class MainController extends GetxController {
  // 1 = CUSTOMER (I Need Help), 2 = PROVIDER (I Want to Work)
  final RxInt activePhase = 1.obs;
  final RxBool isReady = false.obs;
  bool _customerInit = false;
  bool _providerInit = false;

  @override
  void onInit() {
    super.onInit();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile =
        await SharedPrefsHelper.getString(AppConstants.defaultProfile);
    if (profile == 'PROVIDER') {
      activePhase.value = 2;
      _initProviderDashboard();
    } else {
      activePhase.value = 1;
      _initCustomerDashboard();
    }
    isReady.value = true;
  }

  void _initCustomerDashboard() {
    if (_customerInit) return;
    DashboardBinding().dependencies();
    _customerInit = true;
  }

  void _initProviderDashboard() {
    if (_providerInit) return;
    WorkerDashboardBinding().dependencies();
    _providerInit = true;
  }

  void changePhase(int phaseIndex) {
    if (activePhase.value == phaseIndex) return;
    activePhase.value = phaseIndex;
    final profile = phaseIndex == 2 ? 'PROVIDER' : 'CUSTOMER';
    SharedPrefsHelper.setString(AppConstants.defaultProfile, profile);

    if (phaseIndex == 2) {
      _initProviderDashboard();
    } else {
      _initCustomerDashboard();
    }
  }
}
