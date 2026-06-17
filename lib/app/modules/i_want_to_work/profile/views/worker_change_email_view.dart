import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../core/widgets/custom_appBar/custom_app_bar.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/custom_button.dart';
import '../controllers/worker_profile_controller.dart';

class WorkerChangeEmailView extends GetView<WorkerProfileController> {
  const WorkerChangeEmailView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: CustomAppBar(title: AppStrings.email.tr, showLeading: true),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.0.w, vertical: 24.0.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Change email address", // Or AppStrings.changeEmail.tr if available, checking implementation plan... using hardcoded for now or adding to strings if rigorous
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 16.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: TextField(
                controller: controller.emailController,
                decoration: InputDecoration.collapsed(
                  hintText: AppStrings.email.tr,
                  hintStyle: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 16.sp,
                  ),
                ),
              ),
            ),
            const Spacer(),
            CustomButton(
              text: AppStrings.update.tr,
              onPressed: controller.updateEmail,
            ),
            SizedBox(height: 20.h),
          ],
        ),
      ),
    );
  }
}
