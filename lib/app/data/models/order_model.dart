import 'refund_model.dart';

class ChangesRequestModel {
  final int id;
  final String? requestType;
  final String? changesType;
  final String? status;
  final String? message;
  final String? proposedDate;
  final String? proposedTime;
  final double? proposedAmount;
  final double? proposedBudget;
  final int? proposedHour;
  final String? sender; // 'PROVIDER' or 'CUSTOMER'

  ChangesRequestModel({
    required this.id,
    this.requestType,
    this.changesType,
    this.status,
    this.message,
    this.proposedDate,
    this.proposedTime,
    this.proposedAmount,
    this.proposedBudget,
    this.proposedHour,
    this.sender,
  });

  factory ChangesRequestModel.fromJson(Map<String, dynamic> json) {
    final changesData = json['changes_data'] is Map
        ? Map<String, dynamic>.from(json['changes_data'] as Map)
        : const <String, dynamic>{};
    return ChangesRequestModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      requestType: (json['request_type'] ?? json['changes_type']) as String?,
      changesType: json['changes_type'] as String?,
      status: json['status'] as String?,
      message: (json['message'] ?? changesData['message']) as String?,
      proposedDate: (json['proposed_date'] ?? changesData['date']) as String?,
      proposedTime: (json['proposed_time'] ?? changesData['time']) as String?,
      proposedAmount: (json['proposed_amount'] as num?)?.toDouble(),
      proposedBudget: (json['proposed_budget'] as num?)?.toDouble(),
      proposedHour:
          ((json['proposed_hour'] ?? changesData['set_hour']) as num?)?.toInt(),
      sender: (json['sender'] ?? json['request_by']) as String?,
    );
  }

  /// True if this change request is a counter offer
  bool get isCounter {
    final t = (changesType ?? requestType ?? '').toUpperCase();
    return t == 'COUNTER';
  }

  /// True if this change request is a time/date proposal from provider.
  bool get isTimeChange {
    final t = (changesType ?? requestType ?? '').toUpperCase();
    return t == 'TIME' ||
        t == 'DATE' ||
        t == 'TIME_AND_DATE' ||
        t == 'TIME_CHANGE';
  }

  bool get isCancellation {
    final t = (changesType ?? requestType ?? '').toUpperCase();
    return t == 'CANCEL' || t == 'CANCELLATION';
  }

  /// True if this change request is still awaiting a response.
  bool get isPending {
    final s = (status ?? '').toUpperCase();
    return s.isEmpty || s == 'PENDING' || s == 'NO_RESPONSE';
  }
}

class OrderModel {
  final int id;
  final String? title;
  final String? description;
  final String? status;
  final String? paymentStatus;
  final double? amount;
  final double? budget;
  final String? workingDate;
  final String? workingStartTime;
  final String? endTime;
  final int? workingHour;
  final String? address;
  final double? lat;
  final double? lng;
  final int? provider;
  final int? customer;
  final String? providerName;
  final String? customerName;
  final String? categoryName;
  final String? subCategoryName;
  final List<String>? attachments;
  final List<ChangesRequestModel>? changesRequests;
  final ChangesRequestModel? changesRequestPending;
  final String? confirmationOtp;
  final String? acceptedAt;
  final String? startedAt;
  final String? completedAt;
  final String? createdAt;
  final bool isProviderReview;
  final bool isCustomerReview;
  final bool isCancelRequest;
  final String? cancelRequestBy;
  final String? cancelRequestAcceptBy;

  // ✅ NEW: latest action on the order from provider or customer
  final String? orderChangeAction;

  // ── Cancellation / refund / expiry (Dec 4 2026 update) ────────────────────
  /// Worker-response deadline (set by the backend, visible to both parties).
  final DateTime? expiresAt;

  /// Deadline for the client to pay after the worker accepted / quoted.
  final DateTime? paymentExpiresAt;

  /// Who cancelled: CUSTOMER | PROVIDER | SYSTEM (expired) | null.
  final String? cancelledBy;

  /// Amount the client actually paid (incl. platform/service fee).
  final double? amountPaid;

  /// Fee kept under the cancellation policy (0 for worker cancellations).
  final double? cancellationFee;

  /// Policy text snapshot that was agreed to for THIS booking.
  final String? cancellationPolicy;

  /// Refund state (separate from booking status). Null = no refund info.
  final RefundInfo? refund;

  /// Open / closed customer-requested partial refund case, if any.
  final PartialRefundCase? partialRefund;

