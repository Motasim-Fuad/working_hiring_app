import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../data/models/order_model.dart';
import '../../../../service/reviewed_orders.dart';
import '../../../i_need_help/order/views/review_view.dart';
import '../controllers/my_job_controller.dart';

class MyJobCard extends StatelessWidget {
  final OrderModel job;
  final VoidCallback onTap;
  final VoidCallback? onStartWork;
  final VoidCallback? onCompleteWork;
  final VoidCallback? onCancel;
  final VoidCallback? onProposeTime;
  final String status;

  const MyJobCard({
    super.key,
    required this.job,
    required this.onTap,
    this.onStartWork,
    this.onCompleteWork,
    this.onCancel,
    this.onProposeTime,
    required this.status,
  });

  Color _getStatusColor() {
    switch (status) {
      case 'ACCEPT':
      case 'CONFIRM':
        return const Color(0xFFF3E5F5);
      case 'IN_PROGRESS':
        return const Color(0xFFFFF3E0);
      case 'COMPLETED':
        return const Color(0xFFE8F5E9);
      default:
        return const Color(0xFFFFF3E0);
    }
  }

  Color _getStatusTextColor() {
    switch (status) {
      case 'ACCEPT':
      case 'CONFIRM':
        return const Color(0xFF8E24AA);
      case 'IN_PROGRESS':
        return const Color(0xFFE65100);
      case 'COMPLETED':
        return const Color(0xFF4CAF50);
      default:
        return const Color(0xFFF57C00);
    }
  }

  String _getStatusText() {
    switch (status) {
      case 'ACCEPT':
      case 'CONFIRM':
        return AppStrings.confirmed.tr;
      case 'IN_PROGRESS':
        return "In Progress";
      case 'COMPLETED':
        return AppStrings.completed.tr;
      default:
        return AppStrings.pending.tr;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20),
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        job.title ?? '',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(color: _getStatusColor(), borderRadius: BorderRadius.circular(20)),
                      child: Text(_getStatusText(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _getStatusTextColor())),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.people_outline, size: 18, color: AppColors.textSecondary),
                    const SizedBox(width: 8),
                    Text(job.categoryName ?? '', style: const TextStyle(fontSize: 14, color: AppColors.textPrimary)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(AppStrings.postedBy.tr, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                    const SizedBox(width: 4),
                    // ✅ Show the real customer name when the backend provides it.
                    // The provider orders API currently returns only the customer
                    // id (e.g. "customer": 47) and no name, so we fall back to a
                    // neutral label instead of a hard-coded fake name ("Nicolas").
                    Text(
                      _customerLabel(),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.verified, color: Colors.blue, size: 16),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text("${AppStrings.distance.tr} ", style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                    Text('1.8 km', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.location_on, size: 18, color: Colors.pinkAccent),
                            const SizedBox(width: 8),
                            Text(job.address ?? '', style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today_outlined, size: 16, color: Color(0xFF6CA34D)),
                            const SizedBox(width: 8),
                            Text(job.workingDate ?? '', style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
                            const SizedBox(width: 12),
                            const Icon(Icons.access_time, size: 16, color: Color(0xFF6CA34D)),
                            const SizedBox(width: 6),
                            Text(job.workingStartTime ?? '', style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
                          ],
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: Text(
                        '\$${(job.amount ?? 0).toStringAsFixed(0)}',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                    ),
                  ],
                ),
                if (status == 'PENDING' && onCancel != null) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: onCancel ?? () {},
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: const BorderSide(color: Colors.redAccent),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text("Cancel", style: TextStyle(color: Colors.redAccent, fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      if (onProposeTime != null) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: onProposeTime,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              backgroundColor: const Color(0xFF6CA34D),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 0,
                            ),
                            child: const Text("Propose new time", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
                if (status == 'ACCEPT' || status == 'CONFIRM') ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (onCancel != null)
                        Expanded(
                          child: OutlinedButton(
                            onPressed: onCancel,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              side: const BorderSide(color: Colors.redAccent),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text("Cancel", style: TextStyle(color: Colors.redAccent, fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      if (onStartWork != null) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: onStartWork,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              backgroundColor: const Color(0xFF6CA34D),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 0,
                            ),
                            child: const Text("Start Work", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (onProposeTime != null) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: onProposeTime,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: const BorderSide(color: Color(0xFF6CA34D)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text("Propose new time", style: TextStyle(color: Color(0xFF6CA34D), fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ],
                if (status == 'IN_PROGRESS' && onCompleteWork != null) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: onCompleteWork,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        backgroundColor: const Color(0xFF6CA34D),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: const Text("Complete Work", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
                if (status == 'COMPLETED') ...[
                  const SizedBox(height: 16),
                  _buildFeedbackButton(),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _customerLabel() {
    final name = job.customerName;
    if (name != null && name.trim().isNotEmpty) return name;
    return 'Customer';
  }

  // ✅ One-shot feedback: once this order has been reviewed (tracked in
  // ReviewedOrders, persisted to storage + confirmed by the backend's
  // "already submitted" reply), show a disabled confirmation instead of the
  // button. After returning from the review screen we reload the job list so
  // the state updates immediately.
  Widget _buildFeedbackButton() {
    if (ReviewedOrders.has(job.id)) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F0F0),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, color: Color(0xFF6CA34D), size: 18),
            SizedBox(width: 8),
            Text(
              "Feedback submitted",
              style: TextStyle(color: Color(0xFF6CA34D), fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () async {
          await Get.to(() => ReviewView(orderId: job.id));
          // Refresh so the button flips to "submitted" right away.
          if (Get.isRegistered<MyJobController>()) {
            Get.find<MyJobController>().loadJobs();
          }
        },
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 12),
          backgroundColor: const Color(0xFF6CA34D),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
        child: Text(AppStrings.giveAFeedback.tr, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }
}