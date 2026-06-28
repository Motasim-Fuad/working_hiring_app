// ================================================================
// FILE: message_controller.dart (Complete)
// ================================================================

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/order_event.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../data/repositories/order_repository.dart';
import '../../../service/api_service.dart';
import '../../../service/order_event_bus.dart';
import '../../../service/reviewed_orders.dart';
import '../../../service/websocket_service.dart';
import '../../main/controllers/main_controller.dart';
import '../../../service/api_url.dart';

// ─────────────────────────────────────────────────────────────
// Enums and Models
// ─────────────────────────────────────────────────────────────

enum MessageType {
  text,
  offer,
  quote,
  image,
  video,
  audio,
  file,
  systemEvent,
}

class ChatModel {
  final String name;
  final String avatar;
  final String lastMessage;
  final String timeAgo;
  final bool isOnline;
  final bool hasUnread;
  final String? roomUuid;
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
  String senderRole;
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
  String? attachmentUrl;
  String? attachmentName;
  int? attachmentSize;
  String? attachmentMime;
  List<String> orderAttachments;
  final int? orderId;
  String? eventType;
  int? changesRequestId;
  String? changesType;
  int? proposedHour;
  String? proposedDateStr;
  String? proposedTime;
  String? proposedMessage;
  String? confirmationOtp;

  /// ✅ NEW: how many ORDER_COUNTER rounds have happened on this order.
  /// 0 = original request, 1 = provider countered once, 2 = client
  /// countered back. The ChatView negotiation card reads this to decide
  /// who may Accept / Counter / Decline (see chat_view.dart rules).
  int counterCount;

  /// ✅ NEW: one-shot action guards. Once an action has been performed for
  /// this order it must not be offered again. These are set optimistically
  /// when the action succeeds, and re-derived from event history on reload
  /// (hours/completion have their own events; feedback is session-tracked).
  ///   hoursSet       → provider already set work hours → hide "Set Hours"
  ///   workCompleted  → work finished via OTP → hide OTP entry, show "done"
  ///   feedbackGiven  → client already rated → hide "Rate & Review"
  bool hoursSet;
  bool workCompleted;
  bool feedbackGiven;

  /// True if this message is a temporary optimistic placeholder (id < 0)
  bool get isTemporary => id != null && id! < 0;

  /// Creates a copy of this message with updated fields.
  MessageModel copyWith({
    int? id,
    String? text,
    bool? isMe,
    String? senderRole,
    String? time,
    MessageType? type,
    String? taskTitle,
    String? category,
    String? address,
    DateTime? date,
    String? offerStatus,
    String? timeSlot,
    String? jobState,
    double? budget,
    double? proposedBudget,
    bool? isRescheduleRequest,
    DateTime? proposedDate,
    String? proposedTimeSlot,
    double? laborCost,
    double? materialsCost,
    String? duration,
    DateTime? quoteExpiryTime,
    String? description,
    String? photoUrl,
    double? clientRating,
    String? cancellationReason,
    String? counterMessage,
    String? attachmentUrl,
    String? attachmentName,
    int? attachmentSize,
    String? attachmentMime,
    List<String>? orderAttachments,
    int? orderId,
    String? eventType,
    int? changesRequestId,
    String? changesType,
    int? proposedHour,
    String? proposedDateStr,
    String? proposedTime,
    String? proposedMessage,
    String? confirmationOtp,
    int? counterCount,
    bool? hoursSet,
    bool? workCompleted,
    bool? feedbackGiven,
  }) {
    return MessageModel(
      id: id ?? this.id,
      text: text ?? this.text,
      isMe: isMe ?? this.isMe,
      senderRole: senderRole ?? this.senderRole,
      time: time ?? this.time,
      type: type ?? this.type,
      taskTitle: taskTitle ?? this.taskTitle,
      category: category ?? this.category,
      address: address ?? this.address,
      date: date ?? this.date,
      offerStatus: offerStatus ?? this.offerStatus,
      timeSlot: timeSlot ?? this.timeSlot,
      jobState: jobState ?? this.jobState,
      budget: budget ?? this.budget,
      proposedBudget: proposedBudget ?? this.proposedBudget,
      isRescheduleRequest: isRescheduleRequest ?? this.isRescheduleRequest,
      proposedDate: proposedDate ?? this.proposedDate,
      proposedTimeSlot: proposedTimeSlot ?? this.proposedTimeSlot,
      laborCost: laborCost ?? this.laborCost,
      materialsCost: materialsCost ?? this.materialsCost,
      duration: duration ?? this.duration,
      quoteExpiryTime: quoteExpiryTime ?? this.quoteExpiryTime,
      description: description ?? this.description,
      photoUrl: photoUrl ?? this.photoUrl,
      clientRating: clientRating ?? this.clientRating,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      counterMessage: counterMessage ?? this.counterMessage,
      attachmentUrl: attachmentUrl ?? this.attachmentUrl,
      attachmentName: attachmentName ?? this.attachmentName,
      attachmentSize: attachmentSize ?? this.attachmentSize,
      attachmentMime: attachmentMime ?? this.attachmentMime,
      orderAttachments: orderAttachments ?? this.orderAttachments,
      orderId: orderId ?? this.orderId,
      eventType: eventType ?? this.eventType,
      changesRequestId: changesRequestId ?? this.changesRequestId,
      changesType: changesType ?? this.changesType,
      proposedHour: proposedHour ?? this.proposedHour,
      proposedDateStr: proposedDateStr ?? this.proposedDateStr,
      proposedTime: proposedTime ?? this.proposedTime,
      proposedMessage: proposedMessage ?? this.proposedMessage,
      confirmationOtp: confirmationOtp ?? this.confirmationOtp,
      counterCount: counterCount ?? this.counterCount,
      hoursSet: hoursSet ?? this.hoursSet,
      workCompleted: workCompleted ?? this.workCompleted,
      feedbackGiven: feedbackGiven ?? this.feedbackGiven,
    );
  }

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
    this.orderAttachments = const [],
    this.eventType,
    this.changesRequestId,
    this.changesType,
    this.proposedHour,
    this.proposedDateStr,
    this.proposedTime,
    this.proposedMessage,
    this.confirmationOtp,
    this.counterCount = 0,
    this.hoursSet = false,
    this.workCompleted = false,
    this.feedbackGiven = false,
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

