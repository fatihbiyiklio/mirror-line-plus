import 'package:mirrorline/shared/mobile_components.dart';
import 'package:mirrorline/shared/widgets/empty_state.dart';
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
              Row(
                children: [
                  if (row != null && kind == 2)
                    PersonBadge(_title(row), size: 38)
                  else
                    EventIcon(kind),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      row == null ? 'Yeni SMS' : _title(row),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 21,
                        letterSpacing: -.4,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (row != null) ...[
                if (kind == 2)
                  MessageBalloon(
                    text: row['body'] ?? '',
                    outgoing: row['direction'] == 'outgoing',
                    meta: _date(ctx, row['at']),
                    failed: row['status'] == 'failed',
                    selectable: true,
                  )
                else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _date(ctx, row['at']),
                            style: Theme.of(ctx).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 6),
                          SelectableText(
                            kind == 1
                                ? '${row["address"] ?? ""}\n${_detail(row)}'
                                : _detail(row),
                            style: const TextStyle(fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
              ],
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
                ListenableBuilder(
                  listenable: Listenable.merge([body, address, phone]),
                  builder: (_, _) => MobileCompose(
                    controller: body,
                    hint: 'Mesaj yaz',
                    enabled: phone.online,
                    limit: kind == 2 ? 1600 : 1000,
                    tooltip: kind == 2 ? 'Android üzerinden gönder' : 'Yanıtla',
                    onSend:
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
              const MobileHeading('Paylaşım izinleri'),
              Card(
                child: Column(
                  children: [
                    for (int i = 1; i <= 3; i++) ...[
                      if (i > 1) const Divider(height: 1, indent: 68),
                      ListTile(
                        leading: EventIcon(i),
                        title: Text(tabNames[i]),
                        trailing: Text(
                          phone.access & (1 << (i - 1)) != 0
                              ? 'Açık'
                              : 'Kapalı',
                        ),
                      ),
                    ],
                    const Divider(height: 1, indent: 68),
                    ListTile(
                      leading: const MobileBadge(
                        Icons.mic_rounded,
                        color: Color(0xfff14956),
                        size: 40,
                      ),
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
              const MobileHeading('Bağlantı'),
              Card(
                child: SwitchListTile.adaptive(
                  secondary: const MobileBadge(Icons.bluetooth_rounded),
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
                  style: TextStyle(fontSize: 14, height: 1.4),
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
              EmptyState(
                icon: tabIcons[tab],
                message: 'Bu kategori için Android’den erişim ver.',
              )
            else if (entries.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 42),
                child: EmptyState(
                  icon: tabIcons[tab],
                  message: phone.online
                      ? 'Henüz kayıt yok'
                      : 'Bağlantı bekleniyor',
                ),
              )
            else
              ..._entries(context, entries),
          ],
        ),
      );
    },
  );
  Iterable<Widget> _entries(BuildContext context, List<Json> rows) sync* {
    DateTime? previous;
    final now = DateTime.now();
    for (final row in rows) {
      final time = DateTime.fromMillisecondsSinceEpoch(row['at']).toLocal();
      if (!DateUtils.isSameDay(previous, time)) {
        if (previous != null) yield const SizedBox(height: 12);
        final date = DateUtils.isSameDay(time, now)
            ? 'Bugün'
            : DateUtils.isSameDay(
                time,
                DateTime(now.year, now.month, now.day - 1),
              )
            ? 'Dün'
            : MaterialLocalizations.of(context).formatMediumDate(time);
        yield MobileHeading(date);
        previous = time;
      }
      final kind = row['kind'] as int;
      final outgoing = row['direction'] == 'outgoing';
      yield Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: MobileEntry(
          kind: kind,
          title: _title(row),
          detail: kind == 2 && tab == 2 ? row['body'] ?? '' : _detail(row),
          time: TimeOfDay.fromDateTime(time).format(context),
          person: tab == 2,
          icon: kind == 1
              ? (outgoing
                    ? Icons.call_made_rounded
                    : Icons.call_received_rounded)
              : kind == 2 && outgoing
              ? Icons.reply_rounded
              : null,
          pending: row['status'] == 'pending',
          detailColor:
              const {'failed', 'rejected', 'missed'}.contains(row['status'])
              ? Theme.of(context).colorScheme.error
              : null,
          onTap: () => showEntry(row),
        ),
      );
    }
  }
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
    body: Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(
          onDetect: (capture) {
            final raw = capture.barcodes.firstOrNull?.rawValue;
            if (!finished && raw != null) {
              finished = true;
              Navigator.pop(context, raw);
            }
          },
          errorBuilder: (_, _) => const Center(
            child: Text('Ayarlar’dan kamera iznini kontrol et.'),
          ),
        ),
        const ScanFrame(),
      ],
    ),
  );
}

