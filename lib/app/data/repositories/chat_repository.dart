import 'package:flutter/foundation.dart';

import '../../service/api_service.dart';
import '../../service/api_url.dart';

/// Backend sends `attachments` as a LIST (e.g. [{file_url, name, mime, size}]).
/// Some older frames send a single Map. Normalize to the first attachment map.
Map<String, dynamic>? _firstAttachment(dynamic attachments) {
  if (attachments is List && attachments.isNotEmpty) {
    final first = attachments.first;
    return first is Map<String, dynamic> ? first : null;
  }
  if (attachments is Map<String, dynamic> && attachments.isNotEmpty) {
    return attachments;
  }
  return null;
}

class ChatRoomModel {
  /// Integer primary key — used for GET /room/{id}/message/.
  /// Nullable because some backend responses (e.g. /room/start-chat/) only
  /// return the uuid.
  final int? id;

  /// UUID — used for WebSocket connection
  final String uuid;
  final String? name;
  final String? photo;
  final String? lastMessage;
  final String? lastMessageTime;
  final bool? isOnline;
  final int? unreadCount;

  const ChatRoomModel({
    required this.id,
    required this.uuid,
    this.name,
    this.photo,
    this.lastMessage,
    this.lastMessageTime,
    this.isOnline,
    this.unreadCount,
  });

  /// [isProviderView] — true when the current user is the provider, so the
  /// "other" user in the room is the customer.  False means we are the
  /// customer and the other user is the provider.
  factory ChatRoomModel.fromJson(
      Map<String, dynamic> json, {
        required bool isProviderView,
      }) {
    String? name;
    String? photo;

    // Preferred (and observed) shape: backend returns an `other_user` object
    // regardless of role.
    final otherUser = json['other_user'] as Map<String, dynamic>?;

    String? nonEmpty(dynamic v) {
      final t = v?.toString().trim();
      return (t == null || t.isEmpty) ? null : t;
    }

    if (!isProviderView) {
      // Client side: the other party is a provider, so show the COMPANY
      // name + logo (not the worker's personal name/photo). Look in the
      // top-level `provider` object first, then in `other_user`.
      final providerObj = json['provider'] is Map
          ? Map<String, dynamic>.from(json['provider'] as Map)
          : null;
      final sources = <Map<String, dynamic>?>[providerObj, otherUser, json];
      for (final src in sources) {
        if (src == null) continue;
        name ??= nonEmpty(src['company_name']);
        photo ??= nonEmpty(src['company_logo']) ?? nonEmpty(src['logo']);
      }
      // Customers must only ever see the provider's company, never the
      // provider's personal name. The room list does not include it, so
      // ChatRepository resolves it later via the room's order.
    } else if (otherUser != null) {
      final firstName = (otherUser['first_name'] as String?) ?? '';
      final lastName = (otherUser['last_name'] as String?) ?? '';
      final full = [firstName, lastName].where((s) => s.isNotEmpty).join(' ');
      name = full.isNotEmpty ? full : null;
      photo = otherUser['photo'] as String?;
    } else {
      // Fallback to the documented split shape.
      final customer = json['customer'] as Map<String, dynamic>?;
      final firstName = (customer?['first_name'] as String?) ?? '';
      final lastName = (customer?['last_name'] as String?) ?? '';
      final full = [firstName, lastName].where((s) => s.isNotEmpty).join(' ');
      name = full.isNotEmpty ? full : null;
      photo = customer?['photo'] as String?;
    }

    final lastMessageObj = json['last_message'] as Map<String, dynamic>?;
    final lastMessageContent = lastMessageObj?['content'] as String?;
    final lastMessageTimestamp = lastMessageObj?['timestamp']?.toString();

    return ChatRoomModel(
      // id: json['id'] as int?,
      id: json['room_id'] as int? ?? json['id'] as int?,
      uuid: json['uuid'] as String,
      name: name,
      photo: photo,
      lastMessage: lastMessageContent,
      lastMessageTime: lastMessageTimestamp,
      isOnline: null,
      unreadCount: json['unread_count'] as int?,
    );
  }