  @override
  String toString() => 'MessageModel(id: $id, text: $text, isMe: $isMe, time: $time)';
}

// ─────────────────────────────────────────────────────────────
// Main Controller
// ─────────────────────────────────────────────────────────────

class MessageController extends GetxController {
  final ChatRepository _chatRepo;
  final OrderRepository _orderRepo;

  MessageController(this._chatRepo, this._orderRepo);

  // ─── State ──────────────────────────────────────────────────

  final RxList<ChatModel> chats = <ChatModel>[].obs;
  final RxBool isLoadingRooms = false.obs;
  String? _activeRoomUuid;
  ChatModel? _activeChatModel;

  final RxBool isDeclined = false.obs;
  final RxBool isJobUnderNegotiation = false.obs;

  // ─── Dependencies ───────────────────────────────────────────

  MainController get _mainCtrl => Get.find<MainController>();

  bool get _isProvider => _mainCtrl.activePhase.value == 2;

  String get _currentRole => _isProvider ? 'provider' : 'client';

  String get _profileType => _isProvider ? 'provider' : 'customer';

  // ─── Lifecycle ─────────────────────────────────────────────

  @override
  void onInit() {
    super.onInit();
    loadRooms();
    _setupWebSocketNotifications();
    ever(_mainCtrl.activePhase, (_) => loadRooms());
  }

  @override
  void onClose() {
    disconnectFromChatRoom();
    super.onClose();
  }

  // ─── Message History Loading ──────────────────────────────

  Future<void> loadMessages(ChatModel chat) async {
    final int? roomId = chat.roomId;
    final String? uuid = chat.roomUuid;
    debugPrint('[MSG] loadMessages start — roomId=$roomId uuid=$uuid');

    if (roomId != null) {
      try {
        final msgs = await _chatRepo.getMessages(roomId, profileType: _profileType);
        _processAndSetMessages(chat, msgs);
        return;
      } catch (e) {
        debugPrint('[MSG] loadMessages with roomId failed: $e, falling back to UUID');
      }
    }

    if (uuid != null && uuid.isNotEmpty) {
      try {
        final msgs = await _chatRepo.getMessagesByUuid(uuid, profileType: _profileType);
        _processAndSetMessages(chat, msgs);
        return;
      } catch (e) {
        debugPrint('[MSG] loadMessages with UUID failed: $e');
        Get.snackbar("Error", "Could not load message history.");
      }
    } else {
      debugPrint('[MSG] Neither roomId nor UUID available for history.');
    }
  }

