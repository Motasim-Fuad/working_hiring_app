import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/custom_appBar/custom_app_bar.dart';
import '../../../../routes/app_pages.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../common/payout/views/payout_view.dart';
import '../controllers/worker_profile_controller.dart';
import '../helper_profile_controller.dart';
import '../create_helper_profile_view.dart';
import '../edit_helper_profile_view.dart';
import 'worker_account_view.dart';
import '../../../i_need_help/profile/views/worker_billing_list_view.dart';
import 'worker_report_view.dart';
import 'worker_support_ticket_view.dart';
import 'worker_support_ticket_history_view.dart';
import '../../saved_tasks/views/saved_tasks_view.dart';

class WorkerProfileView extends GetView<WorkerProfileController> {
  const WorkerProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final helperController = Get.find<HelperProfileController>();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: CustomAppBar(
        title: AppStrings.profile.tr,
        showLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.black87),
            onPressed: () => Get.to(() => const EditHelperProfileView()),
          ),
          IconButton(
            icon: const Icon(Icons.menu, color: Colors.black87),
            onPressed: () => Get.toNamed(Routes.WORKER_SETTINGS),
          ),
        ],
      ),
      body: Obx(() {
        if (helperController.isLoading.value) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF4CAF50)));
        }

        if (helperController.profileData.value == null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.account_circle_outlined, size: 80.sp, color: Colors.grey),
                SizedBox(height: 16.h),
                Text('No Profile Set Up', style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.bold)),
                SizedBox(height: 8.h),
                const Text('Create your helper profile to start offering services.', style: TextStyle(color: Colors.grey)),
                SizedBox(height: 24.h),
                ElevatedButton(
                  onPressed: () => Get.to(() => const CreateHelperProfileView()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                    padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 12.h),
                  ),
                  child: const Text('Create Profile', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          );
        }

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildProfileHeader(helperController),
              SizedBox(height: 32.h),
              _buildAboutSection(helperController),
              SizedBox(height: 32.h),
              _buildPricingSection(helperController),
              SizedBox(height: 32.h),
              _buildAccountStatusSection(),
              SizedBox(height: 32.h),
              _buildAvailabilitySection(),
              SizedBox(height: 32.h),
              _buildSkillsSection(helperController),
              SizedBox(height: 32.h),
              _buildPortfolioSection(),
              SizedBox(height: 32.h),
              _buildReviewsSection(),
              SizedBox(height: 100.h), // Spacing for bottom button
            ],
          ),
        );
      }),
      // bottomNavigationBar: _buildBottomButton(),
    );
  }

  Widget _buildProfileHeader(HelperProfileController helperController) {
    return Center(
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFF6CA34D),
                width: 1,
              ),
            ),
            child: Obx(
              () => CircleAvatar(
                radius: 50.r,
                backgroundImage: controller.displayPhoto,
              ),
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            helperController.profileData.value?.companyName ?? "No Name Set",
            style: TextStyle(
              fontSize: 24.sp,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          SizedBox(height: 8.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.location_on, color: Colors.redAccent, size: 16.sp),
              SizedBox(width: 4.w),
              Text(
                helperController.profileData.value?.officeLocation?.addressLine ?? 'No location set',
                style: TextStyle(
                  fontSize: 14.sp,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAboutSection(HelperProfileController helperController) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'About',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 12.h),
        Text(
          helperController.profileData.value?.details ?? 'No description provided.',
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black87,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildPricingSection(HelperProfileController helperController) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pricing Details',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 12.h),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 20.h),
                    child: Column(
                      children: [
                        Icon(Icons.account_balance_wallet_outlined,
                            color: Color(0xFF6CA34D), size: 24.sp),
                        SizedBox(height: 8.h),
                        Text(
                          'Hourly Rate',
                          style: TextStyle(fontSize: 12.sp, color: Colors.grey),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          '\$${helperController.profileData.value?.hourlyRate ?? "0.00"}/hr',
                          style: TextStyle(
                              fontSize: 16.sp, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
                VerticalDivider(
                  color: Colors.grey.shade300,
                  thickness: 1,
                  width: 1,
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 20.h),
                    child: Column(
                      children: [
                        Icon(Icons.access_time,
                            color: Color(0xFF6CA34D), size: 24.sp),
                        SizedBox(height: 8.h),
                        Text(
                          'Min. Booking',
                          style: TextStyle(fontSize: 12.sp, color: Colors.grey),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          '${helperController.profileData.value?.minBookingHours ?? 1} Hours',
                          style: TextStyle(
                              fontSize: 16.sp, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
                VerticalDivider(
                  color: Colors.grey.shade300,
                  thickness: 1,
                  width: 1,
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 20.h),
                    child: Column(
                      children: [
                        Icon(Icons.check_circle_outline,
                            color: Color(0xFF6CA34D), size: 24.sp),
                        SizedBox(height: 8.h),
                        Text(
                          'Complete Rate',
                          style: TextStyle(fontSize: 12.sp, color: Colors.grey),
                        ),
                        SizedBox(height: 4.h),
                        Obx(() => Text(
                          '${controller.completionRate.value}%',
                          style: TextStyle(
                              fontSize: 16.sp, fontWeight: FontWeight.bold),
                        )),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAccountStatusSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Account Status',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 12.h),
        // Verification status banner
        Obx(() {
          if (!controller.isVerified.value) {
            return Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
              margin: EdgeInsets.only(bottom: 12.h),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.verified_user_outlined,
                      color: Colors.orange, size: 24.sp),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Identity Verification Required',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14.sp,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          'Verify your account to start receiving jobs.',
                          style: TextStyle(fontSize: 12.sp, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () =>
                        Get.toNamed(Routes.WORKER_ACCOUNT_VERIFICATION),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                    ),
                    child: Text('Verify',
                        style: TextStyle(color: Colors.white, fontSize: 12.sp)),
                  ),
                ],
              ),
            );
          }
          return const SizedBox.shrink();
        }),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Current Strike Count',
                        style: TextStyle(fontSize: 14.sp, color: Colors.grey),
                      ),
                      SizedBox(height: 4.h),
                      Obx(() => Text(
                        '${controller.strikes.value}',
                        style: TextStyle(
                            fontSize: 24.sp, fontWeight: FontWeight.bold),
                      )),
                    ],
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: 16.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Text(
                      'Warning',
                      style: TextStyle(
                        color: Colors.orange,
                        fontWeight: FontWeight.bold,
                        fontSize: 14.sp,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16.h),
              Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.orange, size: 18.sp),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      '1 more strike may reduce your visibility.',
                      style: TextStyle(
                        fontSize: 13.sp,
                        color: Colors.orange.shade900,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAvailabilitySection() {
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Availability',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 16.h),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: days.map((day) {
              Color bgColor;
              Color borderColor;
              Color textColor;

              if (day == 'Tue') {
                // Booked
                bgColor = Colors.red.shade50;
                borderColor = Colors.red.shade100;
                textColor = Colors.red.shade400;
              } else if (day == 'Sat' || day == 'Sun') {
                // Unavailable
                bgColor = Colors.grey.shade100;
                borderColor = Colors.grey.shade200;
                textColor = Colors.grey.shade400;
              } else {
                // Available
                bgColor = const Color(0xFFF0F9EA);
                borderColor = const Color(0xFF6CA34D).withOpacity(0.3);
                textColor = const Color(0xFF6CA34D);
              }

              return Container(
                margin: EdgeInsets.only(right: 8.w),
                padding:
                    EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  day,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        SizedBox(height: 16.h),
        Row(
          children: [
            _buildLegendItem(const Color(0xFF6CA34D), 'Available'),
            SizedBox(width: 16.w),
            _buildLegendItem(Colors.red.shade400, 'Booked'),
            SizedBox(width: 16.w),
            _buildLegendItem(Colors.grey.shade400, 'Unavailable'),
          ],
        ),
      ],
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 8.w,
          height: 8.h,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: 6.w),
        Text(
          label,
          style: TextStyle(fontSize: 12.sp, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildSkillsSection(HelperProfileController helperController) {
    final categories = helperController.profileData.value?.serviceCategory ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Skills',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 12.h),
        categories.isEmpty
          ? const Text('No skills provided.', style: TextStyle(color: Colors.grey))
          : Wrap(
            spacing: 8,
            runSpacing: 8,
            children: categories.map((cat) {
              return Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(color: const Color(0xFF6CA34D)),
                ),
                child: Text(
                  cat.title ?? 'Service',
                  style: TextStyle(
                    color: Color(0xFF6CA34D),
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  Widget _buildPortfolioSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Portfolio',
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () {},
              child: const Text(
                'View all',
                style: TextStyle(
                  color: Color(0xFF6CA34D),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        SizedBox(
          height: 100.h,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: 4,
            itemBuilder: (context, index) {
              return Container(
                width: 100.w,
                margin: EdgeInsets.only(right: 12.w),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: const Center(
                  child: Icon(
                    Icons.image_outlined,
                    color: Colors.grey,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildReviewsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Reviews',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 16.h),
        Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '4.8',
                  style: TextStyle(
                    fontSize: 32.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  children: List.generate(
                    5,
                    (index) => Icon(Icons.star,
                        color: Colors.amber, size: 16.sp),
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  '35 Reviews',
                  style: TextStyle(color: Colors.grey, fontSize: 13.sp),
                ),
              ],
            ),
            SizedBox(width: 24.w),
            Expanded(
              child: SizedBox(
                height: 80.h,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: 3,
                  itemBuilder: (context, index) {
                    return Container(
                      width: 200.w,
                      margin: EdgeInsets.only(right: 12.w),
                      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.star, color: Colors.amber, size: 12.sp),
                              Icon(Icons.star, color: Colors.amber, size: 12.sp),
                              Icon(Icons.star, color: Colors.amber, size: 12.sp),
                              Icon(Icons.star, color: Colors.amber, size: 12.sp),
                              Icon(Icons.star, color: Colors.amber, size: 12.sp),
                            ],
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            '"Very professional and efficient!"',
                            style: TextStyle(
                                fontSize: 12.sp, fontStyle: FontStyle.italic),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Widget _buildBottomButton() {
  //   return Container(
  //     padding: const EdgeInsets.all(24),
  //     decoration: BoxDecoration(
  //       color: Colors.white,
  //       boxShadow: [
  //         BoxShadow(
  //           color: Colors.black.withOpacity(0.05),
  //           blurRadius: 10,
  //           offset: const Offset(0, -5),
  //         ),
  //       ],
  //     ),
  //     // child: SafeArea(
  //     //   // child: ElevatedButton(
  //     //   //   onPressed: () {},
  //     //   //   style: ElevatedButton.styleFrom(
  //     //   //     backgroundColor: const Color(0xFF6CA34D),
  //     //   //     minimumSize: const Size(double.infinity, 56),
  //     //   //     shape: RoundedRectangleBorder(
  //     //   //       borderRadius: BorderRadius.circular(12),
  //     //   //     ),
  //     //   //     elevation: 0,
  //     //   //   ),
  //     //   //   child: const Text(
  //     //   //     'Request this helper',
  //     //   //     style: TextStyle(
  //     //   //       fontSize: 16,
  //     //   //       fontWeight: FontWeight.bold,
  //     //   //       color: Colors.white,
  //     //   //     ),
  //     //   //   ),
  //     //   // ),
  //     // ),
  //   );
  // }
}
