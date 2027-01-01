import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart' show SecretKey;
import 'package:mirrorline/core/security/key_store.dart';
import 'package:mirrorline/core/security/local_storage_crypto.dart';
import 'package:mirrorline/features/iphone/wire.dart';
import 'package:path_provider/path_provider.dart';

// A disposable, encrypted offline snapshot. History never grants a live
// action. A different pairing cannot read a previous enrolment's data.
class PhoneHistory {
  PhoneHistory({this.directory, this.key});
  final Directory? directory;
  final SecretKey? key;
  Future<void> _pending = Future.value();

  Future<File> _file() async {
    final root = directory ?? await getApplicationCacheDirectory();
    return File('${root.path}/mirrorline-iphone-v1');
  }

  String _binding(PhoneLink link) =>
      sha256.convert(utf8.encode(link.token)).toString();

  Future<Json?> read(PhoneLink link) async {
    final file = await _file();
    if (!await file.exists()) return null;
    final secret = key ?? await KeyStore.getLocalDatabaseKey();
    if (secret == null) return null;
    final raw = await LocalStorageCrypto.decrypt(
      secret,
      await file.readAsString(),
    );
    if (raw == null) return null;
    final data = jsonDecode(raw) as Json;
    return data['owner'] == _binding(link) ? data : null;
  }

  Future<void> _ordered(Future<void> Function() action) {
    final result = _pending.then((_) => action());
    _pending = result.catchError((Object _) {});
    return result;
  }

  Future<void> store(PhoneLink link, String name, int access, Feed feed) {
    final snapshot = jsonEncode({
      'owner': _binding(link),
      'phoneName': name,
      'access': access,
      'rows': feed.items,
    });
    return _ordered(() async {
      final secret = key ?? await KeyStore.ensureLocalDatabaseKey();
      final cipher = await LocalStorageCrypto.encrypt(secret, snapshot);
      final file = await _file();
      final tmp = File('${file.path}.new');
      await tmp.writeAsString(cipher, flush: true);
      await tmp.rename(file.path);
    });
  }

  Future<void> clear() => _ordered(() async {
    final file = await _file();
    if (key == null) await KeyStore.clearLocalDatabaseKey();
    for (final entry in [file, File('${file.path}.new')]) {
      if (await entry.exists()) await entry.delete();
    }
  });
}
