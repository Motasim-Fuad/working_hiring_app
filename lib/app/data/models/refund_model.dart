/// Refund-related models.
///
/// Booking status and refund status are deliberately SEPARATE:
///   booking  → PENDING / ACCEPT / CONFIRM / IN_PROGRESS / COMPLETED /
///              CANCELLED / EXPIRED
///   refund   → processing / processed / failed   (RefundInfo)
///   partial refund negotiation → PartialRefundCase
///
/// The refund state is only ever taken from the backend (which in turn gets it
/// from the payment provider's confirmed result). The app NEVER marks a refund
/// "processed" just because a request was submitted.
library;

double? _num(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

DateTime? _date(dynamic v) {
  if (v == null) return null;
  final s = v.toString().trim();
  if (s.isEmpty) return null;
  return DateTime.tryParse(s)?.toLocal();
}

enum RefundState { none, processing, processed, failed }

class RefundInfo {
  /// Raw backend status (PROCESSING / PROCESSED / FAILED ...).
  final String? rawStatus;
  final double? amount;
  final String? method; // e.g. "Visa •••• 4242"
  final int? expectedDays; // business days
  final String? failureReason;
  final bool isHoldRelease; // payment was only authorized → hold released
  final DateTime? updatedAt;

  const RefundInfo({
    this.rawStatus,
    this.amount,
    this.method,
    this.expectedDays,
    this.failureReason,
    this.isHoldRelease = false,
    this.updatedAt,
  });

  RefundState get state {
    final s = (rawStatus ?? '').toUpperCase().trim();
    if (s.isEmpty) return RefundState.none;
    if (s == 'FAILED' ||
        s == 'FAIL' ||
        s == 'ERROR' ||
        s == 'NEEDS_ATTENTION' ||
        s == 'STUCK') {
      return RefundState.failed;
    }
    if (s == 'PROCESSED' ||
        s == 'COMPLETED' ||
        s == 'SUCCEEDED' ||
        s == 'SUCCESS' ||
        s == 'REFUNDED' ||
        s == 'RELEASED') {
      return RefundState.processed;
    }
    return RefundState.processing;
  }

  bool get hasRefund => state != RefundState.none;

  /// Parses refund info from an order JSON (nested `refund` map or flat keys).
  /// Returns null when the order carries no refund information at all.
  static RefundInfo? fromOrderJson(Map<String, dynamic> json) {
    final nested = json['refund'] is Map
        ? Map<String, dynamic>.from(json['refund'] as Map)
        : const <String, dynamic>{};
    String? pick(List<String> keys) {
      for (final k in keys) {
        final v = nested[k] ?? json[k];
        if (v != null && v.toString().trim().isNotEmpty) return v.toString();
      }
      return null;
    }

    // NOTE: a flat `status` key on the order is the BOOKING status and must
    // never be read as the refund status – only `refund.status` or
    // `refund_status` count.
    final raw = (nested['status'] ?? json['refund_status'])?.toString();
    final amount = _num(nested['amount'] ?? json['refund_amount']);
    if ((raw == null || raw.trim().isEmpty) && amount == null) return null;

    return RefundInfo(
      rawStatus: raw,
      amount: amount,
      method: pick(['refund_method', 'payment_method', 'method']),
      expectedDays: int.tryParse(
          pick(['refund_expected_days', 'expected_days', 'eta_days']) ?? ''),
      failureReason: pick(['refund_failure_reason', 'failure_reason']),
      isHoldRelease:
          (nested['is_hold_release'] ?? json['refund_is_hold_release']) == true,
      updatedAt: _date(nested['updated_at'] ?? json['refund_updated_at']),
    );
  }

  RefundInfo copyWith({String? rawStatus, double? amount}) => RefundInfo(
        rawStatus: rawStatus ?? this.rawStatus,
        amount: amount ?? this.amount,
        method: method,
        expectedDays: expectedDays,
        failureReason: failureReason,
        isHoldRelease: isHoldRelease,
        updatedAt: updatedAt,
      );
}

/// Customer-requested partial refund (incomplete work, poor service, ...).
/// Completely independent of cancellation and of the job's completion status.
class PartialRefundCase {
  final int id;
  final String? rawStatus;
  final double? requestedAmount;
  final double? proposedAmount; // worker's counter-proposal
  final double? settledAmount;
  final String? reason;
  final String? workerMessage;
  final List<String> photos;
  final DateTime? respondBy; // worker response deadline (48h)
  final DateTime? createdAt;
  final String? adminNote;

  const PartialRefundCase({
    required this.id,
    this.rawStatus,
    this.requestedAmount,
    this.proposedAmount,
    this.settledAmount,
    this.reason,
    this.workerMessage,
    this.photos = const [],
    this.respondBy,
    this.createdAt,
    this.adminNote,
  });

  String get status => (rawStatus ?? '').toUpperCase().trim();

  /// Waiting for the worker to approve / propose / dispute.
  bool get awaitingWorker =>
      status.isEmpty ||
      status == 'PENDING' ||
      status == 'REQUESTED' ||
      status == 'AWAITING_WORKER' ||
      status == 'PENDING_WORKER';

  /// Worker proposed another amount – the client has to accept or reject it.
  bool get awaitingClient =>
      status == 'PROPOSED' ||
      status == 'COUNTER' ||
      status == 'WORKER_PROPOSED' ||
      status == 'AWAITING_CLIENT' ||
      status == 'PENDING_CLIENT';

  bool get inAdminReview =>
      status == 'DISPUTED' ||
      status == 'ADMIN_REVIEW' ||
      status == 'ESCALATED' ||
      status == 'UNDER_REVIEW' ||
      status == 'NO_RESPONSE' ||
      status == 'EXPIRED';

  bool get isApproved =>
      status == 'APPROVED' ||
      status == 'ACCEPTED' ||
      status == 'SETTLED' ||
      status == 'REFUNDED' ||
      status == 'RESOLVED';

  bool get isRejected => status == 'REJECTED' || status == 'DECLINED';

  bool get isOpen => awaitingWorker || awaitingClient || inAdminReview;

  /// True when the 48h worker window has run out while we still wait.
  bool get deadlinePassed =>
      awaitingWorker && respondBy != null && DateTime.now().isAfter(respondBy!);

  factory PartialRefundCase.fromJson(Map<String, dynamic> json) {
    final photosRaw = json['photos'] ?? json['attachments'] ?? json['images'];
    final photos = <String>[];
    if (photosRaw is List) {
      for (final e in photosRaw) {
        final s = e is Map
            ? (e['file'] ?? e['file_url'] ?? e['url'] ?? e['photo'])?.toString()
            : e?.toString();
        if (s != null && s.trim().isNotEmpty) photos.add(s);
      }
    }
    return PartialRefundCase(
      id: (json['id'] as num?)?.toInt() ?? 0,
      rawStatus: json['status']?.toString(),
      requestedAmount: _num(json['requested_amount'] ?? json['amount']),
      proposedAmount: _num(json['proposed_amount'] ?? json['counter_amount']),
      settledAmount: _num(json['settled_amount'] ?? json['approved_amount']),
      reason: (json['reason'] ?? json['message'])?.toString(),
      workerMessage:
          (json['worker_message'] ?? json['provider_message'])?.toString(),
      photos: photos,
      respondBy:
          _date(json['respond_by'] ?? json['expires_at'] ?? json['deadline']),
      createdAt: _date(json['created_at']),
      adminNote: json['admin_note']?.toString(),
    );
  }
}
