import 'dart:async';
import 'package:mirrorline/core/data/models/peer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

enum LiveAction { answer, reply, voice }

enum ActionResult { submitted, disabled, unavailable, offline, unknown }

/// Consent on the SIM phone belongs to this particular pairing.
class LiveAccess {
  static String _key(Peer peer, LiveAction action) =>
      'live.${peer.id}.${peer.publicKey}.${action.name}';

  static String _audioKey(Peer peer) =>
      '${_key(peer, LiveAction.voice)}.sharedOnly';

  static Future<bool> sharedOnly(Peer peer) async {
    if (peer.role != 'source' || peer.publicKey.isEmpty) return false;
    return (await SharedPreferences.getInstance()).getBool(_audioKey(peer)) ??
        false;
  }

  static Future<bool> preferShared(Peer peer, bool value) async {
    if (peer.role != 'source' || peer.publicKey.isEmpty) return false;
    return (await SharedPreferences.getInstance()).setBool(
      _audioKey(peer),
      value,
    );
  }

  static Future<bool> allowed(Peer peer, LiveAction action) async {
    if (peer.role != 'source' || peer.publicKey.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key(peer, action)) ?? false;
  }

  static Future<bool> set(Peer peer, LiveAction action, bool value) async {
    if (peer.role != 'source' || peer.publicKey.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.setBool(_key(peer, action), value);
  }

  static Future<void> clear(Peer peer) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_audioKey(peer));
    for (final action in LiveAction.values) {
      await prefs.remove(_key(peer, action));
    }
  }
}

/// A live control is never queued or retried, even if the acknowledgement
/// is lost. The app accepting an action does not guarantee message delivery.
class LiveActions {
  final _pending = <String, Completer<ActionResult>>{};
  final _inFlight = <String>{};
  final Duration timeout;
  LiveActions({this.timeout = const Duration(seconds: 8)});

  Future<ActionResult> request(
    LiveAction action,
    String target,
    Future<bool> Function(Map<String, dynamic>) send, {
    String? packageName,
    String? text,
    String? offer,
  }) async {
    if (target.isEmpty ||
        (action == LiveAction.voice &&
            (offer == null ||
                !offer.startsWith('MLS1:') ||
                offer.length > 160)) ||
        (action == LiveAction.reply &&
            (packageName == null ||
                packageName.isEmpty ||
                text == null ||
                text.trim().isEmpty ||
                text.length > 2000))) {
      return ActionResult.unavailable;
    }
    if (!_inFlight.add(target)) return ActionResult.unavailable;
    final id = const Uuid().v4();
    final pending = Completer<ActionResult>();
    _pending[id] = pending;
    try {
      final sent = await send({
        'requestId': id,
        'action': action.name,
        'target': target,
        'packageName': ?packageName,
        'text': ?text,
        if (action == LiveAction.voice) 'offer': offer,
      }).timeout(timeout);
      if (!sent) return ActionResult.unknown;
      return await pending.future.timeout(
        timeout,
        onTimeout: () => ActionResult.unknown,
      );
    } catch (_) {
      return ActionResult.unknown;
    } finally {
      _pending.remove(id);
      _inFlight.remove(target);
    }
  }

  void receive(Map<String, dynamic> data) {
    final pending = _pending[data['requestId']];
    if (pending == null || pending.isCompleted) return;
    final result = ActionResult.values
        .where((e) => e.name == data['result'])
        .firstOrNull;
    pending.complete(result ?? ActionResult.unknown);
  }

  void disconnect() {
    for (final pending in _pending.values) {
      if (!pending.isCompleted) pending.complete(ActionResult.unknown);
    }
  }
}
