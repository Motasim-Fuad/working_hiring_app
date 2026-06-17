import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../data/repositories/ticket_repository.dart';
import '../../../../service/api_service.dart';
import '../controllers/support_ticket_controller.dart';

class SupportTicketView extends StatelessWidget {
  const SupportTicketView({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<TicketRepository>()) {
      Get.put(TicketRepository(Get.find<ApiClient>()));
    }
    final controller = Get.put(SupportTicketController(Get.find<TicketRepository>()));

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new,  color: Colors.black, size: 24.sp),
          onPressed: () => Get.back(),
        ),
        title: Text(
          AppStrings.supportTicket.tr,
          style: TextStyle(
            color: Colors.black,
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Subject
            Text(
              AppStrings.subject.tr,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 8.h),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE5E5E5)),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: TextField(
                decoration: InputDecoration(
                  hintText: AppStrings.nameExample.tr,
                  hintStyle: TextStyle(color: Color(0xFF9E9E9E), fontSize: 14.sp),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                ),
              ),
            ),
            SizedBox(height: 24.h),

            // Order
            Row(
              children: [
                Text(
                  AppStrings.orderLabel.tr,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(width: 6.w),
                Icon(Icons.info, color: Color(0xFFBDBDBD), size: 16.sp),
              ],
            ),
            SizedBox(height: 8.h),
            InkWell(
              onTap: () => _showOrderSelectionSheet(context, controller),
              borderRadius: BorderRadius.circular(8.r),
              child: Container(
                padding:
                    EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFE5E5E5)),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Obx(() {
                      final isSelected =
                          controller.selectedOrder.value.isNotEmpty;
                      return Text(
                        isSelected
                            ? controller.selectedOrder.value
                            : AppStrings.selectYourOrder.tr,
                        style: TextStyle(
                            color: isSelected
                                ? Colors.black
                                : const Color(0xFF9E9E9E),
                            fontSize: 14.sp),
                      );
                    }),
                    Icon(Icons.keyboard_arrow_down,
                        color: Color(0xFF9E9E9E), size: 20.sp),
                  ],
                ),
              ),
            ),
            SizedBox(height: 24.h),

            // Attachment
            Row(
              children: [
                Text(
                  AppStrings.attachment.tr,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(width: 6.w),
                Icon(Icons.info, color: Color(0xFFBDBDBD), size: 16.sp),
              ],
            ),
            SizedBox(height: 8.h),
            InkWell(
              onTap: controller.showAttachmentOptions,
              borderRadius: BorderRadius.circular(8.r),
              child: Container(
                padding:
                    EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFE5E5E5)),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Obx(() {
                      final isAttached =
                          controller.attachedFileName.value.isNotEmpty;
                      return Text(
                        isAttached
                            ? controller.attachedFileName.value
                            : AppStrings.addAttachment.tr,
                        style: TextStyle(
                            color: isAttached
                                ? Colors.black
                                : const Color(0xFF9E9E9E),
                            fontSize: 14.sp),
                      );
                    }),
                    Obx(() {
                      final isAttached =
                          controller.attachedFileName.value.isNotEmpty;
                      return Icon(
                        isAttached ? Icons.check_circle : Icons.attach_file,
                        color: isAttached
                            ? const Color(0xFF32C759)
                            : const Color(0xFF9E9E9E),
                        size: 20.sp,
                      );
                    }),
                  ],
                ),
              ),
            ),
            SizedBox(height: 24.h),

            // Your message
            Text(
              AppStrings.yourMessage.tr,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 8.h),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE5E5E5)),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: TextField(
                maxLines: 8,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding:
              EdgeInsets.only(left: 24.w, right: 24.w, bottom: 24.h, top: 16.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: controller.toggleTermsAccepted,
                    behavior: HitTestBehavior
                        .opaque, // Ensures the entire bounding box is tappable even if empty
                    child: Obx(() {
                      return Container(
                        margin: EdgeInsets.only(top: 2.h, right: 12.w),
                        width: 20.w,
                        height: 20.h,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: controller.isTermsAccepted.value
                                ? const Color(0xFF32C759)
                                : const Color(0xFFE5E5E5),
                            width: 1.5.w,
                          ),
                          borderRadius: BorderRadius.circular(4.r),
                          color: controller.isTermsAccepted.value
                              ? const Color(0xFF32C759)
                              : Colors.transparent,
                        ),
                        child: controller.isTermsAccepted.value
                            ? Icon(Icons.check,
                                size: 14.sp, color: Colors.white)
                            : null,
                      );
                    }),
                  ),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(
                          color: Color(0xFF9E9E9E), // Light grey text
                          fontSize: 12.sp,
                          height: 1.5,
                        ),
                        children: [
                          TextSpan(text: AppStrings.termsConfirmText1.tr),
                          TextSpan(
                            text: AppStrings.termsOfService.tr,
                            style: const TextStyle(
                              color: Colors.black87,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                            recognizer: TapGestureRecognizer()..onTap = () {},
                          ),
                          TextSpan(text: AppStrings.termsConfirmText2.tr),
                          TextSpan(
                            text: AppStrings.privacyStatement.tr,
                            style: const TextStyle(
                              color: Colors.black87,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                            recognizer: TapGestureRecognizer()..onTap = () {},
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20.h),
              SizedBox(
                width: double.infinity,
                height: 50.h,
                child: ElevatedButton(
                  onPressed: controller.submitTicket,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6CA34D),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    AppStrings.submitTicket.tr,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showOrderSelectionSheet(
      BuildContext context, SupportTicketController controller) {
    Get.bottomSheet(
      Container(
        margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: ListView(
          shrinkWrap: true,
          children: controller.pastOrders
              .map(
                (order) => ListTile(
                  title: Text(order),
                  onTap: () => controller.selectOrder(order),
                ),
              )
              .toList(),
        ),
      ),
      isScrollControlled: true,
    );
  }
}