class _Call extends StatelessWidget {
  const _Call(this.phone);
  final PhoneClient phone;
  @override
  Widget build(BuildContext context) {
    final answered = phone.callId != null;
    final compact = MediaQuery.sizeOf(context).height < 670;
    const soft = Color(0xffcedaee);
    const green = Color(0xff30bb62);
    const red = Color(0xffef413c);
    const glass = Color(0x36ffffff);
    final size = compact ? 92.0 : 120.0;
    Widget button(
      String label,
      IconData icon,
      Color color,
      VoidCallback? tap, {
      bool active = false,
      bool small = false,
    }) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filled(
          tooltip: label,
          isSelected: active,
          onPressed: tap,
          style: IconButton.styleFrom(
            backgroundColor: active ? Colors.white : color,
            foregroundColor: active ? const Color(0xff101b31) : Colors.white,
            minimumSize: Size.square(
              small ? (compact ? 54 : 66) : (compact ? 66 : 78),
            ),
          ),
          icon: Icon(icon, size: small ? 29 : 34),
        ),
        const SizedBox(height: 9),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
    final text = phone.ending
        ? 'Arama bitiriliyor…'
        : !phone.live
        ? 'SIM araması'
        : phone.muted
        ? 'Mikrofon kapalı'
        : phone.speaker
        ? 'Hoparlör açık'
        : 'Görüşme sürüyor';
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff365b8c), Color(0xff233b61), Color(0xff10192e)],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: compact ? 16 : 30,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        phone.name,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Column(
                          children: [
                            Text(
                              text,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: phone.muted
                                    ? const Color(0xffffcc93)
                                    : const Color(0xff9cf0d4),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              phone.caller,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: compact ? 29 : 36,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            if (phone.live)
                              _CallClock(key: ValueKey(phone.callId))
                            else
                              Text(
                                answered ? 'Bağlanıyor…' : 'Gelen arama',
                                style: const TextStyle(
                                  color: soft,
                                  fontSize: 18,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(11),
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0x12ffffff),
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(9),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0x20ffffff),
                              ),
                              child: Container(
                                width: size,
                                height: size,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xff91baff),
                                      Color(0xff466fbe),
                                    ],
                                  ),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    RegExp(r'^[+0-9]').hasMatch(phone.caller)
                                        ? '#'
                                        : phone.caller.characters.first
                                              .toUpperCase(),
                                    style: TextStyle(
                                      fontSize: compact ? 38 : 55,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            phone.shared
                                ? 'Android mikrofonu ve ahizesi açık kalabilir'
                                : phone.live
                                ? 'Wi-Fi üzerinden yönlendirildi'
                                : 'Wi-Fi üzerinden',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: phone.shared
                                  ? const Color(0xffffcc93)
                                  : soft,
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 24),
                        child: Column(
                          children: [
                            if (!answered)
                              Row(
                                children: [
                                  Expanded(
                                    child: button(
                                      'Reddet',
                                      Icons.call_end_rounded,
                                      red,
                                      phone.reject,
                                    ),
                                  ),
                                  Expanded(
                                    child: button(
                                      'Yanıtla',
                                      Icons.phone_rounded,
                                      green,
                                      () async {
                                        try {
                                          if (await phone.microphone()) {
                                            await phone.answer();
                                          } else {
                                            throw PlatformException(
                                              code: 'mic',
                                            );
                                          }
                                        } on PlatformException {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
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
                                  ),
                                ],
                              )
                            else ...[
                              Row(
                                children: [
                                  Expanded(
                                    child: button(
                                      phone.muted
                                          ? 'Mikrofonu aç'
                                          : 'Sessize al',
                                      phone.muted
                                          ? Icons.mic_off_rounded
                                          : Icons.mic_rounded,
                                      glass,
                                      phone.ending ? null : phone.toggleMute,
                                      active: phone.muted,
                                      small: true,
                                    ),
                                  ),
                                  Expanded(
                                    child: button(
                                      phone.speaker
                                          ? 'Ahizeye geç'
                                          : 'Hoparlör',
                                      Icons.volume_up_rounded,
                                      glass,
                                      phone.ending ? null : phone.toggleSpeaker,
                                      active: phone.speaker,
                                      small: true,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: compact ? 12 : 32),
                              button(
                                'Aramayı bitir',
                                Icons.call_end_rounded,
                                red,
                                phone.ending ? null : phone.hangup,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CallClock extends StatefulWidget {
  const _CallClock({super.key});
  @override
  State<_CallClock> createState() => _CallClockState();
}

class _CallClockState extends State<_CallClock> {
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = timer.tick;
    String part(int value) => value.toString().padLeft(2, '0');
    return Text(
      [
        if (seconds >= 3600) part(seconds ~/ 3600),
        part(seconds ~/ 60 % 60),
        part(seconds % 60),
      ].join(':'),
      style: const TextStyle(
        fontSize: 18,
        color: Color(0xffcedaee),
        fontFeatures: [FontFeature.tabularFigures()],
      ),
    );
  }
}
