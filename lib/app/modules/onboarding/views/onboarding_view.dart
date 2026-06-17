import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/custom_button.dart';
import '../controllers/onboarding_controller.dart';

class OnboardingView extends GetView<OnboardingController> {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(height: 20.h),

            Obx(
              () => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  controller.pages.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: EdgeInsets.symmetric(horizontal: 4.w),
                    height: 4.h,
                    width: 40.w,
                    decoration: BoxDecoration(
                      color: controller.currentPage.value == index
                          ? AppColors.primary
                          : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 30.h),
            Expanded(
              child: PageView.builder(
                controller: controller.pageController,
                onPageChanged: controller.onPageChanged,
                itemCount: controller.pages.length,
                itemBuilder: (context, index) {
                  return Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 24.0.w),
                        child: Text(
                          controller.pages[index].title.tr,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20.sp,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                            height: 1.2,
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 24.0.w,
                          vertical: 20.h,
                        ),
                        child: Text(
                          controller.pages[index].subTitle.tr,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.sp,
                            // fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                            height: 1.2,
                          ),
                        ),
                      ),
                      SizedBox(height: 30.h),
                      Expanded(
                        child: Container(
                          margin: EdgeInsets.symmetric(horizontal: 24.w),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24.r),
                            image: DecorationImage(
                              image: AssetImage(controller.pages[index].image),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

            SizedBox(height: 30.h),

            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildTrustBadge(Icons.verified_user,
                        AppStrings.tenKVerified.tr, AppStrings.helpers.tr),
                  ),
                  Expanded(
                    child: _buildTrustBadge(Icons.shield, AppStrings.oneHundredPercent.tr,
                        AppStrings.securePayBadge.tr),
                  ),
                  Expanded(
                    child: _buildTrustBadge(Icons.star, AppStrings.ninetyNinePercent.tr,
                        AppStrings.successRate.tr),
                  ),
                ],
              ),
            ),

            // Bottom Area
            Padding(
              padding: EdgeInsets.fromLTRB(24.0.w, 10.h, 24.0.w, 24.0.h),
              child: CustomButton(
                text: AppStrings.getStarted.tr,
                onPressed: controller.createAccount,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrustBadge(IconData icon, String title, String subtitle) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF6CA34D), size: 28.sp),
        SizedBox(height: 4.h),
        Text(title,
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp)),
        Text(subtitle, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12.sp)),
      ],
    );
  }
}
