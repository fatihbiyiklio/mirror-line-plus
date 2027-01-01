import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';
import 'package:path_provider/path_provider.dart';
import 'package:mirrorline/features/iphone/wire.dart';
import 'package:mirrorline/features/iphone/history.dart';
import 'package:mirrorline/features/iphone/wake.dart';

const _bridge = MethodChannel('mirrorline/iphone');
const _storage = FlutterSecureStorage(
  iOptions: IOSOptions(
    accessibility: KeychainAccessibility.first_unlock_this_device,
  ),
);
const _linkKey = 'mirrorline.ios.source.v1';

class PhoneClient extends ChangeNotifier with WidgetsBindingObserver {
  PhoneLink? _link;
  String? _host;
  SecureSocket? _control, _audio;
  Timer? _retry, _ping;
  Feed feed = Feed();
  final _history = PhoneHistory();
  Timer? _save;
  int _generation = 0;
  int access = 0;
  bool online = false, loading = true, joining = false;
  String? proof, error;
  String name = 'Android';
  String? callId;
  bool live = false,
      shared = false,
      muted = false,
      speaker = false,
      ending = false;
  bool get paired => _link != null;
  bool _foreground = true;
  bool _disposed = false;
  String? get currentCall => callId ?? feed.ringing;
  String get caller {
    final row = feed.items['1/$currentCall'];
    final title = row?['title'] ?? '';
    return title != '' ? title : 'Bilinmeyen numara';
  }

  final _wakes = WakeQueue();
  Timer? _probe;
  bool wakeEnabled = false;
  String wakeState = 'Kapalı';
  int get _now => DateTime.now().millisecondsSinceEpoch;
  bool get _pending => wakeEnabled && _wakes.pending(_now).isNotEmpty;

  Future<void> setWake(bool enabled, {bool ask = true}) async {
    if (enabled && !paired) return;
    if (!enabled) {
      _probe?.cancel();
      _wakes.clear();
    }
    wakeEnabled = enabled;
    wakeState = enabled ? 'Bluetooth bekleniyor…' : 'Kapalı';
    if (!_disposed) notifyListeners();
    try {
      wakeEnabled =
          await _bridge.invokeMethod<bool>('wakeConfigure', {
            'enabled': enabled,
            'ask': ask,
            if (enabled) 'key': bluetoothKey(_link!.token),
          }) ??
          false;
    } on PlatformException {
      wakeEnabled = false;
      wakeState = 'Bluetooth başlatılamadı.';
    }
    if (!_disposed) notifyListeners();
  }

  void _flushWakes([String? signal]) {
    if (!_pending || _disposed || !paired) return;
    if (!online) {
      if (!joining) unawaited(connect());
      return;
    }
    try {
      for (final id in signal == null ? _wakes.pending(_now) : [signal]) {
        _send({'op': 'wake', 'signal': id});
      }
    } on IOException {
      // The socket may have gone stale while the app was suspended.
    }
    if (_probe?.isActive == true) return;
    final first = _wakes.pending(_now).firstOrNull;
    _probe = Timer(const Duration(milliseconds: 1400), () {
      if (!_pending || _disposed || currentCall != null) return;
      if (!_wakes.pending(_now).contains(first)) {
        _flushWakes();
        return;
      }
      _generation++;
      _reset();
      unawaited(connect());
    });
  }

  Future<void> _checkStorage() async {
    const key = 'mirrorline.storage.check';
    await _storage.write(key: key, value: 'test');
    final result = await _storage.read(key: key);
    await _storage.delete(key: key);
    if (result != 'test' || await _storage.read(key: key) != null) {
      throw StateError('Keychain');
    }
  }

