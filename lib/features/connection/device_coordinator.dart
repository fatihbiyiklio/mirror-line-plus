import 'dart:async';
import 'dart:convert';
import 'package:mirrorline/core/network/message_protocol.dart';
import 'package:mirrorline/core/telephony/telephony_channel.dart';

/// Only the first authenticated answer or decline may touch a ringing SIM
/// call. Reserve synchronously, before asking Android to start audio.
class CallClaims {
  String? _active;
  Object? _claim;

  void ring(String id) {
    if (_active == id) return;
    _active = id;
    _claim = null;
  }

  void finish(String id) {
    if (id == _active) {
      _active = null;
      _claim = null;
    }
  }

  void failedSetup(String id) {
    if (_active == id) _claim = null;
  }

  Future<bool> take(String id, Future<bool> Function() action) async {
    if (_active != id || _claim != null) return false;
    final claim = Object();
    _claim = claim;
    var accepted = false;
    try {
      accepted = await action();
      return accepted;
    } finally {
      if (!accepted && identical(claim, _claim)) _claim = null;
    }
  }
}

class DeviceCoordinator {
  final calls = CallClaims();
  final _sent = <String>{};
  bool newRequest(String id) {
    if (!RegExp(r'^[a-fA-F0-9-]{36}$').hasMatch(id) || !_sent.add(id)) {
      return false;
    }
    if (_sent.length > 1024) _sent.remove(_sent.first);
    return true;
  }

  static bool validSms(String address, String text) =>
      RegExp(r'^\+?[0-9]{3,15}$').hasMatch(address) &&
      text.trim().isNotEmpty &&
      text.length <= 1600;

  void publish(String type, Map<String, dynamic> payload) {
    final id = payload['id'];
    if (id is String) {
      if (type == MessageTypes.callIncoming) calls.ring(id);
      if (type == MessageTypes.callStatus) calls.finish(id);
    }
    unawaited(
      TelephonyChannel.invokeAction('deskSend', {
        'type': type,
        'payload': jsonEncode(payload),
      }),
    );
  }
}
