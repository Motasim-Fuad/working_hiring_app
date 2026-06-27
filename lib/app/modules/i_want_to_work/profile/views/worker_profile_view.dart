import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/custom_appBar/custom_app_bar.dart';
import '../../../../routes/app_pages.dart';
import '../../../../core/constants/app_strings.dart';
import '../controllers/worker_profile_controller.dart';
import '../helper_profile_controller.dart';
import '../create_helper_profile_view.dart';
import '../edit_helper_profile_view.dart';
import '../helper_profile_model.dart';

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
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF4CAF50)),
          );
        }

        if (helperController.profileData.value == null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.account_circle_outlined,
                    size: 80.sp, color: Colors.grey),
                SizedBox(height: 16.h),
                Text('No Profile Set Up',
                    style: TextStyle(
                        fontSize: 20.sp, fontWeight: FontWeight.bold)),
                SizedBox(height: 8.h),
                const Text(
                  'Create your helper profile to start offering services.',
                  style: TextStyle(color: Colors.grey),
                ),
                SizedBox(height: 24.h),
                ElevatedButton(
                  onPressed: () => Get.to(() => const CreateHelperProfileView()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r)),
                    padding: EdgeInsets.symmetric(
                        horizontal: 32.w, vertical: 12.h),
                  ),
                  child: const Text('Create Profile',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          color: const Color(0xFF6CA34D),
          onRefresh: () async {
            await helperController.fetchProfile();
            await controller.loadProfile();
          },
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildProfileHeader(helperController),
                SizedBox(height: 32.h),
                _buildAboutSection(helperController),
                SizedBox(height: 32.h),
                _buildPricingSection(helperController),
                SizedBox(height: 32.h),
                _buildAccountStatusSection(helperController),
                SizedBox(height: 32.h),
                _buildAvailabilitySection(helperController),
                SizedBox(height: 32.h),
                _buildSkillsSection(helperController),
                SizedBox(height: 32.h),
                //_buildPortfolioSection(helperController),
                SizedBox(height: 32.h),
                _buildReviewsSection(helperController),
                SizedBox(height: 100.h),
              ],
            ),
          ),
        );
      }),
    );
  }

  // ─── Profile Header ───────────────────────────────────────────────────────
  Widget _buildProfileHeader(HelperProfileController helperController) {
    return Center(
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(4.w),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF6CA34D), width: 1),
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
            helperController.profileData.value?.companyName ?? 'No Name Set',
            style: TextStyle(
                fontSize: 24.sp,
                fontWeight: FontWeight.bold,
                color: Colors.black),
          ),
          SizedBox(height: 8.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.location_on, color: Colors.redAccent, size: 16.sp),
                SizedBox(width: 4.w),
                Flexible(
                  child: Text(
                    helperController.profileData.value?.officeLocation?.city?.isNotEmpty == true
                        ? helperController.profileData.value!.officeLocation!.city!
                        : helperController.profileData.value?.officeLocation?.addressLine
                        ?? 'No location set',
                    style: TextStyle(fontSize: 13.sp, color: Colors.grey),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 8.h),
          // Total jobs & rating chips
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildStatChip(
                Icons.work_outline,
                '${helperController.profileData.value?.totalJobs ?? 0} Jobs',
              ),
              SizedBox(width: 12.w),
              _buildStatChip(
                Icons.star,
                '${(helperController.profileData.value?.rating ?? 0.0).toStringAsFixed(1)}',
                iconColor: Colors.amber,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(IconData icon, String label,
      {Color iconColor = const Color(0xFF6CA34D)}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14.sp, color: iconColor),
          SizedBox(width: 4.w),
          Text(label,
              style:
              TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  // ─── About ────────────────────────────────────────────────────────────────
  Widget _buildAboutSection(HelperProfileController helperController) {
    final details =
        helperController.profileData.value?.details ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('About',
            style:
            TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold)),
        SizedBox(height: 12.h),
        Text(
          details.isEmpty ? 'No description provided.' : details,
          style: const TextStyle(
              fontSize: 14, color: Colors.black87, height: 1.5),
        ),
      ],
    );
  }

  // ─── Pricing ──────────────────────────────────────────────────────────────
  Widget _buildPricingSection(HelperProfileController helperController) {
    final profile = helperController.profileData.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Pricing Details',
            style:
            TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold)),
        SizedBox(height: 12.h),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                // Hourly Rate
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 20.h),
                    child: Column(
                      children: [
                        Icon(Icons.account_balance_wallet_outlined,
                            color: const Color(0xFF6CA34D), size: 24.sp),
                        SizedBox(height: 8.h),
                        Text('Hourly Rate',
                            style: TextStyle(
                                fontSize: 12.sp, color: Colors.grey)),
                        SizedBox(height: 4.h),
                        Text(
                          '\$${profile?.hourlyRate ?? "0.00"}/hr',
                          style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
                VerticalDivider(
                    color: Colors.grey.shade300, thickness: 1, width: 1),
                // Min Booking
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 20.h),
                    child: Column(
                      children: [
                        Icon(Icons.access_time,
                            color: const Color(0xFF6CA34D), size: 24.sp),
                        SizedBox(height: 8.h),
                        Text('Min. Booking',
                            style: TextStyle(
                                fontSize: 12.sp, color: Colors.grey)),
                        SizedBox(height: 4.h),
                        Text(
                          '${profile?.minBookingHours ?? "1"} hrs',
                          style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
                VerticalDivider(
                    color: Colors.grey.shade300, thickness: 1, width: 1),
                // Completion Rate — real data from API
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 20.h),
                    child: Column(
                      children: [
                        Icon(Icons.check_circle_outline,
                            color: const Color(0xFF6CA34D), size: 24.sp),
                        SizedBox(height: 8.h),
                        Text('Complete Rate',
                            style: TextStyle(
                                fontSize: 12.sp, color: Colors.grey)),
                        SizedBox(height: 4.h),
                        Text(
                          '${(profile?.completeRate ?? 0.0).toStringAsFixed(0)}%',
                          style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.bold),
                        ),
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

  // ─── Account Status ───────────────────────────────────────────────────────
  Widget _buildAccountStatusSection(HelperProfileController helperController) {
    final profile = helperController.profileData.value;
    final strikeCount = profile?.strikeCount ?? 0;
    final accountStatus = profile?.accountStatus ?? 'GOOD';
    final isVerified = profile?.isVerified ?? false;

    // Badge color based on account status
    Color badgeColor;
    Color badgeBg;
    switch (accountStatus.toUpperCase()) {
      case 'GOOD':
        badgeColor = Colors.green;
        badgeBg = Colors.green.shade50;
        break;
      case 'WARNING':
        badgeColor = Colors.orange;
        badgeBg = Colors.orange.shade50;
        break;
      case 'SUSPENDED':
        badgeColor = Colors.red;
        badgeBg = Colors.red.shade50;
        break;
      default:
        badgeColor = Colors.grey;
        badgeBg = Colors.grey.shade50;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Account Status',
            style:
            TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold)),
        SizedBox(height: 12.h),

        // ── Verification banner (only when NOT verified) ──
        if (!isVerified)
          Container(
            padding:
            EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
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
                      Text('Identity Verification Required',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14.sp)),
                      SizedBox(height: 4.h),
                      Text(
                        'Verify your account to start receiving jobs.',
                        style:
                        TextStyle(fontSize: 12.sp, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () => Get.toNamed(
                      Routes.WORKER_ACCOUNT_VERIFICATION),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.r)),
                  ),
                  child: Text('Verify',
                      style: TextStyle(
                          color: Colors.white, fontSize: 12.sp)),
                ),
              ],
            ),
          ),

        // ── Strike & status card ──
        Container(
          padding:
          EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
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
                      Text('Strike Count',
                          style: TextStyle(
                              fontSize: 14.sp, color: Colors.grey)),
                      SizedBox(height: 4.h),
                      Text(
                        '$strikeCount',
                        style: TextStyle(
                            fontSize: 24.sp,
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: 16.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Text(
                      accountStatus,
                      style: TextStyle(
                          color: badgeColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.sp),
                    ),
                  ),
                ],
              ),
              if (strikeCount > 0) ...[
                SizedBox(height: 16.h),
                Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: Colors.orange, size: 18.sp),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        '$strikeCount strike(s) recorded — more may reduce your visibility.',
                        style: TextStyle(
                            fontSize: 13.sp,
                            color: Colors.orange.shade900,
                            fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                SizedBox(height: 16.h),
                Row(
                  children: [
                    Icon(Icons.check_circle_outline,
                        color: Colors.green, size: 18.sp),
                    SizedBox(width: 8.w),
                    Text(
                      'No strikes — keep up the great work!',
                      style: TextStyle(
                          fontSize: 13.sp,
                          color: Colors.green.shade700,
                          fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ─── Availability ─────────────────────────────────────────────────────────
  Widget _buildAvailabilitySection(HelperProfileController helperController) {
    final isAvailable =
        helperController.profileData.value?.availabilityStatus ?? false;
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Availability',
                style: TextStyle(
                    fontSize: 18.sp, fontWeight: FontWeight.bold)),
            SizedBox(width: 12.w),
            Container(
              padding:
              EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: isAvailable
                    ? Colors.green.shade50
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Text(
                isAvailable ? 'Available' : 'Unavailable',
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.bold,
                  color: isAvailable ? Colors.green : Colors.grey,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 16.h),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: days.map((day) {
              // Static display — connect to real schedule data when API supports it
              final bool available =
                  isAvailable && day != 'Sat' && day != 'Sun';
              Color bgColor = available
                  ? const Color(0xFFF0F9EA)
                  : Colors.grey.shade100;
              Color borderColor = available
                  ? const Color(0xFF6CA34D).withOpacity(0.3)
                  : Colors.grey.shade200;
              Color textColor = available
                  ? const Color(0xFF6CA34D)
                  : Colors.grey.shade400;

              return Container(
                margin: EdgeInsets.only(right: 8.w),
                padding: EdgeInsets.symmetric(
                    horizontal: 16.w, vertical: 12.h),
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
                      color: textColor),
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
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: 6.w),
        Text(label,
            style: TextStyle(fontSize: 12.sp, color: Colors.grey)),
      ],
    );
  }

  // ─── Skills ───────────────────────────────────────────────────────────────
  Widget _buildSkillsSection(HelperProfileController helperController) {
    final categories =
        helperController.profileData.value?.serviceCategory ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Skills',
            style:
            TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold)),
        SizedBox(height: 12.h),
        categories.isEmpty
            ? const Text('No skills provided.',
            style: TextStyle(color: Colors.grey))
            : Wrap(
          spacing: 8,
          runSpacing: 8,
          children: categories.map((cat) {
            return Container(
              padding: EdgeInsets.symmetric(
                  horizontal: 16.w, vertical: 8.h),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20.r),
                border:
                Border.all(color: const Color(0xFF6CA34D)),
              ),
              child: Text(
                cat.title ?? 'Service',
                style: TextStyle(
                    color: const Color(0xFF6CA34D),
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w500),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ─── Portfolio ────────────────────────────────────────────────────────────
  // Widget _buildPortfolioSection(HelperProfileController helperController) {
  //   final portfolio =
  //       helperController.profileData.value?.portfolio ?? [];
  //   return Column(
  //     crossAxisAlignment: CrossAxisAlignment.start,
  //     children: [
  //       Row(
  //         mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //         children: [
  //           Text('Portfolio',
  //               style: TextStyle(
  //                   fontSize: 18.sp, fontWeight: FontWeight.bold)),
  //           if (portfolio.isNotEmpty)
  //             TextButton(
  //               onPressed: () {},
  //               child: const Text('View all',
  //                   style: TextStyle(
  //                       color: Color(0xFF6CA34D),
  //                       fontWeight: FontWeight.bold)),
  //             ),
  //         ],
  //       ),
  //       SizedBox(height: 8.h),
  //       portfolio.isEmpty
  //           ? Container(
  //         padding: EdgeInsets.symmetric(vertical: 24.h),
  //         width: double.infinity,
  //         decoration: BoxDecoration(
  //           color: Colors.grey.shade50,
  //           borderRadius: BorderRadius.circular(12.r),
  //           border: Border.all(color: Colors.grey.shade200),
  //         ),
  //         child: Column(
  //           children: [
  //             Icon(Icons.photo_library_outlined,
  //                 size: 36.sp, color: Colors.grey),
  //             SizedBox(height: 8.h),
  //             Text('No portfolio items yet',
  //                 style: TextStyle(
  //                     color: Colors.grey, fontSize: 14.sp)),
  //           ],
  //         ),
  //       )
  //           : SizedBox(
  //         height: 100.h,
  //         child: ListView.builder(
  //           scrollDirection: Axis.horizontal,
  //           itemCount: portfolio.length,
  //           itemBuilder: (context, index) {
  //             final item = portfolio[index];
  //             return Container(
  //               width: 100.w,
  //               margin: EdgeInsets.only(right: 12.w),
  //               decoration: BoxDecoration(
  //                 color: Colors.grey.shade100,
  //                 borderRadius: BorderRadius.circular(12.r),
  //                 image: item.picture != null
  //                     ? DecorationImage(
  //                   image: NetworkImage(item.picture!),
  //                   fit: BoxFit.cover,
  //                 )
  //                     : null,
  //               ),
  //               child: item.picture == null
  //                   ? const Center(
  //                 child: Icon(Icons.image_outlined,
  //                     color: Colors.grey),
  //               )
  //                   : null,
  //             );
  //           },
  //         ),
  //       ),
  //     ],
  //   );
  // }

  // ─── Reviews ──────────────────────────────────────────────────────────────
  Widget _buildReviewsSection(HelperProfileController helperController) {
    final profile = helperController.profileData.value;
    final reviews = profile?.reviewsAndRatings ?? [];

    // ── Correct average rating: calculate from review list ──
    double avgRating = 0.0;
    if (reviews.isNotEmpty) {
      final total = reviews.fold<int>(0, (sum, r) => sum + (r.rating ?? 0));
      avgRating = total / reviews.length;
    } else {
      avgRating = profile?.rating ?? 0.0;
    }

    // ── Rating bar counts (5★ → 1★) ──
    final ratingCounts = List.filled(5, 0); // index 0 = 5★, index 4 = 1★
    for (final r in reviews) {
      final s = (r.rating ?? 1).clamp(1, 5);
      ratingCounts[5 - s]++;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Header ──
        Text('Reviews',
            style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold)),
        SizedBox(height: 16.h),

        // ── Empty state ──
        if (reviews.isEmpty)
          Container(
            padding: EdgeInsets.symmetric(vertical: 32.h),
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                Icon(Icons.rate_review_outlined,
                    size: 40.sp, color: Colors.grey),
                SizedBox(height: 8.h),
                Text('No reviews yet',
                    style: TextStyle(
                        color: Colors.grey,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w500)),
                SizedBox(height: 4.h),
                Text('Complete jobs to receive your first review.',
                    style:
                    TextStyle(color: Colors.grey.shade400, fontSize: 12.sp)),
              ],
            ),
          )
        else ...[
          // ── Summary card (Play Store top section) ──
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Big rating number
                Column(
                  children: [
                    Text(
                      avgRating.toStringAsFixed(1),
                      style: TextStyle(
                          fontSize: 40.sp, fontWeight: FontWeight.bold),
                    ),
                    Row(
                      children: List.generate(5, (i) {
                        if (i < avgRating.floor()) {
                          return Icon(Icons.star,
                              color: Colors.amber, size: 14.sp);
                        } else if (i.toDouble() < avgRating) {
                          return Icon(Icons.star_half,
                              color: Colors.amber, size: 14.sp);
                        }
                        return Icon(Icons.star_border,
                            color: Colors.amber, size: 14.sp);
                      }),
                    ),
                    SizedBox(height: 4.h),
                    Text('${reviews.length} reviews',
                        style:
                        TextStyle(color: Colors.grey, fontSize: 12.sp)),
                  ],
                ),
                SizedBox(width: 20.w),
                // Rating bars (5★ → 1★)
                Expanded(
                  child: Column(
                    children: List.generate(5, (i) {
                      final starLabel = 5 - i;
                      final count = ratingCounts[i];
                      final fraction = reviews.isNotEmpty
                          ? count / reviews.length
                          : 0.0;
                      return Padding(
                        padding: EdgeInsets.symmetric(vertical: 2.h),
                        child: Row(
                          children: [
                            Text('$starLabel',
                                style: TextStyle(
                                    fontSize: 11.sp, color: Colors.grey)),
                            SizedBox(width: 4.w),
                            Icon(Icons.star,
                                color: Colors.amber, size: 11.sp),
                            SizedBox(width: 6.w),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4.r),
                                child: LinearProgressIndicator(
                                  value: fraction,
                                  minHeight: 6.h,
                                  backgroundColor: Colors.grey.shade200,
                                  valueColor:
                                  const AlwaysStoppedAnimation<Color>(
                                      Color(0xFF6CA34D)),
                                ),
                              ),
                            ),
                            SizedBox(width: 6.w),
                            SizedBox(
                              width: 20.w,
                              child: Text('$count',
                                  style: TextStyle(
                                      fontSize: 11.sp, color: Colors.grey)),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 16.h),

          // ── Review list — vertical (Play Store style) ──
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: reviews.length,
            separatorBuilder: (_, __) => Divider(
              color: Colors.grey.shade200,
              height: 24.h,
            ),
            itemBuilder: (context, index) {
              final Review review = reviews[index];
              final int stars = (review.rating ?? 5).clamp(1, 5);
              final String reviewerName =
              '${review.customer?.firstName ?? ''} ${review.customer?.lastName ?? ''}'
                  .trim();
              final String? photoUrl = review.customer?.photo;
              final String date = review.createdAt != null
                  ? _formatDate(review.createdAt!)
                  : '';

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Reviewer info row
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18.r,
                        backgroundColor: Colors.grey.shade200,
                        backgroundImage: photoUrl != null
                            ? NetworkImage(photoUrl)
                            : null,
                        child: photoUrl == null
                            ? Text(
                          reviewerName.isNotEmpty
                              ? reviewerName[0].toUpperCase()
                              : 'A',
                          style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade600),
                        )
                            : null,
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              reviewerName.isEmpty ? 'Anonymous' : reviewerName,
                              style: TextStyle(
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.bold),
                            ),
                            if (date.isNotEmpty)
                              Text(date,
                                  style: TextStyle(
                                      fontSize: 11.sp,
                                      color: Colors.grey)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  // Stars
                  Row(
                    children: List.generate(
                      5,
                          (i) => Icon(
                        i < stars ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                        size: 16.sp,
                      ),
                    ),
                  ),
                  SizedBox(height: 6.h),
                  // Review text
                  Text(
                    review.review?.isNotEmpty == true
                        ? review.review!
                        : 'No comment provided.',
                    style: TextStyle(
                        fontSize: 13.sp,
                        color: Colors.black87,
                        height: 1.5),
                  ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }

  /// createdAt string থেকে readable date বানায় (e.g. "Jun 20, 2025")
  String _formatDate(String isoDate) {
    try {
      final dt = DateTime.parse(isoDate);
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
    } catch (_) {
      return '';
    }
  }
}