  Future<void> loadRooms() async {
    if (isLoadingRooms.value) return;
    isLoadingRooms.value = true;
    try {
      final rooms = _isProvider
          ? await _chatRepo.getProviderRooms()
          : await _chatRepo.getCustomerRooms();

      final existingChats = <String, ChatModel>{};
      for (final c in chats) {
        if (c.roomUuid != null) {
          existingChats[c.roomUuid!] = c;
        } else if (c.roomId != null) {
          existingChats['id_${c.roomId}'] = c;
        }
      }

      final newChats = <ChatModel>[];
      for (final r in rooms) {
        ChatModel? existing;
        if (r.uuid != null) {
          existing = existingChats[r.uuid!];
        } else if (r.id != null) {
          existing = existingChats['id_${r.id}'];
        }

        if (existing != null) {
          final updatedChat = ChatModel(
            name: r.name ?? existing.name,
            avatar: r.photo ?? existing.avatar,
            lastMessage: r.lastMessage ?? existing.lastMessage,
            timeAgo: _formatTimeAgo(r.lastMessageTime) ?? existing.timeAgo,
            isOnline: r.isOnline ?? existing.isOnline,
            hasUnread: (r.unreadCount ?? 0) > 0 || existing.hasUnread,
            roomUuid: r.uuid,
            roomId: r.id,
            messages: existing.messages,
          );
          newChats.add(updatedChat);
        } else {
          newChats.add(ChatModel(
            name: r.name ?? 'User',
            avatar: r.photo ?? '',
            lastMessage: r.lastMessage ?? '',
            timeAgo: _formatTimeAgo(r.lastMessageTime),
            isOnline: r.isOnline ?? false,
            hasUnread: (r.unreadCount ?? 0) > 0,
            roomUuid: r.uuid,
            roomId: r.id,
          ));
        }
      }

      for (final c in existingChats.values) {
        final stillExists = newChats.any((nc) =>
        (c.roomUuid != null && nc.roomUuid == c.roomUuid) ||
            (c.roomId != null && nc.roomId == c.roomId));
        if (!stillExists) {
          newChats.add(c);
        }
      }

      chats.value = newChats;
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (e) {
      debugPrint('MessageController.loadRooms error: $e');
    }
    isLoadingRooms.value = false;
  }

  /// ✅ NEW: count how many ORDER_COUNTER events exist for an order in the
  /// raw API list, so the card can enforce the one-counter-each rule.
  int _countCountersForOrder(List<ChatMessageModel> msgs, int? orderId) {
    if (orderId == null) return 0;
    var count = 0;
    for (final m in msgs) {
      final type = (m.eventType ?? '').toUpperCase();
      final oid = (m.eventData?['id'] as num?)?.toInt();
      if (type == 'ORDER_COUNTER' && oid == orderId) count++;
    }
    return count;
  }

  void _processAndSetMessages(ChatModel chat, List<ChatMessageModel> msgs) {
    debugPrint('[MSG] got ${msgs.length} messages from API');
    final newMsgs = <MessageModel>[];

    final existingKeys = <String>{};
    final tempMessagesByOrderId = <int, MessageModel>{};

    for (final m in chat.messages) {
      if (m.orderId != null && m.eventType != null) {
        existingKeys.add('${m.orderId}_${m.eventType}');
      }
      if (m.isTemporary && m.orderId != null) {
        tempMessagesByOrderId[m.orderId!] = m;
      }
    }

    for (final m in msgs) {
      try {
        final isMe = _isProvider
            ? m.senderRole == 'PROVIDER'
            : m.senderRole == 'CUSTOMER';
        final senderRole = isMe ? _currentRole : (_isProvider ? 'client' : 'provider');
        final mtype = (m.messageType ?? '').toUpperCase();
        MessageModel? newMsg;

        if (mtype == 'EVENT') {
          final order = m.eventData != null ? OrderSnapshot.fromJson(m.eventData!) : null;
          final reference = m.referenceData != null ? OrderChangesRequest.fromJson(m.referenceData!) : null;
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
          newMsg = _buildEventMessage(
            event,
            isMe: isMe,
            senderRole: senderRole,
            chatMessageId: m.id,
            timestamp: m.createdAt ?? '',
          );
          // attach how many counters this order has seen so far
          if (newMsg != null && newMsg.orderId != null) {
            newMsg.counterCount =
                _countCountersForOrder(msgs, newMsg.orderId);
          }
        } else if (_isMediaMessageType(mtype)) {
          final att = m.attachmentData;
          newMsg = MessageModel(
            id: m.id,
            text: m.text ?? '',
            isMe: isMe,
            senderRole: senderRole,
            time: m.createdAt ?? '',
            type: _mapMediaMessageType(mtype),
            attachmentUrl: _absoluteUrl(att?['file_url'] as String?),
            attachmentName: att?['name'] as String?,
            attachmentSize: (att?['size'] as num?)?.toInt(),
            attachmentMime: att?['mime'] as String?,
          );
        } else {
          newMsg = MessageModel(
            id: m.id,
            text: m.text ?? '',
            isMe: isMe,
            senderRole: senderRole,
            time: m.createdAt ?? '',
            type: MessageType.text,
          );
        }

        if (newMsg != null) {
          if (newMsg.orderId != null && newMsg.eventType != null) {
            final key = '${newMsg.orderId}_${newMsg.eventType}';
            if (existingKeys.contains(key)) {
              debugPrint('[MSG] Skipping duplicate event: orderId=${newMsg.orderId}, eventType=${newMsg.eventType}');
              continue;
            }
            existingKeys.add(key);
          }

          if (newMsg.orderId != null && tempMessagesByOrderId.containsKey(newMsg.orderId)) {
            final tempMsg = tempMessagesByOrderId[newMsg.orderId!]!;
            final idx = chat.messages.indexOf(tempMsg);
            if (idx != -1) {
              final replacedMsg = newMsg.copyWith(id: tempMsg.id);
              chat.messages[idx] = replacedMsg;
              debugPrint('[MSG] Replaced temporary message (orderId=${newMsg.orderId}) with real API data');
              continue;
            }
          }

          newMsgs.add(newMsg);
        }
      } catch (e) {
        debugPrint('loadMessages: skipping malformed message id=${m.id}: $e');
      }
    }

    // ✅ Make sure EVERY card for an order carries the final counter count,
    // even cards that were added in earlier loads.
    final counterByOrder = <int, int>{};
    for (final m in [...chat.messages, ...newMsgs]) {
      if (m.orderId != null) {
        counterByOrder[m.orderId!] =
            _countCountersForOrder(msgs, m.orderId);
      }
    }
    for (final m in newMsgs) {
      if (m.orderId != null && counterByOrder.containsKey(m.orderId)) {
        m.counterCount = counterByOrder[m.orderId]!;
      }
    }
    for (final m in chat.messages) {
      if (m.orderId != null && counterByOrder.containsKey(m.orderId)) {
        m.counterCount = counterByOrder[m.orderId]!;
      }
    }

    // ✅ Re-derive one-shot guards from event history so a restart doesn't
    // bring back the Set Hours / Complete buttons for work already done.
    // (Feedback has no chat event, so it stays session-tracked.)
    final ordersWithHourSet = <int>{};
    final ordersCompleted = <int>{};
    for (final m in msgs) {
      final oid = (m.eventData?['id'] as num?)?.toInt();
      if (oid == null) continue;
      if (m.eventType == OrderEventType.orderHourSet) ordersWithHourSet.add(oid);
      if (m.eventType == OrderEventType.orderCompleted) ordersCompleted.add(oid);
    }
    for (final m in [...newMsgs, ...chat.messages]) {
      if (m.orderId == null) continue;
      if (ordersWithHourSet.contains(m.orderId)) m.hoursSet = true;
      if (ordersCompleted.contains(m.orderId)) m.workCompleted = true;
    }

    final historyIds = newMsgs.map((m) => m.id).whereType<int>().toSet();
    final liveOnly = chat.messages
        .where((m) => m.id == null || (!historyIds.contains(m.id) && !m.isTemporary))
        .toList();

    final allMsgs = <MessageModel>[...newMsgs, ...liveOnly];
    _sortMessages(allMsgs);
    chat.messages.value = allMsgs;
    debugPrint('[MSG] loaded ${newMsgs.length} history + ${liveOnly.length} live messages, sorted');
  }

  // ─── Message Sorting ───────────────────────────────────────

  void _sortMessages(List<MessageModel> messages) {
    messages.sort((a, b) {
      final DateTime? timeA = _parseTime(a.time);
      final DateTime? timeB = _parseTime(b.time);
      if (timeA == null && timeB == null) return 0;
      if (timeA == null) return 1;
      if (timeB == null) return -1;
      return timeA.compareTo(timeB);
    });
  }

  void sortChatMessages(ChatModel chat) {
    _sortMessages(chat.messages);
  }

  DateTime? _parseTime(String timeStr) {
    if (timeStr == 'Now' || timeStr.isEmpty) return null;
    try {
      return DateTime.parse(timeStr);
    } catch (_) {
      return null;
    }
  }

  // ─── Sending Messages ─────────────────────────────────────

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

    final tempId = -DateTime.now().millisecondsSinceEpoch;

    final sentMsg = MessageModel(
      id: tempId,
      text: text,
      isMe: true,
      senderRole: _currentRole,
      time: 'Now',
      type: MessageType.text,
    );

    chat.messages.add(sentMsg);
    _sortMessages(chat.messages);
    chat.messages.refresh();

    wsService.sendChatMessage({'message': text, 'type': 'text'});
  }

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