  Future<void> start() async {
    WidgetsBinding.instance.addObserver(this);
    _bridge.setMethodCallHandler(_nativeEvent);
    try {
      if (const bool.fromEnvironment('ML_SIM_CHECK')) {
        await _checkStorage();
        final root = await getApplicationDocumentsDirectory();
        await File(
          '${root.path}/ml-sim-check',
        ).writeAsString('verified', flush: true);
      }
      final saved = await _storage.read(key: _linkKey);
      if (saved != null) {
        _link = PhoneLink.parse(saved, saved: true);
        try {
          final snapshot = await _history.read(_link!);
          if (snapshot != null) {
            name = snapshot['phoneName'];
            access = snapshot['access'];
            feed.items.addAll((snapshot['rows'] as Json).cast<String, Json>());
          }
        } catch (_) {
          error = 'Kayıtlar telefon bağlandığında yeniden alınacak.';
        }
      }
    } catch (e) {
      if (const bool.fromEnvironment('ML_SIM_CHECK')) {
        debugPrint(
          'MirrorLine simulator storage failure ${e is PlatformException ? e.code : e.runtimeType}',
        );
      }
      error = 'Eşleşme okunamadı. Telefonun kilidini açıp tekrar dene.';
    }
    if (_disposed) return;
    loading = false;
    notifyListeners();
    if (paired) unawaited(connect());
    if (paired &&
        await _bridge.invokeMethod<bool>('wakeEnabled') == true &&
        !_disposed) {
      await setWake(true, ask: false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground && _save?.isActive == true) _saveHistory();
    if (_foreground && paired && callId == null && !joining) {
      if (online) {
        _send({'op': 'ping'});
      } else {
        unawaited(connect());
      }
    }
  }

  void _saveHistory() {
    _save?.cancel();
    if (_link == null || !feed.complete) return;
    unawaited(
      _history.store(_link!, name, access, feed).catchError((Object _) {
        if (!_disposed && paired) {
          error = 'Geçmiş iPhone’a kaydedilemedi.';
          notifyListeners();
        }
      }),
    );
  }

  void _send(Json message) {
    if (!online || _control == null) throw const SocketException('Çevrimdışı');
    _control!.add(packet(message));
  }

  Future<void> scan(String raw) async {
    if (paired || joining) return;
    try {
      final link = PhoneLink.parse(raw);
      await connect(link);
    } on FormatException {
      error = 'Ayarlar → iPhone bağlantısı ekranındaki QR kodunu tara.';
      notifyListeners();
    }
  }

  Future<void> connect([PhoneLink? invitation]) async {
    final link = invitation ?? _link;
    if (link == null || joining || online || _disposed) return;
    _retry?.cancel();
    final epoch = ++_generation;
    joining = true;
    error = null;
    notifyListeners();
    SecureSocket? socket;
    var checkingStorage = invitation != null;
    try {
      if (checkingStorage) {
        await _checkStorage();
        checkingStorage = false;
      }
      String? host;
      Future<void> tryAddresses(Iterable<String> addresses) async {
        for (final ip in addresses.where(localIP).take(6)) {
          if (epoch != _generation) return;
          try {
            socket = await link.dial(ip);
            host = ip;
            return;
          } on IOException {
            continue;
          }
        }
      }

      await tryAddresses(link.hosts);
      if (socket == null && invitation == null && epoch == _generation) {
        final found = await _bridge
            .invokeListMethod<String>('discover')
            .timeout(const Duration(seconds: 5));
        await tryAddresses(found ?? []);
      }
      if (epoch != _generation) {
        socket?.destroy();
        return;
      }
      final client = socket;
      if (client == null) throw const SocketException('Ağ bulunamadı');
      _control = client;
      final input = Reader(client);
      if (invitation != null) {
        proof = link.proof;
        notifyListeners();
      }
      client.add(
        packet({
          'op': invitation == null ? 'open' : 'pair',
          'token': link.token,
          'history': 1,
          if (invitation != null) 'nonce': link.nonce,
        }),
      );
      final hello = await input.message().timeout(
        Duration(seconds: invitation == null ? 7 : 65),
      );
      if (hello['type'] != 'ready') throw const FormatException();
      if (epoch != _generation) return;
      final saved = link.remember(host!);
      if (invitation != null || host != link.hosts.first) {
        checkingStorage = true;
        await _storage.write(key: _linkKey, value: saved);
        if (await _storage.read(key: _linkKey) != saved) {
          throw StateError('Keychain');
        }
        checkingStorage = false;
      }
      if (epoch != _generation) return;
      _link = PhoneLink.parse(saved, saved: true);
      _host = host;
      name = hello['phoneName'] ?? 'Android';
      final mask = hello['access'] as int;
      if (access & ~mask != 0) await _history.clear();
      if (epoch != _generation) return;
      access = mask;
      // The source snapshot is authoritative. Never re-alert historical events.
      feed = Feed();
      online = true;
      joining = false;
      proof = null;
      notifyListeners();
      if (invitation != null && access & 1 != 0) {
        unawaited(_requestMic(epoch));
      }
      _ping = Timer.periodic(const Duration(seconds: 12), (_) {
        if (online && epoch == _generation) _send({'op': 'ping'});
      });
      _flushWakes();
      while (epoch == _generation) {
        final message = await input.message().timeout(
          const Duration(seconds: 36),
        );
        if (epoch != _generation) break;
        final last = feed.ringing;
        if (message['type'] == 'wake_result') {
          final kind = _wakes.resolve(
            message,
            _now,
            feed,
            busy: currentCall != null,
          );
          if (!_pending) _probe?.cancel();
          if (kind == 'test') {
            wakeState = 'Test başarılı · Bluetooth ve Wi-Fi bağlı';
          }
          if (wakeEnabled && const {'sms', 'note', 'test'}.contains(kind)) {
            unawaited(_bridge.invokeMethod<void>('wakeNotice', kind));
          }
        } else if (wakeEnabled &&
            hello['wakeVersion'] == 1 &&
            message['type'] == 'call_incoming') {
          final id = message['data']['id'] as String;
          if (_wakes.check(id)) _send({'op': 'checkRing', 'id': id});
        } else {
          if (message['type'] == 'call_status') {
            _wakes.ended(message['data']['id']);
          }
          feed.update(message);
        }
        if (message['receipt'] != null) {
          _send({'op': 'received', 'receipt': message['receipt']});
        }
        if (message['type'] == 'history_failed') {
          error = 'Geçmiş tam alınamadı.';
        }
        if (message['type'] == 'notification_result') {
          error = message['data']['ok'] == true
              ? 'Yanıt iletildi.'
              : 'Yanıt süresi doldu.';
        }
        if (message['type'] == 'sms_status' &&
            message['data']['status'] == 'failed') {
          error = 'SMS gönderilemedi.';
        }
        if (last != feed.ringing) {
          if (feed.ringing != null) {
            final reported = await _bridge.invokeMethod<bool>('ring', {
              'id': feed.ringing,
              'name': caller,
            });
            if (reported != true) {
              feed.ringing = null;
              error = 'iPhone arama ekranını açamadı.';
            }
          } else if (callId == null) {
            await _endNative();
          }
        }
        final type = message['type'] as String;
        if (type == 'call_status' &&
            callId != null &&
            message['data']['id'] == callId &&
            message['data']['status'] != 'answered') {
          _endAudio();
          await _endNative();
        }
        if (type != 'pong') {
          if (type == 'history_done' || type.endsWith('_delete')) {
            _saveHistory();
          } else if (feed.complete) {
            _save?.cancel();
            _save = Timer(const Duration(milliseconds: 450), _saveHistory);
          }
          notifyListeners();
        }
      }
    } catch (_) {
      if (epoch == _generation) {
        error = checkingStorage
            ? 'Eşleşme güvenli olarak saklanamadı. iPhone’un kilidini açıp tekrar dene.'
            : paired
            ? 'Bağlantı kesildi. Aynı Wi-Fi ağında yeniden denenecek.'
            : 'Eşleşme tamamlanmadı. Yerel ağ iznini ve QR kodunun süresini kontrol et.';
      }
    } finally {
      socket?.destroy();
      if (epoch == _generation) {
        _reset();
        notifyListeners();
        if (paired) {
          _retry = Timer(Duration(seconds: _pending ? 1 : 6), () {
            if (_foreground || _pending) unawaited(connect());
          });
        }
      }
    }
  }

  Future<void> _requestMic(int epoch) async {
    try {
      if (await microphone()) return;
    } on PlatformException {
      // A missing permission never answers a call on the Android source.
    }
    if (!_disposed && epoch == _generation && online) {
      error = 'Görüşme için Ayarlar’dan mikrofon erişimi ver.';
      notifyListeners();
    }
  }

  void _reset() {
    if (_save?.isActive == true) _saveHistory();
    _control?.destroy();
    _control = null;
    _probe?.cancel();
    _ping?.cancel();
    _retry?.cancel();
    joining = false;
    proof = null;
    online = false;
    if (currentCall != null) unawaited(_endNative());
    feed.disconnected();
    _endAudio();
  }

  Future<void> forget() async {
    _generation++;
    _reset();
    _link = null;
    await setWake(false);
    feed = Feed();
    access = 0;
    error = null;
    name = 'Android';
    await _storage.delete(key: _linkKey);
    await _history.clear();
    if (!_disposed) notifyListeners();
  }

  void dismiss() {
    error = null;
    notifyListeners();
  }

  void sendText(String address, String text, {String? key}) {
    if (!online || text.trim().isEmpty) return;
    final id = const Uuid().v4();
    if (key != null) {
      final reply = feed.replies[key];
      if (reply == null || access & 4 == 0) {
        error = 'Bu bildirime artık yanıt verilemiyor.';
      } else {
        _send({'op': 'reply', 'id': id, ...reply, 'text': text});
        error = 'Yanıt telefona gönderildi.';
      }
    } else if (access & 2 != 0) {
      _send({'op': 'sms', 'id': id, 'address': address, 'text': text});
      error = 'SMS isteği telefona gönderildi.';
    }
    notifyListeners();
  }

  Future<dynamic> _nativeEvent(MethodCall call) async {
    if (_disposed) return;
    if (call.method == 'wakeState' && wakeEnabled) {
      wakeState = call.arguments as String;
      notifyListeners();
      return;
    }
    if (call.method == 'noticeDenied' && wakeEnabled) {
      error = 'SMS ve test uyarıları için Ayarlar’dan bildirim izni ver.';
      notifyListeners();
      return;
    }
    if (call.method == 'wakeSignal') {
      final signal = call.arguments;
      if (wakeEnabled &&
          paired &&
          signal is String &&
          _wakes.offer(signal, _now)) {
        _flushWakes(signal);
      }
      return;
    }
    if (call.method == 'mic') {
      if (live && !ending && call.arguments is Uint8List) {
        final data = call.arguments as Uint8List;
        if (data.length == 640) {
          final frame = Uint8List(641)..[0] = 1;
          if (!muted) frame.setRange(1, 641, data);
          _audio?.add(frame);
        }
      }
      return;
    }
    final id = call.arguments;
    if (call.method == 'mute') {
      muted = id == true;
      notifyListeners();
      return;
    }
    if (id == null || id != currentCall) return;
    switch (call.method) {
      case 'answer':
        unawaited(_accept(id));
      case 'end':
        if (callId == null) {
          reject();
        } else {
          hangup();
        }
      case 'interrupted':
        feed.ringing = null;
        _endAudio();
        error = 'Ses durdu. Android telefonu kontrol et.';
        notifyListeners();
    }
  }

  Future<void> answer() async {
    if (!online || callId != null || feed.ringing == null) return;
    await _bridge.invokeMethod('answer', feed.ringing);
  }

  void reject() {
    if (online && callId == null && feed.ringing != null) {
      _send({'op': 'reject', 'id': feed.ringing});
      feed.ringing = null;
      unawaited(_endNative());
      notifyListeners();
    }
  }

  Future<void> _accept(String id) async {
    if (!online || callId != null || feed.ringing != id) return;
    callId = id;
    ending = false;
    notifyListeners();
    final epoch = _generation;
    SecureSocket? socket;
    try {
      final link = _link!;
      socket = await link.dial(_host!);
      if (epoch != _generation ||
          callId != id ||
          ending ||
          feed.ringing != id) {
        return;
      }
      _audio = socket;
      socket.add(packet({'op': 'answer', 'token': link.token, 'id': id}));
      socket.add([1]);
      final stream = Reader(socket);
      final route =
          (await stream.take(1).timeout(const Duration(seconds: 18))).first;
      if ((route != 1 && route != 3) || callId != id) {
        throw const FormatException();
      }
      shared = route == 1;
      live = true;
      notifyListeners();
      while (identical(_audio, socket)) {
        final kind =
            (await stream.take(1).timeout(const Duration(seconds: 6))).first;
        if (kind == 4 && ending) break;
        if (kind != 1) throw const FormatException();
        final pcm = await stream.take(640).timeout(const Duration(seconds: 5));
        if (!ending && callId == id) await _bridge.invokeMethod('play', pcm);
      }
    } catch (_) {
      if (callId == id) {
        error = live
            ? 'Ses kesildi. Android telefonu kontrol et.'
            : 'Ses açılamadı. Shizuku ve arama izinlerini kontrol et.';
      }
    } finally {
      socket?.destroy();
      if (callId == id && epoch == _generation) {
        feed.ringing = null;
        _endAudio();
        await _endNative();
        if (!_disposed) notifyListeners();
      }
    }
  }

  void hangup() {
    if (ending) return;
    if (!live) {
      _endAudio();
      unawaited(_endNative());
      notifyListeners();
      return;
    }
    ending = true;
    muted = true;
    _audio?.add([2]);
    notifyListeners();
    final active = _audio;
    Timer(const Duration(seconds: 4), () {
      if (identical(_audio, active) && ending) active?.destroy();
    });
  }

  void _endAudio() {
    _audio?.destroy();
    _audio = null;
    callId = null;
    live = ending = speaker = muted = shared = false;
  }

  Future<void> _endNative() async {
    try {
      await _bridge.invokeMethod('finish');
    } on PlatformException {
      return;
    }
  }

  Future<void> toggleMute() async {
    muted = !muted;
    notifyListeners();
    await _bridge.invokeMethod('mute', muted);
  }

  Future<void> toggleSpeaker() async {
    speaker = await _bridge.invokeMethod<bool>('speaker', !speaker) ?? false;
    if (!_disposed) notifyListeners();
  }

  Future<bool> microphone() async =>
      await _bridge.invokeMethod<bool>('permission') ?? false;
  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _reset();
    WidgetsBinding.instance.removeObserver(this);
    _bridge.setMethodCallHandler(null);
    super.dispose();
  }
}
