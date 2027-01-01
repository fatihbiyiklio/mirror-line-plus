import 'dart:io';
import 'package:mirrorline/core/data/models/peer.dart';
import 'package:mirrorline/features/connection/connection_endpoint_guard.dart';

/// A gateway is only an address hint. The paired key is still required.
/// Prefer an existing on-link peer (e.g. home Wi-Fi) over the router.
String? hotspotCandidate({
  required Peer? peer,
  required Map<String, String>? route,
  required List<String> localIps,
  String? discoveredIp,
}) {
  if (peer == null ||
      peer.role != 'main' ||
      !hasCompletedRemotePeer(peer) ||
      route == null ||
      peer.port < 1024 ||
      peer.port > 65535) {
    return null;
  }
  final local = route['local'];
  final gateway = route['gateway'];
  final prefix = int.tryParse(route['prefix'] ?? '');
  if (local == null ||
      !localIps.contains(local) ||
      gateway == null ||
      prefix == null ||
      prefix < 1 ||
      prefix > 30 ||
      !isUsableEndpoint(ip: gateway, port: peer.port, localIps: localIps)) {
    return null;
  }
  final src = _privateV4(local);
  final dst = _privateV4(gateway);
  if (src == null || dst == null) return null;
  final mask = (1 << (32 - prefix)) - 1;
  bool onLink(int ip) => ((ip ^ src) & ~mask) == 0;
  if (!onLink(dst) || (dst & mask) == 0 || (dst & mask) == mask) return null;
  final previous = discoveredIp ?? peer.ip;
  final oldIp = _privateV4(previous);
  if (oldIp != null && onLink(oldIp) && !localIps.contains(previous)) {
    return null;
  }
  return gateway;
}

int? _privateV4(String value) {
  final bytes = InternetAddress.tryParse(value)?.rawAddress;
  if (bytes == null || bytes.length != 4) return null;
  if (bytes[0] != 10 &&
      !(bytes[0] == 172 && bytes[1] >= 16 && bytes[1] <= 31) &&
      !(bytes[0] == 192 && bytes[1] == 168)) {
    return null;
  }
  return bytes.fold<int>(0, (ip, byte) => (ip << 8) | byte);
}