  ChatRoomModel copyWith({String? name, String? photo}) => ChatRoomModel(
        id: id,
        uuid: uuid,
        name: name ?? this.name,
        photo: photo ?? this.photo,
        lastMessage: lastMessage,
        lastMessageTime: lastMessageTime,
        isOnline: isOnline,
        unreadCount: unreadCount,
      );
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
  // "CUSTOMER" or "PROVIDER"
  final String? senderRole;
  // "TEXT" / "EVENT" / "IMAGE" / "VIDEO" / "AUDIO" / "FILE"
  final String? messageType;
  // event.event_type — non-null only for EVENT messages
  final String? eventType;
  // event.order_object (raw map, parse via OrderSnapshot.fromJson)
  final Map<String, dynamic>? eventData;
  // event.reference_object (raw map, parse via OrderChangesRequest.fromJson)
  final Map<String, dynamic>? referenceData;
  // attachments dict for IMAGE/VIDEO/AUDIO/FILE frames per spec §4.4
  final Map<String, dynamic>? attachmentData;

  const ChatMessageModel({
    this.id,
    this.text,
    this.senderName,
    this.senderPhoto,
    this.isMe,
    this.createdAt,
    this.type,
    this.extraData,
    this.senderRole,
    this.messageType,
    this.eventType,
    this.eventData,
    this.referenceData,
    this.attachmentData,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    final senderData = json['sender_data'] as Map<String, dynamic>?;
    final firstName = (senderData?['first_name'] as String?) ?? '';
    final lastName = (senderData?['last_name'] as String?) ?? '';
    final full = [firstName, lastName].where((s) => s.isNotEmpty).join(' ');

    final eventMap = json['event'] as Map<String, dynamic>?;
    final payload = eventMap?['payload'] is Map
        ? Map<String, dynamic>.from(eventMap!['payload'] as Map)
        : const <String, dynamic>{};

    // Different order events are not serialized identically by the backend.
    // Counter/status events usually expose order_object directly, while OTP,
    // completion, review and some notification events keep it in payload.
    final rawOrder = eventMap?['order_object'] ?? payload['order_object'];
    Map<String, dynamic>? eventData = rawOrder is Map
        ? Map<String, dynamic>.from(rawOrder)
        : null;

    // Last-resort identity keeps every order event attached to its canonical
    // card even when the event carries only order_id.
    final rawOrderId =
        eventMap?['order_id'] ?? payload['order_id'] ?? json['order_id'];
    if (eventData == null && rawOrderId is num) {
      eventData = {'id': rawOrderId.toInt()};
    }

    final rawReference =
        eventMap?['reference_object'] ?? payload['reference_object'];
    final referenceData = rawReference is Map
        ? Map<String, dynamic>.from(rawReference)
        : null;
    final attachments = json['attachments'];

    return ChatMessageModel(
      id: json['id'] as int?,
      text: json['content'] as String?,
      senderName: full.isNotEmpty ? full : json['sender'] as String?,
      senderPhoto: senderData?['photo'] as String?,
      isMe: null,
      createdAt: json['timestamp']?.toString(),
      type: json['message_type'] as String?,
      extraData: json['extra_data'] as Map<String, dynamic>?,
      senderRole: json['sender'] as String?,
      messageType: json['message_type'] as String?,
      eventType: (eventMap?['event_type'] ?? payload['event_type']) as String?,
      eventData: eventData,
      referenceData: referenceData,
      attachmentData: _firstAttachment(attachments),
    );
  }
}

class ChatRepository {
  final ApiClient _client;

  ChatRepository(this._client);

  String _fullUrl(String path) => '${ApiUrl.baseUrl}$path';

  Future<ChatRoomModel> startChat(int providerId) async {
    _client.profileType = 'customer';
    final response = await _client.post(
      url: _fullUrl(ApiUrl.startChat),
      body: {'provider_id': providerId},
    );
    final body = response.body;
    debugPrint(
      '[ROOM] startChat raw body keys: ${body is Map ? body.keys.toList() : body}',
    );
    if (body is Map && body['status'] == true) {
      final roomData = (body['room'] ?? body['data']) as Map<String, dynamic>?;
      debugPrint(
        '[ROOM] startChat roomData keys: ${roomData?.keys.toList()} id=${roomData?['id']} uuid=${roomData?['uuid']}',
      );
      if (roomData == null)
        throw ApiException('Chat room not returned by server', body);
      return ChatRoomModel.fromJson(roomData, isProviderView: false);
    }
    final msg = body is Map
        ? (body['message'] is String
        ? body['message'] as String
        : 'Failed to start chat')
        : 'Failed to start chat';
    throw ApiException(msg, body);
  }

