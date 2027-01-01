import 'package:flutter_test/flutter_test.dart';
import 'package:mirrorline/core/data/models/peer.dart';
import 'package:mirrorline/features/connection/wifi_gateway.dart';

void main() {
  final paired = Peer(
    id: 'phone',
    deviceName: 'SIM',
    role: 'main',
    ip: '192.168.1.11',
    port: 45000,
    key: 'key',
    publicKey: 'paired-public-key',
    createdAt: DateTime(2026),
  );
  const route = {
    'local': '10.22.45.42',
    'gateway': '10.22.45.217',
    'prefix': '24',
  };
  String? hint({
    Peer? peer,
    Map<String, String>? wifi = route,
    List<String> local = const ['10.22.45.42'],
    String? discovered,
  }) => hotspotCandidate(
    peer: peer ?? paired,
    route: wifi,
    localIps: local,
    discoveredIp: discovered,
  );

  test('roaming to a non-.1 hotspot uses its actual default gateway', () {
    expect(hint(), '10.22.45.217');
    expect(hint(peer: paired.copyWith(ip: route['local'])), '10.22.45.217');
    expect(
      hint(wifi: {...route, 'gateway': '10.22.44.18', 'prefix': '23'}),
      '10.22.44.18',
    );
  });
  test('on-link phone and previous discovery take priority over a router', () {
    expect(hint(peer: paired.copyWith(ip: '10.22.45.31')), isNull);
    expect(hint(discovered: '10.22.45.28'), isNull);
    expect(hint(peer: paired.copyWith(ip: route['gateway'])), isNull);
  });
  test('only a paired handset and usable port qualify', () {
    expect(hint(peer: paired.copyWith(publicKey: '')), isNull);
    expect(hint(peer: paired.copyWith(role: 'source')), isNull);
    expect(hint(peer: paired.copyWith(port: 0)), isNull);
    expect(hint(peer: paired.copyWith(port: 65536)), isNull);
  });
  test('reject missing, stale, malformed, public and off-link routes', () {
    expect(hint(wifi: null), isNull);
    expect(hint(local: ['10.0.0.23']), isNull);
    for (final address in [
      '10.22.45.42',
      '10.22.45.0',
      '10.22.45.255',
      '127.0.0.1',
      '10.22.46.1',
      '8.8.8.8',
      '::1',
      'bad',
    ]) {
      expect(
        hint(wifi: {...route, 'gateway': address}),
        isNull,
        reason: address,
      );
    }
    for (final prefix in ['-1', '0', '31', '64', 'x', '25']) {
      expect(hint(wifi: {...route, 'prefix': prefix}), isNull, reason: prefix);
    }
  });
}
