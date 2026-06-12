import 'dart:io';
import '../../service/api_service.dart';
import '../../service/api_url.dart';

class TicketModel {
  final int id;
  final String? subject;
  final String? description;
  final String? status;
  final String? createdAt;

  const TicketModel({
    required this.id,
    this.subject,
    this.description,
    this.status,
    this.createdAt,
  });

  factory TicketModel.fromJson(Map<String, dynamic> json) {
    return TicketModel(
      id: json['id'] as int,
      subject: json['subject'] as String?,
      description: json['description'] as String?,
      status: json['status'] as String?,
      createdAt: json['created_at'] as String?,
    );
  }

  Map<String, dynamic> toDisplayMap() => {
        'id': '#$id',
        'subject': subject ?? '',
        'status': status ?? 'Pending',
        'date': createdAt ?? '',
      };
}

class TicketReplyModel {
  final int id;
  final String? message;
  final String? senderName;
  final String? createdAt;

  const TicketReplyModel({
    required this.id,
    this.message,
    this.senderName,
    this.createdAt,
  });

  factory TicketReplyModel.fromJson(Map<String, dynamic> json) {
    return TicketReplyModel(
      id: json['id'] as int,
      message: json['message'] as String?,
      senderName: json['sender_name'] as String?,
      createdAt: json['created_at'] as String?,
    );
  }
}

class TicketRepository {
  final ApiClient _client;

  TicketRepository(this._client);

  String _fullUrl(String path) => '${ApiUrl.baseUrl}$path';

  Future<List<TicketModel>> getTickets({String? profileType}) async {
    _client.profileType = profileType;
    final response = await _client.get(url: _fullUrl(ApiUrl.tickets));
    final data = parseApiResponse(response);
    final list = data is List ? data : (data as Map)['results'] as List;
    return list
        .map((e) => TicketModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<TicketModel> getTicketDetail(int id, {String? profileType}) async {
    _client.profileType = profileType;
    final response =
        await _client.get(url: _fullUrl(ApiUrl.ticketDetail(id)));
    final data = parseApiResponse(response);
    return TicketModel.fromJson(data as Map<String, dynamic>);
  }

  Future<TicketModel> createTicket({
    required String subject,
    required String description,
    String? category,
    String? attachmentPath,
    String? profileType,
  }) async {
    _client.profileType = profileType;

    if (attachmentPath != null && attachmentPath.isNotEmpty) {
      final response = await _client.multipartRequest(
        url: _fullUrl(ApiUrl.tickets),
        reqType: 'POST',
        body: {
          'subject': subject,
          'description': description,
          if (category != null) 'category': category,
        },
        multipartBody: [MultipartBody('attachment', File(attachmentPath))],
      );
      final data = parseApiResponse(response);
      return TicketModel.fromJson(data as Map<String, dynamic>);
    }

    final response = await _client.post(
      url: _fullUrl(ApiUrl.tickets),
      body: {
        'subject': subject,
        'description': description,
        if (category != null) 'category': category,
      },
    );
    final data = parseApiResponse(response);
    return TicketModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> replyToTicket(
    int id,
    String message, {
    String? attachmentPath,
    String? profileType,
  }) async {
    _client.profileType = profileType;

    if (attachmentPath != null && attachmentPath.isNotEmpty) {
      final response = await _client.multipartRequest(
        url: _fullUrl(ApiUrl.ticketReply(id)),
        reqType: 'POST',
        body: {'message': message},
        multipartBody: [MultipartBody('attachment', File(attachmentPath))],
      );
      parseApiResponse(response);
      return;
    }

    final response = await _client.post(
      url: _fullUrl(ApiUrl.ticketReply(id)),
      body: {'message': message},
    );
    parseApiResponse(response);
  }

  Future<void> closeTicket(int id, {String? profileType}) async {
    _client.profileType = profileType;
    final response = await _client.post(
      url: _fullUrl(ApiUrl.ticketClose(id)),
    );
    parseApiResponse(response);
  }
}