  // ─── WebSocket Message Handler (Incoming) ─────────────────

  void _onWsChatMessage(Map<String, dynamic> data) {
    debugPrint('[WS-IN] $data');
    final outerType = data['type'] as String?;
    if (outerType != null && outerType != 'chat_message') {
      debugPrint('[WS] Ignoring unknown frame type: $outerType');
      return;
    }

    final messageType = (data['message_type'] as String?) ?? '';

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

    if (messageType == 'EVENT') {
      _handleEventFrame(data);
      return;
    }

    if (_activeRoomUuid == null) return;

    final sender = ((data['sender'] as String?) ?? '').toUpperCase();
    final isMe = sender == _profileType.toUpperCase();
    final senderRole = isMe ? _currentRole : (_isProvider ? 'client' : 'provider');
    final wsId = data['id'] as int?;
    final wsText = (data['content'] as String?) ?? '';
    final wsTime = data['timestamp']?.toString() ?? 'Now';

    ChatModel? targetChat;
    for (final c in chats) {
      if (c.roomUuid == _activeRoomUuid) {
        targetChat = c;
        break;
      }
    }
    if (targetChat == null) return;

    MessageModel? tempMsg;
    if (wsId != null) {
      tempMsg = targetChat.messages.firstWhereOrNull(
            (m) => m.isTemporary && m.text == wsText && m.isMe == isMe,
      );
    }

    if (tempMsg != null && wsId != null) {
      final index = targetChat.messages.indexOf(tempMsg);
      if (index != -1) {
        final realMsg = tempMsg.copyWith(id: wsId, time: wsTime);
        targetChat.messages[index] = realMsg;
        _sortMessages(targetChat.messages);
        targetChat.messages.refresh();
        debugPrint('[WS] Replaced temporary message (id=$wsId)');
        return;
      }
    }

    MessageModel newMsg;
    if (_isMediaMessageType(messageType)) {
      final raw = data['attachments'];
      Map<String, dynamic>? att;
      if (raw is List && raw.isNotEmpty && raw.first is Map<String, dynamic>) {
        att = raw.first as Map<String, dynamic>;
      } else if (raw is Map<String, dynamic> && raw.isNotEmpty) {
        att = raw;
      }
      newMsg = MessageModel(
        id: wsId,
        text: wsText,
        isMe: isMe,
        senderRole: senderRole,
        time: wsTime,
        type: _mapMediaMessageType(messageType),
        attachmentUrl: _absoluteUrl((att?['file_url'] ?? att?['url']) as String?),
        attachmentName: att?['name'] as String?,
        attachmentSize: (att?['size'] as num?)?.toInt(),
        attachmentMime: att?['mime'] as String?,
      );
    } else {
      newMsg = MessageModel(
        id: wsId,
        text: wsText,
        isMe: isMe,
        senderRole: senderRole,
        time: wsTime,
        type: MessageType.text,
      );
    }

    targetChat.messages.add(newMsg);
    _sortMessages(targetChat.messages);
    targetChat.messages.refresh();
  }

