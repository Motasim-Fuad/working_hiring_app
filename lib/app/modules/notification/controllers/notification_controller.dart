import 'package:get/get.dart';
import '../../../data/repositories/notification_repository.dart';
import '../../../service/api_service.dart';

class NotificationController extends GetxController {
  final NotificationRepository _notifRepo;

  NotificationController(this._notifRepo);

  final RxList<NotificationModel> notifications = <NotificationModel>[].obs;
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadNotifications();
  }

  Future<void> loadNotifications() async {
    isLoading.value = true;
    try {
      notifications.value = await _notifRepo.getNotifications();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {}
    isLoading.value = false;
  }

  Future<void> markRead(int id) async {
    try {
      await _notifRepo.markRead(id);
      final idx = notifications.indexWhere((n) => n.id == id);
      if (idx != -1) {
        notifications[idx] = NotificationModel(
          id: notifications[idx].id,
          type: notifications[idx].type,
          title: notifications[idx].title,
          message: notifications[idx].message,
          createdAt: notifications[idx].createdAt,
          isRead: true,
          extraData: notifications[idx].extraData,
        );
      }
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
      Get.snackbar("Error", "Something went wrong.");
    }
  }

  Future<void> deleteNotification(int id) async {
    try {
      await _notifRepo.deleteNotification(id);
      notifications.removeWhere((n) => n.id == id);
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {
      Get.snackbar("Error", "Failed to delete notification.");
    }
  }
}
