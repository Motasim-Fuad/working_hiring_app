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
    this.createdAt,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: json['id'] as int,
      title: json['title'] as String?,
      description: json['description'] as String?,
      status: json['status'] as String?,
      paymentStatus: json['payment_status'] as String?,
      amount: (json['amount'] as num?)?.toDouble(),
      budget: (json['budget'] as num?)?.toDouble(),
      workingDate: json['working_date'] as String?,
      workingStartTime: json['working_start_time'] as String?,
      workingHour: json['working_hour'] as int?,
      address: json['area'] as String?,
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      provider: json['provider'] as int?,
      customer: json['customer'] as int?,
      providerName: json['provider_name'] as String?,
      customerName: json['customer_name'] as String?,
      categoryName: json['category_name'] as String?,
      subCategoryName: json['sub_category_name'] as String?,
      attachments: (json['attachments'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
      createdAt: json['created_at'] as String?,
    );
  }
}
