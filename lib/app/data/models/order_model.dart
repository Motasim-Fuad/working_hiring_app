class ChangesRequestModel {
  final int id;
  final String? requestType;
  final String? status;
  final String? message;
  final String? proposedDate;
  final String? proposedTime;
  final double? proposedAmount;
  final int? proposedHour;

  const ChangesRequestModel({
    required this.id,
    this.requestType,
    this.status,
    this.message,
    this.proposedDate,
    this.proposedTime,
    this.proposedAmount,
    this.proposedHour,
  });

  factory ChangesRequestModel.fromJson(Map<String, dynamic> json) {
    return ChangesRequestModel(
      id: json['id'] as int,
      requestType: json['request_type'] as String?,
      status: json['status'] as String?,
      message: json['message'] as String?,
      proposedDate: json['proposed_date'] as String?,
      proposedTime: json['proposed_time'] as String?,
      proposedAmount: (json['proposed_amount'] as num?)?.toDouble(),
      proposedHour: json['proposed_hour'] as int?,
    );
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
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    // provider/customer may be int or Map depending on endpoint
    int? parseIdField(dynamic val) {
      if (val is int) return val;
      if (val is Map) return val['id'] as int?;
      return null;
    }

    String? parseNameField(dynamic val, String nameKey) {
      if (val is Map) {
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
      amount: double.tryParse(json['amount']?.toString() ?? '') ?? (json['amount'] as num?)?.toDouble(),
      budget: double.tryParse(json['budget']?.toString() ?? '') ?? (json['budget'] as num?)?.toDouble(),
      workingDate: json['working_date'] as String?,
      workingStartTime: json['working_start_time'] as String?,
      endTime: json['end_time'] as String?,
      workingHour: json['working_hour'] as int?,
      address: json['area'] as String?,
      lat: double.tryParse(json['lat']?.toString() ?? '') ?? (json['lat'] as num?)?.toDouble(),
      lng: double.tryParse(json['lng']?.toString() ?? '') ?? (json['lng'] as num?)?.toDouble(),
      provider: parseIdField(json['provider']),
      customer: parseIdField(json['customer']),
      providerName: json['provider_name'] as String? ?? parseNameField(json['provider'], 'company_name'),
      customerName: json['customer_name'] as String? ?? parseNameField(json['customer'], 'first_name'),
      categoryName: json['category_name'] as String? ?? parseCategoryName(json['category']),
      subCategoryName: json['sub_category_name'] as String?,
      attachments: (json['attachments'] as List<dynamic>?)
          ?.map((e) => e is Map ? (e['file'] as String? ?? e.toString()) : e.toString())
          .toList(),
      changesRequests: (json['changes_requests'] as List<dynamic>?)
          ?.map((e) => ChangesRequestModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      confirmationOtp: json['confirmation_OTP'] as String?,
      acceptedAt: json['accepted_at'] as String?,
      startedAt: json['started_at'] as String?,
      completedAt: json['completed_at'] as String?,
      createdAt: json['created_at'] as String?,
    );
  }
}
