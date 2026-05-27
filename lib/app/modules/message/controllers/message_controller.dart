import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_images.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../service/api_service.dart';
import '../../i_need_help/payment/views/payment_view.dart';

enum MessageType { text, offer, quote }

class ChatModel {
  final String name;
  final String avatar;
  final String lastMessage;
  final String timeAgo;
  final bool isOnline;
  final bool hasUnread;
  final String? roomUuid;

  final RxList<MessageModel> messages;

  ChatModel({
    required this.name,
    required this.avatar,
    required this.lastMessage,
    required this.timeAgo,
    this.isOnline = false,
    this.hasUnread = false,
    this.roomUuid,
    List<MessageModel> messages = const [],
  }) : messages = messages.obs;
}

class MessageModel {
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
  String? job_state;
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

  MessageModel({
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
    this.job_state,
    this.description,
    this.photoUrl,
    this.clientRating,
    this.cancellationReason,
    this.counterMessage,
    DateTime? quoteExpiryTime,
  }) {
    if ((type == MessageType.offer || type == MessageType.quote) &&
        this.offerStatus == 'pending') {
      this.quoteExpiryTime =
          quoteExpiryTime ?? DateTime.now().add(const Duration(hours: 12));
    } else {
      this.quoteExpiryTime = quoteExpiryTime;
    }
  }
}

class MessageController extends GetxController {
  final ChatRepository _chatRepo;

  MessageController(this._chatRepo);

  final RxList<ChatModel> chats = <ChatModel>[].obs;
  final RxBool isLoadingRooms = false.obs;

  RxBool isDeclined = false.obs;
  RxBool isJobUnderNegotiation = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadRooms();
  }

  Future<void> loadRooms() async {
    isLoadingRooms.value = true;
    try {
      final rooms = await _chatRepo.getCustomerRooms();
      chats.value = rooms.map((r) => ChatModel(
        name: r.name ?? 'User',
        avatar: r.photo ?? AppImages.alexSmith,
        lastMessage: r.lastMessage ?? '',
        timeAgo: r.lastMessageTime ?? '',
        isOnline: r.isOnline ?? false,
        hasUnread: (r.unreadCount ?? 0) > 0,
        roomUuid: r.uuid,
      )).toList();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {}
    isLoadingRooms.value = false;
  }

  Future<void> loadMessages(ChatModel chat) async {
    if (chat.roomUuid == null) return;
    try {
      final msgs = await _chatRepo.getMessages(chat.roomUuid!);
      chat.messages.value = msgs.map((m) => MessageModel(
        text: m.text ?? '',
        isMe: m.isMe ?? false,
        senderRole: 'client',
        time: m.createdAt ?? '',
        type: MessageType.text,
      )).toList();
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
    } catch (_) {}
  }

  Future<void> sendMessage(ChatModel chat, String text) async {
    if (chat.roomUuid == null) return;
    final sentMsg = MessageModel(
      text: text,
      isMe: true,
      senderRole: 'client',
      time: 'Now',
      type: MessageType.text,
    );
    chat.messages.add(sentMsg);
    chat.messages.refresh();
    try {
      await _chatRepo.sendMessage(chat.roomUuid!, text);
    } on ApiException catch (e) {
      chat.messages.remove(sentMsg);
      chat.messages.refresh();
      Get.snackbar("Error", e.message);
    } catch (_) {
      chat.messages.remove(sentMsg);
      chat.messages.refresh();
      Get.snackbar("Error", "Message failed to send. Please try again.");
    }
  }

  Future<ChatModel> startChat(int providerId, String name, {String? photo}) async {
    try {
      final room = await _chatRepo.startChat(providerId);
      final chat = ChatModel(
        name: name,
        avatar: photo ?? AppImages.alexSmith,
        lastMessage: '',
        timeAgo: '',
        roomUuid: room.uuid,
      );
      chats.add(chat);
      return chat;
    } on ApiException catch (e) {
      Get.snackbar("Error", e.message);
      rethrow;
    }
  }

  void onAcceptQuote(MessageModel quote, ChatModel chat) {
    quote.offerStatus = 'accepted';
    isJobUnderNegotiation.value = false;
    chat.messages.refresh();
    Get.snackbar(
      "Accepted",
      "Job accepted successfully! Please proceed to payment.",
      backgroundColor: Colors.green.shade100,
      colorText: Colors.green.shade900,
    );
  }

  void sendCounterOffer(
    ChatModel chat,
    MessageModel originalQuote,
    double newPrice,
    String currentRole,
    String message,
  ) {
    originalQuote.offerStatus = 'countered';
    isJobUnderNegotiation.value = true;

    final counterMsg = MessageModel(
      text: "Counteroffer: \$${newPrice.toStringAsFixed(2)}",
      isMe: true,
      senderRole: currentRole,
      time: "Now",
      type: MessageType.quote,
      taskTitle: originalQuote.taskTitle,
      category: originalQuote.category,
      address: originalQuote.address,
      date: originalQuote.date,
      timeSlot: originalQuote.timeSlot,
      proposedBudget: newPrice,
      laborCost: newPrice,
      materialsCost: 0,
      duration: originalQuote.duration ?? "3 hrs",
      offerStatus: 'pending',
      description: originalQuote.description,
      photoUrl: originalQuote.photoUrl,
      clientRating: originalQuote.clientRating,
      counterMessage: message,
    );

    chat.messages.add(counterMsg);
    chat.messages.refresh();
  }

  void onDeclineQuote(MessageModel quote, ChatModel chat) {
    quote.offerStatus = 'declined';
    chat.messages.refresh();
    Get.snackbar("Declined", "You have declined the offer.", backgroundColor: Colors.red.shade100);
  }

  void cancelRequest(MessageModel msg, ChatModel chat, {String reason = "Client changed requirement"}) {
    msg.offerStatus = 'cancelled';
    msg.cancellationReason = reason;
    chat.messages.refresh();
    Get.snackbar("Cancelled", "Request cancelled successfully.", backgroundColor: Colors.grey.shade200);
  }

  void processPayment(MessageModel offerMessage, ChatModel chat) {
    Get.to(() => const PaymentView(), arguments: {
      'message': offerMessage,
    })?.then((result) {
      if (result == true) {
        offerMessage.offerStatus = 'paid';
        chat.messages.refresh();
      }
    });
  }
}
