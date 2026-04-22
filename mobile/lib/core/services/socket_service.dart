import 'package:flutter/foundation.dart' show debugPrint;
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:get/get.dart';

import '../config/app_config.dart';
import '../storage/secure_storage.dart';

class SocketService extends GetxService {
  io.Socket? _socket;

  final isConnected = false.obs;

  /// Set to true during logout — prevents any reconnection or new connect() calls.
  bool _loggedOut = false;

  /// Persistent handler registry — survives socket reconnections.
  /// Key: event name, Value: list of handlers registered via [on].
  final _handlers = <String, List<Function(dynamic)>>{};

  io.Socket get socket {
    assert(_socket != null, 'Socket not initialized — call connect() first');
    return _socket!;
  }

  Future<SocketService> init() async => this;

  Future<void> connect() async {
    // Never reconnect after an explicit logout.
    if (_loggedOut) return;

    // If already connected, nothing to do.
    if (_socket?.connected == true) return;

    // If a socket exists but is just disconnected, reconnect it instead of
    // creating a new instance (which would lose all registered handlers).
    if (_socket != null) {
      _socket!.connect();
      return;
    }

    final token = await SecureStorageService.getAccessToken();
    if (token == null) return;

    _socket = io.io(
      appSocketUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .setAuth({'token': token})
          .setReconnectionAttempts(10)
          .setReconnectionDelay(1000)
          .build(),
    );

    _socket!
      ..onConnect((_) {
        isConnected.value = true;
        _reapplyHandlers();
        _flushPendingEmits();
        debugPrint('[Socket] Connected');
      })
      ..onReconnect((_) {
        debugPrint('[Socket] Reconnected');
        _reapplyHandlers();
        _flushPendingEmits();
      })
      ..onDisconnect((_) {
        isConnected.value = false;
        debugPrint('[Socket] Disconnected');
      })
      ..onConnectError((err) => debugPrint('[Socket] Connect error: $err'))
      ..connect();
  }

  /// Re-registers all stored handlers on the current socket.
  /// Called after connect/reconnect so handlers survive socket reuse.
  void _reapplyHandlers() {
    _handlers.forEach((event, handlers) {
      // socket.io accumulates listeners, so clear first then re-add.
      _socket?.off(event);
      for (final h in handlers) {
        _socket?.on(event, h);
      }
    });
  }

  void disconnect() {
    _heartbeatTimer?.cancel();
    _loggedOut = true; // block any future connect() calls
    final s = _socket;
    _socket = null; // null first so reconnect callbacks bail out
    isConnected.value = false;
    // Disconnect the Manager (stops internal reconnect timer) then the socket.
    try {
      s?.io.disconnect();
    } catch (_) {}
    try {
      s?.disconnect();
    } catch (_) {}
    try {
      s?.dispose();
    } catch (_) {}
  }

  /// Call this after a fresh login so connect() works again.
  void resetForLogin() {
    _loggedOut = false;
    _pendingEmits.clear();
    _handlers.clear();
  }

  /// Registers [handler] for [event] and stores it so it survives reconnects.
  void on(String event, Function(dynamic) handler) {
    _handlers.putIfAbsent(event, () => []).add(handler);
    _socket?.on(event, handler);
  }

  /// Removes ALL handlers for [event] from both the socket and the registry.
  void off(String event) {
    _handlers.remove(event);
    _socket?.off(event);
  }

  void emit(String event, dynamic data, {Function(dynamic)? ack}) {
    if (_socket?.connected != true) {
      _pendingEmits.add(_PendingEmit(event, data, ack));
      return;
    }
    if (ack != null) {
      _socket!.emitWithAck(event, data, ack: ack);
    } else {
      _socket!.emit(event, data);
    }
  }

  // ─── Offline message queue ────────────────────────────────────────────────
  final _pendingEmits = <_PendingEmit>[];

  void _flushPendingEmits() {
    final pending = List<_PendingEmit>.from(_pendingEmits);
    _pendingEmits.clear();
    for (final p in pending) {
      emit(p.event, p.data, ack: p.ack);
    }
  }

  // ─── Heartbeat ────────────────────────────────────────────────────────────
  // Note: Timer.periodic heartbeat is managed by ChatController.
  dynamic _heartbeatTimer;

  @override
  void onClose() {
    disconnect();
    super.onClose();
  }
}

class _PendingEmit {
  final String event;
  final dynamic data;
  final Function(dynamic)? ack;
  _PendingEmit(this.event, this.data, this.ack);
}
