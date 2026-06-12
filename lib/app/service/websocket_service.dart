import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'shared_prefs_helper.dart';
import '../core/constants/app_constants.dart';
import 'api_url.dart';

/// Manages WebSocket connections for real-time chat and notifications.
/// Connects to the Django Channels backend with JWT authentication.
class WebSocketService extends GetxService {
  WebSocketChannel? _chatChannel;
  WebSocketChannel? _notifyChannel;
  Timer? _chatReconnectTimer;
  Timer? _notifyReconnectTimer;

  int _chatRetryCount = 0;
  int _notifyRetryCount = 0;
  static const int _maxRetries = 5;

  final RxBool isChatConnected = false.obs;
  final RxBool isNotifyConnected = false.obs;

  /// Callback invoked when a chat message arrives from the WebSocket.
  void Function(Map<String, dynamic> data)? onChatMessage;

  /// Callback invoked when a notification arrives from the WebSocket.
  void Function(Map<String, dynamic> data)? onNotification;

  String get _wsBaseUrl {
    // Derive from the REST base URL so there is a single source of truth.
    // Strip the /api/v1 path suffix and swap http(s) → ws(s).
    final base = ApiUrl.baseUrl.replaceFirst(RegExp(r'/api/v1/?$'), '');
    return base.replaceFirst('https://', 'wss://').replaceFirst('http://', 'ws://');
  }

  Future<String?> _getToken() async {
    final token = await SharedPrefsHelper.getString(AppConstants.token);
    if (token.isEmpty) return null;
    return token;
  }

  // ── Chat WebSocket ──────────────────────────────────────────

  Future<void> connectToChat(String roomUuid, String profileType) async {
    await disconnectChat();
    _chatRetryCount = 0;
    await _doConnectChat(roomUuid, profileType);
  }

  Future<void> _doConnectChat(String roomUuid, String profileType) async {
    final token = await _getToken();
    if (token == null) {
      debugPrint('[WS] Cannot connect chat — no token');
      return;
    }

    final uri = Uri.parse(
      '$_wsBaseUrl/ws/chat/$roomUuid/${profileType.toUpperCase()}/?token=$token',
    );
    debugPrint('[WS] Connecting chat: $uri');

    try {
      _chatChannel = WebSocketChannel.connect(uri);
      isChatConnected.value = true;
      _chatRetryCount = 0;

      _chatChannel!.stream.listen(
        (data) {
          try {
            final decoded = jsonDecode(data as String) as Map<String, dynamic>;
            onChatMessage?.call(decoded);
          } catch (e) {
            debugPrint('[WS] Chat parse error: $e');
          }
        },
        onError: (error) {
          debugPrint('[WS] Chat error: $error');
          isChatConnected.value = false;
          _scheduleChatReconnect(roomUuid, profileType);
        },
        onDone: () {
          debugPrint('[WS] Chat closed');
          isChatConnected.value = false;
        },
      );
    } catch (e) {
      debugPrint('[WS] Chat connect failed: $e');
      isChatConnected.value = false;
      _scheduleChatReconnect(roomUuid, profileType);
    }
  }

  void _scheduleChatReconnect(String roomUuid, String profileType) {
    if (_chatRetryCount >= _maxRetries) {
      debugPrint('[WS] Chat: max retries reached, giving up');
      return;
    }
    _chatRetryCount++;
    final delay = Duration(seconds: _chatRetryCount * 3);
    debugPrint('[WS] Chat reconnect in ${delay.inSeconds}s (attempt $_chatRetryCount/$_maxRetries)');
    _chatReconnectTimer?.cancel();
    _chatReconnectTimer = Timer(delay, () => _doConnectChat(roomUuid, profileType));
  }

  Future<void> disconnectChat() async {
    _chatReconnectTimer?.cancel();
    _chatReconnectTimer = null;
    _chatRetryCount = 0;
    await _chatChannel?.sink.close();
    _chatChannel = null;
    isChatConnected.value = false;
  }

  void sendChatMessage(Map<String, dynamic> payload) {
    if (_chatChannel == null) {
      debugPrint('[WS] Cannot send — not connected');
      return;
    }
    _chatChannel!.sink.add(jsonEncode(payload));
  }

  // ── Notification WebSocket ──────────────────────────────────

  Future<void> connectToNotifications() async {
    if (isNotifyConnected.value) return;
    _notifyRetryCount = 0;
    await _doConnectNotifications();
  }

  Future<void> _doConnectNotifications() async {
    if (isNotifyConnected.value) return;

    final token = await _getToken();
    if (token == null) {
      debugPrint('[WS] Cannot connect notifications — no token');
      return;
    }

    final uri = Uri.parse('$_wsBaseUrl/ws/notification/?token=$token');
    debugPrint('[WS] Connecting notifications: $uri');

    try {
      _notifyChannel = WebSocketChannel.connect(uri);
      isNotifyConnected.value = true;
      _notifyRetryCount = 0;

      _notifyChannel!.stream.listen(
        (data) {
          try {
            final decoded = jsonDecode(data as String) as Map<String, dynamic>;
            onNotification?.call(decoded);
          } catch (e) {
            debugPrint('[WS] Notify parse error: $e');
          }
        },
        onError: (error) {
          debugPrint('[WS] Notify error: $error');
          isNotifyConnected.value = false;
          _scheduleNotifyReconnect();
        },
        onDone: () {
          debugPrint('[WS] Notify closed');
          isNotifyConnected.value = false;
          _scheduleNotifyReconnect();
        },
      );
    } catch (e) {
      debugPrint('[WS] Notify connect failed: $e');
      isNotifyConnected.value = false;
      _scheduleNotifyReconnect();
    }
  }

  void _scheduleNotifyReconnect() {
    if (_notifyRetryCount >= _maxRetries) {
      debugPrint('[WS] Notify: max retries reached, giving up');
      return;
    }
    _notifyRetryCount++;
    final delay = Duration(seconds: _notifyRetryCount * 5);
    debugPrint('[WS] Notify reconnect in ${delay.inSeconds}s (attempt $_notifyRetryCount/$_maxRetries)');
    _notifyReconnectTimer?.cancel();
    _notifyReconnectTimer = Timer(delay, () => _doConnectNotifications());
  }

  void disconnectNotifications() {
    _notifyReconnectTimer?.cancel();
    _notifyReconnectTimer = null;
    _notifyRetryCount = 0;
    _notifyChannel?.sink.close();
    _notifyChannel = null;
    isNotifyConnected.value = false;
  }

  @override
  void onInit() {
    super.onInit();
    // Attempt notification connection once token is likely available.
    // The reconnect timer will retry if the token isn't ready yet.
    Future.delayed(const Duration(milliseconds: 500), () {
      connectToNotifications();
    });
  }

  @override
  void onClose() {
    disconnectChat();
    disconnectNotifications();
    super.onClose();
  }
}
