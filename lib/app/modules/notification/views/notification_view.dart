import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_images.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/custom_appBar/custom_app_bar.dart';
import '../controllers/notification_controller.dart';

class NotificationView extends GetView<NotificationController> {
  const NotificationView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: CustomAppBar(title: AppStrings.notification.tr),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.notifications.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.notifications_none, size: 64, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                const Text("No notifications yet", style: TextStyle(fontSize: 16, color: Colors.grey)),
              ],
            ),
          );
        }
        return ListView.separated(
          itemCount: controller.notifications.length,
          separatorBuilder: (c, i) => const Divider(height: 1, color: AppColors.border),
          itemBuilder: (context, index) {
            final notif = controller.notifications[index];
            final isSystem = (notif.type ?? '').startsWith('system');
            final isRead = notif.isRead ?? false;

            return InkWell(
              onTap: () {
                if (!isRead) controller.markRead(notif.id);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                color: Colors.white,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isSystem)
                      CircleAvatar(
                        backgroundColor: const Color(0xFF333333),
                        radius: 24,
                        child: Icon(
                          notif.type == 'system_strike' ? Icons.warning_amber_rounded : Icons.notifications,
                          color: Colors.white,
                          size: 24,
                        ),
                      )
                    else
                      CircleAvatar(
                        radius: 24,
                        backgroundImage: AssetImage(AppImages.alexSmith),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (notif.title != null && notif.title!.isNotEmpty)
                            Text(
                              notif.title!,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                            ),
                          if (notif.message != null)
                            Text(
                              notif.message!,
                              style: TextStyle(fontSize: 14, color: AppColors.textPrimary, height: 1.4),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      notif.createdAt ?? '',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      }),
    );
  }
}