  Future<List<ChatRoomModel>> getCustomerRooms() async {
    _client.profileType = 'customer';
    final response = await _client.get(url: _fullUrl(ApiUrl.customerRooms));
    final data = parseApiResponse(response);
    final list = data is List ? data : (data as Map)['results'] as List;
    debugPrint('[ROOM] customerRooms count=${list.length}');
    if (list.isNotEmpty) {
      final first = list.first as Map;
      debugPrint('[ROOM] first room ALL keys: ${first.keys.toList()}');
      debugPrint(
        '[ROOM] first room id="${first['id']}" uuid="${first['uuid']}" room_id="${first['room_id']}"',
      );
    }
    final rooms = list
        .map(
          (e) => ChatRoomModel.fromJson(
        e as Map<String, dynamic>,
        isProviderView: false,
      ),
    )
        .toList();

    return Future.wait(rooms.map((room) async {
      if (room.name != null) return room;
      final company = await _resolveRoomCompany(room.uuid);
      return room.copyWith(
        name: company?.name ?? 'Helper',
        photo: company?.logo,
      );
    }));
  }

  final Map<String, ({String? name, String? logo})> _roomCompanyCache = {};
  final Map<int, ({String? name, String? logo})> _orderCompanyCache = {};

  static String? _nonEmptyStr(dynamic v) {
    final t = v?.toString().trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  /// The customer room list only exposes the provider's personal name, so the
  /// company is looked up through an order referenced in the room's history.
  Future<({String? name, String? logo})?> _resolveRoomCompany(
    String uuid,
  ) async {
    final cached = _roomCompanyCache[uuid];
    if (cached != null) return cached;
    try {
      final messages = await getMessagesByUuid(uuid, profileType: 'customer');
      final orderId = messages
          .map((m) => m.eventData?['id'])
          .whereType<int>()
          .firstOrNull;
      if (orderId == null) return null;

      var company = _orderCompanyCache[orderId];
      if (company == null) {
        _client.profileType = 'customer';
        final response = await _client.get(
          url: _fullUrl(ApiUrl.customerOrderDetail(orderId)),
        );
        final data = parseApiResponse(response);
        final provider = data is Map ? data['provider'] : null;
        if (provider is! Map) return null;
        company = (
          name: _nonEmptyStr(provider['company_name']),
          logo:
              _nonEmptyStr(provider['logo']) ??
              _nonEmptyStr(provider['company_logo']) ??
              _nonEmptyStr(provider['photo']),
        );
        _orderCompanyCache[orderId] = company;
      }
      if (company.name != null) _roomCompanyCache[uuid] = company;
      return company;
    } catch (e) {
      debugPrint('[ROOM] resolve company failed for $uuid: $e');
      return null;
    }
  }

  Future<List<ChatRoomModel>> getProviderRooms() async {
    _client.profileType = 'provider';
    final response = await _client.get(url: _fullUrl(ApiUrl.providerRooms));
    final data = parseApiResponse(response);
    final list = data is List ? data : (data as Map)['results'] as List;
    debugPrint('[ROOM] providerRooms count=${list.length}');
    if (list.isNotEmpty) {
      final first = list.first as Map;
      debugPrint('[ROOM] first provider room ALL keys: ${first.keys.toList()}');
      debugPrint(
        '[ROOM] first provider room id="${first['id']}" uuid="${first['uuid']}" room_id="${first['room_id']}"',
      );
    }
    return list
        .map(
          (e) => ChatRoomModel.fromJson(
        e as Map<String, dynamic>,
        isProviderView: true,
      ),
    )
        .toList();
  }

  // Optional: If backend supports history by UUID
  Future<List<ChatMessageModel>> getMessagesByUuid(
      String uuid, {
        required String profileType, // 'provider' বা 'customer'
      }) async {
    _client.profileType = profileType;
    final response = await _client.get(
      url: _fullUrl('${ApiUrl.roomMessagesByUuid(profileType)}?uuid=$uuid'),
    );
    final data = parseApiResponse(response);
    final list = data is List ? data : (data as Map)['results'] as List;
    return list
        .map((e) => ChatMessageModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Fetches paginated message history for [roomPk] (integer ChatRoom id).
  Future<List<ChatMessageModel>> getMessages(
      int roomPk, {
        String profileType = 'customer',
      }) async {
    _client.profileType = profileType;
    final response = await _client.get(
      url: _fullUrl(ApiUrl.roomMessages(roomPk)),
    );
    final data = parseApiResponse(response);
    final list = data is List ? data : (data as Map)['results'] as List;
    return list
        .map((e) => ChatMessageModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}