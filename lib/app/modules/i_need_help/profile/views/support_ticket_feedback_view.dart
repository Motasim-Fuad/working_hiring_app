import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../core/constants/app_images.dart';

class SupportTicketFeedbackView extends StatelessWidget {
  const SupportTicketFeedbackView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.black, size: 24.sp),
          onPressed: () => Get.back(),
        ),
        title: Text(
          "Support Ticket Feedback",
          style: TextStyle(
            color: Colors.black,
            fontSize: 20.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.h),
              children: [
                // Initial Ticket Submission Summary
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FBF9), // Very light greenish/grey tint
                    border: Border.all(color: const Color(0xFFE5E5E5)),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // User Info Header
                      Row(
                        children: [
                          ClipOval(
                            child: Image.asset(
                              AppImages.alexSmith, // Mock user avatar
                              width: 36.w,
                              height: 36.h,
                              fit: BoxFit.cover,
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Alex Smith",
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.sp),
                                ),
                                Text(
                                  "Today, 11:40 AM",
                                  style: TextStyle(color: Color(0xFF9E9E9E), fontSize: 12.sp),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF4E5), // Light Orange
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Text(
                              "Pending",
                              style: TextStyle(color: Color(0xFFFF9500), fontSize: 12.sp, fontWeight: FontWeight.bold),
                            ),
                          )
                        ],
                      ),
                      SizedBox(height: 16.h),
                      
                      // Subject & Order
                      Text(
                        "Subject: Payment failed during checkout",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16.sp, color: Colors.black87),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        "Order: Assemble an IKEA Desk",
                        style: TextStyle(color: Color(0xFF6CA34D), fontSize: 13.sp, fontWeight: FontWeight.w600),
                      ),
                      SizedBox(height: 12.h),
                      
                      // Description/Message
                      Text(
                        "Hi, I tried to pay for the IKEA desk assembly order, but the app crashed and now I can't proceed. Could you please check this issue? I have attached the screenshot of the error.",
                        style: TextStyle(fontSize: 14.sp, color: Colors.black87, height: 1.4),
                      ),
                      SizedBox(height: 16.h),
                      
                      // Attachment File
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFE5E5E5)),
                          borderRadius: BorderRadius.circular(8.r),
                          color: Colors.white,
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.image_outlined, color: Colors.blue, size: 24.sp),
                            SizedBox(width: 10.w),
                            Expanded(
                              child: Text(
                                "error_screenshot.jpg",
                                style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w500),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Icon(Icons.remove_red_eye_outlined, color: Color(0xFF6CA34D), size: 20.sp),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Divider indicating response area
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 24.h),
                  child: Row(
                    children: [
                      Expanded(child: Divider(color: Color(0xFFE5E5E5), thickness: 1)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12.w),
                        child: Text(
                          "Support Responses",
                          style: TextStyle(color: Color(0xFF9E9E9E), fontSize: 12.sp, fontWeight: FontWeight.w500),
                        ),
                      ),
                      Expanded(child: Divider(color: Color(0xFFE5E5E5), thickness: 1)),
                    ],
                  ),
                ),
                _buildMessageRow(
                  isAdmin: true,
                  name: "Admin",
                  time: "11:46",
                  text: "That's awesome. I think our users will really appreciate the improvements.",
                  hasAttachment: true,
                ),
                SizedBox(height: 24.h),
                _buildMessageRow(
                  isAdmin: false,
                  name: "Justine",
                  time: "11:46",
                  text: "That's awesome. I think our users will really appreciate the improvements.",
                  hasAttachment: true,
                ),
              ],
            ),
          ),
          _buildBottomInputArea(),
        ],
      ),
    );
  }

  Widget _buildMessageRow({
    required bool isAdmin,
    required String name,
    required String time,
    required String text,
    bool hasAttachment = false,
  }) {
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: Get.width * 0.75),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F7), // Light grey background
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        crossAxisAlignment: isAdmin ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          // Header: Avatar, Name, Time
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipOval(
                child: Image.asset(
                  AppImages.alexSmith, // Mock avatar
                  width: 24.w,
                  height: 24.h,
                  fit: BoxFit.cover,
                ),
              ),
              SizedBox(width: 8.w),
              Text(
                name,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.sp),
              ),
              SizedBox(width: 8.w),
              Text(
                time,
                style: TextStyle(color: Color(0xFF9E9E9E), fontSize: 12.sp),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          // Message Text
          Text(
            text,
            style: TextStyle(color: Colors.black87, fontSize: 14.sp, height: 1.4),
            textAlign: isAdmin ? TextAlign.left : TextAlign.right,
          ),
          // Attachment Box
          if (hasAttachment) ...[
            SizedBox(height: 12.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE5E5E5)),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Row(
                children: [
                  Icon(Icons.picture_as_pdf, color: Colors.black54, size: 20.sp),
                  Spacer(),
                  Icon(Icons.download, color: Color(0xFF6CA34D), size: 20.sp), // Green download icon
                ],
              ),
            ),
          ]
        ],
      ),
    );

    final moreIcon = Icon(Icons.more_vert, color: Colors.black54, size: 20.sp);

    return Row(
      mainAxisAlignment: isAdmin ? MainAxisAlignment.start : MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (!isAdmin) moreIcon,
        if (!isAdmin) SizedBox(width: 8.w),
        Flexible(child: bubble),
        if (isAdmin) SizedBox(width: 8.w),
        if (isAdmin) moreIcon,
      ],
    );
  }

  Widget _buildBottomInputArea() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h).copyWith(bottom: 24.h), // SafeArea bottom spacing
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFF0F0F0))),
      ),
      child: Row(
        children: [
          Icon(Icons.add, color: Color(0xFF6CA34D), size: 28.sp), // Green plus
          SizedBox(width: 12.w),
          Expanded(
            child: Container(
              height: 48.h,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE5E5E5)),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: TextField(
                decoration: InputDecoration(
                  hintText: "Write message",
                  hintStyle: TextStyle(color: Color(0xFF9E9E9E), fontSize: 14.sp),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Icon(Icons.send_outlined, color: Color(0xFF535763), size: 24.sp),
        ],
      ),
    );
  }
}
