import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:mirrorline/features/iphone/wire.dart';

Uint8List bluetoothKey(String token) => Uint8List.fromList(
  Hmac(
    sha256,
    ascii.encode(token),
  ).convert(ascii.encode('MirrorLine BLE v1')).bytes,
);

/// BLE transports only a nonce. Content, permissions and current ringing state
/// come from the authenticated Android connection, even after suspension.
class WakeQueue {
  final _seen = <String, int>{};
  final _pending = <String>{};
  final _pattern = RegExp(r'^[0-9A-F]{16}$');
  final Set<String> _checking = {};
  final Set<String> _reported = {};

  void clear() {
    _pending.clear();
    _seen.clear();
    _checking.clear();
    _reported.clear();
  }

  List<String> pending(int now) {
    _pending.removeWhere((s) => now - _seen[s]! > 15000 || now < _seen[s]!);
    return _pending.toList();
  }

  bool offer(String signal, int now) {
    if (!_pattern.hasMatch(signal) || _seen.containsKey(signal)) return false;
    if (_seen.length >= 64) {
      _pending.remove(_seen.keys.first);
      _seen.remove(_seen.keys.first);
    }
    _seen[signal] = now;
    if (_pending.length >= 32) _pending.remove(_pending.first);
    _pending.add(signal);
    return true;
  }

  bool check(String id) {
    if (id.isEmpty || _reported.contains(id)) return false;
    if (_checking.length >= 16) _checking.remove(_checking.first);
    return _checking.add(id);
  }

  void ended(String id) {
    _checking.remove(id);
    if (_reported.length >= 64) _reported.remove(_reported.first);
    _reported.add(id);
  }

  String resolve(Json response, int now, Feed feed, {required bool busy}) {
    final signal = response['signal'];
    final id = response['id'];
    final kind = response['kind'];
    if (id is! String || signal is! String || kind is! String) return '';
    if (signal.isEmpty) {
      if (!_checking.remove(id) || kind != 'call') return '';
    } else {
      pending(now);
      if (!_pending.remove(signal)) return '';
    }
    if (kind == 'end') {
      ended(id);
      if (feed.ringing == id) feed.ringing = null;
    }
    if (kind == 'call') {
      final data = response['call'];
      if (busy ||
          id.isEmpty ||
          _reported.contains(id) ||
          data is! Json ||
          data['id'] != id ||
          feed.deleted.contains('1/$id')) {
        return '';
      }
      ended(id);
      feed.update({'type': 'call_incoming', 'data': data});
      // The initial snapshot may already contain this row.
      feed.ringing = id;
    }
    return kind;
  }
}
