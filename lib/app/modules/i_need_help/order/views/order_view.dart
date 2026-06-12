import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import '../../../../core/constants/app_images.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../data/models/order_model.dart';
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
            labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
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
                size: 64, color: const Color(0xFF6CA34D).withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text(
              AppStrings.beFirstToHelp.tr,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.black87),
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.noRequestsRightNow.tr,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F7EB),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.timer_outlined, size: 16, color: Color(0xFF6CA34D)),
            const SizedBox(width: 8),
            Text(
              "Starts in: ${hours}h ${minutes}m",
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF6CA34D)),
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
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 20, right: 20, top: 24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Propose New Time", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black)),
                  const SizedBox(height: 8),
                  const Text("Suggest a new time for this order and provide a brief reason.", style: TextStyle(fontSize: 14, color: Colors.grey)),
                  const SizedBox(height: 24),
                  const Text("Select Date", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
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
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            selectedDate != null ? "${selectedDate!.year}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.day.toString().padLeft(2, '0')}" : "Tap to select date",
                            style: TextStyle(fontSize: 16, color: selectedDate != null ? Colors.black : Colors.grey),
                          ),
                          const Icon(Icons.calendar_today, size: 18, color: Color(0xFF6CA34D)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text("Select Time", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () async {
                      final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
                      if (time != null) setState(() => selectedTime = time);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            selectedTime != null ? selectedTime!.format(context) : "Tap to select time",
                            style: TextStyle(fontSize: 16, color: selectedTime != null ? Colors.black : Colors.grey),
                          ),
                          const Icon(Icons.access_time, color: Color(0xFF6CA34D)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text("Description / Reason", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: descriptionController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: "Enter your reason here...",
                      hintStyle: const TextStyle(color: Colors.grey),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF6CA34D), width: 1.5)),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: BorderSide(color: Colors.grey.shade300),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text("Cancel", style: TextStyle(color: Colors.black87, fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 12),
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
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            backgroundColor: const Color(0xFF6CA34D),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          child: const Text("Submit", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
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
              decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Report an Issue", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black)),
                    const SizedBox(height: 24),
                    const Text("Select Issue Category", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      hint: const Text("Select a category", style: TextStyle(color: Colors.grey, fontSize: 14)),
                      items: ['Unprofessional Behavior', 'Service Not Completed', 'Payment Issue', 'Safety Concern', 'Other'].map((String value) {
                        return DropdownMenuItem<String>(value: value, child: Text(value));
                      }).toList(),
                      onChanged: (newValue) => setState(() => selectedCategory = newValue),
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF6CA34D), width: 1.5)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text("Issue Title", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        hintText: "Enter issue title",
                        hintStyle: const TextStyle(color: Colors.grey),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF6CA34D), width: 1.5)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text("Describe the issue", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: descriptionController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: "Describe the issue in detail",
                        hintStyle: const TextStyle(color: Colors.grey),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF6CA34D), width: 1.5)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text("Upload Photo", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () {},
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12)),
                        child: Column(
                          children: [
                            Icon(Icons.camera_alt_outlined, size: 32, color: Colors.grey.shade400),
                            const SizedBox(height: 8),
                            Text("Upload Photo of the problem", style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          if (selectedCategory == null) { Get.snackbar("Error", "Please select an issue category", backgroundColor: Colors.redAccent, colorText: Colors.white); return; }
                          Navigator.pop(context);
                          Get.snackbar("Report Submitted", "Issue for \"${order.title}\" has been reported successfully.", backgroundColor: const Color(0xFF6CA34D), colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
                        },
                        style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), backgroundColor: Colors.redAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                        child: const Text("Submit Report", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 24),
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
      icon: const Icon(Icons.more_vert, color: Colors.grey, size: 20),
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
                      child: Text(order.title ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black)),
                    ),
                    const SizedBox(width: 8),
                    _buildStatusBadge(order.status ?? ''),
                    _buildReportMenu(context, order),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    SvgPicture.asset(AppImages.homeAssistance, width: 18, height: 18),
                    const SizedBox(width: 6),
                    Text(order.categoryName ?? '', style: const TextStyle(fontSize: 14, color: Colors.black87, fontWeight: FontWeight.w500)),
                  ],
                ),
                const SizedBox(height: 8),
                const Row(
                  children: [
                    Text("Posted by You", style: TextStyle(fontSize: 14, color: Colors.black87)),
                    SizedBox(width: 4),
                    Icon(Icons.verified, color: Color(0xFF007AFF), size: 16),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    SvgPicture.asset(AppImages.location, width: 14, height: 14, colorFilter: const ColorFilter.mode(Color(0xFFFF3B30), BlendMode.srcIn)),
                    const SizedBox(width: 6),
                    Text(order.address == 'San Francisco CA' ? AppStrings.sanFranciscoCA.tr : (order.address ?? ''), style: const TextStyle(fontSize: 14, color: Colors.black87)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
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
                          SvgPicture.asset(AppImages.calendar, width: 14, height: 14, colorFilter: const ColorFilter.mode(Color(0xFF6CA34D), BlendMode.srcIn)),
                          const SizedBox(width: 4),
                          Text(_formatDate(order.workingDate), style: const TextStyle(fontSize: 13, color: Colors.black87)),
                          const SizedBox(width: 12),
                          SvgPicture.asset(AppImages.time, width: 14, height: 14, colorFilter: const ColorFilter.mode(Color(0xFF6CA34D), BlendMode.srcIn)),
                          const SizedBox(width: 4),
                          Text(order.workingStartTime ?? '', style: const TextStyle(fontSize: 13, color: Colors.black87)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => _navigateToProfile(order),
                      child: Row(
                        children: [
                          ClipOval(
                            child: Image.asset(AppImages.alexSmith, width: 20, height: 20, fit: BoxFit.cover),
                          ),
                          const SizedBox(width: 8),
                          Text(order.providerName ?? 'Pending Worker', style: const TextStyle(fontSize: 14, color: Colors.black87, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => Get.to(() => OrderDetailView(order: order)),
                child: Text(_formatAmount(order.amount), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
              ),
            ],
          ),
          if (order.status == 'COMPLETED' || order.status == 'IN_PROGRESS' || order.status == 'CONFIRM') ...[
            const SizedBox(height: 16),
            if (order.status == 'COMPLETED')
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Get.to(() => ReviewView(orderId: order.id)),
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), backgroundColor: const Color(0xFF6CA34D), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                  child: Text(AppStrings.giveAFeedback.tr, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              )
            else if (order.status == 'CONFIRM')
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _showCancelOrderDialog(context, order),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), side: const BorderSide(color: Colors.redAccent), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: const Text("Cancel", style: TextStyle(color: Colors.redAccent, fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _showProposeNewTimeSheet(context, order),
                      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), backgroundColor: const Color(0xFF6CA34D), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                      child: const Text("Propose new time", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Get.to(() => const PaymentView(), arguments: order),
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), backgroundColor: const Color(0xFF6CA34D), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                  child: Text(AppStrings.pay.tr, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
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
                      child: Text(order.title ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black)),
                    ),
                    const SizedBox(width: 8),
                    _buildStatusBadge(order.status ?? ''),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    SvgPicture.asset(AppImages.homeAssistance, width: 18, height: 18),
                    const SizedBox(width: 6),
                    Text(order.categoryName ?? '', style: const TextStyle(fontSize: 14, color: Colors.black87, fontWeight: FontWeight.w500)),
                  ],
                ),
                const SizedBox(height: 8),
                const Row(
                  children: [
                    Text("Posted by You", style: TextStyle(fontSize: 14, color: Colors.black87)),
                    SizedBox(width: 4),
                    Icon(Icons.verified, color: Color(0xFF007AFF), size: 16),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    SvgPicture.asset(AppImages.location, width: 14, height: 14, colorFilter: const ColorFilter.mode(Color(0xFFFF3B30), BlendMode.srcIn)),
                    const SizedBox(width: 6),
                    Text(order.address == 'San Francisco CA' ? AppStrings.sanFranciscoCA.tr : (order.address ?? ''), style: const TextStyle(fontSize: 14, color: Colors.black87)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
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
                          SvgPicture.asset(AppImages.calendar, width: 14, height: 14, colorFilter: const ColorFilter.mode(Color(0xFF6CA34D), BlendMode.srcIn)),
                          const SizedBox(width: 4),
                          Text(_formatDate(order.workingDate), style: const TextStyle(fontSize: 13, color: Colors.black87)),
                          const SizedBox(width: 12),
                          SvgPicture.asset(AppImages.time, width: 14, height: 14, colorFilter: const ColorFilter.mode(Color(0xFF6CA34D), BlendMode.srcIn)),
                          const SizedBox(width: 4),
                          Text(order.workingStartTime ?? '', style: const TextStyle(fontSize: 13, color: Colors.black87)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => _navigateToProfile(order),
                      child: Row(
                        children: [
                          ClipOval(
                            child: Image.asset(AppImages.alexSmith, width: 20, height: 20, fit: BoxFit.cover),
                          ),
                          const SizedBox(width: 8),
                          Text(order.providerName ?? AppStrings.alexSmith.tr, style: const TextStyle(fontSize: 14, color: Colors.black87, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => Get.to(() => OrderDetailView(order: order)),
                child: Text(_formatAmount(order.amount), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
              ),
            ],
          ),
          _buildCountdownSection(order),
          const SizedBox(height: 16),
          if (order.status == 'CONFIRM')
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _showCancelOrderDialog(context, order),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), side: const BorderSide(color: Colors.redAccent), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: const Text("Cancel", style: TextStyle(color: Colors.redAccent, fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _showProposeNewTimeSheet(context, order),
                    style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), backgroundColor: const Color(0xFF6CA34D), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                    child: const Text("Propose new time", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Get.to(() => const PaymentView(), arguments: order),
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), backgroundColor: const Color(0xFF6CA34D), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                child: Text(AppStrings.pay.tr, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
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
                      child: Text(order.title ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black)),
                    ),
                    const SizedBox(width: 8),
                    _buildStatusBadge('COMPLETED'),
                    _buildReportMenu(context, order),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    SvgPicture.asset(AppImages.homeAssistance, width: 18, height: 18),
                    const SizedBox(width: 6),
                    Text(order.categoryName ?? '', style: const TextStyle(fontSize: 14, color: Colors.black87, fontWeight: FontWeight.w500)),
                  ],
                ),
                const SizedBox(height: 8),
                const Row(
                  children: [
                    Text("Posted by You", style: TextStyle(fontSize: 14, color: Colors.black87)),
                    SizedBox(width: 4),
                    Icon(Icons.verified, color: Color(0xFF007AFF), size: 16),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    SvgPicture.asset(AppImages.location, width: 14, height: 14, colorFilter: const ColorFilter.mode(Color(0xFFFF3B30), BlendMode.srcIn)),
                    const SizedBox(width: 6),
                    Text(order.address == 'San Francisco CA' ? AppStrings.sanFranciscoCA.tr : (order.address ?? ''), style: const TextStyle(fontSize: 14, color: Colors.black87)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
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
                          SvgPicture.asset(AppImages.calendar, width: 14, height: 14, colorFilter: const ColorFilter.mode(Color(0xFF6CA34D), BlendMode.srcIn)),
                          const SizedBox(width: 4),
                          Text(_formatDate(order.workingDate), style: const TextStyle(fontSize: 13, color: Colors.black87)),
                          const SizedBox(width: 12),
                          SvgPicture.asset(AppImages.time, width: 14, height: 14, colorFilter: const ColorFilter.mode(Color(0xFF6CA34D), BlendMode.srcIn)),
                          const SizedBox(width: 4),
                          Text(order.workingStartTime ?? '', style: const TextStyle(fontSize: 13, color: Colors.black87)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => _navigateToProfile(order),
                      child: Row(
                        children: [
                          ClipOval(
                            child: Image.asset(AppImages.alexSmith, width: 20, height: 20, fit: BoxFit.cover),
                          ),
                          const SizedBox(width: 8),
                          Text(order.providerName ?? AppStrings.alexSmith.tr, style: const TextStyle(fontSize: 14, color: Colors.black87, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => Get.to(() => OrderDetailView(order: order)),
                child: Text(_formatAmount(order.amount), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Get.to(() => ReviewView(orderId: order.id)),
              style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), backgroundColor: const Color(0xFF6CA34D), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
              child: Text(AppStrings.giveAFeedback.tr, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(100)),
      child: Text(label, style: TextStyle(color: text, fontWeight: FontWeight.w600, fontSize: 12)),
    );
  }
}
