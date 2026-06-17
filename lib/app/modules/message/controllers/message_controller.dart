import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/order_event.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../data/repositories/order_repository.dart';
import '../../../service/api_service.dart';
import '../../../service/order_event_bus.dart';
import '../../../service/websocket_service.dart';
import '../../main/controllers/main_controller.dart';

enum MessageType {
  text,
  offer,
  quote,
  image,
  video,
  audio,
  file,
  /// System-rendered card for non-negotiation order events
  /// (work start / completed / cancellation request / time-change / hour-set).
  systemEvent,
}

class ChatModel {
  final String name;
  final String avatar;
  final String lastMessage;
  final String timeAgo;
  final bool isOnline;
  final bool hasUnread;
  /// UUID — used for WebSocket connection URL
  final String? roomUuid;
  /// Integer ID — used for REST API (/room/{id}/message/)
  final int? roomId;

  final RxList<MessageModel> messages;

  ChatModel({
    required this.name,
    required this.avatar,
    required this.lastMessage,
    required this.timeAgo,
    this.isOnline = false,
    this.hasUnread = false,
    this.roomUuid,
    this.roomId,
    List<MessageModel> messages = const [],
  }) : messages = messages.obs;
}

class MessageModel {
  final int? id;
  final String text;
  final bool isMe;
  final String senderRole;
  final String time;
  final MessageType type;

  final String? taskTitle;
  final String? category;
  final String? address;
  final DateTime? date;
  String offerStatus;
  String? timeSlot;
  String? jobState;
  double? budget;
  double? proposedBudget;

  bool isRescheduleRequest;
  DateTime? proposedDate;
  String? proposedTimeSlot;

  double? laborCost;
  double? materialsCost;
  String? duration;
  DateTime? quoteExpiryTime;

  String? description;
  String? photoUrl;
  double? clientRating;
  String? cancellationReason;
  String? counterMessage;

  /// Populated when message_type is IMAGE/VIDEO/AUDIO/FILE (spec §9.1).
  String? attachmentUrl;
  String? attachmentName;
  int? attachmentSize;
  String? attachmentMime;

  /// Backend order ID — needed to make API calls (accept, counter, cancel, pay).
  final int? orderId;

  /// Raw wire `event_type` (e.g. ORDER_WORK_START, ORDER_COMPLETEL).
  /// Use this to pick the right card layout for `MessageType.systemEvent`.
  String? eventType;

  /// `OrderChangesRequest.id` from `reference_object` — echoed back as
  /// `changes_request_id` / `request_id` when responding to cancel,
  /// time-change, or hour-set events.
  int? changesRequestId;

  /// `changes_type` from `reference_object` (e.g. TIME_AND_DATE, SET_HOUR).
  String? changesType;

  /// Proposed estimated hour for SET_HOUR events.
  int? proposedHour;

  /// Proposed working date as raw string ("2026-06-11") for time-change events.
  String? proposedDateStr;

  /// Proposed working time as raw string ("10:00 AM") for time-change events.
  String? proposedTime;

  /// Free-text message attached to a proposal.
  String? proposedMessage;

  /// 6-digit OTP for `ORDER_WORK_START` (customer side). Lazily populated
  /// after fetching `GET /order/customer/{id}/` since the event frame
  /// itself does not carry the OTP.
  String? confirmationOtp;

  MessageModel({
    this.id,
    required this.text,
    required this.isMe,
    this.senderRole = 'client',
    required this.time,
    this.type = MessageType.text,
    this.taskTitle,
    this.category,
    this.address,
    this.date,
    this.offerStatus = 'pending',
    this.budget,
    this.proposedBudget,
    this.isRescheduleRequest = false,
    this.proposedDate,
    this.proposedTimeSlot,
    this.laborCost,
    this.materialsCost,
    this.duration,
    this.timeSlot,
    this.jobState,
    this.description,
    this.photoUrl,
    this.clientRating,
    this.cancellationReason,
    this.counterMessage,
    this.orderId,
    this.attachmentUrl,
    this.attachmentName,
    this.attachmentSize,
    this.attachmentMime,
    this.eventType,
    this.changesRequestId,
    this.changesType,
    this.proposedHour,
    this.proposedDateStr,
    this.proposedTime,
    this.proposedMessage,
    this.confirmationOtp,
    DateTime? quoteExpiryTime,
  }) {
    if ((type == MessageType.offer || type == MessageType.quote) &&
        offerStatus == 'pending') {
      this.quoteExpiryTime =
          quoteExpiryTime ?? DateTime.now().add(const Duration(hours: 12));
    } else {
      this.quoteExpiryTime = quoteExpiryTime;
    }
  }
}

class MessageController extends GetxController {
  final ChatRepository _chatRepo;
  final OrderRepository _orderRepo;

  MessageController(this._chatRepo, this._orderRepo);

