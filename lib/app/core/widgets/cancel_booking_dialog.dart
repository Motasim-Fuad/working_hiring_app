import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../data/models/order_model.dart';
import '../../data/repositories/order_repository.dart';
import '../../service/cancellation_policy.dart';
import '../constants/app_colors.dart';

/// What the user confirmed in [showCancelBookingDialog].
class CancelDecision {
  final String reason;
  const CancelDecision(this.reason);
}

/// Shows the cancellation terms and the EXACT outcome
/// (amount paid / cancellation fee / refund) before the user confirms.
///
/// Returns `null` when the user backs out. Cancellation needs no approval from
/// the other side – once confirmed the caller cancels immediately.
Future<CancelDecision?> showCancelBookingDialog(
  OrderModel order, {
  required bool asProvider,
}) {
  return Get.dialog<CancelDecision>(
    _CancelBookingDialog(order: order, asProvider: asProvider),
    barrierDismissible: false,
  );
}

String _money(double v) => '\$${v.toStringAsFixed(2)}';

class _CancelBookingDialog extends StatefulWidget {
  final OrderModel order;
  final bool asProvider;
  const _CancelBookingDialog({required this.order, required this.asProvider});

  @override
  State<_CancelBookingDialog> createState() => _CancelBookingDialogState();
}

class _CancelBookingDialogState extends State<_CancelBookingDialog> {
  final TextEditingController _reason = TextEditingController();
  late final Future<CancellationBreakdown> _future;
  bool _acknowledged = false;

  @override
  void initState() {
    super.initState();
    _future = Get.isRegistered<OrderRepository>()
        ? Get.find<OrderRepository>()
            .getCancelPreview(widget.order, asProvider: widget.asProvider)
        : Future.value(CancellationPolicy.estimate(widget.order,
            byProvider: widget.asProvider));
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Widget _row(String label, String value, {bool bold = false, Color? color}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(
                    fontSize: 14.sp,
                    color: AppColors.textSecondary,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
          ),
          Text(value,
              style: TextStyle(
                  fontSize: bold ? 16.sp : 14.sp,
                  fontWeight: bold ? FontWeight.bold : FontWeight.w600,
                  color: color ?? AppColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _breakdown(CancellationBreakdown b) {
    final children = <Widget>[];

    // Policy terms (the one agreed for this booking).
    children.add(Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: const Color(0xFFFFECB3)),
      ),
      child: Text(b.policyText.tr,
          style: TextStyle(fontSize: 12.sp, color: const Color(0xFF795548))),
    ));
    children.add(SizedBox(height: 14.h));

    if (widget.asProvider) {
      children.add(Container(
        width: double.infinity,
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(color: Colors.red.shade100),
        ),
        child: Text(
          'Cancelling cancels the booking immediately. The client gets a full refund including all platform/service fees, and this counts as 1 strike on your record.'
              .tr,
          style: TextStyle(
              fontSize: 13.sp, color: Colors.red.shade800, height: 1.4),
        ),
      ));
      children.add(SizedBox(height: 12.h));
      if (!b.nothingPaid) {
        children.add(_row('Client refund (full)'.tr, _money(b.refundAmount),
            bold: true, color: AppColors.primary));
      }
    } else if (b.nothingPaid) {
      children.add(Text(
        'You have not paid yet, so nothing will be charged or refunded.'.tr,
        style: TextStyle(fontSize: 14.sp, color: AppColors.textSecondary),
      ));
    } else {
      children.add(_row('Amount paid'.tr, _money(b.amountPaid)));
      children.add(_row(
          'Cancellation fee'.tr,
          b.cancellationFee > 0
              ? '- ${_money(b.cancellationFee)}'
              : _money(0),
          color: b.cancellationFee > 0 ? Colors.red.shade700 : null));
      children.add(Divider(height: 16.h));
      children.add(_row(
          (b.isHoldRelease ? 'Payment hold released' : 'Amount to be refunded')
              .tr,
          _money(b.refundAmount),
          bold: true,
          color: AppColors.primary));
    }

    if (!b.nothingPaid) {
      children.add(SizedBox(height: 8.h));
      children.add(Text(
        (b.isHoldRelease
                ? 'Your card was only authorised, so the hold is released.'
                : 'The refund goes back to your original payment method.')
            .tr,
        style: TextStyle(fontSize: 12.sp, color: AppColors.textSecondary),
      ));
      if (b.isEstimate) {
        children.add(SizedBox(height: 4.h));
        children.add(Text(
          'Final amount is confirmed by the payment provider.'.tr,
          style: TextStyle(
              fontSize: 12.sp,
              color: AppColors.textSecondary,
              fontStyle: FontStyle.italic),
        ));
      }
    }

    children.add(SizedBox(height: 16.h));
    children.add(TextField(
      controller: _reason,
      maxLines: 3,
      decoration: InputDecoration(
        hintText: (widget.asProvider
                ? 'Please write your reason here...'
                : 'Reason for cancellation')
            .tr,
        hintStyle: TextStyle(color: Colors.grey, fontSize: 14.sp),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
      ),
    ));

    if (widget.asProvider) {
      children.add(SizedBox(height: 12.h));
      children.add(Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 24.h,
            width: 24.w,
            child: Checkbox(
              value: _acknowledged,
              activeColor: Colors.redAccent,
              onChanged: (v) => setState(() => _acknowledged = v ?? false),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              'I acknowledge that canceling this job will result in 1 strike.'
                  .tr,
              style: TextStyle(
                  fontSize: 13.sp,
                  color: AppColors.textSecondary,
                  height: 1.4),
            ),
          ),
        ],
      ));
    }
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }

  void _confirm() {
    final reason = _reason.text.trim();
    if (widget.asProvider) {
      if (reason.isEmpty) {
        Get.snackbar('Error'.tr, 'Please provide a reason'.tr,
            backgroundColor: Colors.redAccent,
            colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM);
        return;
      }
      if (!_acknowledged) {
        Get.snackbar('Error'.tr, 'Please check the acknowledgment box'.tr,
            backgroundColor: Colors.redAccent,
            colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM);
        return;
      }
    }
    Get.back(
        result: CancelDecision(
            reason.isEmpty ? 'Cancelled by user' : reason));
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 22.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cancel Booking'.tr,
                style: TextStyle(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.redAccent)),
            SizedBox(height: 14.h),
            FutureBuilder<CancellationBreakdown>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return Padding(
                    padding: EdgeInsets.symmetric(vertical: 28.h),
                    child: const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.primary)),
                  );
                }
                final b = snap.data ??
                    CancellationPolicy.estimate(widget.order,
                        byProvider: widget.asProvider);
                return _breakdown(b);
              },
            ),
            SizedBox(height: 20.h),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Get.back(),
                    child: Text('Back'.tr,
                        style: TextStyle(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _confirm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      elevation: 0,
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r)),
                    ),
                    child: Text('Confirm Cancellation'.tr,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
