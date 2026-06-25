import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import '../../../../core/constants/app_images.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../data/models/order_model.dart';
import '../../../../service/reviewed_orders.dart';
import '../controllers/order_controller.dart';
import 'order_detail_view.dart';
import 'review_view.dart';
import '../../payment/views/payment_view.dart';

class OrderView extends GetView<OrderController> {
  const OrderView({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          toolbarHeight: 0,
          backgroundColor: Colors.white,
          elevation: 0,
          bottom: TabBar(
            labelColor: const Color(0xFF6CA34D),
            unselectedLabelColor: const Color(0xFF999999),
            indicatorColor: const Color(0xFF6CA34D),
            indicatorWeight: 3,
            dividerHeight: 0,
            labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 16.sp),
            tabs: [
              Tab(text: AppStrings.allOrder.tr),
              Tab(text: AppStrings.confirm.tr),
              Tab(text: AppStrings.completed.tr),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            Obx(() => _buildOrderList(
              context: context,
              orders: controller.allOrders.toList(),
              cardBuilder: _buildAllOrderCard,
            )),
            Obx(() => _buildOrderList(
              context: context,
              orders: controller.confirmOrders,
              cardBuilder: _buildConfirmOrderCard,
            )),
            Obx(() => _buildOrderList(
              context: context,
              orders: controller.completedOrders,
              cardBuilder: _buildCompletedOrderCard,
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderList({
    required BuildContext context,
    required List<OrderModel> orders,
    required Widget Function(BuildContext context, OrderModel order) cardBuilder,
  }) {
    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.volunteer_activism_outlined,
                size: 64.sp, color: const Color(0xFF6CA34D).withValues(alpha: 0.5)),
            SizedBox(height: 16.h),
            Text(
              AppStrings.beFirstToHelp.tr,
              style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w600, color: Colors.black87),
            ),
            SizedBox(height: 8.h),
            Text(
              AppStrings.noRequestsRightNow.tr,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14.sp, color: Colors.grey),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      itemCount: orders.length,
      separatorBuilder: (context, index) => const Divider(height: 32, color: Color(0xFFE5E5E5), thickness: 1),
      itemBuilder: (context, index) {
        return cardBuilder(context, orders[index]);
      },
    );
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final d = DateTime.parse(dateStr);
      return DateFormat("d MMM, yyyy").format(d);
    } catch (_) {
      return dateStr;
    }
  }

  String _formatAmount(num? amount) {
    return '\$${(amount ?? 0).toStringAsFixed(0)}';
  }

  void _navigateToProfile(OrderModel order) {
    if (order.providerName == null) return;
    Get.snackbar("Info", "Profile navigation");
  }

  Widget _buildCountdownSection(OrderModel order) {
    if (order.status != 'CONFIRM') return const SizedBox.shrink();
    if (order.workingDate == null) return const SizedBox.shrink();

    try {
      final target = DateTime.parse(order.workingDate!);
      final now = DateTime.now();
      final difference = target.difference(now);
      if (difference.isNegative) return const SizedBox.shrink();

      final hours = difference.inHours;
      final minutes = difference.inMinutes % 60;

      return Container(
        margin: EdgeInsets.only(top: 12.h),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F7EB),
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.timer_outlined, size: 16.sp, color: const Color(0xFF6CA34D)),
            SizedBox(width: 8.w),
            Text(
              "Starts in: ${hours}h ${minutes}m",
              style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600, color: const Color(0xFF6CA34D)),
            ),
          ],
        ),
      );
    } catch (_) {
      return const SizedBox.shrink();
    }
  }

  void _showProposeNewTimeSheet(BuildContext context, OrderModel order) {
    TimeOfDay? selectedTime;
    DateTime? selectedDate;
    final TextEditingController descriptionController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return Container(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 20.w, right: 20.w, top: 24.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Propose New Time", style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.bold, color: Colors.black)),
                  SizedBox(height: 8.h),
                  Text("Suggest a new time for this order and provide a brief reason.", style: TextStyle(fontSize: 14.sp, color: Colors.grey)),
                  SizedBox(height: 24.h),
                  Text("Select Date", style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600)),
                  SizedBox(height: 8.h),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate ?? DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                        builder: (context, child) {
                          return Theme(data: Theme.of(context).copyWith(
                            colorScheme: const ColorScheme.light(primary: Color(0xFF6CA34D), onPrimary: Colors.white, onSurface: Colors.black),
                          ), child: child!);
                        },
                      );
                      if (picked != null) setState(() => selectedDate = picked);
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                      decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12.r)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            selectedDate != null ? "${selectedDate!.year}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.day.toString().padLeft(2, '0')}" : "Tap to select date",
                            style: TextStyle(fontSize: 16.sp, color: selectedDate != null ? Colors.black : Colors.grey),
                          ),
                          Icon(Icons.calendar_today, size: 18.sp, color: const Color(0xFF6CA34D)),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 20.h),
                  Text("Select Time", style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600)),
                  SizedBox(height: 8.h),
                  InkWell(
                    onTap: () async {
                      final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
                      if (time != null) setState(() => selectedTime = time);
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                      decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12.r)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            selectedTime != null ? selectedTime!.format(context) : "Tap to select time",
                            style: TextStyle(fontSize: 16.sp, color: selectedTime != null ? Colors.black : Colors.grey),
                          ),
                          const Icon(Icons.access_time, color: Color(0xFF6CA34D)),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 20.h),
                  Text("Description / Reason", style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600)),
                  SizedBox(height: 8.h),
                  TextField(
                    controller: descriptionController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: "Enter your reason here...",
                      hintStyle: const TextStyle(color: Colors.grey),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: BorderSide(color: Colors.grey.shade300)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: const BorderSide(color: Color(0xFF6CA34D), width: 1.5)),
                    ),
                  ),
                  SizedBox(height: 32.h),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            side: BorderSide(color: Colors.grey.shade300),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                          ),
                          child: Text("Cancel", style: TextStyle(color: Colors.black87, fontSize: 16.sp, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            if (selectedDate == null) { Get.snackbar("Error", "Please select a date", backgroundColor: Colors.redAccent, colorText: Colors.white); return; }
                            if (selectedTime == null) { Get.snackbar("Error", "Please select a time", backgroundColor: Colors.redAccent, colorText: Colors.white); return; }
                            if (descriptionController.text.trim().isEmpty) { Get.snackbar("Error", "Please provide a description", backgroundColor: Colors.redAccent, colorText: Colors.white); return; }
                            final dateStr = "${selectedDate!.year}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.day.toString().padLeft(2, '0')}";
                            final timeStr = selectedTime!.format(context);
                            Navigator.pop(context);
                            await controller.proposeNewTime(order.id, dateStr, timeStr, descriptionController.text.trim());
                          },
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 14.h),
                            backgroundColor: const Color(0xFF6CA34D),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                            elevation: 0,
                          ),
                          child: Text("Submit", style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 24.h),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showCancelOrderDialog(BuildContext context, OrderModel order) {
    final TextEditingController reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Cancel Order"),
        content: TextField(
          controller: reasonController,
          maxLines: 3,
          decoration: const InputDecoration(hintText: "Reason for cancellation", border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Back")),
          ElevatedButton(
            onPressed: () {
              controller.cancelOrder(order.id, reasonController.text);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text("Confirm Cancel", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showReportIssueSheet(BuildContext context, OrderModel order) {
    final TextEditingController titleController = TextEditingController();
    final TextEditingController descriptionController = TextEditingController();
    String? selectedCategory;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20.r))),
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Report an Issue", style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.bold, color: Colors.black)),
                    SizedBox(height: 24.h),
                    Text("Select Issue Category", style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600)),
                    SizedBox(height: 8.h),
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      hint: Text("Select a category", style: TextStyle(color: Colors.grey, fontSize: 14.sp)),
                      items: ['Unprofessional Behavior', 'Service Not Completed', 'Payment Issue', 'Safety Concern', 'Other'].map((String value) {
                        return DropdownMenuItem<String>(value: value, child: Text(value));
                      }).toList(),
                      onChanged: (newValue) => setState(() => selectedCategory = newValue),
                      decoration: InputDecoration(
                        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: BorderSide(color: Colors.grey.shade300)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: BorderSide(color: Colors.grey.shade300)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: const BorderSide(color: Color(0xFF6CA34D), width: 1.5)),
                      ),
                    ),
                    SizedBox(height: 20.h),
                    Text("Issue Title", style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600)),
                    SizedBox(height: 8.h),
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        hintText: "Enter issue title",
                        hintStyle: const TextStyle(color: Colors.grey),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: BorderSide(color: Colors.grey.shade300)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: BorderSide(color: Colors.grey.shade300)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: const BorderSide(color: Color(0xFF6CA34D), width: 1.5)),
                      ),
                    ),
                    SizedBox(height: 20.h),
                    Text("Describe the issue", style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600)),
                    SizedBox(height: 8.h),
                    TextField(
                      controller: descriptionController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: "Describe the issue in detail",
                        hintStyle: const TextStyle(color: Colors.grey),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: BorderSide(color: Colors.grey.shade300)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: BorderSide(color: Colors.grey.shade300)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r), borderSide: const BorderSide(color: Color(0xFF6CA34D), width: 1.5)),
                      ),
                    ),
                    SizedBox(height: 20.h),
                    Text("Upload Photo", style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600)),
                    SizedBox(height: 8.h),
                    InkWell(
                      onTap: () {},
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(vertical: 24.h),
                        decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12.r)),
                        child: Column(
                          children: [
                            Icon(Icons.camera_alt_outlined, size: 32.sp, color: Colors.grey.shade400),
                            SizedBox(height: 8.h),
                            Text("Upload Photo of the problem", style: TextStyle(color: Colors.grey.shade500, fontSize: 13.sp)),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 32.h),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          if (selectedCategory == null) { Get.snackbar("Error", "Please select an issue category", backgroundColor: Colors.redAccent, colorText: Colors.white); return; }
                          Navigator.pop(context);
                          Get.snackbar("Report Submitted", "Issue for \"${order.title}\" has been reported successfully.", backgroundColor: const Color(0xFF6CA34D), colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
                        },
                        style: ElevatedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 14.h), backgroundColor: Colors.redAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)), elevation: 0),
                        child: Text("Submit Report", style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    SizedBox(height: 24.h),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildReportMenu(BuildContext context, OrderModel order) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert, color: Colors.grey, size: 20.sp),
      onSelected: (value) {
        if (value == 'report') _showReportIssueSheet(context, order);
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'report', child: Text("Report Issue")),
      ],
    );
  }

  // --- TAB 1: ALL ORDER CARD ---
  Widget _buildAllOrderCard(BuildContext context, OrderModel order) {
    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => Get.to(() => OrderDetailView(order: order)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(order.title ?? '', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600, color: Colors.black)),
                    ),
                    SizedBox(width: 8.w),
                    _buildStatusBadge(order.status ?? ''),
                    _buildReportMenu(context, order),
                  ],
                ),
                SizedBox(height: 12.h),
                Row(
                  children: [
                    SvgPicture.asset(AppImages.homeAssistance, width: 18.sp, height: 18.sp),
                    SizedBox(width: 6.w),
                    Text(order.categoryName ?? '', style: TextStyle(fontSize: 14.sp, color: Colors.black87, fontWeight: FontWeight.w500)),
                  ],
                ),
                SizedBox(height: 8.h),
                Row(
                  children: [
                    Text("Posted by You", style: TextStyle(fontSize: 14.sp, color: Colors.black87)),
                    SizedBox(width: 4.w),
                    Icon(Icons.verified, color: const Color(0xFF007AFF), size: 16.sp),
                  ],
                ),
                SizedBox(height: 8.h),
                Row(
                  children: [
                    SvgPicture.asset(AppImages.location, width: 14.sp, height: 14.sp, colorFilter: const ColorFilter.mode(Color(0xFFFF3B30), BlendMode.srcIn)),
                    SizedBox(width: 6.w),
                    Text(order.address == 'San Francisco CA' ? AppStrings.sanFranciscoCA.tr : (order.address ?? ''), style: TextStyle(fontSize: 14.sp, color: Colors.black87)),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () => Get.to(() => OrderDetailView(order: order)),
                      child: Row(
                        children: [
                          SvgPicture.asset(AppImages.calendar, width: 14.sp, height: 14.sp, colorFilter: const ColorFilter.mode(Color(0xFF6CA34D), BlendMode.srcIn)),
                          SizedBox(width: 4.w),
                          Text(_formatDate(order.workingDate), style: TextStyle(fontSize: 13.sp, color: Colors.black87)),
                          SizedBox(width: 12.w),
                          SvgPicture.asset(AppImages.time, width: 14.sp, height: 14.sp, colorFilter: const ColorFilter.mode(Color(0xFF6CA34D), BlendMode.srcIn)),
                          SizedBox(width: 4.w),
                          Text(order.workingStartTime ?? '', style: TextStyle(fontSize: 13.sp, color: Colors.black87)),
                        ],
                      ),
                    ),
                    SizedBox(height: 8.h),
                    InkWell(
                      onTap: () => _navigateToProfile(order),
                      child: Row(
                        children: [
                          ClipOval(
                            child: Image.asset(AppImages.alexSmith, width: 20.w, height: 20.h, fit: BoxFit.cover),
                          ),
                          SizedBox(width: 8.w),
                          Text(order.providerName ?? 'Pending Worker', style: TextStyle(fontSize: 14.sp, color: Colors.black87, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => Get.to(() => OrderDetailView(order: order)),
                child: Text(_formatAmount(order.amount), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18.sp, color: Colors.black)),
              ),
            ],
          ),
          // ✅ FIX: action buttons strictly by status.
          //  ACCEPT      → awaiting payment → Pay
          //  CONFIRM     → paid/scheduled   → Cancel + Propose new time
          //  COMPLETED   → Give Feedback (hidden once reviewed)
          //  IN_PROGRESS → work ongoing     → NO button (was wrongly showing Pay)
          if (order.status == 'ACCEPT' ||
              order.status == 'CONFIRM' ||
              order.status == 'COMPLETED') ...[
            SizedBox(height: 16.h),
            if (order.status == 'COMPLETED')
              _feedbackButton(order)
            else if (order.status == 'CONFIRM')
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _showCancelOrderDialog(context, order),
                      style: OutlinedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 12.h), side: const BorderSide(color: Colors.redAccent), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r))),
                      child: Text("Cancel", style: TextStyle(color: Colors.redAccent, fontSize: 16.sp, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _showProposeNewTimeSheet(context, order),
                      style: ElevatedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 12.h), backgroundColor: const Color(0xFF6CA34D), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)), elevation: 0),
                      child: Text("Propose new time", style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              )
            else // ACCEPT → payment due
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Get.to(() => const PaymentView(), arguments: order),
                  style: ElevatedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 12.h), backgroundColor: const Color(0xFF6CA34D), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)), elevation: 0),
                  child: Text(AppStrings.pay.tr, style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold)),
                ),
              ),
          ],
        ],
      ),
    );
  }

  // --- TAB 2: CONFIRM CARD ---
  Widget _buildConfirmOrderCard(BuildContext context, OrderModel order) {
    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => Get.to(() => OrderDetailView(order: order)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(order.title ?? '', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600, color: Colors.black)),
                    ),
                    SizedBox(width: 8.w),
                    _buildStatusBadge(order.status ?? ''),
                  ],
                ),
                SizedBox(height: 12.h),
                Row(
                  children: [
                    SvgPicture.asset(AppImages.homeAssistance, width: 18.sp, height: 18.sp),
                    SizedBox(width: 6.w),
                    Text(order.categoryName ?? '', style: TextStyle(fontSize: 14.sp, color: Colors.black87, fontWeight: FontWeight.w500)),
                  ],
                ),
                SizedBox(height: 8.h),
                Row(
                  children: [
                    Text("Posted by You", style: TextStyle(fontSize: 14.sp, color: Colors.black87)),
                    SizedBox(width: 4.w),
                    Icon(Icons.verified, color: const Color(0xFF007AFF), size: 16.sp),
                  ],
                ),
                SizedBox(height: 8.h),
                Row(
                  children: [
                    SvgPicture.asset(AppImages.location, width: 14.sp, height: 14.sp, colorFilter: const ColorFilter.mode(Color(0xFFFF3B30), BlendMode.srcIn)),
                    SizedBox(width: 6.w),
                    Text(order.address == 'San Francisco CA' ? AppStrings.sanFranciscoCA.tr : (order.address ?? ''), style: TextStyle(fontSize: 14.sp, color: Colors.black87)),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () => Get.to(() => OrderDetailView(order: order)),
                      child: Row(
                        children: [
                          SvgPicture.asset(AppImages.calendar, width: 14.sp, height: 14.sp, colorFilter: const ColorFilter.mode(Color(0xFF6CA34D), BlendMode.srcIn)),
                          SizedBox(width: 4.w),
                          Text(_formatDate(order.workingDate), style: TextStyle(fontSize: 13.sp, color: Colors.black87)),
                          SizedBox(width: 12.w),
                          SvgPicture.asset(AppImages.time, width: 14.sp, height: 14.sp, colorFilter: const ColorFilter.mode(Color(0xFF6CA34D), BlendMode.srcIn)),
                          SizedBox(width: 4.w),
                          Text(order.workingStartTime ?? '', style: TextStyle(fontSize: 13.sp, color: Colors.black87)),
                        ],
                      ),
                    ),
                    SizedBox(height: 8.h),
                    InkWell(
                      onTap: () => _navigateToProfile(order),
                      child: Row(
                        children: [
                          ClipOval(
                            child: Image.asset(AppImages.alexSmith, width: 20.w, height: 20.h, fit: BoxFit.cover),
                          ),
                          SizedBox(width: 8.w),
                          Text(order.providerName ?? AppStrings.alexSmith.tr, style: TextStyle(fontSize: 14.sp, color: Colors.black87, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => Get.to(() => OrderDetailView(order: order)),
                child: Text(_formatAmount(order.amount), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18.sp, color: Colors.black)),
              ),
            ],
          ),
          _buildCountdownSection(order),
          SizedBox(height: 16.h),
          if (order.status == 'CONFIRM')
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _showCancelOrderDialog(context, order),
                    style: OutlinedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 12.h), side: const BorderSide(color: Colors.redAccent), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r))),
                    child: Text("Cancel", style: TextStyle(color: Colors.redAccent, fontSize: 16.sp, fontWeight: FontWeight.bold)),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _showProposeNewTimeSheet(context, order),
                    style: ElevatedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 12.h), backgroundColor: const Color(0xFF6CA34D), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)), elevation: 0),
                    child: Text("Propose new time", style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            )
          else if (order.status == 'ACCEPT') // ✅ Pay only when payment is due
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Get.to(() => const PaymentView(), arguments: order),
                style: ElevatedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 12.h), backgroundColor: const Color(0xFF6CA34D), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)), elevation: 0),
                child: Text(AppStrings.pay.tr, style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold)),
              ),
            )
          else
            const SizedBox.shrink(),
        ],
      ),
    );
  }

  // --- TAB 3: COMPLETED CARD ---
  Widget _buildCompletedOrderCard(BuildContext context, OrderModel order) {
    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => Get.to(() => OrderDetailView(order: order)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(order.title ?? '', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600, color: Colors.black)),
                    ),
                    SizedBox(width: 8.w),
                    _buildStatusBadge('COMPLETED'),
                    _buildReportMenu(context, order),
                  ],
                ),
                SizedBox(height: 12.h),
                Row(
                  children: [
                    SvgPicture.asset(AppImages.homeAssistance, width: 18.sp, height: 18.sp),
                    SizedBox(width: 6.w),
                    Text(order.categoryName ?? '', style: TextStyle(fontSize: 14.sp, color: Colors.black87, fontWeight: FontWeight.w500)),
                  ],
                ),
                SizedBox(height: 8.h),
                Row(
                  children: [
                    Text("Posted by You", style: TextStyle(fontSize: 14.sp, color: Colors.black87)),
                    SizedBox(width: 4.w),
                    Icon(Icons.verified, color: const Color(0xFF007AFF), size: 16.sp),
                  ],
                ),
                SizedBox(height: 8.h),
                Row(
                  children: [
                    SvgPicture.asset(AppImages.location, width: 14.sp, height: 14.sp, colorFilter: const ColorFilter.mode(Color(0xFFFF3B30), BlendMode.srcIn)),
                    SizedBox(width: 6.w),
                    Text(order.address == 'San Francisco CA' ? AppStrings.sanFranciscoCA.tr : (order.address ?? ''), style: TextStyle(fontSize: 14.sp, color: Colors.black87)),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () => Get.to(() => OrderDetailView(order: order)),
                      child: Row(
                        children: [
                          SvgPicture.asset(AppImages.calendar, width: 14.sp, height: 14.sp, colorFilter: const ColorFilter.mode(Color(0xFF6CA34D), BlendMode.srcIn)),
                          SizedBox(width: 4.w),
                          Text(_formatDate(order.workingDate), style: TextStyle(fontSize: 13.sp, color: Colors.black87)),
                          SizedBox(width: 12.w),
                          SvgPicture.asset(AppImages.time, width: 14.sp, height: 14.sp, colorFilter: const ColorFilter.mode(Color(0xFF6CA34D), BlendMode.srcIn)),
                          SizedBox(width: 4.w),
                          Text(order.workingStartTime ?? '', style: TextStyle(fontSize: 13.sp, color: Colors.black87)),
                        ],
                      ),
                    ),
                    SizedBox(height: 8.h),
                    InkWell(
                      onTap: () => _navigateToProfile(order),
                      child: Row(
                        children: [
                          ClipOval(
                            child: Image.asset(AppImages.alexSmith, width: 20.w, height: 20.h, fit: BoxFit.cover),
                          ),
                          SizedBox(width: 8.w),
                          Text(order.providerName ?? AppStrings.alexSmith.tr, style: TextStyle(fontSize: 14.sp, color: Colors.black87, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => Get.to(() => OrderDetailView(order: order)),
                child: Text(_formatAmount(order.amount), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18.sp, color: Colors.black)),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          _feedbackButton(order),
        ],
      ),
    );
  }

  // Feedback button that turns into a disabled "Feedback submitted" state once
  // the user has already reviewed this order (synced across ChatView / Order /
  // MyJob via ReviewedOrders).
  Widget _feedbackButton(OrderModel order) {
    final reviewed = ReviewedOrders.has(order.id);
    if (reviewed) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: 12.h),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F0F0),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, color: const Color(0xFF6CA34D), size: 18.sp),
            SizedBox(width: 8.w),
            Text(
              "Feedback submitted",
              style: TextStyle(
                color: const Color(0xFF6CA34D),
                fontSize: 15.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () => Get.to(() => ReviewView(orderId: order.id)),
        style: ElevatedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 12.h), backgroundColor: const Color(0xFF6CA34D), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)), elevation: 0),
        child: Text(AppStrings.giveAFeedback.tr, style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg;
    Color text;
    String label;

    switch (status) {
      case 'PENDING':
        bg = const Color(0xFFE5F0FF);
        text = const Color(0xFF007AFF);
        label = AppStrings.created.tr;
      case 'IN_PROGRESS':
        bg = const Color(0xFFFFF4E5);
        text = const Color(0xFFFF9500);
        label = AppStrings.progress.tr;
      case 'COMPLETED':
        bg = const Color(0xFFE8FCEC);
        text = const Color(0xFF28A745);
        label = AppStrings.completed.tr;
      case 'CONFIRM':
        bg = const Color(0xFFE8FCEC);
        text = const Color(0xFF28A745);
        label = "Confirmed";
      case 'CANCELLED':
        bg = const Color(0xFFFFE5E5);
        text = const Color(0xFFFF3B30);
        label = "Cancelled";
      default:
        bg = const Color(0xFFE5F0FF);
        text = const Color(0xFF007AFF);
        label = status;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(100.r)),
      child: Text(label, style: TextStyle(color: text, fontWeight: FontWeight.w600, fontSize: 12.sp)),
    );
  }
}