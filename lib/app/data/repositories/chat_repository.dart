import '../../service/api_service.dart';
import '../../service/api_url.dart';

class ChatRoomModel {
  final String uuid;
  final String? name;
  final String? photo;
  final String? lastMessage;
  final String? lastMessageTime;
  final bool? isOnline;
  final int? unreadCount;

  const ChatRoomModel({
    required this.uuid,
    this.name,
    this.photo,
    this.lastMessage,
    this.lastMessageTime,
    this.isOnline,
    this.unreadCount,
  });

  factory ChatRoomModel.fromJson(Map<String, dynamic> json) {
    final otherUser = json['other_user'] as Map<String, dynamic>?;
    final lastMsg = json['last_message'] as Map<String, dynamic>?;
    final firstName = otherUser?['first_name'] ?? '';
    final lastName = otherUser?['last_name'] ?? '';
    final name = [firstName, lastName].where((e) => e.toString().isNotEmpty).join(' ');

    return ChatRoomModel(
      uuid: json['uuid'] as String,
      name: name.isNotEmpty ? name : null,
      photo: otherUser?['photo'] as String?,
      lastMessage: lastMsg?['content'] as String?,
      lastMessageTime: lastMsg?['timestamp']?.toString(),
      isOnline: null, // Not provided by backend
      unreadCount: json['unread_count'] as int?,
    );
  }
}

class ChatMessageModel {
  final int? id;
  final String? text;
  final String? senderName;
  final String? senderPhoto;
  final bool? isMe;
  final String? createdAt;
  final String? type;
  final Map<String, dynamic>? extraData;

  const ChatMessageModel({
    this.id,
    this.text,
    this.senderName,
    this.senderPhoto,
    this.isMe,
    this.createdAt,
    this.type,
    this.extraData,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    final senderData = json['sender_data'] as Map<String, dynamic>?;
    final firstName = senderData?['first_name'] ?? '';
    final lastName = senderData?['last_name'] ?? '';
    final name = [firstName, lastName].where((e) => e.toString().isNotEmpty).join(' ');

    return ChatMessageModel(
      id: json['id'] as int?,
      text: json['content'] as String?,
      senderName: name.isNotEmpty ? name : json['sender'] as String?,
      senderPhoto: senderData?['photo'] as String?,
      isMe: null, // Determined client-side by comparing with current user
      createdAt: json['timestamp']?.toString(),
      type: json['message_type'] as String?,
      extraData: json['extra_data'] as Map<String, dynamic>?,
    );
  }
}

class ChatRepository {
  final ApiClient _client;

  ChatRepository(this._client);

  String _fullUrl(String path) => '${ApiUrl.baseUrl}$path';

  Future<ChatRoomModel> startChat(int providerId) async {
    final response = await _client.post(
      url: _fullUrl(ApiUrl.startChat),
      body: {'provider_id': providerId},
    );
    final data = parseApiResponse(response);
    return ChatRoomModel.fromJson(data as Map<String, dynamic>);
  }

  Future<List<ChatRoomModel>> getCustomerRooms() async {
    _client.profileType = 'customer';
    final response = await _client.get(url: _fullUrl(ApiUrl.customerRooms));
    final data = parseApiResponse(response);
    final list = data is List ? data : (data as Map)['results'] as List;
    return list
        .map((e) => ChatRoomModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ChatRoomModel>> getProviderRooms() async {
    _client.profileType = 'provider';
    final response = await _client.get(url: _fullUrl(ApiUrl.providerRooms));
    final data = parseApiResponse(response);
    final list = data is List ? data : (data as Map)['results'] as List;
    return list
        .map((e) => ChatRoomModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ChatMessageModel>> getMessages(String roomUuid) async {
    final response = await _client.get(url: _fullUrl(ApiUrl.roomMessages(roomUuid)));
    final data = parseApiResponse(response);
    final list = data is List ? data : (data as Map)['results'] as List;
    return list
        .map((e) => ChatMessageModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ChatMessageModel> sendMessage(String roomUuid, String text,
      {List<String>? attachments}) async {
    final body = <String, dynamic>{'content': text};
    if (attachments != null) body['attachments'] = attachments;
    final response = await _client.post(
      url: _fullUrl(ApiUrl.roomMessages(roomUuid)),
      body: body,
    );
    final data = parseApiResponse(response);
    return ChatMessageModel.fromJson(data as Map<String, dynamic>);
  }
}
