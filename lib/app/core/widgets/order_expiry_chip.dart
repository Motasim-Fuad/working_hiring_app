import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

/// Formats a remaining duration like "11h 20m", "45m" or "<1m".
String formatRemaining(Duration d) {
  if (d.isNegative) return '0m';
  if (d.inDays >= 1) {
    final h = d.inHours % 24;
    return '${d.inDays}d ${h}h';
  }
  if (d.inHours >= 1) return '${d.inHours}h ${d.inMinutes % 60}m';
  if (d.inMinutes >= 1) return '${d.inMinutes}m';
  return '<1m';
}

/// Live countdown to a deadline, visible to both parties.
///
/// [label] is a translation key such as 'Worker must respond within' or
/// 'Pay within'. When the deadline has passed it switches to
/// 'Request expired' (the backend marks the order EXPIRED; this just keeps the
/// UI honest between refreshes).
class OrderExpiryChip extends StatefulWidget {
  final DateTime deadline;
  final String label;
  final EdgeInsetsGeometry? margin;

  const OrderExpiryChip({
    super.key,
    required this.deadline,
    this.label = 'Worker must respond within',
    this.margin,
  });

  @override
  State<OrderExpiryChip> createState() => _OrderExpiryChipState();
}

class _OrderExpiryChipState extends State<OrderExpiryChip> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.deadline.difference(DateTime.now());
    final expired = remaining.isNegative || remaining == Duration.zero;
    final urgent = !expired && remaining.inMinutes < 60;
    final Color fg = expired
        ? Colors.grey.shade700
        : urgent
            ? Colors.red.shade700
            : const Color(0xFFB26A00);
    final Color bg = expired
        ? Colors.grey.shade200
        : urgent
            ? Colors.red.shade50
            : const Color(0xFFFFF4E5);

    return Container(
      margin: widget.margin ?? EdgeInsets.only(top: 10.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8.r)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(expired ? Icons.timer_off_outlined : Icons.timer_outlined,
              size: 16.sp, color: fg),
          SizedBox(width: 6.w),
          Flexible(
            child: Text(
              expired
                  ? 'Request expired'.tr
                  : '${widget.label.tr}: ${formatRemaining(remaining)}',
              style: TextStyle(
                  fontSize: 12.5.sp, fontWeight: FontWeight.w600, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}
