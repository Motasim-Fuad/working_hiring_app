import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/repositories/chat_repository.dart';
import '../../../data/repositories/order_repository.dart';
import '../../../service/api_service.dart';
import '../../../service/websocket_service.dart';
import '../../main/controllers/main_controller.dart';

enum MessageType { text, offer, quote }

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

  /// Backend order ID — needed to make API calls (accept, counter, cancel, pay).
  final int? orderId;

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
    if (chat.roomId == null) return;
    try {
      final msgs = await _chatRepo.getMessages(chat.roomId!, profileType: _profileType);
      chat.messages.value = msgs.map((m) {
        final isMe = _isProvider
            ? m.senderRole == 'PROVIDER'
            : m.senderRole == 'CUSTOMER';
        final senderRole = isMe ? _currentRole : (_isProvider ? 'client' : 'provider');

        if (m.messageType == 'EVENT' && m.eventData != null) {
          final order = m.eventData!;
          final backendStatus = (order['status'] as String?) ?? 'PENDING';
          final offerStatus = _mapOrderStatus(backendStatus, isMe);
          DateTime? workingDate;
          final dateStr = order['working_date'] as String?;
          if (dateStr != null) workingDate = DateTime.tryParse(dateStr);
          return MessageModel(
            id: m.id,
            text: 'Request Form',
            isMe: isMe,
            senderRole: senderRole,
            time: m.createdAt ?? '',
            type: MessageType.offer,
            taskTitle: order['title'] as String?,
            address: order['area'] as String?,
            date: workingDate,
            timeSlot: order['working_start_time'] as String?,
            proposedBudget: double.tryParse((order['amount'] ?? '0').toString()),
            description: order['description'] as String?,
            offerStatus: offerStatus,
            jobState: backendStatus.toLowerCase(),
            orderId: order['id'] as int?,
          );
        }

        return MessageModel(
          id: m.id,
          text: m.text ?? '',
          isMe: isMe,
          senderRole: senderRole,
          time: m.createdAt ?? '',
          type: MessageType.text,
        );
      }).toList();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (e) {
      debugPrint('MessageController.loadMessages error: $e');
    }
  }

  String _mapOrderStatus(String backendStatus, bool isMe) {
    switch (backendStatus.toUpperCase()) {
      case 'ACCEPT':
        return 'accepted';
      case 'CONFIRM':
      case 'IN_PROGRESS':
        return 'paid';
      case 'COMPLETED':
        return 'paid';
      case 'CANCELLED':
      case 'CANCELLATION_REQUEST':
        return 'cancelled';
      default:
        return isMe ? 'sent' : 'pending';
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
    ws.onChatMessage = _onWsChatMessage;
    ws.connectToChat(roomUuid, _profileType);
  }

  void disconnectFromChatRoom() {
    final ws = _findWsService();
    if (ws == null) return;
    _activeRoomUuid = null;
    ws.onChatMessage = null;
    ws.disconnectChat();
  }

  void _onWsChatMessage(Map<String, dynamic> data) {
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

    if (_activeRoomUuid == null) return;

    final sender = ((data['sender'] as String?) ?? '').toUpperCase();
    final isMe = sender == _profileType.toUpperCase();
    final senderRole = isMe ? _currentRole : (_isProvider ? 'client' : 'provider');

    MessageModel msg;

    if (messageType == 'EVENT') {
      // Order event — render as an offer/negotiation card
      final event = data['event'] as Map<String, dynamic>?;
      final order = event?['order_object'] as Map<String, dynamic>?;
      if (order == null) return;

      final backendStatus = (order['status'] as String?) ?? 'PENDING';
      final offerStatus = _mapOrderStatus(backendStatus, isMe);
      DateTime? workingDate;
      final dateStr = order['working_date'] as String?;
      if (dateStr != null) workingDate = DateTime.tryParse(dateStr);

      msg = MessageModel(
        id: data['id'] as int?,
        text: 'Request Form',
        isMe: isMe,
        senderRole: senderRole,
        time: data['timestamp']?.toString() ?? 'Now',
        type: MessageType.offer,
        taskTitle: order['title'] as String?,
        address: order['area'] as String?,
        date: workingDate,
        timeSlot: order['working_start_time'] as String?,
        proposedBudget: double.tryParse((order['amount'] ?? '0').toString()),
        offerStatus: offerStatus,
        jobState: backendStatus.toLowerCase(),
        orderId: order['id'] as int?,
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

  void _setupWebSocketNotifications() {
    final ws = _findWsService();
    if (ws == null) return;
    ws.onNotification = (data) {
      final notifyText = data['notify_text'] as String?;
      if (notifyText != null && notifyText.isNotEmpty) {
        Get.snackbar(
          'Notification',
          notifyText,
          snackPosition: SnackPosition.TOP,
          duration: const Duration(seconds: 4),
        );
      }
      loadRooms();
    };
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
    // No dedicated backend endpoint for decline — update local state only.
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
