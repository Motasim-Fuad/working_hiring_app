import '../data/models/order_model.dart';

/// Exact dollar outcome of cancelling a booking.
///
/// The backend (`cancel-preview/`) is the source of truth. If that endpoint is
/// unavailable, [CancellationPolicy.estimate] applies the app's published
/// policy locally so the user still sees the numbers BEFORE confirming.
class CancellationBreakdown {
  final double amountPaid;
  final double cancellationFee;
  final double refundAmount;
  final String policyText;

  /// True when computed locally (final amount is confirmed by the payment
  /// provider).
  final bool isEstimate;

  /// True when the payment was only authorised (hold) – the hold is released
  /// instead of a refund being issued.
  final bool isHoldRelease;

  /// Worker-initiated cancellation → full refund incl. platform fees.
  final bool byProvider;

  const CancellationBreakdown({
    required this.amountPaid,
    required this.cancellationFee,
    required this.refundAmount,
    required this.policyText,
    this.isEstimate = false,
    this.isHoldRelease = false,
    this.byProvider = false,
  });

  bool get nothingPaid => amountPaid <= 0;

  static CancellationBreakdown? fromJson(
    Map<String, dynamic> json, {
    String? fallbackPolicy,
  }) {
    double? n(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString());
    }

    final paid = n(json['amount_paid'] ?? json['paid_amount']);
    final fee = n(json['cancellation_fee'] ?? json['fee']);
    final refund = n(json['refund_amount'] ?? json['refund']);
    if (paid == null && fee == null && refund == null) return null;
    final p = paid ?? ((refund ?? 0) + (fee ?? 0));
    final f = fee ?? (p - (refund ?? p));
    final r = refund ?? (p - f);
    final policy = json['policy'] ?? json['cancellation_policy'];
    String? policyText;
    if (policy is Map) {
      policyText = (policy['text'] ?? policy['description'])?.toString();
    } else {
      policyText = policy?.toString();
    }
    return CancellationBreakdown(
      amountPaid: p,
      cancellationFee: f < 0 ? 0 : f,
      refundAmount: r < 0 ? 0 : r,
      policyText: (policyText ?? fallbackPolicy ?? CancellationPolicy.text),
      isHoldRelease: json['is_hold_release'] == true,
      byProvider: json['by_provider'] == true,
    );
  }
}

class CancellationPolicy {
  CancellationPolicy._();

  /// Policy shown before payment and in the booking details. Kept identical
  /// to the wording already used in chat so users see ONE policy.
  static const String text =
      'Cancellation Policy: Full refund if cancelled 24h before job start; 50% refund after 24h.';

  /// Time after which the 50% rule applies (hours before job start).
  static const int fullRefundHours = 24;

  /// Fee percentage once inside the [fullRefundHours] window.
  static const double lateFeeRate = 0.5;

  /// Minimum lead time (minutes) a booking needs so that the worker can reply
  /// (same-day: 30 min), the client can pay and the worker can arrive.
  static const int sameDayResponseMinutes = 30;
  static const int paymentBufferMinutes = 30;
  static const int arrivalBufferMinutes = 30;
  static const int advanceResponseHours = 12;

  /// Local estimate of the cancellation outcome.
  static CancellationBreakdown estimate(
    OrderModel order, {
    required bool byProvider,
  }) {
    final policyText = order.cancellationPolicy ?? text;
    final paid = order.isPaid
        ? (order.amountPaid ?? order.amount ?? 0).toDouble()
        : 0.0;

    if (paid <= 0) {
      return CancellationBreakdown(
        amountPaid: 0,
        cancellationFee: 0,
        refundAmount: 0,
        policyText: policyText,
        isEstimate: true,
        byProvider: byProvider,
      );
    }

    // Worker cancels → client always gets everything back, platform/service
    // fee included. No cancellation fee.
    if (byProvider) {
      return CancellationBreakdown(
        amountPaid: paid,
        cancellationFee: 0,
        refundAmount: paid,
        policyText: policyText,
        isEstimate: true,
        byProvider: true,
      );
    }

    final start = order.startDateTime;
    final hoursLeft = start == null
        ? null
        : start.difference(DateTime.now()).inMinutes / 60.0;
    final isFull = hoursLeft != null && hoursLeft >= fullRefundHours;
    final fee = isFull ? 0.0 : _round2(paid * lateFeeRate);
    return CancellationBreakdown(
      amountPaid: paid,
      cancellationFee: fee,
      refundAmount: _round2(paid - fee),
      policyText: policyText,
      isEstimate: true,
    );
  }

  static double _round2(double v) => (v * 100).roundToDouble() / 100;

  /// Earliest start a new booking may have: leaves time for the worker to
  /// answer, the client to pay and the worker to arrive.
  static Duration minimumLeadTime({required bool sameDay}) => Duration(
        minutes: (sameDay
                ? sameDayResponseMinutes
                : advanceResponseHours * 60) +
            paymentBufferMinutes +
            arrivalBufferMinutes,
      );
}