  // ─── Event Frame Handler ──────────────────────────────────

  void _handleEventFrame(Map<String, dynamic> data) {
    final roomUuid = _activeRoomUuid;
    final event = OrderEvent.fromChatFrame(data, roomUuid: roomUuid);

    _findBus()?.emit(event);

    if (roomUuid == null) return;

    final chat = _activeChatModel ?? chats.firstWhereOrNull((c) => c.roomUuid == roomUuid);
    if (chat == null) return;

    final senderUpper = (event.sender ?? '').toUpperCase();
    final isMe = senderUpper == _profileType.toUpperCase();
    final senderRole = isMe ? _currentRole : (_isProvider ? 'client' : 'provider');
    final timestamp = event.timestamp ?? 'Now';
    final chatMessageId = event.chatMessageId;
    final orderId = event.order?.id;
    final eventType = event.eventType;

    // ✅ COUNTER handling (turn-based, no double count).
    // The person who sent the most recent counter is the one waiting; the
    // OTHER person acts. We update the single offer card for this order in
    // place: set the new price/message, flip senderRole to whoever sent this
    // counter, and bump the count. We SKIP our own echoed counter because
    // sendCounterOffer() already applied it optimistically — counting it
    // again here is what made the sender wrongly see "Accept" on their own
    // counter.
    if (eventType == OrderEventType.orderCounter && orderId != null) {
      if (isMe) {
        // My own counter coming back from the server — already applied
        // optimistically. Just make sure the UI is fresh.
        chat.messages.refresh();
        return;
      }
      final card = chat.messages.firstWhereOrNull(
            (m) =>
        m.orderId == orderId &&
            (m.type == MessageType.offer || m.type == MessageType.quote),
      );
      if (card != null) {
        card.counterCount += 1;
        card.senderRole = senderRole; // the other party proposed
        card.offerStatus = 'pending';
        if (event.reference?.proposedBudget != null) {
          card.proposedBudget = event.reference!.proposedBudget;
        } else if (event.order?.amount != null) {
          card.proposedBudget = event.order!.amount;
        }
        if ((event.reference?.message ?? '').isNotEmpty) {
          card.counterMessage = event.reference!.message;
        }
        chat.messages.refresh();
        debugPrint('[WS] Counter from other party applied to order $orderId '
            '(count=${card.counterCount}, sender=$senderRole)');
        return;
      }
      // No existing card yet — fall through to build a fresh one below.
    }

    if (orderId != null && eventType != null) {
      // NOTE: counters are handled above; for everything else, one card per
      // (order, eventType) is correct.
      final exists = chat.messages.any((m) =>
      m.orderId == orderId && m.eventType == eventType);
      if (exists) {
        debugPrint('[WS] Event already exists (orderId=$orderId, type=$eventType) — skipping duplicate');
        chat.messages.refresh();
        return;
      }
    } else {
      final exists = chat.messages.any((m) {
        if (chatMessageId != null && m.id == chatMessageId) return true;
        if (m.time == timestamp) return true;
        return false;
      });
      if (exists) {
        debugPrint('[WS] Event already exists (timestamp=$timestamp) — skipping duplicate');
        return;
      }
    }

    if (event.isStatusTransition) {
      if (orderId != null) {
        final existing = chat.messages.firstWhereOrNull(
              (m) => m.orderId == orderId &&
              (m.type == MessageType.offer ||
                  m.type == MessageType.quote ||
                  m.type == MessageType.systemEvent),
        );
        if (existing != null) {
          final newStatus = event.order?.status ?? 'PENDING';
          existing.offerStatus = _mapOrderStatus(newStatus, existing.isMe);
          existing.jobState = newStatus.toLowerCase();
          chat.messages.refresh();
          debugPrint('[WS] Updated existing card for order $orderId to status $newStatus');
          return;
        }
      }
    }

    final msg = _buildEventMessage(
      event,
      isMe: isMe,
      senderRole: senderRole,
      chatMessageId: chatMessageId,
      timestamp: timestamp,
    );
    // carry the current counter count onto the freshly built card
    if (orderId != null) {
      final cnt = chat.messages
          .where((m) => m.orderId == orderId)
          .fold<int>(0, (p, m) => m.counterCount > p ? m.counterCount : p);
      msg.counterCount = cnt;
    }

    if (orderId != null) {
      final tempMsg = chat.messages.firstWhereOrNull(
            (m) => m.isTemporary && m.orderId == orderId,
      );
      if (tempMsg != null) {
        final idx = chat.messages.indexOf(tempMsg);
        if (idx != -1) {
          final replacedMsg = msg.copyWith(id: tempMsg.id);
          chat.messages[idx] = replacedMsg;
          _sortMessages(chat.messages);
          chat.messages.refresh();
          debugPrint('[WS] Replaced temporary message (orderId=$orderId) with real event data');
          return;
        }
      }
    }

    chat.messages.add(msg);
    _sortMessages(chat.messages);
    chat.messages.refresh();

    if (event.eventType == OrderEventType.orderWorkStart &&
        !_isProvider &&
        event.order?.id != null) {
      _enrichWorkStartWithOtp(chat, msg, event.order!.id);
    }
  }

