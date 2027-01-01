import 'package:mirrorline/features/connection/connection_facade.dart'
    show SendOrQueue;

/// Exchange exact event ids only. A command cannot erase another category
/// or records created after the confirmation dialog opened.
class HistoryClear {
  HistoryClear(
    this._type,
    this._isSource,
    this._send,
    this._remove,
    this._pending,
  );
  final String _type;
  final bool Function() _isSource;
  final SendOrQueue _send;
  final Future<void> Function(Iterable<String>) _remove;
  static const batchSize = 100;
  final _removed = <String>{};

  // Serialize across initial database load, catch-up and deletion. A short
  // tombstone window also protects against reordering at reconnection.
  Future<void> _pending;
  Future<void> ordered(Future<void> Function() operation) {
    final next = _pending.then((_) => operation());
    _pending = next.catchError((Object _) {});
    return next;
  }

  Future<void> clear(Iterable<String> ids) {
    final snapshot = ids.toSet().toList(growable: false);
    return ordered(() async {
      if (snapshot.isEmpty) return;
      final publish = _isSource();
      await _remove(snapshot);
      if (!publish) return;
      for (var start = 0; start < snapshot.length; start += batchSize) {
        await _send(_type, {
          'ids': snapshot.skip(start).take(batchSize).toList(),
        });
      }
    });
  }

  Future<void> receive(
    String type,
    Map<String, dynamic> data,
    Future<void> Function() apply,
  ) {
    return ordered(() async {
      if (type != _type) {
        if (!_removed.contains(data['id'])) await apply();
        return;
      }
      if (_isSource()) return;
      final ids = data['ids'];
      if (ids is! List ||
          ids.isEmpty ||
          ids.length > batchSize ||
          ids.any((v) => v is! String || v.isEmpty || v.length > 128)) {
        return;
      }
      final targets = ids.cast<String>().toSet();
      await _remove(targets);
      _removed.addAll(targets);
      while (_removed.length > 4096) {
        _removed.remove(_removed.first);
      }
    });
  }
}
