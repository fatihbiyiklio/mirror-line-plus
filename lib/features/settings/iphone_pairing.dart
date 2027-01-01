import 'package:mirrorline/shared/mobile_components.dart';
import 'dart:async';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoSwitch;
import 'package:mirrorline/core/telephony/telephony_channel.dart';
import 'package:mirrorline/shared/material.dart';
import 'package:mirrorline/shared/mobile_surface.dart';
import 'package:qr_flutter/qr_flutter.dart';

class IphonePairing extends StatefulWidget {
  const IphonePairing({super.key, required this.refreshSource});
  final Future<void> Function() refreshSource;
  @override
  State<IphonePairing> createState() => _PairState();
}

class _PairState extends State<IphonePairing> with WidgetsBindingObserver {
  Timer? timer;
  bool visible = true, checking = false, busy = false;
  int mask = 3;
  Map<String, dynamic> state = {};
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.refreshSource().whenComplete(refresh);
    timer = Timer.periodic(const Duration(seconds: 1), (_) => refresh());
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(TelephonyChannel.invokeAction('iosCancel'));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState value) {
    visible = value == AppLifecycleState.resumed;
    if (!visible) {
      unawaited(TelephonyChannel.invokeAction('iosCancel'));
    } else {
      refresh();
    }
  }

  Future<void> refresh() async {
    if (!mounted || checking || !visible) return;
    checking = true;
    try {
      final data = await TelephonyChannel.iphoneStatus();
      if (!mounted) return;
      if (data['paired'] == true && state['paired'] != true) {
        unawaited(widget.refreshSource());
      }
      setState(() {
        state = data;
        if (data['paired'] == true) mask = data['access'] as int;
      });
    } catch (_) {
      if (mounted) {
        setState(() => state = {'error': 'Bağlantı bilgileri alınamadı.'});
      }
    } finally {
      checking = false;
    }
  }

  Future<void> wake(bool enabled) async {
    if (busy) return;
    if (enabled &&
        (await DeviceInfoPlugin().androidInfo).version.sdkInt >= 31) {
      final grants = await [
        Permission.bluetoothAdvertise,
        Permission.bluetoothConnect,
      ].request();
      if (!mounted) return;
      if (grants.values.any((status) => !status.isGranted)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bluetooth için Yakındaki cihazlar izni gerekiyor.'),
            action: SnackBarAction(
              label: 'Ayarlar',
              onPressed: openAppSettings,
            ),
          ),
        );
        return;
      }
    }
    if (mounted) await act('iosWake', enabled: enabled);
  }

  Future<void> act(String op, {int? access, bool? enabled}) async {
    if (busy) return;
    if (op == 'iosForget') {
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('iPhone bağlantısı kaldırılsın mı?'),
          content: const Text(
            'Bu iPhone’un erişimi kesilir. Diğer cihazlar bağlı kalır.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Vazgeç'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Kaldır'),
            ),
          ],
        ),
      );
      if (yes != true || !mounted) return;
    }
    setState(() => busy = true);
    final ok = await TelephonyChannel.invokeAction(op, {
      'access': '${access ?? mask}',
      'proof': state['verify'] ?? '',
      if (enabled != null) 'enabled': enabled.toString(),
    });
    if (!mounted) return;
    if (ok && op == 'iosWakeTest') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sinyal gönderildi. iPhone’daki test sonucunu kontrol et.',
          ),
        ),
      );
    }
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'İşlem yapılamadı. Bağlantıyı kontrol edip tekrar dene.',
          ),
        ),
      );
    }
    if (op == 'iosForget' || op == 'iosAccess') {
      await widget.refreshSource();
    }
    await refresh();
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final paired = state['paired'] == true;
    final pending = state['generating'] == true;
    final qr = state['qr'] as String?;
    final proof = state['verify'] as String?;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('iPhone bağlantısı')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (!pending && !paired) const Center(child: PhoneArt()),
          if (paired)
            const Center(
              child: MobileBadge(Icons.phone_iphone_rounded, size: 58),
            ),
          if (qr != null)
            Center(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.all(16),
                child: QrImageView(
                  data: qr,
                  size: 222,
                  semanticsLabel: 'Tek kullanımlık iPhone eşleşme kodu',
                ),
              ),
            ),
          const SizedBox(height: 16),
          Text(
            paired
                ? (state['online'] == true ? 'iPhone bağlı' : 'iPhone eşleşti')
                : proof != null
                ? 'Kodu karşılaştır'
                : pending
                ? 'iPhone ile tara'
                : 'iPhone ekle',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          if (proof != null)
            Text(
              proof,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineLarge?.copyWith(
                letterSpacing: 6,
                fontWeight: FontWeight.bold,
              ),
            ),
          const SizedBox(height: 8),
          Text(
            paired
                ? 'Bu iPhone ile paylaşmak istediğin bilgileri seç.'
                : proof != null
                ? 'Yalnızca iPhone’da da aynı kod görünüyorsa onayla.'
                : pending
                ? 'MirrorLine Plus’ta QR Tara’yı aç. Kod ${state["left"]} saniye sonra yenilenir.'
                : 'İki telefonu aynı Wi-Fi ağına bağla veya bu telefonun mobil erişim noktasını kullan.',
            style: TextStyle(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 15,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 22),
          const MobileHeading('iPhone ile paylaş'),
          Card(
            child: Column(
              children: [
                for (int i = 1; i <= 3; i++)
                  ListTile(
                    leading: EventIcon(i),
                    title: Text(i == 1 ? 'Aramalar ve ses' : tabNames[i]),
                    trailing: CupertinoSwitch(
                      value: mask & (1 << (i - 1)) != 0,
                      onChanged: pending || busy
                          ? null
                          : (_) {
                              final bits = mask ^ (1 << (i - 1));
                              if (paired) {
                                act('iosAccess', access: bits);
                              } else {
                                setState(() => mask = bits);
                              }
                            },
                    ),
                  ),
              ],
            ),
          ),
          if (paired) ...[
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const MobileBadge(Icons.bluetooth_rounded),
                    title: const Text('Bluetooth ile uyandır'),
                    subtitle: Text(
                      state['wakeCapable'] != true
                          ? 'Önce iPhone’u bağla.'
                          : mask == 0
                          ? 'En az bir paylaşım izni seç.'
                          : state['wakeState'] ?? 'Kapalı',
                    ),
                    trailing: CupertinoSwitch(
                      value: state['wake'] == true,
                      onChanged:
                          busy ||
                              state['wakeCapable'] != true ||
                              (mask == 0 && state['wake'] != true)
                          ? null
                          : wake,
                    ),
                  ),
                  if (state['wake'] == true)
                    TextButton.icon(
                      onPressed: busy || state['wakeReady'] != true
                          ? null
                          : () => act('iosWakeTest'),
                      icon: const Icon(Icons.notifications_none_rounded),
                      label: const Text('Test uyarısı gönder'),
                    ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: Text(
                'Deneysel · iPhone’da Ayarlar’dan da aç. Uyarı ve görüşme için aynı Wi-Fi ağına veya bu telefonun erişim noktasına bağlı kal.',
                style: TextStyle(fontSize: 13),
              ),
            ),
          ],
          if (mask & 2 != 0)
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: Text(
                'Doğrulama kodları da iPhone’da görünebilir. Gönderilen SMS’ler hattına yansır.',
                style: TextStyle(fontSize: 13),
              ),
            ),
          if (mask & 1 != 0)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Görüşme için Shizuku bu telefonda çalışmalı. Paylaşımlı seste ana telefonun mikrofonu ve ahizesi açık kalabilir.',
                style: TextStyle(fontSize: 13),
              ),
            ),
          if ((state['error'] ?? '') != '')
            Text(
              state['error'],
              style: TextStyle(color: theme.colorScheme.error),
            ),
          const SizedBox(height: 16),
          if (proof != null || (!paired && !pending))
            FilledButton(
              onPressed: busy || mask == 0 || state['active'] != true
                  ? null
                  : () => act(proof != null ? 'iosApprove' : 'iosPair'),
              child: Text(
                proof != null ? 'Eşleşmeyi onayla' : 'QR kodu oluştur',
              ),
            ),
          if (paired || pending)
            TextButton(
              onPressed: busy
                  ? null
                  : () => act(paired ? 'iosForget' : 'iosCancel'),
              child: Text(
                paired ? 'Eşleşmeyi kaldır' : 'İptal',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}
