// lib/modules/i_need_help/profile/views/edit_profile_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../controllers/profile_controller.dart';
import 'change_photo_view.dart';
import 'change_name_view.dart';
import 'change_phone_view.dart';

class EditProfileView extends GetView<ProfileController> {
  const EditProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Get.back(),
        ),
        title: Text(
          AppStrings.profile.tr,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          GestureDetector(
            onTap: () => Get.to(() => const ChangePhotoView()),
            child: Padding(
              padding: EdgeInsets.only(right: 20.w),
              child: CircleAvatar(
                radius: 16.r,
                backgroundColor: Colors.grey[200],
                child: const Icon(
                  Icons.person,
                  color: Colors.grey,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
        child: Column(
          children: [
            // Photo row
            GestureDetector(
              onTap: () => Get.to(() => const ChangePhotoView()),
              child: _buildDetailRow(AppStrings.photo.tr, isPhoto: true),
            ),
            SizedBox(height: 24.h),

            // Name (editable)
            GestureDetector(
              onTap: () => Get.to(() => const ChangeNameView()),
              child: _buildDetailRow(
                AppStrings.name.tr,
                value: controller.nameController.text,
              ),
            ),
            SizedBox(height: 24.h),

            // Phone (editable)
            GestureDetector(
              onTap: () => Get.to(() => const ChangePhoneView()),
              child: _buildDetailRow(
                AppStrings.phoneNumber.tr,
                value: controller.phoneController.text,
              ),
            ),
            // Email and City are intentionally omitted per requirement.
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, {String? value, bool isPhoto = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16.sp,
            color: AppColors.textPrimary,
          ),
        ),
        if (isPhoto)
          Obx(
                () => CircleAvatar(
              radius: 20.r,
              backgroundImage: controller.displayPhoto,
            ),
          )
        else
          Text(
            value ?? "",
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14.sp,
            ),
          ),
      ],
    );
  }
}