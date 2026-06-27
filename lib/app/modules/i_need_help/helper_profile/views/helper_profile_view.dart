import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../../core/widgets/custom_appBar/custom_app_bar.dart';
import '../../../../routes/app_pages.dart';
import '../../custom_offer/views/custom_offer_view.dart';
import '../controllers/helper_profile_controller.dart';

class HelperProfileView extends GetView<HelperDetailController> {
  const HelperProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: CustomAppBar(
        title: "Helper Profile",
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProfileHeader(),
            SizedBox(height: 32.h),
            _buildBioSection(),
            SizedBox(height: 32.h),
            _buildPricingSection(),
            SizedBox(height: 32.h),
            _buildAvailabilitySection(),
            SizedBox(height: 32.h),
            _buildSkillsSection(),
            SizedBox(height: 32.h),
           // _buildPortfolioSection(),
            SizedBox(height: 32.h),
            _buildReviewsSection(),
            SizedBox(height: 40.h),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomButton(),
    );
  }

  Widget _buildProfileHeader() {
    final helper = controller.helper;
    if (helper == null) return const SizedBox.shrink();
    final photoUrl = helper.photo;
    return Center(
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF6CA34D).withOpacity(0.3), width: 2),
            ),
            child: CircleAvatar(
              radius: 44.r,
              backgroundImage: photoUrl != null && photoUrl.isNotEmpty
                  ? NetworkImage(photoUrl)
                  : const AssetImage('assets/images/profile_placeholder.png') as ImageProvider,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            helper.companyName ?? 'Helper',
            style: TextStyle(
              fontSize: 22.sp,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          if (helper.isVerified == true) ...[
            SizedBox(height: 6.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: const Color(0xFF6CA34D).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified, size: 16.sp, color: const Color(0xFF6CA34D)),
                  SizedBox(width: 4.w),
                  Text(
                    'Verified',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF6CA34D),
                    ),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: 4.h),
          Row(
            children: [
              Icon(Icons.location_on, color: Colors.redAccent, size: 16.sp),
              SizedBox(width: 4.w),
              Flexible(
                child: Text(
                  "${helper.location ?? 'San Francisco'} • ${(helper.distance ?? 0).toStringAsFixed(1)} km away",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.sp,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildBioSection() {
    final helper = controller.helper;
    if (helper == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "About",
          style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 12.h),
        Text(
          helper.bio ?? 'No bio available.',
          style: TextStyle(
            fontSize: 14.sp,
            color: Colors.grey.shade700,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildPricingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Pricing Details",
          style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 12.h),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          decoration: BoxDecoration(
            color: const Color(0xFFF9F9F9),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // FIXED: Escaped the dollar sign using \$
              _buildPriceItem("Hourly Rate", "\$30/hr", Icons.payments_outlined),
              Container(width: 1.w, height: 40.h, color: Colors.grey.shade300),
              _buildPriceItem("Min. Booking", "2 Hours", Icons.timer_outlined),
            ],
          ),
        )
      ],
    );
  }

  Widget _buildPriceItem(String title, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF6CA34D), size: 24.sp),
        SizedBox(height: 8.h),
        Text(title, style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600)),
        SizedBox(height: 4.h),
        Text(value, style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold, color: Colors.black87)),
      ],
    );
  }

  Widget _buildAvailabilitySection() {
    final days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Availability",
          style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 16.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: days.map((day) {
            Color bgColor;
            Color textColor;

            if (day == "Sat" || day == "Sun") {
              bgColor = Colors.grey.shade100;
              textColor = Colors.grey.shade500;
            } else if (day == "Tue") {
              bgColor = Colors.red.shade50;
              textColor = Colors.red.shade400;
            } else {
              bgColor = const Color(0xFFE8F5E9);
              textColor = const Color(0xFF6CA34D);
            }

            return Container(
              width: 42.w,
              padding: EdgeInsets.symmetric(vertical: 12.h),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: textColor.withOpacity(0.3)),
              ),
              child: Center(
                child: Text(
                  day,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        SizedBox(height: 16.h),

        // Legend indicator
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildLegendItem(const Color(0xFF6CA34D), "Available"),
            SizedBox(width: 16.w),
            _buildLegendItem(Colors.red.shade400, "Booked"),
            SizedBox(width: 16.w),
            _buildLegendItem(Colors.grey.shade400, "Unavailable"),
          ],
        )
      ],
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 10.w,
          height: 10.h,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: 6.w),
        Text(label, style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade700, fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildSkillsSection() {
    final helper = controller.helper;
    if (helper == null || helper.categories == null || helper.categories!.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Skills",
          style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 12.h),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: helper.categories!.map((skill) {
            return Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(color: const Color(0xFF6CA34D).withOpacity(0.5)),
              ),
              child: Text(
                skill,
                style: TextStyle(fontSize: 13.sp, color: const Color(0xFF6CA34D), fontWeight: FontWeight.w600),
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
              "Portfolio",
              style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold),
            ),
            TextButton(
              onPressed: () {},
              child: const Text(
                "View all",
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
            itemCount: 5,
            itemBuilder: (context, index) {
              return Container(
                width: 100.w,
                margin: EdgeInsets.only(right: 12.w),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Center(
                  child: Icon(
                    Icons.image_outlined,
                    color: Colors.grey.shade400,
                    size: 32.sp,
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
          "Reviews",
          style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 16.h),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Left Side: Rating Summary
            Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  "4.8",
                  style: TextStyle(
                    fontSize: 32.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                Row(
                  children: List.generate(
                    5,
                        (index) => Icon(
                      Icons.star,
                      color: Colors.amber,
                      size: 14.sp,
                    ),
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  "35 Reviews",
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
            SizedBox(width: 20.w),
            // Right Side: Scrollable Snippets
            Expanded(
              child: SizedBox(
                height: 85.h,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: 3,
                  itemBuilder: (context, index) {
                    return Container(
                      width: 220.w,
                      margin: EdgeInsets.only(right: 12.w),
                      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(color: Colors.grey.shade200),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.02),
                              blurRadius: 5,
                              offset: const Offset(0, 2),
                            )
                          ]
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: List.generate(5, (index) => Icon(Icons.star, color: Colors.amber, size: 12.sp)),
                          ),
                          SizedBox(height: 6.h),
                          Text(
                            "\"Great service, very professional and efficient. Highly recommend!\"",
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: Colors.grey.shade700,
                              fontStyle: FontStyle.italic,
                              height: 1.4,
                            ),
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

  Widget _buildBottomButton() {
    return Container(
      padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 24.h),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: ElevatedButton(
          onPressed: () {
            final h = controller.helper;
            if (h == null) return;
            Get.to(
              () => const CreateCustomOfferView(),
              arguments: {
                'workerID': h.id.toString(),
                'workerName': h.companyName ?? 'Helper',
                'workerAvatar': h.photo ?? '',
                'categoryID': h.categories?.isNotEmpty == true ? h.categories!.first : '',
                'minBookingHours': h.minBookingHours ?? 1,
                'hourlyRate': h.hourlyRate ?? 0,
              },
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6CA34D),
            minimumSize: Size(double.infinity, 56.h),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.r),
            ),
            elevation: 0,
          ),
          child: Text(
            "Request This Helper",
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
