import 'package:get/get.dart';
import '../../../../../app/data/repositories/helper_repository.dart';
import '../../../../../app/service/api_service.dart';

class HelperProfileController extends GetxController {
  final HelperRepository _helperRepo;

  HelperProfileController(this._helperRepo);

  HelperDetailModel? helper;
  final RxBool isLoading = false.obs;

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
  }

  double get rating => helper?.rating ?? 0.0;
  int get totalTasks => helper?.totalTasks ?? 0;
  int get reviewCount => helper?.reviews?.length ?? 0;
}
