import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/custom_button.dart';
import '../controllers/login_controller.dart';

class OtpVerifyView extends GetView<LoginController> {
  const OtpVerifyView({super.key});

  @override
  Widget build(BuildContext context) {
    // Attempt to read email from arguments, fallback to controller text
    final args = Get.arguments as Map<String, dynamic>?;
    final String email = args?['email'] ?? controller.emailController.text;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Get.back(),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 10.h),
              Text(
                'enterVerificationCode'.tr,
                style: TextStyle(
                  fontSize: 28.sp,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                '${'codeSentTo'.tr} $email',
                style: TextStyle(
                  fontSize: 14.sp,
                  color: AppColors.textSecondary,
                ),
              ),
              SizedBox(height: 40.h),

              // OTP Fields
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (index) => _buildOtpDigit(context, index)),
              ),

              SizedBox(height: 24.h),

              // Info Box
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F7F7),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lock_outline, size: 20.sp, color: Colors.black54),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Text(
                        AppStrings.communitySafetyOtp.tr,
                        style: TextStyle(
                            fontSize: 13.sp, color: Colors.black87, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 24.h),

              // Resend Code
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'haventGotCode'.tr,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    SizedBox(width: 4.w),
                    GestureDetector(
                      onTap: controller.isOtpRequestLoading.value ? null : controller.requestLoginOtp,
                      child: Obx(() => Text(
                        controller.isOtpRequestLoading.value ? 'Sending...'.tr : 'resendCode'.tr,
                        style: TextStyle(
                          color: controller.isOtpRequestLoading.value ? Colors.grey : AppColors.primary,
                          fontWeight: FontWeight.w600,
                          decoration: controller.isOtpRequestLoading.value ? TextDecoration.none : TextDecoration.underline,
                        ),
                      )),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // Verify Action Button
              Obx(() => CustomButton(
                text: AppStrings.continueText.tr,
                onPressed: controller.isOtpVerifyLoading.value ? () {} : controller.verifyLoginOtp,
                isLoading: controller.isOtpVerifyLoading.value,
              )),
              SizedBox(height: 30.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOtpDigit(BuildContext context, int index) {
    return Container(
      width: 48.w,
      height: 48.h,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.border),
      ),
      child: TextField(
        controller: controller.otpControllers[index],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        onChanged: (value) {
          if (value.isNotEmpty && index < 5) {
            FocusScope.of(context).nextFocus();
          } else if (value.isEmpty && index > 0) {
            FocusScope.of(context).previousFocus();
          }
        },
        decoration: const InputDecoration(counterText: "", border: InputBorder.none),
        style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.w600),
      ),
    );
  }
}
