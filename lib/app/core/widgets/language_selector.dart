import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../constants/app_colors.dart';
import '../constants/app_images.dart';
import '../constants/app_strings.dart';
import '../../data/repositories/user_repository.dart';
import '../../service/api_service.dart';
import 'responsive_layout.dart';

class LanguageSelector extends StatelessWidget {
  const LanguageSelector({
    super.key,
    this.isHomeView = false,
  });

  final bool isHomeView;

  UserRepository get _userRepository {
    if (Get.isRegistered<UserRepository>()) {
      return Get.find<UserRepository>();
    }

    return UserRepository(Get.find<ApiClient>());
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool iconOnly =
            isHomeView && constraints.maxWidth < 72;

        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: iconOnly
                ? 6
                : (isHomeView ? 8 : 16),
            vertical: isHomeView ? 8 : 12,
          ),
          decoration: BoxDecoration(
            border: isHomeView
                ? null
                : Border.all(
              color: AppColors.border,
            ),
            borderRadius: BorderRadius.circular(
              isHomeView ? 25.r : 12.r,
            ),
            color: isHomeView
                ? const Color(0xFFF0F0F0)
                : Colors.transparent,
            boxShadow: isHomeView
                ? [
              BoxShadow(
                color: Colors.black.withAlpha(13),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ]
                : null,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(
              isHomeView ? 25.r : 12.r,
            ),
            onTap: () {
              _showLanguageBottomSheet(context);
            },
            child: Row(
              children: [
                ClipOval(
                  child: SvgPicture.asset(
                    Get.locale?.languageCode == 'zh'
                        ? AppIcons.flagZh
                        : AppIcons.flagEn,
                    width: AppResponsive.icon(
                      isHomeView ? 16 : 24,
                    ),
                    height: AppResponsive.icon(
                      isHomeView ? 16 : 24,
                    ),
                    fit: BoxFit.cover,
                  ),
                ),

                if (!iconOnly)
                  SizedBox(
                    width: isHomeView ? 6 : 12,
                  ),

                if (!iconOnly)
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        if (!isHomeView)
                          Text(
                            AppStrings.selectLanguage.tr,
                            style: TextStyle(
                              fontSize: 12.sp,
                              color:
                              AppColors.textSecondary,
                            ),
                          ),
                        Text(
                          Get.locale?.languageCode == 'zh'
                              ? AppStrings.chinese.tr
                              : AppStrings.english.tr,
                          style: TextStyle(
                            fontSize: AppResponsive.font(
                              isHomeView ? 12 : 16,
                            ),
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),

                if (!iconOnly)
                  const SizedBox(width: 2),

                if (!iconOnly)
                  Icon(
                    Icons.keyboard_arrow_down,
                    color: AppColors.textSecondary,
                    size: AppResponsive.icon(
                      isHomeView ? 18 : 24,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showLanguageBottomSheet(
      BuildContext context,
      ) {
    bool isUpdating = false;

    Get.bottomSheet(
      StatefulBuilder(
        builder: (context, setModalState) {
          return Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: AppResponsive.formMaxWidth,
              ),
              child: Container(
                color: Colors.white,
                child: SafeArea(
                  bottom: true,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 16.h,
                    ),
                    child: isUpdating
                        ? const Center(
                      child:
                      CircularProgressIndicator(),
                    )
                        : Wrap(
                      children: [
                        ListTile(
                          leading: SvgPicture.asset(
                            AppIcons.flagEn,
                            width: 24.sp,
                            height: 24.sp,
                          ),
                          title: Text(
                            AppStrings.english.tr,
                          ),
                          onTap: () async {
                            await _changeLanguage(
                              languageCode: 'en',
                              locale: const Locale(
                                'en',
                                'US',
                              ),
                              setModalState:
                              setModalState,
                              setLoading: (value) {
                                isUpdating = value;
                              },
                            );
                          },
                        ),
                        ListTile(
                          leading: SvgPicture.asset(
                            AppIcons.flagZh,
                            width: 24.sp,
                            height: 24.sp,
                          ),
                          title: Text(
                            '${AppStrings.chinese.tr} '
                                '(${AppStrings.simplified.tr})',
                          ),
                          onTap: () async {
                            await _changeLanguage(
                              languageCode: 'zh',
                              locale: const Locale(
                                'zh',
                                'CN',
                              ),
                              setModalState:
                              setModalState,
                              setLoading: (value) {
                                isUpdating = value;
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
      isScrollControlled: true,
    );
  }

  Future<void> _changeLanguage({
    required String languageCode,
    required Locale locale,
    required StateSetter setModalState,
    required ValueChanged<bool> setLoading,
  }) async {
    if (Get.locale?.languageCode == languageCode) {
      if (Get.isBottomSheetOpen == true) {
        Get.back();
      }
      return;
    }

    setModalState(() {
      setLoading(true);
    });

    try {
      // API call:
      // POST /user/language/
      // Body: {"language": "en"} or {"language": "zh"}
      await _userRepository.setLanguage(languageCode);

      // API successful হলে static localization change হবে।
      await Get.updateLocale(locale);

      if (Get.isBottomSheetOpen == true) {
        Get.back();
      }
    } catch (error) {
      setModalState(() {
        setLoading(false);
      });

      Get.snackbar(
        'Error'.tr,
        'Language update failed. Please try again.'.tr,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,
        margin: EdgeInsets.all(16.w),
      );
    }
  }
}