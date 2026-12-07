import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../data/models/order_model.dart';
import '../../data/models/refund_model.dart';
import '../constants/app_colors.dart';

/// Shows the refund of a CANCELLED booking – kept separate from the booking
/// status ("Booking cancelled — refund processing").
///
/// Shows: refund amount, original payment method, expected processing time and
/// status (Processing / Processed / Failed—needs attention). The status is the
/// payment provider's confirmed result as relayed by the backend.
class RefundStatusCard extends StatelessWidget {
  final OrderModel order;

  /// Called for "Contact support" when the refund failed / is stuck.
  final VoidCallback? onNeedsAttention;

  const RefundStatusCard({
    super.key,
    required this.order,
    this.onNeedsAttention,
  });

  @override
  Widget build(BuildContext context) {
    final refund = order.effectiveRefund;
    // A cancelled order with nothing paid has no refund to show.
    if (refund == null) {
      if (order.isCancelled && order.isPaid) {
        return _shell(
          color: const Color(0xFFFFF4E5),
          border: const Color(0xFFFFD699),
          icon: Icons.hourglass_top,
          iconColor: const Color(0xFFB26A00),
          title: 'Booking cancelled — refund processing'.tr,
          children: [
            Text('We are starting your refund. You will see its status here.'.tr,
                style: TextStyle(
                    fontSize: 13.sp, color: AppColors.textSecondary)),
          ],
        );
      }
      return const SizedBox.shrink();
    }

    final state = refund.state;
    final amount = refund.amount ?? order.amountPaid ?? order.amount;
    final method = (refund.method ?? '').trim().isNotEmpty
        ? refund.method!
        : 'Original payment method'.tr;
    final days = refund.expectedDays;

    late final String title;
    late final String statusLabel;
    late final Color color;
    late final Color border;
    late final Color fg;
    late final IconData icon;
    switch (state) {
      case RefundState.processed:
        title = refund.isHoldRelease
            ? 'Booking cancelled — payment hold released'.tr
            : 'Booking cancelled — refund processed'.tr;
        statusLabel = 'Processed'.tr;
        color = const Color(0xFFE8FCEC);
        border = const Color(0xFFB7E4C0);
        fg = const Color(0xFF28A745);
        icon = Icons.check_circle;
        break;
      case RefundState.failed:
        title = 'Booking cancelled — refund failed'.tr;
        statusLabel = 'Failed — needs attention'.tr;
        color = const Color(0xFFFFE5E5);
        border = const Color(0xFFFFB3B0);
        fg = const Color(0xFFFF3B30);
        icon = Icons.error_outline;
        break;
      default:
        title = 'Booking cancelled — refund processing'.tr;
        statusLabel = 'Processing'.tr;
        color = const Color(0xFFFFF4E5);
        border = const Color(0xFFFFD699);
        fg = const Color(0xFFB26A00);
        icon = Icons.hourglass_top;
    }

    return _shell(
      color: color,
      border: border,
      icon: icon,
      iconColor: fg,
      title: title,
      children: [
        if (amount != null) _kv('Refund amount'.tr, '\$${amount.toStringAsFixed(2)}'),
        _kv('Refund to'.tr, method),
        if (state == RefundState.processing)
          _kv(
              'Expected processing time'.tr,
              days != null
                  ? 'Usually @days business days'
                      .trParams({'days': '$days'})
                  : 'Usually 5–10 business days'.tr),
        _kv('Refund status'.tr, statusLabel, valueColor: fg, bold: true),
        if (state == RefundState.failed) ...[
          SizedBox(height: 8.h),
          Text(
            (refund.failureReason ?? '').trim().isNotEmpty
                ? refund.failureReason!
                : 'We could not complete this refund. Our team has been alerted and will resolve it.'
                    .tr,
            style: TextStyle(fontSize: 12.5.sp, color: Colors.red.shade800),
          ),
          if (onNeedsAttention != null) ...[
            SizedBox(height: 10.h),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onNeedsAttention,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: fg),
                  padding: EdgeInsets.symmetric(vertical: 10.h),
                ),
                child: Text('Contact support about this refund'.tr,
                    style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _kv(String k, String v, {Color? valueColor, bool bold = false}) {
    return Padding(
      padding: EdgeInsets.only(top: 6.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(k,
                style: TextStyle(
                    fontSize: 13.sp, color: AppColors.textSecondary)),
          ),
          Expanded(
            flex: 6,
            child: Text(v,
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: bold ? FontWeight.bold : FontWeight.w600,
                    color: valueColor ?? AppColors.textPrimary)),
          ),
        ],
      ),
    );
  }

  Widget _shell({
    required Color color,
    required Color border,
    required IconData icon,
    required Color iconColor,
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(top: 12.h),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18.sp, color: iconColor),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(title,
                    style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary)),
              ),
            ],
          ),
          ...children,
        ],
      ),
    );
  }
}