  OrderModel({
    required this.id,
    this.title,
    this.description,
    this.status,
    this.paymentStatus,
    this.amount,
    this.budget,
    this.workingDate,
    this.workingStartTime,
    this.endTime,
    this.workingHour,
    this.address,
    this.lat,
    this.lng,
    this.provider,
    this.customer,
    this.providerName,
    this.customerName,
    this.categoryName,
    this.subCategoryName,
    this.attachments,
    this.changesRequests,
    this.changesRequestPending,
    this.confirmationOtp,
    this.acceptedAt,
    this.startedAt,
    this.completedAt,
    this.createdAt,
    this.isProviderReview = false,
    this.isCustomerReview = false,
    this.isCancelRequest = false,
    this.cancelRequestBy,
    this.cancelRequestAcceptBy,
    this.orderChangeAction,
    this.expiresAt,
    this.paymentExpiresAt,
    this.cancelledBy,
    this.amountPaid,
    this.cancellationFee,
    this.cancellationPolicy,
    this.refund,
    this.partialRefund,
  });

  /// How many COUNTER changes requests exist for this order.
  int get counterCount {
    if (changesRequests == null) return 0;
    return changesRequests!.where((r) => r.isCounter).length;
  }

  /// True if the PROVIDER has already sent a counter on this order.
  bool get providerAlreadyCountered {
    if (changesRequests == null) return false;
    final counters = changesRequests!.where((r) => r.isCounter).toList();
    if (counters.isEmpty) return false;
    final hasSenderInfo = counters.any((r) => r.sender != null);
    if (hasSenderInfo) {
      return counters.any((r) => (r.sender ?? '').toUpperCase() == 'PROVIDER');
    }
    return counters.isNotEmpty;
  }

  /// The most recent PENDING time-change request, if any.
  ChangesRequestModel? get pendingTimeChangeRequest {
    if (changesRequests == null) return null;
    final pending = changesRequests!
        .where((r) => r.isTimeChange && r.isPending)
        .toList();
    if (pending.isEmpty) return null;
    pending.sort((a, b) => b.id.compareTo(a.id));
    return pending.first;
  }

  ChangesRequestModel? get pendingCancellationRequest {
    final direct = changesRequestPending;
    if (direct != null && direct.isCancellation && direct.isPending) {
      return direct;
    }
    final pending = (changesRequests ?? const <ChangesRequestModel>[])
        .where((r) => r.isCancellation && r.isPending)
        .toList();
    if (pending.isEmpty) return null;
    pending.sort((a, b) => b.id.compareTo(a.id));
    return pending.first;
  }

  /// True when the latest cancellation change-request was DECLINED. Only
  /// legacy (pre-auto-cancel) backends produce this; the new flow has no
  /// "decline cancellation" step.
  bool get _legacyCancellationDeclined {
    final list = (changesRequests ?? const <ChangesRequestModel>[])
        .where((r) => r.isCancellation)
        .toList();
    if (list.isEmpty) return false;
    list.sort((a, b) => b.id.compareTo(a.id));
    final s = (list.first.status ?? '').toUpperCase();
    return s == 'DECLINED' || s == 'DECLINE';
  }

  DateTime? get startDateTime {
    final d = DateTime.tryParse(workingDate ?? '');
    if (d == null) return null;
    final t = (workingStartTime ?? '').trim();
    var h = 0;
    var m = 0;
    final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(t);
    if (match != null) {
      h = int.parse(match.group(1)!);
      m = int.parse(match.group(2)!);
      final lower = t.toLowerCase();
      if (lower.contains('pm') && h < 12) h += 12;
      if (lower.contains('am') && h == 12) h = 0;
    }
    return DateTime(d.year, d.month, d.day, h, m);
  }

