import 'package:get/get.dart';
import '../../../../../app/data/repositories/user_repository.dart';
import '../../../../../app/data/repositories/helper_repository.dart';
import '../../../../../app/service/api_service.dart';
import '../controllers/worker_profile_controller.dart';
import '../helper_profile_controller.dart';

class WorkerProfileBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<ApiClient>()) {
      Get.put(ApiClient(), permanent: true);
    }
    Get.lazyPut<UserRepository>(() => UserRepository(Get.find()), fenix: true);
    Get.lazyPut<HelperRepository>(() => HelperRepository(Get.find()), fenix: true);
    Get.lazyPut<HelperProfileController>(() => HelperProfileController(Get.find()));
    Get.lazyPut<WorkerProfileController>(() => WorkerProfileController(Get.find()));
  }
}
