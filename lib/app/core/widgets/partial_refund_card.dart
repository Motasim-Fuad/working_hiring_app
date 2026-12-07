import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../data/models/order_model.dart';
import '../../data/models/refund_model.dart';
import '../constants/app_colors.dart';
import 'order_expiry_chip.dart';

/// Worker answer to a partial-refund request.
typedef WorkerRefundResponder = Future<void> Function(
  String action, {
  double? amount,
  String? message,
});

/// Client answer to a worker's counter-proposal (accept | decline).
typedef ClientRefundResponder = Future<void> Function(String action);

/// Case card for a customer-requested partial refund.
///
/// * Completion status of the job is NOT touched – this card only shows the
///   refund case ("Job completed · Refund case: waiting for worker").
/// * Worker: approve / propose another amount / dispute.
/// * Client: accept or reject the worker's counter-proposal.
/// * Silence never auto-approves – after the 48h window the case goes to admin.
class PartialRefundCard extends StatelessWidget {
  final OrderModel order;
  final PartialRefundCase refundCase;
  final bool isProvider;
  final WorkerRefundResponder? onWorkerRespond;
  final ClientRefundResponder? onClientRespond;

  const PartialRefundCard({
    super.key,
    required this.order,
    required this.refundCase,
    required this.isProvider,
    this.onWorkerRespond,
    this.onClientRespond,
  });

  String _money(double? v) => v == null ? '-' : '\$${v.toStringAsFixed(2)}';

  String _statusText() {
    final c = refundCase;
    if (c.isApproved) return 'Approved — refund is being processed'.tr;
    if (c.isRejected) return 'Closed — no refund'.tr;
    if (c.inAdminReview || c.deadlinePassed) {
      return 'Under admin review'.tr;
    }
    if (c.awaitingClient) {
      return (isProvider ? 'Waiting for the client to accept your amount' : 'Worker proposed another amount')
          .tr;
    }
    return (isProvider ? 'Waiting for your response' : 'Waiting for the worker')
        .tr;
  }

  String _nextStep() {
    final c = refundCase;
    if (c.isApproved) {
      return 'Next: the refund shows up under your refund status.'.tr;
    }
    if (c.isRejected) return 'Next: none. You can contact support if you disagree.'.tr;
    if (c.inAdminReview || c.deadlinePassed) {
      return (isProvider
              ? 'Next: an admin will review both sides. The disputed part of your earnings is on hold meanwhile.'
              : 'Next: an admin will review both sides and decide. You will be notified.')
          .tr;
    }
    if (c.awaitingClient) {
      return (isProvider
              ? 'Next: the client accepts or rejects. If rejected, an admin steps in.'
              : 'Next: accept the proposal or reject it (an admin will then review).')
          .tr;
    }
    return (isProvider
            ? 'Next: approve, propose another amount, or dispute within 48 hours. No response sends it to an admin.'
            : 'Next: the worker has 48 hours to respond. If they do not, an admin reviews it.')
        .tr;
  }

  Color get _accent {
    final c = refundCase;
    if (c.isApproved) return const Color(0xFF28A745);
    if (c.isRejected) return Colors.grey.shade700;
    if (c.inAdminReview || c.deadlinePassed) return const Color(0xFF6A4FB3);
    return const Color(0xFFB26A00);
  }

