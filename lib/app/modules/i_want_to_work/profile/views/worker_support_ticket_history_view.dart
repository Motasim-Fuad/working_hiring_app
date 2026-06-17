import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../data/repositories/ticket_repository.dart';
import '../../../../service/api_service.dart';
import '../controllers/worker_support_ticket_controller.dart';
import '../../../../core/constants/app_images.dart';
import '../../../i_need_help/profile/views/support_ticket_feedback_view.dart';

class WorkerSupportTicketHistoryView extends GetView<WorkerSupportTicketController> {
  const WorkerSupportTicketHistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<TicketRepository>()) {
      Get.put(TicketRepository(Get.find<ApiClient>()));
    }
    if (!Get.isRegistered<WorkerSupportTicketController>()) {
      Get.put(WorkerSupportTicketController(Get.find<TicketRepository>()));
    }
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 24.sp),
          onPressed: () => Get.back(),
        ),
        title: Text(
          AppStrings.ticketHistory.tr,
          style: TextStyle(
            color: Colors.black,
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Obx(() {
        if (controller.ticketHistory.isEmpty) {
          return const Center(child: Text('No ticket history found.'));
        }
        return ListView.separated(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          itemCount: controller.ticketHistory.length,
          separatorBuilder: (context, index) => SizedBox(height: 12.h),
          itemBuilder: (context, index) {
            final ticket = controller.ticketHistory[index];

            return GestureDetector(
              onTap: () => Get.to(() => const SupportTicketFeedbackView()),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFE5E5E5)),
                  borderRadius: BorderRadius.circular(12.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // User Info Header & Status
                    Row(
                      children: [
                        ClipOval(
                          child: Image.asset(
                            AppImages.alexSmith, // Mock user avatar
                            width: 36.w,
                            height: 36.h,
                            fit: BoxFit.cover,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Alex Smith",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15.sp,
                                  color: Colors.black,
                                ),
                              ),
                              Text(
                                ticket['date'] ?? "Today, 11:40 AM",
                                style: TextStyle(
                                  color: Color(0xFF9E9E9E),
                                  fontSize: 12.sp,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: ticket['status'] == 'Pending'
                                ? const Color(0xFFFFF4E5)
                                : const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Text(
                            ticket['status'] ?? "Pending",
                            style: TextStyle(
                              color: ticket['status'] == 'Pending'
                                  ? const Color(0xFFFF9500)
                                  : const Color(0xFF4CAF50),
                              fontSize: 12.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16.h),

                    // Subject & Order
                    Text(
                      "Subject: ${ticket['subject'] ?? 'Issue with order'}",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16.sp,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      "Order: Assemble an IKEA Desk", // Can be dynamic if added to dummy data
                      style: TextStyle(
                        color: Color(0xFF6CA34D),
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 12.h),

                    // Description/Message
                    Text(
                      "Hi, I tried to pay for the IKEA desk assembly order, but the app crashed and now I can't proceed. Could you please check this issue? I have attached the screenshot of the error.",
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black87,
                        height: 1.4,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 16.h),

                    // Attachment File
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 10.h,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFE5E5E5)),
                        borderRadius: BorderRadius.circular(8.r),
                        color: const Color(0xFFF9FBF9),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.image_outlined,
                            color: Colors.blue,
                            size: 24.sp,
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Text(
                              "error_screenshot.jpg",
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Icon(
                            Icons.remove_red_eye_outlined,
                            color: Color(0xFF6CA34D),
                            size: 20.sp,
                          ),
                        ],
                      ),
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