  final RxList<ChatModel> chats = <ChatModel>[].obs;
  final RxBool isLoadingRooms = false.obs;
  String? _activeRoomUuid;
  ChatModel? _activeChatModel;

  RxBool isDeclined = false.obs;
  RxBool isJobUnderNegotiation = false.obs;

  MainController get _mainCtrl => Get.find<MainController>();

  /// true when the user is in worker/provider mode.
  bool get _isProvider => _mainCtrl.activePhase.value == 2;

  /// Flutter-side role label used in local MessageModel ("provider" or "client").
  String get _currentRole => _isProvider ? 'provider' : 'client';

  /// Backend profile-type header value ("provider" or "customer").
  String get _profileType => _isProvider ? 'provider' : 'customer';

  @override
  void onInit() {
    super.onInit();
    loadRooms();
    _setupWebSocketNotifications();
    ever(_mainCtrl.activePhase, (_) => loadRooms());
  }

  Future<void> loadRooms() async {
    isLoadingRooms.value = true;
    try {
      final rooms = _isProvider
          ? await _chatRepo.getProviderRooms()
          : await _chatRepo.getCustomerRooms();
      chats.value = rooms
          .map((r) => ChatModel(
                name: r.name ?? 'User',
                avatar: r.photo ?? '',
                lastMessage: r.lastMessage ?? '',
                timeAgo: _formatTimeAgo(r.lastMessageTime),
                isOnline: r.isOnline ?? false,
                hasUnread: (r.unreadCount ?? 0) > 0,
                roomUuid: r.uuid,
                roomId: r.id,
              ))
          .toList();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (e) {
      debugPrint('MessageController.loadRooms error: $e');
    }
    isLoadingRooms.value = false;
  }

  Future<void> loadMessages(ChatModel chat) async {
    final int? roomId = chat.roomId;
    debugPrint('[MSG] loadMessages start — roomId=$roomId uuid=${chat.roomUuid}');
    if (roomId == null) {
      // Backend /room/customer/ and /room/provider/ do not return the integer
      // room id yet. History cannot load without it; WS still delivers new messages.
      debugPrint('[MSG] loadMessages EXIT — roomId null (backend must add id to room list response)');
      return;
    }
    try {
      debugPrint('[MSG] loadMessages fetching /room/$roomId/message/ as $_profileType');
      final msgs = await _chatRepo.getMessages(roomId, profileType: _profileType);
      debugPrint('[MSG] loadMessages got ${msgs.length} messages from API');
      final newMsgs = <MessageModel>[];
      for (final m in msgs) {
        try {
          final isMe = _isProvider
              ? m.senderRole == 'PROVIDER'
              : m.senderRole == 'CUSTOMER';
          final senderRole = isMe ? _currentRole : (_isProvider ? 'client' : 'provider');
          // Normalise case so "event" and "EVENT" both work.
          final mtype = (m.messageType ?? '').toUpperCase();
          debugPrint('[MSG] msg id=${m.id} raw_type="${m.messageType}" mtype=$mtype sender=${m.senderRole} eventType=${m.eventType}');

          if (mtype == 'EVENT') {
            final order = m.eventData != null
                ? OrderSnapshot.fromJson(m.eventData!)
                : null;
            final reference = m.referenceData != null
                ? OrderChangesRequest.fromJson(m.referenceData!)
                : null;
            final event = OrderEvent(
              id: m.id ?? 0,
              eventType: m.eventType ?? '',
              order: order,
              reference: reference,
              createdAt: m.createdAt,
              sender: m.senderRole,
              chatMessageId: m.id,
              timestamp: m.createdAt,
              roomUuid: chat.roomUuid,
            );
            newMsgs.add(_buildEventMessage(
              event,
              isMe: isMe,
              senderRole: senderRole,
              chatMessageId: m.id,
              timestamp: m.createdAt ?? '',
            ));
          } else if (_isMediaMessageType(mtype)) {
            final att = m.attachmentData;
            newMsgs.add(MessageModel(
              id: m.id,
              text: m.text ?? '',
              isMe: isMe,
              senderRole: senderRole,
              time: m.createdAt ?? '',
              type: _mapMediaMessageType(mtype),
              attachmentUrl: att?['url'] as String?,
              attachmentName: att?['name'] as String?,
              attachmentSize: (att?['size'] as num?)?.toInt(),
              attachmentMime: att?['mime'] as String?,
            ));
          } else {
            newMsgs.add(MessageModel(
              id: m.id,
              text: m.text ?? '',
              isMe: isMe,
              senderRole: senderRole,
              time: m.createdAt ?? '',
              type: MessageType.text,
            ));
          }
        } catch (e) {
          // One malformed message must not abort the entire history load.
          debugPrint('loadMessages: skipping malformed message id=${m.id}: $e');
        }
      }
      // Merge REST history with any live WS messages already in the list.
      // WS messages have no server-assigned id (null) or an id not yet in
      // history — keep them so a racing live event is not wiped.
      final historyIds = newMsgs.map((m) => m.id).whereType<int>().toSet();
      final liveOnly = chat.messages
          .where((m) => m.id == null || !historyIds.contains(m.id))
          .toList();
      debugPrint('[MSG] loadMessages setting ${newMsgs.length} history + ${liveOnly.length} live messages');
      chat.messages.value = [...newMsgs, ...liveOnly];
    } on ApiException catch (e) {
      debugPrint('[MSG] loadMessages ApiException: ${e.message}');
      Get.snackbar("Error", e.message);
    } catch (e) {
      debugPrint('[MSG] loadMessages unexpected error: $e');
    }
  }

  bool _isMediaMessageType(String t) =>
      t == 'IMAGE' || t == 'VIDEO' || t == 'AUDIO' || t == 'FILE';

  MessageType _mapMediaMessageType(String t) {
    switch (t) {
      case 'IMAGE':
        return MessageType.image;
      case 'VIDEO':
        return MessageType.video;
      case 'AUDIO':
        return MessageType.audio;
      default:
        return MessageType.file;
    }
  }

  /// Sends a file/image/video/audio attachment over the chat WS.
  /// Returns true on success, false if the attachment was rejected
  /// (no connection, missing file, or > 25 MB).
  Future<bool> sendAttachment(
    ChatModel chat,
    File file,
    String type, {
    String? caption,
  }) async {
    final ws = _findWsService();
    if (ws == null || !ws.isChatConnected.value) {
      Get.snackbar(
        'Not Connected',
        'Reconnecting… please try again in a moment.',
        snackPosition: SnackPosition.TOP,
      );
      return false;
    }
    final ok = await ws.sendChatAttachment(
      file: file,
      type: type,
      caption: caption,
    );
    if (!ok) {
      Get.snackbar(
        'Upload Failed',
        'File missing or exceeds the 25 MB limit.',
        snackPosition: SnackPosition.TOP,
      );
    }
    return ok;
  }

  /// Deletes a previously-sent message for everyone in the room.
  void deleteMessage(ChatModel chat, MessageModel msg) {
    final ws = _findWsService();
    final msgId = msg.id;
    final roomUuid = chat.roomUuid;
    if (ws == null || !ws.isChatConnected.value || msgId == null || roomUuid == null) {
      return;
    }
    ws.sendChatDelete(messageId: msgId, roomUuid: roomUuid);
    // Optimistic local removal — the broadcast will arrive shortly too.
    chat.messages.removeWhere((m) => m.id == msgId);
    chat.messages.refresh();
  }

  /// Spec §9 `OrderStatus` → UI-facing offerStatus.
  /// The mapping is intentionally finer than before so the view can branch
  /// between "paid, awaiting start" (CONFIRM), "in progress" (IN_PROGRESS),
  /// "completed" (drives feedback CTA), and "cancellation requested" (drives
  /// the other role's Accept/Decline UI).
  String _mapOrderStatus(String backendStatus, bool isMe) {
    switch (backendStatus.toUpperCase()) {
      case 'ACCEPT':
        return 'accepted';
      case 'CONFIRM':
        return 'paid';
      case 'IN_PROGRESS':
        return 'inProgress';
      case 'COMPLETED':
        return 'completed';
      case 'CANCELLATION_REQUEST':
        return 'cancellationRequested';
      case 'CANCELLED':
        return 'cancelled';
      case 'REFUND_REQUEST':
        return 'refundPending';
      case 'REFUND':
        return 'refunded';
      default:
        return isMe ? 'sent' : 'pending';
    }
  }

  /// Picks the `MessageType` used to render a given event_type.
  ///
  /// Negotiation-style events (CREATED, COUNTER, STATUS, UPDATED) still flow
  /// through the existing offer card so we keep the rich Pay / Counter UI.
  /// Lifecycle events (WORK_START, COMPLETEL) and one-shot proposals
  /// (CANCEL, CHANGE_REQUEST, HOUR_SET) render as a centered system card.
  MessageType _typeForEvent(String eventType) {
    switch (eventType) {
      case OrderEventType.orderCreated:
      case OrderEventType.orderCounter:
      case OrderEventType.orderStatus:
      case OrderEventType.orderUpdated:
        return MessageType.offer;
      case OrderEventType.orderCancel:
      case OrderEventType.orderChangeRequest:
      case OrderEventType.orderHourSet:
      case OrderEventType.orderWorkStart:
      case OrderEventType.orderCompleted: // ORDER_COMPLETEL (sic)
        return MessageType.systemEvent;
      default:
        return MessageType.systemEvent;
    }
  }

  /// Converts a typed `OrderEvent` to the `MessageModel` shape the view layer
  /// consumes. Single source of truth for event → bubble translation; used
  /// both by `loadMessages` (history) and `_onWsChatMessage` (live).
  MessageModel _buildEventMessage(
    OrderEvent event, {
    required bool isMe,
    required String senderRole,
    required int? chatMessageId,
    required String timestamp,
  }) {
    final order = event.order;
    final ref = event.reference;
    final backendStatus = order?.status ?? 'PENDING';
    final offerStatus = _mapOrderStatus(backendStatus, isMe);
    DateTime? workingDate;
    final dateStr = order?.workingDate;
    if (dateStr != null) workingDate = DateTime.tryParse(dateStr);

    // Prefer the proposed amount from reference_object when this is a counter,
    // otherwise fall back to the order's current amount. (Spec §4.6 COUNTER.)
    final amountFromRef = ref?.proposedBudget;
    final amount = amountFromRef ?? order?.amount;

    return MessageModel(
      id: chatMessageId,
      text: _summaryFor(event.eventType, ref),
      isMe: isMe,
      senderRole: senderRole,
      time: timestamp,
      type: _typeForEvent(event.eventType),
      taskTitle: order?.title,
      address: order?.area,
      date: workingDate,
      timeSlot: order?.workingStartTime,
      proposedBudget: amount,
      description: order?.description,
      offerStatus: offerStatus,
      jobState: backendStatus.toLowerCase(),
      orderId: order?.id,
      eventType: event.eventType,
      changesRequestId: ref?.id,
      changesType: ref?.changesType,
      proposedHour: ref?.proposedHour,
      proposedDateStr: ref?.proposedDate,
      proposedTime: ref?.proposedTime,
      proposedMessage: ref?.message,
      isRescheduleRequest: ref?.changesType == 'TIME' ||
          ref?.changesType == 'DATE' ||
          ref?.changesType == 'TIME_AND_DATE',
    );
  }

  String _summaryFor(String eventType, OrderChangesRequest? ref) {
    switch (eventType) {
      case OrderEventType.orderCreated:
        return 'Order requested';
      case OrderEventType.orderCounter:
        final budget = ref?.proposedBudget;
        return budget != null
            ? 'Counter offer: \$${budget.toStringAsFixed(2)}'
            : 'Counter offer';
      case OrderEventType.orderStatus:
        return 'Order status updated';
      case OrderEventType.orderCancel:
        return 'Cancellation request';
      case OrderEventType.orderChangeRequest:
        return 'New time proposed';
      case OrderEventType.orderHourSet:
        return 'Updated estimated hours';
      case OrderEventType.orderWorkStart:
        return 'Work started';
      case OrderEventType.orderCompleted: // ORDER_COMPLETEL (sic)
        return 'Work completed';
      case OrderEventType.orderUpdated:
        return 'Order updated';
      default:
        return 'Order event';
    }
  }

  Future<void> sendMessage(ChatModel chat, String text) async {
    if (chat.roomUuid == null || text.trim().isEmpty) return;

    final wsService = _findWsService();
    final wsConnected = wsService != null && wsService.isChatConnected.value;

    if (!wsConnected) {
      Get.snackbar(
        "Not Connected",
        "Reconnecting… please try again in a moment.",
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    // Optimistic UI update
    final sentMsg = MessageModel(
      text: text,
      isMe: true,
      senderRole: _currentRole,
      time: 'Now',
      type: MessageType.text,
    );
    chat.messages.add(sentMsg);
    chat.messages.refresh();

    wsService.sendChatMessage({'message': text, 'type': 'text'});
  }

  Future<ChatModel> startChat(int providerId, String name, {String? photo}) async {
    try {
      final room = await _chatRepo.startChat(providerId);
      final chat = ChatModel(
        name: name,
        avatar: photo ?? '',
        lastMessage: '',
        timeAgo: '',
        roomUuid: room.uuid,
        roomId: room.id,
      );
      chats.add(chat);
      return chat;
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
      rethrow;
    }
  }

  // ── WebSocket helpers ────────────────────────────────────────

  WebSocketService? _findWsService() {
    if (Get.isRegistered<WebSocketService>()) {
      return Get.find<WebSocketService>();
    }
    return null;
  }

  void connectToChatRoom(String roomUuid) {
    final ws = _findWsService();
    if (ws == null) return;
    _activeRoomUuid = roomUuid;
    _activeChatModel = chats.firstWhereOrNull((c) => c.roomUuid == roomUuid);
    ws.onChatMessage = _onWsChatMessage;
    // Spec §7.5: on reconnect, fill any gap of missed history.
    ws.onChatReconnected = (uuid) {
      final chat = chats.firstWhereOrNull((c) => c.roomUuid == uuid);
      if (chat != null) loadMessages(chat);
    };
    ws.connectToChat(roomUuid, _profileType);
  }

  void disconnectFromChatRoom() {
    final ws = _findWsService();
    if (ws == null) return;
    _activeRoomUuid = null;
    _activeChatModel = null;
    ws.onChatMessage = null;
    ws.onChatReconnected = null;
    ws.disconnectChat();
  }

  OrderEventBus? _findBus() {
    if (Get.isRegistered<OrderEventBus>()) {
      return Get.find<OrderEventBus>();
    }
    return null;
  }

  void _onWsChatMessage(Map<String, dynamic> data) {
    // Spec §9.1: every inbound frame has type == "chat_message".
    final outerType = data['type'] as String?;
    if (outerType != null && outerType != 'chat_message') {
      debugPrint('[WS] Ignoring unknown frame type: $outerType');
      return;
    }

    final messageType = (data['message_type'] as String?) ?? '';

    // Handle delete events
    if (messageType == 'delete') {
      final messageId = data['message_id'] as int?;
      if (_activeRoomUuid != null && messageId != null) {
        for (final c in chats) {
          if (c.roomUuid == _activeRoomUuid) {
            c.messages.removeWhere((m) => m.id == messageId);
            c.messages.refresh();
            break;
          }
        }
      }
      return;
    }

    // EVENT frames are processed even when no room is "active" so the
    // OrderEventBus can drive non-chat screens (My Jobs, Order list, etc.).
    if (messageType == 'EVENT') {
      _handleEventFrame(data);
      return;
    }

    if (_activeRoomUuid == null) return;

    final sender = ((data['sender'] as String?) ?? '').toUpperCase();
    final isMe = sender == _profileType.toUpperCase();
    final senderRole = isMe ? _currentRole : (_isProvider ? 'client' : 'provider');

    MessageModel msg;

    if (_isMediaMessageType(messageType)) {
      // Spec §8: attachments is `{}` (empty), not null, when not applicable.
      // Treat empty as missing so we don't build a broken media bubble.
      final rawAttachments = data['attachments'];
      final attachments = rawAttachments is Map<String, dynamic> &&
              rawAttachments.isNotEmpty
          ? rawAttachments
          : null;
      msg = MessageModel(
        id: data['id'] as int?,
        text: (data['content'] as String?) ?? '',
        isMe: isMe,
        senderRole: senderRole,
        time: data['timestamp']?.toString() ?? 'Now',
        type: _mapMediaMessageType(messageType),
        attachmentUrl: attachments?['url'] as String?,
        attachmentName: attachments?['name'] as String?,
        attachmentSize: (attachments?['size'] as num?)?.toInt(),
        attachmentMime: attachments?['mime'] as String?,
      );
    } else {
      msg = MessageModel(
        id: data['id'] as int?,
        text: (data['content'] as String?) ?? '',
        isMe: isMe,
        senderRole: senderRole,
        time: data['timestamp']?.toString() ?? 'Now',
        type: MessageType.text,
      );
    }

    for (final c in chats) {
      if (c.roomUuid == _activeRoomUuid) {
        c.messages.add(msg);
        c.messages.refresh();
        break;
      }
    }
  }

  /// Handles a `message_type:"EVENT"` chat frame.
  ///
  /// Behaviour by event_type:
  ///   - ORDER_STATUS / ORDER_UPDATED → update the existing card for that
  ///     order in place (no new card appended). This prevents the duplicated
  ///     card UI from before.
  ///   - ORDER_CREATED / ORDER_COUNTER → append an offer card (negotiation UI).
  ///   - ORDER_CANCEL / ORDER_CHANGE_REQUEST / ORDER_HOUR_SET → append a
  ///     system-event card; the receiver can Accept / Decline via REST.
  ///   - ORDER_WORK_START → append a system card; on the customer side fetch
  ///     the order detail to retrieve `confirmation_OTP` (spec §4.6).
  ///   - ORDER_COMPLETEL → append a "Work completed" system card with the
  ///     feedback CTA (note the deliberate L — spec §8 typo).
  ///
  /// The typed `OrderEvent` is also pushed onto the `OrderEventBus` so
  /// non-chat screens can react.
  void _handleEventFrame(Map<String, dynamic> data) {
    final roomUuid = _activeRoomUuid;
    final event = OrderEvent.fromChatFrame(data, roomUuid: roomUuid);

    // 1. Broadcast to global subscribers regardless of whether the room is
    //    currently open. Order list / My Jobs subscribe to this.
    _findBus()?.emit(event);

    // 2. If no chat view is open, we're done — the bus has already informed
    //    background screens.
    if (roomUuid == null) return;

    final chat = _activeChatModel ?? chats.firstWhereOrNull((c) => c.roomUuid == roomUuid);
    if (chat == null) return;

    final senderUpper = (event.sender ?? '').toUpperCase();
    final isMe = senderUpper == _profileType.toUpperCase();
    final senderRole =
        isMe ? _currentRole : (_isProvider ? 'client' : 'provider');
    final timestamp = event.timestamp ?? 'Now';
    final chatMessageId = event.chatMessageId;

    // 3. ORDER_STATUS / ORDER_UPDATED → update the existing card for this
    //    order in place. Spec §4.6: "Update the order header / chip".
    if (event.isStatusTransition) {
      final orderId = event.order?.id;
      MessageModel? existing;
      if (orderId != null) {
        existing = chat.messages.firstWhereOrNull(
          (m) => m.orderId == orderId &&
              (m.type == MessageType.offer ||
                  m.type == MessageType.quote ||
                  m.type == MessageType.systemEvent),
        );
      }
      if (existing != null) {
        final newStatus = event.order?.status ?? 'PENDING';
        existing.offerStatus = _mapOrderStatus(newStatus, existing.isMe);
        existing.jobState = newStatus.toLowerCase();
        chat.messages.refresh();
        return;
      }
      // Fall through to append if we haven't seen the order yet.
    }

    final msg = _buildEventMessage(
      event,
      isMe: isMe,
      senderRole: senderRole,
      chatMessageId: chatMessageId,
      timestamp: timestamp,
    );

    chat.messages.add(msg);
    chat.messages.refresh();

    // 4. ORDER_WORK_START on the customer side: fetch the OTP from order
    //    detail (the event frame does not carry it).
    if (event.eventType == OrderEventType.orderWorkStart &&
        !_isProvider &&
        event.order?.id != null) {
      _enrichWorkStartWithOtp(chat, msg, event.order!.id);
    }
  }

  Future<void> _enrichWorkStartWithOtp(
    ChatModel chat,
    MessageModel msg,
    int orderId,
  ) async {
    try {
      final detail = await _orderRepo.getCustomerOrderDetail(orderId);
      msg.confirmationOtp = detail.confirmationOtp;
      chat.messages.refresh();
    } catch (e) {
      debugPrint('Failed to fetch OTP for order #$orderId: $e');
    }
  }

  void _setupWebSocketNotifications() {
    final ws = _findWsService();
    if (ws == null) return;
    ws.onNotification = (data) {
      // Spec §5.2 shape: { notify_text, entity_type, entity, is_read }
      final notifyText = data['notify_text'] as String?;
      final entityType = (data['entity_type'] as String?)?.toLowerCase();
      final entityId = data['entity'];

      if (notifyText != null && notifyText.isNotEmpty) {
        Get.snackbar(
          'Notification',
          notifyText,
          snackPosition: SnackPosition.TOP,
          duration: const Duration(seconds: 4),
          mainButton: (entityType == 'order' && entityId is int)
              ? TextButton(
                  onPressed: () {
                    Get.closeAllSnackbars();
                    _openOrderDeepLink(entityId);
                  },
                  child: const Text('View'),
                )
              : null,
        );
      }

      // For order notifications, fetch the current order state and feed the
      // OrderEventBus. This is the only signal non-chat screens (Order list,
      // My Jobs) get when the matching chat WS isn't open — see the producer
      // contract in OrderEventBus.
      if (entityType == 'order' && entityId is int) {
        _enrichAndEmitOrderEvent(entityId);
      }

      // Chat-list updates need a refresh too.
      if (entityType == null || entityType == 'message' || entityType == 'chat') {
        loadRooms();
      }
    };
  }

  /// Fetches the current order and emits a synthetic OrderEvent to the bus so
  /// list screens can react. The notification frame itself carries only an
  /// order id (spec §5.2), so we hydrate from REST before broadcasting.
  Future<void> _enrichAndEmitOrderEvent(int orderId) async {
    final bus = _findBus();
    if (bus == null) return;
    try {
      final order = _isProvider
          ? await _orderRepo.getProviderOrderDetail(orderId)
          : await _orderRepo.getCustomerOrderDetail(orderId);
      final snapshot = OrderSnapshot(
        id: order.id,
        title: order.title,
        description: order.description,
        amount: order.amount,
        status: order.status,
        paymentStatus: order.paymentStatus,
        workingDate: order.workingDate,
        workingStartTime: order.workingStartTime,
        workingHour: order.workingHour,
        endTime: order.endTime,
        createdAt: order.createdAt,
      );
      // Use ORDER_UPDATED as a generic "something changed" marker — bus
      // subscribers always reload on any event regardless of type.
      bus.emit(OrderEvent(
        id: 0,
        eventType: OrderEventType.orderUpdated,
        order: snapshot,
      ));
    } catch (e) {
      debugPrint('Failed to enrich order #$orderId from notification: $e');
    }
  }

  void _openOrderDeepLink(int orderId) {
    // Navigate to whichever order detail screen matches the current role.
    // Fall back silently if the route isn't registered.
    try {
      final route = _isProvider ? '/my-job-detail' : '/order-detail';
      Get.toNamed(route, arguments: {'orderId': orderId});
    } catch (e) {
      debugPrint('Failed to deep-link to order #$orderId: $e');
    }
  }

  // ── Order negotiation actions — all wired to real APIs ───────

  Future<void> onAcceptQuote(MessageModel quote, ChatModel chat) async {
    final orderId = quote.orderId;
    if (orderId == null) {
      Get.snackbar("Error", "Order information missing.");
      return;
    }
    try {
      if (_isProvider) {
        await _orderRepo.acceptProviderOrder(orderId);
      } else {
        await _orderRepo.acceptOrder(orderId);
      }
      quote.offerStatus = 'accepted';
      isJobUnderNegotiation.value = false;
      chat.messages.refresh();
      Get.snackbar(
        "Accepted",
        "Order accepted successfully!",
        backgroundColor: Colors.green.shade100,
        colorText: Colors.green.shade900,
      );
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (e) {
      Get.snackbar("Error", "Failed to accept. Please try again.");
    }
  }

  Future<void> sendCounterOffer(
    ChatModel chat,
    MessageModel originalQuote,
    double newPrice,
    String currentRole,
    String message,
  ) async {
    final orderId = originalQuote.orderId;
    if (orderId == null) {
      Get.snackbar("Error", "Order information missing.");
      return;
    }
    try {
      if (_isProvider) {
        await _orderRepo.sendProviderCounterOffer(orderId, newPrice, message);
      } else {
        await _orderRepo.sendCounterOffer(orderId, newPrice, message);
      }
      originalQuote.offerStatus = 'countered';
      isJobUnderNegotiation.value = true;
      chat.messages.refresh();
      Get.snackbar("Sent", "Counter offer sent.");
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (e) {
      Get.snackbar("Error", "Failed to send counter offer.");
    }
  }

  void onDeclineQuote(MessageModel quote, ChatModel chat) {
    // Spec §4.6 / §6: there is no backend endpoint for "decline counter".
    // The order simply stays in its current state until one side accepts,
    // sends a fresh counter, or cancels. So decline is a local UI hint only:
    // we mark the card as declined but the server keeps the OrderChangesRequest
    // open (status=NO_RESPONSE) until a follow-up action.
    quote.offerStatus = 'declined';
    chat.messages.refresh();
    Get.snackbar("Declined", "You have declined the offer.",
        backgroundColor: Colors.red.shade100);
  }

  Future<void> cancelRequest(MessageModel msg, ChatModel chat,
      {String reason = "Cancelled by user"}) async {
    final orderId = msg.orderId;
    if (orderId == null) {
      // Fallback: local-only update (e.g. unsaved offer)
      msg.offerStatus = 'cancelled';
      msg.cancellationReason = reason;
      chat.messages.refresh();
      return;
    }
    try {
      if (_isProvider) {
        await _orderRepo.cancelProviderOrder(orderId, reason);
      } else {
        await _orderRepo.cancelOrder(orderId, reason);
      }
      msg.offerStatus = 'cancelled';
      msg.cancellationReason = reason;
      chat.messages.refresh();
      Get.snackbar("Cancelled", "Request cancelled successfully.",
          backgroundColor: Colors.grey.shade200);
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (e) {
      Get.snackbar("Error", "Failed to cancel. Please try again.");
    }
  }

  Future<void> processPayment(MessageModel offerMessage, ChatModel chat) async {
    final orderId = offerMessage.orderId;
    if (orderId == null) {
      Get.snackbar("Error", "Order information missing.");
      return;
    }
    try {
      await _orderRepo.payAndConfirm(orderId);
      offerMessage.offerStatus = 'paid';
      chat.messages.refresh();
      Get.snackbar(
        "Payment Confirmed",
        "Your order has been paid and confirmed!",
        backgroundColor: Colors.green.shade100,
        colorText: Colors.green.shade900,
      );
    } on ApiException catch (e) {
      Get.snackbar("Payment Error", e.message);
    } catch (e) {
      Get.snackbar("Error", "Payment failed. Please try again.");
    }
  }

  Future<void> setWorkHour(int orderId, int hours, {String? message}) async {
    try {
      await _orderRepo.setWorkHour(orderId, hours, message: message);
      Get.snackbar(
        "Updated",
        "Work hours set to $hours hour${hours == 1 ? '' : 's'}.",
        backgroundColor: Colors.green.shade100,
        colorText: Colors.green.shade900,
      );
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (e) {
      Get.snackbar("Error", "Failed to set hours. Please try again.");
    }
  }

  /// Responds to an `ORDER_CANCEL` request (status=CANCELLATION_REQUEST) by
  /// posting to the current role's `/cancel-accept/` endpoint with the
  /// `changes_request_id` echoed back from the event frame.
  ///
  /// [action] — "ACCEPT" or "DECLINED" (spec §7.2 cancel-accept).
  Future<void> respondToCancellation(
    MessageModel msg,
    ChatModel chat,
    String action,
  ) async {
    final orderId = msg.orderId;
    final requestId = msg.changesRequestId;
    if (orderId == null || requestId == null) {
      Get.snackbar('Error', 'Cancellation reference missing.');
      return;
    }
    try {
      if (_isProvider) {
        await _orderRepo.cancelAcceptProvider(orderId, requestId, action);
      } else {
        await _orderRepo.cancelAcceptCustomer(orderId, requestId, action);
      }
      msg.offerStatus = action == 'ACCEPT' ? 'cancelled' : 'pending';
      chat.messages.refresh();
      Get.snackbar(
        'Submitted',
        action == 'ACCEPT'
            ? 'Cancellation accepted. Refund initiated.'
            : 'Cancellation declined.',
      );
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    } catch (e) {
      Get.snackbar('Error', 'Failed to respond. Please try again.');
    }
  }

  /// Responds to an `ORDER_CHANGE_REQUEST` (time/date proposal) by posting
  /// `action="update"` to the current role's `/propose-new-time/` endpoint
  /// with the original `request_id` and the chosen `status`.
  ///
  /// [action] — "ACCEPT" or "DECLINED".
  Future<void> respondToTimeChange(
    MessageModel msg,
    ChatModel chat,
    String action,
  ) async {
    final orderId = msg.orderId;
    final requestId = msg.changesRequestId;
    if (orderId == null || requestId == null) {
      Get.snackbar('Error', 'Proposal reference missing.');
      return;
    }
    try {
      if (_isProvider) {
        await _orderRepo.providerProposeNewTime(
          orderId,
          action: 'update',
          requestId: requestId,
          status: action,
        );
      } else {
        await _orderRepo.customerProposeNewTime(
          orderId,
          action: 'update',
          requestId: requestId,
          status: action,
        );
      }
      msg.offerStatus = action == 'ACCEPT' ? 'accepted' : 'declined';
      chat.messages.refresh();
      Get.snackbar(
        'Submitted',
        action == 'ACCEPT' ? 'Time change accepted.' : 'Time change declined.',
      );
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    } catch (e) {
      Get.snackbar('Error', 'Failed to respond. Please try again.');
    }
  }

  /// Customer's response to an `ORDER_HOUR_SET` proposal.
  ///
  /// **Spec gap:** WEBSOCKET_ORDER_DOCUMENTATION.md §6 documents the
  /// `ORDER_HOUR_SET` event but does *not* document the endpoint to accept
  /// or decline it. Backend `OrderChangesRequest` plumbing is shared with
  /// time-change proposals, so we route through `/propose-new-time/`
  /// (action=update + SET_HOUR request_id). If the backend rejects this
  /// (changes_type mismatch), a dedicated endpoint must be added — confirm
  /// with the backend team before relying on this in production.
  Future<void> confirmHourChange(
    MessageModel msg,
    ChatModel chat,
    String action,
  ) {
    return respondToTimeChange(msg, chat, action);
  }

  /// Provider-side completion of work. The customer reads the 6-digit OTP
  /// from their `ORDER_WORK_START` banner and shares it; the provider enters
  /// it here. Backend transitions order → COMPLETED and broadcasts
  /// `ORDER_COMPLETEL` (sic) to the room.
  Future<void> completeWorkWithOtp(int orderId, String otp) async {
    try {
      await _orderRepo.completeWork(orderId, otp);
      Get.snackbar(
        'Completed',
        'Work marked complete.',
        backgroundColor: Colors.green.shade100,
        colorText: Colors.green.shade900,
      );
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    } catch (e) {
      Get.snackbar('Error', 'Failed to complete. Please try again.');
    }
  }

  /// Customer's rate-and-review CTA after receiving `ORDER_COMPLETEL`.
  Future<void> submitFeedback(int orderId, int rating, String review) async {
    try {
      if (_isProvider) {
        await _orderRepo.giveProviderFeedback(orderId, rating, review);
      } else {
        await _orderRepo.giveFeedback(orderId, rating, review);
      }
      Get.snackbar('Thanks!', 'Your feedback has been submitted.');
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    } catch (e) {
      Get.snackbar('Error', 'Failed to submit feedback. Please try again.');
    }
  }

  String _formatTimeAgo(String? isoTimestamp) {
    if (isoTimestamp == null || isoTimestamp.isEmpty) return '';
    final dt = DateTime.tryParse(isoTimestamp);
    if (dt == null) return isoTimestamp;
    final diff = DateTime.now().difference(dt.toLocal());
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${(diff.inDays / 7).floor()}w';
  }
}
