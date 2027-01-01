import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

typedef Json = Map<String, dynamic>;

bool localIP(String address) {
  final ip = InternetAddress.tryParse(address);
  if (ip == null ||
      ip.type != InternetAddressType.IPv4 ||
      ip.address != address) {
    return false;
  }
  final bytes = ip.rawAddress;
  return bytes[0] == 10 ||
      (bytes[0] == 192 && bytes[1] == 168) ||
      (bytes[0] == 172 && bytes[1] >= 16 && bytes[1] <= 31);
}

bool _secret(Object? value) =>
    value is String && RegExp(r'^[A-F0-9]{64}$').hasMatch(value);
String _randomToken() {
  final random = Random.secure();
  return List.generate(
    32,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join().toUpperCase();
}

class PhoneLink {
  final List<String> hosts;
  final String pin, token;
  final String? nonce;
  const PhoneLink._(this.hosts, this.pin, this.token, this.nonce);

  factory PhoneLink.parse(String text, {bool saved = false}) {
    if (text.length > 1024) throw const FormatException();
    final data = jsonDecode(text);
    if (data is! Json ||
        data['ml'] != 1 ||
        !_secret(data['pin']) ||
        !_secret(data[saved ? 'token' : 'nonce'])) {
      throw const FormatException();
    }
    final hosts = data['hosts'];
    if (hosts is! List ||
        hosts.isEmpty ||
        hosts.length > 4 ||
        hosts.any((ip) => ip is! String || !localIP(ip))) {
      throw const FormatException();
    }
    return PhoneLink._(
      List<String>.from(hosts),
      data['pin'],
      saved ? data['token'] : _randomToken(),
      saved ? null : data['nonce'],
    );
  }
  String get proof => sha256
      .convert(utf8.encode(token))
      .toString()
      .toUpperCase()
      .substring(0, 6);
  String remember(String host) => jsonEncode({
    'ml': 1,
    'pin': pin,
    'token': token,
    'hosts': {host, ...hosts}.take(4).toList(),
  });

  Future<SecureSocket> dial(String ip) async {
    if (!localIP(ip)) throw const FormatException();
    bool matches(X509Certificate c) =>
        sha256.convert(c.der).toString().toUpperCase() == pin;
    final socket = await SecureSocket.connect(
      ip,
      45680,
      context: SecurityContext(withTrustedRoots: false),
      onBadCertificate: matches,
      timeout: const Duration(seconds: 4),
    );
    final cert = socket.peerCertificate;
    if (cert == null || !matches(cert)) {
      socket.destroy();
      throw const HandshakeException('Telefon kimliği doğrulanamadı.');
    }
    socket.setOption(SocketOption.tcpNoDelay, true);
    return socket;
  }
}

// Android DataOutputStream uses a four-byte, big-endian byte length.
// A TLS chunk may contain half a header or several consecutive frames.
Uint8List packet(Json data) {
  final bytes = utf8.encode(jsonEncode(data));
  if (bytes.length > 32768) throw const FormatException();
  final result = Uint8List(4 + bytes.length);
  ByteData.sublistView(result).setUint32(0, bytes.length);
  result.setRange(4, result.length, bytes);
  return result;
}

class Reader {
  Reader(Stream<Uint8List> input) : _it = StreamIterator(input);
  final StreamIterator<Uint8List> _it;
  Uint8List _chunk = Uint8List(0);
  int _index = 0;
  Future<Uint8List> take(int count) async {
    final out = Uint8List(count);
    int written = 0;
    while (written < count) {
      if (_index == _chunk.length) {
        if (!await _it.moveNext()) {
          throw const SocketException('Bağlantı kesildi');
        }
        _chunk = _it.current;
        _index = 0;
      }
      final n = min(_chunk.length - _index, count - written);
      out.setRange(written, written + n, _chunk, _index);
      _index += n;
      written += n;
    }
    return out;
  }

  Future<Json> message() async {
    final size = ByteData.sublistView(await take(4)).getUint32(0);
    if (size < 2 || size > 300000) throw const FormatException();
    return jsonDecode(utf8.decode(await take(size))) as Json;
  }
}

class Feed {
  final Map<String, Json> items = {};
  final Set<String> deleted = {};
  final Map<String, Json> replies = {};
  final _parts = BytesBuilder(copy: false);
  String? ringing;
  bool complete = false;
  void disconnected() {
    replies.clear();
    _parts.clear();
    ringing = null;
    complete = false;
  }

  void update(Json message) {
    final type = message['type'] as String;
    if (type == 'history_fragment') {
      _parts.add(base64Decode(message['part']));
      if (_parts.length > 4 * 1024 * 1024) throw const FormatException();
      if (message['last'] == true) {
        final page = jsonDecode(utf8.decode(_parts.takeBytes())) as Json;
        if (!const {
          'call_history',
          'sms_history',
          'notification_history',
        }.contains(page['type'])) {
          throw const FormatException();
        }
        update(page);
      }
      return;
    }
    if (type == 'history_done') {
      complete = true;
      return;
    }
    if (!type.startsWith('call_') &&
        !type.startsWith('sms_') &&
        !type.startsWith('notification_')) {
      return;
    }
    final kind = type.startsWith('call_')
        ? 1
        : type.startsWith('sms_')
        ? 2
        : 3;
    final data = message['data'] as Json;
    if (type.endsWith('_delete')) {
      for (final id in data['ids'] as List) {
        final key = '$kind/$id';
        deleted.add(key);
        items.remove(key);
        replies.remove(key);
      }
      return;
    }
    if (type.endsWith('_history')) {
      for (final row in data['rows'] as List) {
        final key = '$kind/${row['id']}';
        if (!deleted.contains(key)) {
          items.putIfAbsent(key, () => {...row as Json, 'kind': kind});
        }
      }
      return;
    }
    if (type == 'notification_removed') {
      replies.removeWhere((_, value) => value['target'] == data['token']);
      return;
    }
    final id = data['id'];
    if (id is! String || id.isEmpty) return;
    final key = '$kind/$id';
    if (deleted.contains(key)) return;
    final old = items[key];
    if (type == 'call_info' || type == 'call_status' || type == 'sms_status') {
      if (type == 'call_status' && ringing == id) ringing = null;
      if (old != null) {
        if (data['status'] != null) old['status'] = data['status'];
        if (data['contact_name'] != null) old['title'] = data['contact_name'];
        if (data['number'] != null) old['address'] = data['number'];
      }
      return;
    }
    if (!const {
      'sms_copy',
      'sms_incoming',
      'notification_mirrored',
      'call_incoming',
    }.contains(type)) {
      return;
    }
    if (type == 'call_incoming' && old == null) ringing = id;
    if (type == 'notification_mirrored' && data['replyToken'] != null) {
      replies[key] = {
        'target': data['replyToken'],
        'packageName': data['packageName'],
      };
    }
    final address = data['address'] ?? data['number'] ?? '';
    final name = data['contact_name'] ?? data['title'] ?? '';
    items[key] = {
      'kind': kind,
      'id': id,
      'address': address,
      'title': name != ''
          ? name
          : kind == 3
          ? data['appName']
          : address,
      'body': data['body'] ?? data['text'] ?? '',
      'app': data['appName'],
      'status': type == 'call_incoming' ? 'ringing' : data['status'],
      'direction': type == 'sms_copy' ? 'outgoing' : 'incoming',
      'at': data['timestamp'] ?? DateTime.now().millisecondsSinceEpoch,
    };
  }
}
