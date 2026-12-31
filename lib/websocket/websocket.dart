import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

/// Wraps a WebSocket frame that failed to decode.
///
/// Consumers receiving this instead of a decoded payload should report the
/// wrapped [error] rather than processing the frame.
class WebSocketDecodeError {
  final Object error;

  const WebSocketDecodeError(this.error);
}

class WebSocket {
  static final WebSocket _instance = WebSocket._();
  WebSocketChannel? _channel;
  late final Stream<dynamic> _events;
  late final Stream<dynamic> _decodedEvents;
  int _connectionAtempts = 5;
  String _error = '';

  WebSocket._() {
    _channel = WebSocketChannel.connect(_convertUri());
    _channel?.ready.then((_) {}).catchError((e) {
      _error = 'WebSocket error => $e';
    });

    _events = _channel!.stream.asBroadcastStream();
    _decodedEvents = _events.map(_decodeFrame);
  }

  factory WebSocket() {
    return _instance;
  }

  /// Decoded frames, shared by every consumer.
  ///
  /// Each raw frame is JSON-decoded once and fanned out to all listeners,
  /// avoiding duplicated decoding work per subscriber. Frames that fail to
  /// decode are emitted as [WebSocketDecodeError].
  Stream<dynamic> get events => _decodedEvents;

  static dynamic _decodeFrame(dynamic frame) {
    try {
      return jsonDecode(frame);
    } catch (e) {
      return WebSocketDecodeError(e);
    }
  }

  Uri _convertUri() {
    final baseUri = Uri.base;

    return baseUri.replace(
      scheme: switch (baseUri.scheme) {
        'https' => 'wss',
        'http' => 'ws',
        _ => throw UnsupportedError('Unsuported scheme: ${baseUri.scheme}'),
      },
      path: '/ws',
    );
  }

  Future<void> _connect() async {
    while (_connectionAtempts > 0) {
      _channel = WebSocketChannel.connect(_convertUri());

      try {
        await _channel!.ready;
        _error = '';
        _connectionAtempts = 5;
      } catch (e) {
        _error = 'WebSocket Error => $e';
        _connectionAtempts--;
        continue;
      }
    }

    if (_error.isNotEmpty) {
      _connectionAtempts = 5;
      throw Exception(_error);
    }
  }

  Future<void> send(int chatIndex, Map<String, dynamic> content) async {
    if (_channel != null && _channel!.closeCode == null) {
      _channel!.sink.add(jsonEncode(content));
    } else {
      try {
        await _connect();

        send(chatIndex, content);
      } catch (e) {
        rethrow;
      }
    }
  }

  void dispose() async {
    await _channel?.sink.close();
  }
}