  @override
  Widget build(BuildContext context) {
    final c = refundCase;
    final accent = _accent;
    final deadline = c.respondBy;
    final showDeadline = deadline != null && c.awaitingWorker && !c.deadlinePassed;
    final DateTime? shownDeadline = showDeadline ? deadline : null;

    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(top: 12.h),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.request_quote_outlined, size: 18.sp, color: accent),
              SizedBox(width: 8.w),
              Expanded(
                child: Text('Partial refund request'.tr,
                    style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary)),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          // Job status and refund status are shown separately.
          _line('Job status'.tr, order.effectiveStatus == 'COMPLETED'
              ? 'Completed'.tr
              : order.effectiveStatus),
          _line('Refund case'.tr, _statusText(), bold: true, color: accent),
          _line('Requested amount'.tr, _money(c.requestedAmount)),
          if (c.proposedAmount != null)
            _line('Worker proposed'.tr, _money(c.proposedAmount)),
          if (c.settledAmount != null && c.isApproved)
            _line('Approved amount'.tr, _money(c.settledAmount)),
          if ((c.reason ?? '').trim().isNotEmpty) ...[
            SizedBox(height: 6.h),
            Text('${'Reason'.tr}: ${c.reason}',
                style: TextStyle(fontSize: 13.sp, color: AppColors.textPrimary)),
          ],
          if ((c.workerMessage ?? '').trim().isNotEmpty) ...[
            SizedBox(height: 4.h),
            Text('${'Worker message'.tr}: ${c.workerMessage}',
                style:
                    TextStyle(fontSize: 13.sp, color: AppColors.textSecondary)),
          ],
          if (c.photos.isNotEmpty) ...[
            SizedBox(height: 10.h),
            SizedBox(
              height: 64.w,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: c.photos.length,
                separatorBuilder: (_, __) => SizedBox(width: 8.w),
                itemBuilder: (_, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(8.r),
                  child: Image.network(c.photos[i],
                      width: 64.w,
                      height: 64.w,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                            width: 64.w,
                            height: 64.w,
                            color: Colors.grey.shade200,
                            child: const Icon(Icons.broken_image),
                          )),
                ),
              ),
            ),
          ],
          if (shownDeadline != null) ...[
            OrderExpiryChip(
              deadline: shownDeadline,
              label: isProvider
                  ? 'Respond within'
                  : 'Worker must respond within',
            ),
            Padding(
              padding: EdgeInsets.only(top: 4.h),
              child: Text(
                '${'Response deadline'.tr}: ${DateFormat('d MMM, h:mm a').format(shownDeadline)}',
                style: TextStyle(fontSize: 11.5.sp, color: AppColors.textSecondary),
              ),
            ),
          ],
          SizedBox(height: 10.h),
          Text(_nextStep(),
              style: TextStyle(
                  fontSize: 12.sp,
                  color: AppColors.textSecondary,
                  height: 1.4)),
          ..._actions(context),
        ],
      ),
    );
  }

  Widget _line(String k, String v, {bool bold = false, Color? color}) {
    return Padding(
      padding: EdgeInsets.only(top: 4.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
              flex: 4,
              child: Text(k,
                  style: TextStyle(
                      fontSize: 13.sp, color: AppColors.textSecondary))),
          Expanded(
              flex: 6,
              child: Text(v,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: bold ? FontWeight.bold : FontWeight.w600,
                      color: color ?? AppColors.textPrimary))),
        ],
      ),
    );
  }

  List<Widget> _actions(BuildContext context) {
    final c = refundCase;
    if (isProvider && c.awaitingWorker && !c.deadlinePassed &&
        onWorkerRespond != null) {
      return [
        SizedBox(height: 12.h),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => _confirmApprove(),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                elevation: 0,
                padding: EdgeInsets.symmetric(vertical: 12.h)),
            child: Text(
                '${'Approve'.tr} ${_money(c.requestedAmount)}',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ),
        SizedBox(height: 8.h),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _propose(),
                child: Text('Propose other amount'.tr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.primary)),
              ),
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: OutlinedButton(
                onPressed: () => _dispute(),
                style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.redAccent)),
                child: Text('Dispute'.tr,
                    style: const TextStyle(color: Colors.redAccent)),
              ),
            ),
          ],
        ),
      ];
    }
    if (!isProvider && c.awaitingClient && onClientRespond != null) {
      return [
        SizedBox(height: 12.h),
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: () => onClientRespond!('accept'),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    elevation: 0,
                    padding: EdgeInsets.symmetric(vertical: 12.h)),
                child: Text(
                    '${'Accept'.tr} ${_money(c.proposedAmount)}',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: OutlinedButton(
                onPressed: () => onClientRespond!('decline'),
                style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.redAccent),
                    padding: EdgeInsets.symmetric(vertical: 12.h)),
                child: Text('Reject'.tr,
                    style: const TextStyle(color: Colors.redAccent)),
              ),
            ),
          ],
        ),
      ];
    }
    return const [];
  }

  void _confirmApprove() {
    final c = refundCase;
    Get.dialog(AlertDialog(
      title: Text('Approve refund'.tr),
      content: Text(
          'The client will be refunded @amount automatically.'
              .trParams({'amount': _money(c.requestedAmount)})),
      actions: [
        TextButton(onPressed: () => Get.back(), child: Text('Back'.tr)),
        ElevatedButton(
          onPressed: () {
            Get.back();
            onWorkerRespond?.call('approve');
          },
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          child: Text('Approve'.tr, style: const TextStyle(color: Colors.white)),
        ),
      ],
    ));
  }

  void _propose() {
    final c = refundCase;
    final amountCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    final max = c.requestedAmount;
    Get.dialog(AlertDialog(
      title: Text('Propose other amount'.tr),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountCtrl,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                  prefixText: r'$ ',
                  labelText: 'Amount'.tr,
                  border: const OutlineInputBorder()),
            ),
            SizedBox(height: 12.h),
            TextField(
              controller: msgCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                  hintText: 'Explain your proposal...'.tr,
                  border: const OutlineInputBorder()),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: Text('Back'.tr)),
        ElevatedButton(
          onPressed: () {
            final v = double.tryParse(amountCtrl.text.trim());
            if (v == null || v <= 0 || (max != null && v >= max)) {
              Get.snackbar('Error'.tr,
                  'Enter an amount greater than 0 and below the requested amount.'.tr,
                  backgroundColor: Colors.red.shade100);
              return;
            }
            Get.back();
            onWorkerRespond?.call('propose',
                amount: v, message: msgCtrl.text.trim());
          },
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          child: Text('Send'.tr, style: const TextStyle(color: Colors.white)),
        ),
      ],
    ));
  }

  void _dispute() {
    final msgCtrl = TextEditingController();
    Get.dialog(AlertDialog(
      title: Text('Dispute refund request'.tr),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              'An admin will review the case. The disputed part of your unpaid earnings is held until it is decided.'
                  .tr,
              style: TextStyle(fontSize: 13.sp)),
          SizedBox(height: 12.h),
          TextField(
            controller: msgCtrl,
            maxLines: 4,
            decoration: InputDecoration(
                hintText: 'Why do you dispute this request?'.tr,
                border: const OutlineInputBorder()),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: Text('Back'.tr)),
        ElevatedButton(
          onPressed: () {
            if (msgCtrl.text.trim().isEmpty) {
              Get.snackbar('Error'.tr, 'Please provide a reason'.tr,
                  backgroundColor: Colors.red.shade100);
              return;
            }
            Get.back();
            onWorkerRespond?.call('dispute', message: msgCtrl.text.trim());
          },
          style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
          child: Text('Dispute'.tr, style: const TextStyle(color: Colors.white)),
        ),
      ],
    ));
  }
}
