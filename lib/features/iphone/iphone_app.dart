import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:mirrorline/core/theme/theme.dart';
import 'package:mirrorline/shared/material.dart';
import 'package:mirrorline/shared/mobile_surface.dart';
import 'package:mirrorline/features/iphone/client.dart';
import 'package:mirrorline/features/iphone/wire.dart';

class IphoneApp extends StatelessWidget {
  const IphoneApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'MirrorLine Plus',
    // ignore: deprecated_member_use
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('tr')],
    theme: buildMirrorLineTheme(Brightness.light),
    darkTheme: buildMirrorLineTheme(Brightness.dark),
    home: const IphoneHome(),
  );
}

class IphoneHome extends StatefulWidget {
  const IphoneHome({super.key, this.client});
  final PhoneClient? client;
  @override
  State<IphoneHome> createState() => _Home();
}

class _Home extends State<IphoneHome> {
  late final phone = widget.client ?? PhoneClient();
  int tab = 0;
  @override
  void initState() {
    super.initState();
    if (widget.client == null) unawaited(phone.start());
  }

  @override
  void dispose() {
    if (widget.client == null) phone.dispose();
    super.dispose();
  }

  Future<void> scan() async {
    final raw = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const _Scanner()),
    );
    if (raw != null && mounted) unawaited(phone.scan(raw));
  }

  Future<void> forget() async {
    final yes = await showAdaptiveDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: const Text('Eşleşme kaldırılsın mı?'),
        content: const Text(
          'Bu iPhone’daki kayıtlar temizlenir. Tekrar eşleşmek için Android’de de iPhone bağlantısını kaldır.',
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
    if (yes == true && mounted) {
      tab = 0;
      await phone.forget();
    }
  }

  Future<void> showEntry([Json? row]) async {
    final kind = row?['kind'] ?? 2;
    final replyKey = kind == 3 ? '3/${row?['id']}' : null;
    final canReply = kind == 2 || phone.feed.replies.containsKey(replyKey);
    final address = TextEditingController(text: row?['address'] ?? '');
    final body = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => AnimatedPadding(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                row == null ? 'Yeni SMS' : _title(row),
                style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (row != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: SelectableText(
                    kind == 1
                        ? '${row['address'] ?? ''}\n${_detail(row)}'
                        : row['body'] ?? '',
                  ),
                ),
              if (canReply && phone.online) ...[
                if (kind == 2)
                  TextField(
                    controller: address,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Telefon numarası',
                    ),
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: body,
                  minLines: 2,
                  maxLines: 6,
                  maxLength: kind == 2 ? 1600 : 1000,
                  decoration: const InputDecoration(hintText: 'Mesaj yaz'),
                ),
                ListenableBuilder(
                  listenable: Listenable.merge([body, address, phone]),
                  builder: (_, _) => FilledButton(
                    onPressed:
                        phone.online &&
                            body.text.trim().isNotEmpty &&
                            (kind != 2 ||
                                RegExp(
                                  r'^\+?[0-9]{3,15}$',
                                ).hasMatch(address.text.replaceAll(' ', '')))
                        ? () {
                            phone.sendText(
                              address.text.replaceAll(' ', ''),
                              body.text,
                              key: replyKey,
                            );
                            Navigator.pop(ctx);
                          }
                        : null,
                    child: Text(
                      kind == 2 ? 'Android üzerinden gönder' : 'Yanıtla',
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    // The route retains its controllers during its exit animation.
    await Future<void>.delayed(const Duration(milliseconds: 500));
    address.dispose();
    body.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: phone,
    builder: (_, _) {
      if (phone.loading) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator.adaptive()),
        );
      }
      if (!phone.paired) return Welcome(phone: phone, onScan: scan);
      if (phone.currentCall != null) return _Call(phone);
      final entries =
          phone.feed.items.values
              .where((row) => tab == 0 || row['kind'] == tab)
              .toList()
            ..sort((a, b) => (b['at'] as num).compareTo(a['at'] as num));
      return MobileSurface(
        index: tab,
        onTab: (i) => setState(() => tab = i),
        connected: phone.online,
        status: phone.online ? 'Bağlı' : 'Çevrimdışı',
        action: tab == 2 && phone.access & 2 != 0
            ? IconButton(
                onPressed: phone.online ? () => showEntry() : null,
                tooltip: 'Yeni SMS',
                icon: const Icon(Icons.edit_square),
              )
            : null,
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 22),
          children: [
            if (phone.error != null)
              ListTile(
                title: Text(phone.error!),
                trailing: IconButton(
                  onPressed: phone.dismiss,
                  icon: const Icon(Icons.close),
                ),
              ),
            if (tab == 0 || tab == 4) ...[
              Card(
                child: ListTile(
                  leading: const EventIcon(
                    0,
                    icon: Icons.phone_android_rounded,
                  ),
                  title: Text(
                    phone.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    phone.online
                        ? (phone.feed.complete ? 'Eşitlendi' : 'Eşitleniyor…')
                        : 'Bağlantı bekleniyor',
                  ),
                  trailing: tab == 4 && phone.online
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xff22b65c),
                        )
                      : IconButton(
                          tooltip: phone.online
                              ? 'Bağlantı ayarları'
                              : 'Yeniden bağlan',
                          onPressed: phone.joining
                              ? null
                              : phone.online
                              ? () => setState(() => tab = 4)
                              : () => phone.connect(),
                          icon: Icon(
                            phone.online
                                ? Icons.chevron_right_rounded
                                : Icons.refresh_rounded,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 18),
            ],
            if (tab == 4) ...[
              Card(
                child: Column(
                  children: [
                    for (int i = 1; i <= 3; i++)
                      ListTile(
                        leading: EventIcon(i),
                        title: Text(tabNames[i]),
                        trailing: Text(
                          phone.access & (1 << (i - 1)) != 0
                              ? 'Açık'
                              : 'Kapalı',
                        ),
                      ),
                    ListTile(
                      leading: const Icon(Icons.mic_none_rounded),
                      title: const Text('Mikrofonu hazırla'),
                      onTap: () async {
                        final ok = await phone.microphone();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'Mikrofon hazır.'
                                    : 'Ayarlar’dan mikrofon izni ver.',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: SwitchListTile.adaptive(
                  secondary: const Icon(Icons.bluetooth_rounded),
                  value: phone.wakeEnabled,
                  onChanged: (enabled) => phone.setWake(enabled),
                  title: const Text('Bluetooth ile uyandır'),
                  subtitle: Text(phone.wakeState),
                ),
              ),
              const Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Deneysel özelliği Android’de iPhone bağlantısı ekranından da aç. İki cihaz aynı Wi-Fi ağında ve Bluetooth menzilinde kalmalı. Uygulamayı zorla kapatma. Kilitliyken uyarılar gecikebilir veya gelmeyebilir.',
                ),
              ),
              TextButton(
                onPressed: forget,
                child: Text(
                  'Eşleşmeyi kaldır',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ] else if (tab > 0 && phone.access & (1 << (tab - 1)) == 0)
              const Center(
                child: Text('Bu kategori için Android’den erişim ver.'),
              )
            else if (entries.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 72),
                child: Column(
                  children: [
                    Icon(
                      tabIcons[tab],
                      size: 46,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      phone.online ? 'Henüz kayıt yok' : 'Bağlantı bekleniyor',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              )
            else ...[
              if (tab == 0)
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 2, 0, 10),
                  child: Text(
                    'Son etkinlikler',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
              for (final row in entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      onTap: () => showEntry(row),
                      leading: EventIcon(row['kind']),
                      title: Text(
                        _title(row),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        _detail(row),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Text(
                        _date(context, row['at']),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      );
    },
  );
}

String _title(Json row) {
  final title = row['title'] ?? '';
  return title != '' ? title : 'Bilinmeyen numara';
}

String _date(BuildContext context, int at) {
  final time = DateTime.fromMillisecondsSinceEpoch(at).toLocal();
  return DateUtils.isSameDay(DateTime.now(), time)
      ? TimeOfDay.fromDateTime(time).format(context)
      : MaterialLocalizations.of(context).formatShortDate(time);
}

String _detail(Json row) {
  if (row['kind'] == 1) {
    return const {
          'missed': 'Cevapsız arama',
          'answered': 'Yanıtlandı',
          'rejected': 'Reddedildi',
          'ended': 'Görüşme sona erdi',
        }[row['status']] ??
        'Gelen arama';
  }
  final text = row['body'] ?? '';
  if (row['kind'] == 3) return '${row['app'] ?? 'Bildirim'} · $text';
  return row['direction'] == 'outgoing' ? 'Sen · $text' : text;
}

class Welcome extends StatelessWidget {
  const Welcome({required this.phone, required this.onScan, super.key});
  final PhoneClient phone;
  final VoidCallback onScan;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(23, 20, 23, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.filter_none_rounded,
                        size: 21,
                        color: Color(0xff007aff),
                      ),
                      SizedBox(width: 9),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'MirrorLine Plus',
                            style: TextStyle(
                              fontSize: 17,
                              letterSpacing: -0.4,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Center(child: PhoneArt()),
                  const SizedBox(height: 18),
                  Text(
                    phone.proof == null
                        ? 'Android’e bağlan'
                        : 'Kodu karşılaştır',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 31,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    phone.proof == null
                        ? 'Aramalarını, SMS’lerini ve bildirimlerini bu iPhone’dan yönet.'
                        : 'İki telefonda da aynı kod görünüyorsa Android’den onayla.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      height: 1.3,
                      fontSize: 17,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 26),
                  if (phone.proof != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          phone.proof!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 31,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 6,
                          ),
                        ),
                      ),
                    )
                  else
                    Card(
                      child: Column(
                        children: [
                          const ListTile(
                            contentPadding: EdgeInsets.fromLTRB(16, 6, 14, 6),
                            leading: EventIcon(0, icon: Icons.wifi_rounded),
                            title: Text(
                              'Aynı ağa bağlan',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              'Wi-Fi veya Android’in mobil erişim noktasını kullan.',
                            ),
                          ),
                          Divider(
                            indent: 72,
                            height: 1,
                            color: theme.dividerColor.withValues(alpha: 0.3),
                          ),
                          const ListTile(
                            contentPadding: EdgeInsets.fromLTRB(16, 6, 14, 6),
                            leading: EventIcon(4, icon: Icons.qr_code_rounded),
                            title: Text(
                              'Android’de QR kodu aç',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              'Ayarlar’da iPhone bağlantısını seç.',
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 24),
                  if (phone.error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(
                        phone.error!,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  SizedBox(
                    height: 54,
                    child: FilledButton.icon(
                      onPressed: phone.joining ? null : onScan,
                      icon: phone.joining
                          ? const SizedBox.square(
                              dimension: 19,
                              child: CircularProgressIndicator.adaptive(),
                            )
                          : const Icon(Icons.qr_code_scanner_rounded),
                      label: Text(
                        phone.joining ? 'Bağlanıyor…' : 'QR Tara',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 17),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 14,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Cihazlar arasında şifreli bağlantı',
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Scanner extends StatefulWidget {
  const _Scanner();
  @override
  State<_Scanner> createState() => _Scan();
}

class _Scan extends State<_Scanner> {
  bool finished = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('QR Tara')),
    body: MobileScanner(
      onDetect: (capture) {
        final raw = capture.barcodes.firstOrNull?.rawValue;
        if (!finished && raw != null) {
          finished = true;
          Navigator.pop(context, raw);
        }
      },
      errorBuilder: (_, _) =>
          const Center(child: Text('Ayarlar’dan kamera iznini kontrol et.')),
    ),
  );
}

class _Call extends StatelessWidget {
  const _Call(this.phone);
  final PhoneClient phone;
  @override
  Widget build(BuildContext context) {
    final answered = phone.callId != null;
    Widget button(
      String label,
      IconData icon,
      Color color,
      VoidCallback? tap,
    ) => Column(
      children: [
        IconButton.filled(
          tooltip: label,
          style: IconButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            minimumSize: const Size.square(60),
          ),
          onPressed: tap,
          icon: Icon(icon, size: 29),
        ),
        const SizedBox(height: 7),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 13)),
      ],
    );
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff456481), Color(0xff162747), Color(0xff111522)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
            child: Column(
              children: [
                Text(
                  phone.name,
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const Spacer(),
                CircleAvatar(
                  radius: 54,
                  backgroundColor: Colors.white24,
                  child: Text(
                    phone.caller.characters.first,
                    style: const TextStyle(fontSize: 44, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  phone.caller,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  phone.live
                      ? 'Görüşme sürüyor'
                      : answered
                      ? 'Bağlanıyor…'
                      : 'Gelen arama',
                  style: const TextStyle(color: Colors.white70, fontSize: 17),
                ),
                const Spacer(),
                if (phone.shared)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 18),
                    child: Text(
                      'Paylaşımlı ses · Android mikrofonu ve ahizesi açık kalabilir.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    if (!answered) ...[
                      button(
                        'Reddet',
                        Icons.call_end_rounded,
                        Colors.red,
                        phone.reject,
                      ),
                      button(
                        'Yanıtla',
                        Icons.phone_rounded,
                        Colors.green,
                        () async {
                          try {
                            if (await phone.microphone()) {
                              await phone.answer();
                            } else {
                              throw PlatformException(code: 'mic');
                            }
                          } on PlatformException {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Mikrofon iznini ve çağrı durumunu kontrol et.',
                                  ),
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ] else ...[
                      button(
                        phone.muted ? 'Sesi aç' : 'Sessize al',
                        phone.muted ? Icons.mic_off : Icons.mic,
                        phone.muted ? Colors.blue : Colors.white24,
                        phone.toggleMute,
                      ),
                      button(
                        'Hoparlör',
                        Icons.volume_up_rounded,
                        phone.speaker ? Colors.blue : Colors.white24,
                        phone.toggleSpeaker,
                      ),
                      button(
                        'Kapat',
                        Icons.call_end_rounded,
                        Colors.red,
                        phone.ending ? null : phone.hangup,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