  /// Booking status as the user should see it. Booking status and refund
  /// status are separate: a cancelled booking carries a [refund] on the side.
  ///
  /// Cancellation no longer needs the other party's approval, so
  /// CANCELLATION_REQUEST / REFUND_REQUEST / REFUND all mean "booking
  /// cancelled" (the refund progress is shown via [refund]).
  String get effectiveStatus {
    final raw = (status ?? '').toUpperCase();

    // Legacy backend: a DECLINED in-progress cancellation leaves
    // REFUND_REQUEST/CANCELLATION_REQUEST behind. Restore the pre-cancel
    // workflow state in that case only.
    // (A backend that sends `cancelled_by` or a `refund` object is the new
    // auto-cancel flow – there REFUND_REQUEST always means "cancelled".)
    final legacyDeclined = (raw == 'REFUND_REQUEST' &&
            (cancelledBy ?? '').trim().isEmpty &&
            refund == null &&
            isCancelRequest &&
            pendingCancellationRequest == null &&
            (cancelRequestBy ?? '').trim().isEmpty &&
            (cancelRequestAcceptBy ?? '').trim().isEmpty) ||
        (raw == 'CANCELLATION_REQUEST' &&
            pendingCancellationRequest == null &&
            _legacyCancellationDeclined &&
            (paymentStatus ?? '').toUpperCase() == 'PAID');
    if (legacyDeclined) {
      if ((completedAt ?? '').trim().isNotEmpty) return 'COMPLETED';
      if ((startedAt ?? '').trim().isNotEmpty) return 'IN_PROGRESS';
      return 'CONFIRM';
    }

    if (raw == 'CANCELLATION_REQUEST' ||
        raw == 'REFUND_REQUEST' ||
        raw == 'REFUND') {
      return 'CANCELLED';
    }

    // Backend is authoritative; this only covers the gap until the next
    // refresh after the deadline passes.
    final now = DateTime.now();
    if (raw == 'PENDING' && expiresAt != null && now.isAfter(expiresAt!)) {
      return 'EXPIRED';
    }
    if (raw == 'ACCEPT' &&
        paymentExpiresAt != null &&
        now.isAfter(paymentExpiresAt!)) {
      return 'EXPIRED';
    }
    return raw;
  }

  bool get isExpired => effectiveStatus == 'EXPIRED';
  bool get isCancelled => effectiveStatus == 'CANCELLED';

  /// Cancelled by the worker (→ full refund incl. fees, client may rebook).
  bool get cancelledByWorker {
    final by = (cancelledBy ?? '').toUpperCase();
    if (by == 'PROVIDER') return true;
    if (by.isNotEmpty) return false;
    final reqs = <ChangesRequestModel>[
      if (changesRequestPending != null &&
          changesRequestPending!.isCancellation)
        changesRequestPending!,
      ...(changesRequests ?? const <ChangesRequestModel>[])
          .where((c) => c.isCancellation),
    ];
    if (reqs.isEmpty) return false;
    reqs.sort((a, b) => b.id.compareTo(a.id));
    return (reqs.first.sender ?? '').toUpperCase() == 'PROVIDER';
  }

  bool get isPaid => (effectivePaymentStatus == 'PAID');

  /// Refund state of this booking. When the backend sends no explicit refund
  /// object but the order is REFUND_REQUEST / REFUND we derive a conservative
  /// state: REFUND_REQUEST → processing (never "processed" on our own).
  RefundInfo? get effectiveRefund {
    if (refund != null && refund!.hasRefund) return refund;
    final raw = (status ?? '').toUpperCase();
    if (raw == 'REFUND_REQUEST') {
      return RefundInfo(rawStatus: 'PROCESSING', amount: amountPaid ?? amount);
    }
    if (raw == 'REFUND') {
      return RefundInfo(rawStatus: 'PROCESSED', amount: amountPaid ?? amount);
    }
    return null;
  }

  /// "Active" = a booking the client still has something to do with.
  bool get isActive {
    final s = effectiveStatus;
    return s == 'ACCEPT' || s == 'CONFIRM' || s == 'IN_PROGRESS';
  }

  String get effectivePaymentStatus {
    final raw = (paymentStatus ?? '').toUpperCase();
    final st = (status ?? '').toUpperCase();
    if ((st == 'REFUND_REQUEST' || st == 'CANCELLATION_REQUEST') &&
        effectiveStatus != 'CANCELLED' &&
        pendingCancellationRequest == null) {
      return 'PAID';
    }
    return raw;
  }

  static DateTime? _parseDt(dynamic v) {
    if (v == null) return null;
    final t = v.toString().trim();
    if (t.isEmpty) return null;
    return DateTime.tryParse(t)?.toLocal();
  }

