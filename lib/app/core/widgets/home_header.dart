import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import '../constants/app_colors.dart';
import '../constants/app_images.dart';
import '../constants/app_strings.dart';
import '../../modules/main/controllers/main_controller.dart';
import '../../modules/i_need_help/home/controllers/home_controller.dart';
import 'language_selector.dart';

class HomeHeader extends GetView<MainController> {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [_buildLocationHeader(), _buildRoleSwitcher()]);
  }

  Widget _buildLocationHeader() {
    final hasHomeController = Get.isRegistered<HomeController>();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: InkWell(
              // onTap: () {
              //   if (hasHomeController) {
              //     Get.find<HomeController>().openLocationList();
              //   }
              // },
              borderRadius: BorderRadius.circular(8.r),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 4.0.h),
                child: Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      color: const Color(0xFF7CB342),
                      size: 26.sp,
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: hasHomeController
                                    ? Obx(
                                      () => Text(
                                    Get.find<HomeController>().currentAddress.value,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 16.sp,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black,
                                    ),
                                  ),
                                )
                                    : Text(
                                  'Your Location',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 24.sp,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                              ),
                              if (hasHomeController)
                                Icon(Icons.keyboard_arrow_down, size: 20.sp),
                            ],
                          ),
                          // 🔽 SUB‑TEXT – now dynamic from HomeController
                          hasHomeController
                              ? Obx(
                                () => Text(
                              Get.find<HomeController>().currentFullAddress.value,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.sp,
                                color: Colors.grey,
                              ),
                            ),
                          )
                              : Text(
                            AppStrings.addressDetail.tr, // fallback static
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: 10.w),
          GestureDetector(
            onTap: () => Get.toNamed('/notification'),
            child: Stack(
              children: [
                SvgPicture.asset(
                  AppImages.bell,
                  width: 28.sp,
                  height: 28.sp,
                  colorFilter: const ColorFilter.mode(Colors.grey, BlendMode.srcIn),
                ),
                Positioned(
                  right: 2.w,
                  top: 2.h,
                  child: Container(
                    width: 10.w,
                    height: 10.h,
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleSwitcher() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
      child: Row(
        children: [
          Expanded(child: _buildToggleContainer()),
          SizedBox(width: 10.w),
          SizedBox(width: 140.w, child: const LanguageSelector(isHomeView: true)),
        ],
      ),
    );
  }

  Widget _buildToggleContainer() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F0F0),
        borderRadius: BorderRadius.circular(25.r),
      ),
      child: Obx(
            () => Row(
          children: [
            Expanded(
              child: _buildRoleButton(
                title: AppStrings.iNeedHelp.tr,
                isActive: controller.activePhase.value == 1,
                onTap: () {
                  if (controller.activePhase.value != 1) {
                    controller.changePhase(1);
                  }
                },
              ),
            ),
            Expanded(
              child: _buildRoleButton(
                title: AppStrings.iWantToWork.tr,
                isActive: controller.activePhase.value == 2,
                onTap: () {
                  if (controller.activePhase.value != 2) {
                    controller.changePhase(2);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleButton({
    required String title,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: isActive ? AppColors.textPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(25.r),
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.0.w),
            child: Text(
              title,
              style: TextStyle(
                color: isActive ? Colors.white : Colors.grey.shade600,
                fontWeight: FontWeight.w600,
                fontSize: 12.sp,
              ),
            ),
          ),
        ),
      ),
    );
  }
}