  // ─── WebSocket Connection Management ──────────────────────

  WebSocketService? _findWsService() {
    if (Get.isRegistered<WebSocketService>()) {
      return Get.find<WebSocketService>();
    }
    return null;
  }

  void connectToChatRoom(String roomUuid) {
    final ws = _findWsService();
    if (ws == null) return;

    // ✅ FIX: if we're already on this room AND the socket is live, do nothing.
    // This stops the connect/disconnect storm caused by ChatView rebuilds.
    if (_activeRoomUuid == roomUuid && ws.isChatConnected.value) {
      debugPrint('[WS] Already connected to room $roomUuid — keeping socket');
      // make sure the active chat reference is current
      _activeChatModel =
          chats.firstWhereOrNull((c) => c.roomUuid == roomUuid) ??
              _activeChatModel;
      return;
    }

    _activeRoomUuid = roomUuid;
    _activeChatModel = chats.firstWhereOrNull((c) => c.roomUuid == roomUuid);

    ws.onChatMessage = _onWsChatMessage;
    ws.onChatReconnected = (uuid) async {
      final chat = chats.firstWhereOrNull((c) => c.roomUuid == uuid);
      if (chat == null) return;
      await loadMessages(chat);
      debugPrint('[WS] Reconnected and reloaded messages for room $uuid');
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

  // ─── Notification Setup ────────────────────────────────────

  void _setupWebSocketNotifications() {
    final ws = _findWsService();
    if (ws == null) return;
    ws.onNotification = (data) {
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

      if (entityType == 'order' && entityId is int) {
        _enrichAndEmitOrderEvent(entityId);
      }

      if (entityType == null || entityType == 'message' || entityType == 'chat') {
        loadRooms();
      }
    };
  }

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
    try {
      final route = _isProvider ? '/my-job-detail' : '/order-detail';
      Get.toNamed(route, arguments: {'orderId': orderId});
    } catch (e) {
      debugPrint('Failed to deep-link to order #$orderId: $e');
    }
  }


  /// Turns a relative media path (e.g. "/media/chat/x.jpg") into a full URL.
  /// Already-absolute URLs (order attachments) pass through unchanged.
  String _absoluteUrl(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    if (raw.startsWith('http')) return raw;
    final u = Uri.parse(ApiUrl.baseUrl);
    final host = '${u.scheme}://${u.host}${u.hasPort ? ':${u.port}' : ''}';
    return raw.startsWith('/') ? '$host$raw' : '$host/$raw';
  }

  // ─── Utility Methods ───────────────────────────────────────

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
      case OrderEventType.orderCompleted:
        return MessageType.systemEvent;
      default:
        return MessageType.systemEvent;
    }
  }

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
      counterMessage: ref?.changesType == 'COUNTER' ? ref?.message : null,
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
      case OrderEventType.orderCompleted:
        return 'Work completed';
      case OrderEventType.orderUpdated:
        return 'Order updated';
      default:
        return 'Order event';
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

  /// Loads the ORDER's attachment URLs (images/files) from order detail and
  /// shows them on the offer card. The ORDER_CREATED chat event doesn't carry
  /// attachments, so we fetch them once per card here.
  Future<void> loadOrderAttachments(MessageModel msg) async {
    final orderId = msg.orderId;
    if (orderId == null || msg.orderAttachments.isNotEmpty) return;
    try {
      final detail = _isProvider
          ? await _orderRepo.getProviderOrderDetail(orderId)
          : await _orderRepo.getCustomerOrderDetail(orderId);
      final urls = (detail.attachments ?? [])
          .where((u) => u.trim().isNotEmpty)
          .toList();
      if (urls.isEmpty) return;
      msg.orderAttachments = urls;
      for (final c in chats) {
        if (c.messages.contains(msg)) {
          c.messages.refresh();
          break;
        }
      }
    } catch (e) {
      debugPrint('loadOrderAttachments failed for #$orderId: $e');
    }
  }


  OrderEventBus? _findBus() {
    if (Get.isRegistered<OrderEventBus>()) {
      return Get.find<OrderEventBus>();
    }
    return null;
  }

  // ─── Starting a new chat ───────────────────────────────────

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

  // ─── Delete Message ────────────────────────────────────────

  void deleteMessage(ChatModel chat, MessageModel msg) {
    final ws = _findWsService();
    final msgId = msg.id;
    final roomUuid = chat.roomUuid;
    if (ws == null || !ws.isChatConnected.value || msgId == null || roomUuid == null) {
      return;
    }
    ws.sendChatDelete(messageId: msgId, roomUuid: roomUuid);
    chat.messages.removeWhere((m) => m.id == msgId);
    chat.messages.refresh();
  }

  // ─── Order Actions (Accept, Counter, etc.) ────────────────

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
      // ✅ optimistic: flip the turn to the OTHER party immediately.
      // We set senderRole = me (I just proposed), bump the count once, and
      // update the price/message. Because turn is derived from "who proposed
      // last", my own buttons disappear right away and I see "Waiting".
      // The server echo of MY counter is ignored in _handleEventFrame so the
      // count is never doubled.
      for (final m in chat.messages) {
        if (m.orderId == orderId) {
          m.counterCount += 1;
          m.senderRole = _currentRole;
          m.offerStatus = 'pending';
          m.proposedBudget = newPrice;
          m.counterMessage = message;
        }
      }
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
    quote.offerStatus = 'declined';
    chat.messages.refresh();
    Get.snackbar("Declined", "You have declined the offer.",
        backgroundColor: Colors.red.shade100);
  }

  Future<void> cancelRequest(MessageModel msg, ChatModel chat,
      {String reason = "Cancelled by user"}) async {
    final orderId = msg.orderId;
    if (orderId == null) {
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
      // ✅ one-shot: hide the Set Hours button for this order from now on.
      _setOrderFlag(orderId, hoursSet: true);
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

  /// Sets a one-shot action flag on every card of [orderId] across all chats,
  /// so the corresponding button disappears everywhere it might be shown.
  void _setOrderFlag(
      int orderId, {
        bool? hoursSet,
        bool? workCompleted,
        bool? feedbackGiven,
      }) {
    for (final c in chats) {
      var changed = false;
      for (final m in c.messages) {
        if (m.orderId != orderId) continue;
        if (hoursSet != null) {
          m.hoursSet = hoursSet;
          changed = true;
        }
        if (workCompleted != null) {
          m.workCompleted = workCompleted;
          changed = true;
        }
        if (feedbackGiven != null) {
          m.feedbackGiven = feedbackGiven;
          changed = true;
        }
      }
      if (changed) c.messages.refresh();
    }
  }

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
      final apiStatus =
      action.toUpperCase() == 'ACCEPT' ? 'accept' : 'decline';
      if (_isProvider) {
        await _orderRepo.providerProposeNewTime(
          orderId,
          action: 'update',
          requestId: requestId,
          status: apiStatus,
        );
      } else {
        await _orderRepo.customerProposeNewTime(
          orderId,
          action: 'update',
          requestId: requestId,
          status: apiStatus,
        );
      }
      msg.offerStatus =
      action.toUpperCase() == 'ACCEPT' ? 'accepted' : 'declined';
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

  Future<void> confirmHourChange(
      MessageModel msg,
      ChatModel chat,
      String action,
      ) {
    return respondToTimeChange(msg, chat, action);
  }

  Future<void> completeWorkWithOtp(int orderId, String otp) async {
    try {
      await _orderRepo.completeWork(orderId, otp);
      // ✅ one-shot: hide the OTP entry / Complete Work button now.
      _setOrderFlag(orderId, workCompleted: true);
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

  Future<void> submitFeedback(int orderId, int rating, String review) async {
    try {
      // ✅ FIX: use the endpoint matching the current mode. The 404
      // "No Order matches" in the log was the customer endpoint being
      // called while in provider mode.
      if (_isProvider) {
        await _orderRepo.giveProviderFeedback(orderId, rating, review);
      } else {
        await _orderRepo.giveFeedback(orderId, rating, review);
      }
      // ✅ one-shot: hide the Rate & Review button now.
      _setOrderFlag(orderId, feedbackGiven: true);
      // ✅ sync with the Order / MyJob sections so their feedback button
      // hides too.
      ReviewedOrders.mark(orderId);
      Get.snackbar('Thanks!', 'Your feedback has been submitted.');
    } on ApiException catch (e) {
      Get.snackbar('Error', e.message);
    } catch (e) {
      Get.snackbar('Error', 'Failed to submit feedback. Please try again.');
    }
  }

  // ─── Time Formatting ───────────────────────────────────────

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