  static double? _parseNum(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  static String? _parsePolicy(dynamic v) {
    if (v == null) return null;
    if (v is Map) {
      final t = v['text'] ?? v['description'] ?? v['title'];
      return t?.toString();
    }
    final t = v.toString().trim();
    return t.isEmpty ? null : t;
  }

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    int? parseIdField(dynamic val) {
      if (val is int) return val;
      if (val is Map) return val['id'] as int?;
      return null;
    }

    String? parseNameField(dynamic val, String nameKey) {
      if (val is Map) {
        final fullName = val['full_name'] as String?;
        if (fullName != null && fullName.trim().isNotEmpty) {
          return fullName.trim();
        }
        final first = val['first_name'] as String? ?? '';
        final last = val['last_name'] as String? ?? '';
        final combined = '$first $last'.trim();
        if (combined.isNotEmpty) return combined;
        return val[nameKey] as String?;
      }
      return null;
    }

    String? parseCategoryName(dynamic val) {
      if (val is Map) return val['title'] as String?;
      return null;
    }

    return OrderModel(
      id: json['id'] as int,
      title: json['title'] as String?,
      description: json['description'] as String?,
      status: json['status'] as String?,
      paymentStatus: json['payment_status'] as String?,
      amount: double.tryParse(json['amount']?.toString() ?? '') ??
          (json['amount'] as num?)?.toDouble(),
      budget: double.tryParse(json['budget']?.toString() ?? '') ??
          (json['budget'] as num?)?.toDouble(),
      workingDate: json['working_date'] as String?,
      workingStartTime: json['working_start_time'] as String?,
      endTime: json['end_time'] as String?,
      workingHour: json['working_hour'] as int?,
      address: json['area'] as String?,
      lat: double.tryParse(json['lat']?.toString() ?? '') ??
          (json['lat'] as num?)?.toDouble(),
      lng: double.tryParse(json['lng']?.toString() ?? '') ??
          (json['lng'] as num?)?.toDouble(),
      provider: parseIdField(json['provider']),
      customer: parseIdField(json['customer']),
      providerName: json['provider_name'] as String? ??
          parseNameField(json['provider'], 'company_name'),
      customerName: json['customer_name'] as String? ??
          parseNameField(json['customer'], 'first_name'),
      categoryName: json['category_name'] as String? ??
          parseCategoryName(json['category']),
      subCategoryName: json['sub_category_name'] as String?,
      attachments: (json['attachments'] as List<dynamic>?)
          ?.map((e) {
            if (e is Map) {
              return (e['file'] ?? e['file_url'] ?? e['url'])?.toString() ?? '';
            }
            return e?.toString() ?? '';
          })
          .where((e) => e.trim().isNotEmpty)
          .toList(),
      changesRequests: (json['changes_requests'] as List<dynamic>?)
          ?.map((e) => ChangesRequestModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      changesRequestPending: json['changes_request_pending'] is Map
          ? ChangesRequestModel.fromJson(Map<String, dynamic>.from(
              json['changes_request_pending'] as Map))
          : null,
      confirmationOtp: json['confirmation_OTP'] as String?,
      acceptedAt: json['accepted_at'] as String?,
      startedAt: json['started_at'] as String?,
      completedAt: json['completed_at'] as String?,
      createdAt: json['created_at'] as String?,
      isProviderReview: json['is_provider_review'] as bool? ?? false,
      isCustomerReview: json['is_customer_review'] as bool? ?? false,
      isCancelRequest: json['is_cancel_request'] as bool? ?? false,
      cancelRequestBy: json['cancel_request_by']?.toString(),
      cancelRequestAcceptBy: json['cancel_request_accept_by']?.toString(),
      // ✅ Parse the new field
      orderChangeAction: json['order_change_action'] as String?,
      expiresAt: _parseDt(json['expires_at'] ??
          json['response_deadline'] ??
          json['expiry_time']),
      paymentExpiresAt: _parseDt(json['payment_expires_at'] ??
          json['payment_deadline'] ??
          json['payment_expiry_time']),
      cancelledBy: (json['cancelled_by'] ?? json['cancel_by'])?.toString(),
      amountPaid: _parseNum(json['amount_paid'] ?? json['paid_amount']),
      cancellationFee:
          _parseNum(json['cancellation_fee'] ?? json['cancel_fee']),
      cancellationPolicy: _parsePolicy(
          json['cancellation_policy'] ?? json['cancellation_policy_snapshot']),
      refund: RefundInfo.fromOrderJson(json),
      partialRefund: json['partial_refund'] is Map
          ? PartialRefundCase.fromJson(
              Map<String, dynamic>.from(json['partial_refund'] as Map))
          : (json['partial_refund_case'] is Map
              ? PartialRefundCase.fromJson(Map<String, dynamic>.from(
                  json['partial_refund_case'] as Map))
              : null),
    );
  }
}
