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

  const ChangesRequestModel({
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
    return ChangesRequestModel(
      id: json['id'] as int,
      requestType: json['request_type'] as String?,
      changesType: json['changes_type'] as String?,
      status: json['status'] as String?,
      message: json['message'] as String?,
      proposedDate: json['proposed_date'] as String?,
      proposedTime: json['proposed_time'] as String?,
      proposedAmount: (json['proposed_amount'] as num?)?.toDouble(),
      proposedBudget: (json['proposed_budget'] as num?)?.toDouble(),
      proposedHour: json['proposed_hour'] as int?,
      sender: json['sender'] as String?,
    );
  }

  /// True if this change request is a counter offer
  bool get isCounter {
    final t = (changesType ?? requestType ?? '').toUpperCase();
    return t == 'COUNTER';
  }

  /// ✅ True if this change request is a time/date proposal from provider.
  /// Matches TIME, DATE, TIME_AND_DATE, or generic TIME_CHANGE type values.
  bool get isTimeChange {
    final t = (changesType ?? requestType ?? '').toUpperCase();
    return t == 'TIME' ||
        t == 'DATE' ||
        t == 'TIME_AND_DATE' ||
        t == 'TIME_CHANGE';
  }

  /// True if this change request is still awaiting a response.
  bool get isPending {
    final s = (status ?? '').toUpperCase();
    return s.isEmpty || s == 'PENDING';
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
  final String? confirmationOtp;
  final String? acceptedAt;
  final String? startedAt;
  final String? completedAt;
  final String? createdAt;
  final bool isProviderReview;
  final bool isCustomerReview;

  const OrderModel({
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
    this.confirmationOtp,
    this.acceptedAt,
    this.startedAt,
    this.completedAt,
    this.createdAt,
    this.isProviderReview = false,
    this.isCustomerReview = false,
  });

  /// ✅ How many COUNTER changes requests exist for this order.
  /// Used to enforce the one-counter-per-side rule in MyJobView.
  int get counterCount {
    if (changesRequests == null) return 0;
    return changesRequests!.where((r) => r.isCounter).length;
  }

  /// ✅ True if the PROVIDER has already sent a counter on this order.
  /// Checks for a COUNTER request sent by PROVIDER.
  /// Falls back to counterCount > 0 if sender field is absent
  /// (older API versions that don't send 'sender').
  bool get providerAlreadyCountered {
    if (changesRequests == null) return false;
    final counters = changesRequests!.where((r) => r.isCounter).toList();
    if (counters.isEmpty) return false;
    // If sender info available, check specifically for provider counter
    final hasSenderInfo = counters.any((r) => r.sender != null);
    if (hasSenderInfo) {
      return counters
          .any((r) => (r.sender ?? '').toUpperCase() == 'PROVIDER');
    }
    // Fallback: any counter exists → provider already countered
    // (safe assumption since in MyJobView we only care about provider side)
    return counters.isNotEmpty;
  }

  /// ✅ NEW: the most recent PENDING time-change request on this order,
  /// if any. Used by the client's order card to show Accept/Decline for
  /// a provider's "Propose New Time" request, right on the order card
  /// itself (no separate screen).
  ChangesRequestModel? get pendingTimeChangeRequest {
    if (changesRequests == null) return null;
    final pending = changesRequests!
        .where((r) => r.isTimeChange && r.isPending)
        .toList();
    if (pending.isEmpty) return null;
    // Most recently created one (highest id) wins if multiple exist.
    pending.sort((a, b) => b.id.compareTo(a.id));
    return pending.first;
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
          ?.map((e) => e is Map
          ? (e['file'] as String? ?? e.toString())
          : e.toString())
          .toList(),
      changesRequests: (json['changes_requests'] as List<dynamic>?)
          ?.map((e) =>
          ChangesRequestModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      confirmationOtp: json['confirmation_OTP'] as String?,
      acceptedAt: json['accepted_at'] as String?,
      startedAt: json['started_at'] as String?,
      completedAt: json['completed_at'] as String?,
      createdAt: json['created_at'] as String?,
      isProviderReview: json['is_provider_review'] as bool? ?? false,
      isCustomerReview: json['is_customer_review'] as bool? ?? false,
    );
  }
}