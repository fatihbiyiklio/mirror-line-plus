import 'package:mirrorline/shared/mobile_components.dart';
import 'dart:async';
import 'package:mirrorline/shared/material.dart';
import 'package:mirrorline/core/telephony/telephony_channel.dart';

class DesktopPairing extends StatefulWidget {
  const DesktopPairing({super.key});
  @override
  State<DesktopPairing> createState() => _DesktopPairingState();
}

class _DesktopPairingState extends State<DesktopPairing>
    with WidgetsBindingObserver {
  Timer? _timer;
  Map<String, dynamic> info = {};
  bool busy = false;
  bool foreground = true;
  bool checking = false;
  int mask = 3;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    refresh();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    unawaited(TelephonyChannel.invokeAction('deskCancel'));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.paused) {
      unawaited(TelephonyChannel.invokeAction('deskCancel'));
    } else if (foreground) {
      refresh();
    }
  }

  Future<void> refresh() async {
    if (checking || !foreground) return;
    checking = true;
    try {
      final status = await TelephonyChannel.desktopStatus();
      if (mounted) {
        setState(() {
          info = status;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => info = {'error': 'Bağlantı bilgisi alınamadı.'});
      }
    } finally {
      checking = false;
    }
  }

  Future<void> change(bool remove) async {
    if (remove && info['paired'] == true) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Bilgisayarın erişimi kaldırılsın mı?'),
          content: const Text(
            'Windows bağlantısı ve varsa ses aktarımı kesilir. SIM araması telefonda sürebilir.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Kaldır'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    if (!mounted || busy) return;
    setState(() => busy = true);
    final method = remove
        ? (info['paired'] == true ? 'deskForget' : 'deskCancel')
        : 'deskPair';
    final ok = await TelephonyChannel.invokeAction(method, {'access': '$mask'});
    await refresh();
    if (mounted) {
      setState(() => busy = false);
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Bağlantı hazır değil. Telefon eşleşmesini kontrol et.',
            ),
          ),
        );
      }
    }
  }

  Future<void> setAccess(int bits) async {
    if (busy || info['paired'] != true) return;
    setState(() => busy = true);
    final ok = await TelephonyChannel.invokeAction('deskAccess', {
      'access': '$bits',
    });
    await refresh();
    if (!mounted) return;
    setState(() => busy = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'İzinler güncellendi. Bilgisayar yeniden bağlanacak.'
                : 'İzinler değişmedi. Görüşme bittikten sonra tekrar dene.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final paired = info['paired'] == true;
    final online = info['online'] == true;
    final code = info['code'] as String?;
    final generating = info['generating'] == true;
    final fixed = paired || generating;
    final bits = fixed ? (info['access'] as int? ?? mask) : mask;
    final left = info['left'] as int? ?? 0;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    Widget option(int bit, String name, IconData icon) => SwitchListTile(
      secondary: MobileBadge(
        icon,
        color: bit == 1
            ? const Color(0xff007aff)
            : bit == 2
            ? const Color(0xff22af58)
            : const Color(0xfff58b16),
      ),
      title: Text(name),
      value: (bits & bit) != 0,
      onChanged: generating || busy || info['active'] != true
          ? null
          : (_) {
              if (paired) {
                setAccess(bits ^ bit);
              } else {
                setState(() => mask ^= bit);
              }
            },
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Windows bağlantısı')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      MobileBadge(
                        online
                            ? Icons.desktop_windows_rounded
                            : Icons.laptop_windows_rounded,
                        size: 44,
                        color: online
                            ? const Color(0xff22af58)
                            : const Color(0xff007aff),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          paired
                              ? (online
                                    ? 'Bilgisayar bağlı'
                                    : 'Bilgisayar çevrimdışı')
                              : generating
                              ? 'Eşleştirme kodu'
                              : 'Bilgisayar ekle',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (generating) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          code != null && code.length == 8
                              ? '${code.substring(0, 4)}-${code.substring(4)}'
                              : '••••-••••',
                          style: TextStyle(
                            color: colors.onPrimaryContainer,
                            fontSize: 34,
                            fontFamily: 'monospace',
                            letterSpacing: 2,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: left / 60,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Yeni koda $left saniye',
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Bu kodu yalnızca kendi bilgisayarındaki MirrorLine Plus’a gir. Eşleşene kadar bu ekran açık kalsın.',
                    ),
                  ] else
                    Text(
                      paired
                          ? 'Aynı Wi-Fi ağına veya telefonun erişim noktasına bağlandığında bilgisayar otomatik olarak yeniden bağlanır.'
                          : 'Bilgisayarı aynı Wi-Fi ağına veya bu telefonun erişim noktasına bağla. Paylaşacağın öğeleri seç ve kod oluştur.',
                    ),
                  if (info['error']?.toString().isNotEmpty == true) ...[
                    const SizedBox(height: 8),
                    Text(
                      info['error'] as String,
                      style: TextStyle(color: colors.error),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          const MobileHeading('Windows ile paylaş'),
          Card(
            child: Column(
              children: [
                option(1, 'Aramaları yanıtla ve reddet', Icons.call_outlined),
                option(2, 'SMS oku ve gönder', Icons.sms_outlined),
                option(
                  4,
                  'Bildirimleri gör ve yanıtla',
                  Icons.notifications_none_rounded,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if ((bits & 1) != 0)
            Text(
              'Görüşme için Shizuku izni gerekir. Paylaşımlı seste ana telefonun mikrofonu ve ahizesi de açık kalabilir.',
              style: theme.textTheme.bodySmall,
            ),
          if ((bits & 2) != 0) ...[
            const SizedBox(height: 8),
            Text(
              'SMS ücretleri tarifene yansıyabilir. Doğrulama mesajları da bilgisayarda görünebilir.',
              style: theme.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 22),
          if (fixed)
            OutlinedButton(
              onPressed: busy ? null : () => change(true),
              child: Text(
                paired ? 'Bilgisayarın erişimini kaldır' : 'Kodu iptal et',
              ),
            )
          else
            FilledButton.icon(
              onPressed: !busy && info['active'] == true && mask != 0
                  ? () => change(false)
                  : null,
              icon: const Icon(Icons.link_rounded),
              label: const Text('Kod oluştur'),
            ),
          if (paired)
            Text(
              'İzinler değişince bilgisayar kod istemeden yeniden bağlanır. Daha önce paylaşılan kayıtlar bilgisayarda kalabilir.',
              style: theme.textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}
