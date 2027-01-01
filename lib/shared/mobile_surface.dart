import 'dart:ui' show ImageFilter;
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:mirrorline/shared/material.dart';

const tabNames = ['Akış', 'Aramalar', 'SMS', 'Bildirimler', 'Ayarlar'];
const tabIcons = [
  CupertinoIcons.square_grid_2x2_fill,
  CupertinoIcons.phone_fill,
  CupertinoIcons.chat_bubble_fill,
  CupertinoIcons.bell_fill,
  CupertinoIcons.gear_alt_fill,
];
const tabColors = [
  Color(0xff007aff),
  Color(0xff007aff),
  Color(0xff24b85d),
  Color(0xffff8721),
  Color(0xff788592),
];

class MobileSurface extends StatelessWidget {
  const MobileSurface({
    super.key,
    required this.index,
    required this.onTab,
    required this.connected,
    required this.body,
    this.labels = tabNames,
    this.action,
    this.status,
  });
  final int index;
  final bool connected;
  final ValueChanged<int> onTab;
  final List<String> labels;
  final Widget body;
  final Widget? action;
  final String? status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    final glass = dark ? const Color(0xff28282b) : Colors.white;
    final opaque =
        MediaQuery.highContrastOf(context) ||
        MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 70,
        titleSpacing: 20,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            labels[index],
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.1,
            ),
            maxLines: 1,
          ),
        ),
        actions: [
          ?action,
          Padding(
            padding: const EdgeInsets.only(right: 18, left: 6),
            child: Semantics(
              label: status,
              child: Container(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(24),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      connected
                          ? CupertinoIcons.link
                          : CupertinoIcons.wifi_slash,
                      size: 17,
                      color: connected
                          ? (dark
                                ? const Color(0xff41da83)
                                : const Color(0xff008348))
                          : colors.onSurfaceVariant,
                    ),
                    if (status != null &&
                        MediaQuery.sizeOf(context).width >
                            (action != null ? 399 : 359) &&
                        MediaQuery.textScalerOf(context).scale(1) < 1.3) ...[
                      const SizedBox(width: 5),
                      Text(
                        status!,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: body,
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(12, 4, 12, 10),
        child: Center(
          heightFactor: 1,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 540),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(42),
              boxShadow: [
                BoxShadow(
                  blurRadius: 21,
                  offset: const Offset(0, 5),
                  color: Colors.black.withValues(alpha: dark ? 0.24 : 0.09),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(42),
              child: BackdropFilter(
                enabled: !opaque,
                filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(42),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: dark ? 0.14 : 0.88),
                    ),
                    color: glass.withValues(alpha: opaque ? 1 : 0.92),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: Row(
                      children: [
                        for (int i = 0; i < labels.length; i++)
                          Expanded(
                            child: Semantics(
                              button: true,
                              selected: index == i,
                              label: labels[i],
                              excludeSemantics: true,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => onTab(i),
                                child: AnimatedContainer(
                                  duration: Duration(
                                    milliseconds: opaque ? 0 : 190,
                                  ),
                                  curve: Curves.easeOut,
                                  decoration: BoxDecoration(
                                    color: index == i
                                        ? colors.primary.withValues(
                                            alpha: dark ? 0.20 : 0.10,
                                          )
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(32),
                                  ),
                                  height:
                                      MediaQuery.textScalerOf(
                                            context,
                                          ).scale(11) >
                                          15
                                      ? 62
                                      : 55,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        tabIcons[i],
                                        size: 23,
                                        color: index == i
                                            ? colors.primary
                                            : colors.onSurface,
                                      ),
                                      const SizedBox(height: 3),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          labels[i],
                                          maxLines: 1,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: index == i
                                                ? colors.primary
                                                : colors.onSurface,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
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
      ),
    );
  }
}

class EventIcon extends StatelessWidget {
  const EventIcon(this.kind, {super.key, this.icon});
  final int kind;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: tabColors[kind],
      borderRadius: BorderRadius.circular(12),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(tabColors[kind], Colors.white, 0.22)!,
          tabColors[kind],
        ],
      ),
    ),
    child: SizedBox.square(
      dimension: 40,
      child: Icon(icon ?? tabIcons[kind], color: Colors.white, size: 22),
    ),
  );
}

class PhoneArt extends StatelessWidget {
  const PhoneArt({super.key});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 278,
      height: 193,
      child: CustomPaint(painter: _PhonePainter()),
    ),
  );
}

class _PhonePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 278, size.height / 193);
    final paint = Paint();
    void phone(double x, double y, double angle, bool apple) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      final box = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-39, -76, 78, 152),
        const Radius.circular(17),
      );
      canvas.drawShadow(
        Path()..addRRect(box),
        const Color(0x70112e70),
        12,
        false,
      );
      canvas.drawRRect(box, paint..color = const Color(0xff778699));
      canvas.drawRRect(
        box.deflate(1.4),
        paint..color = const Color(0xff101321),
      );
      canvas.save();
      canvas.clipRRect(box.deflate(4));
      final palette = apple
          ? const [
              Color(0xffb8fcff),
              Color(0xff13b4fc),
              Color(0xff0051ef),
              Color(0xff132b96),
            ]
          : const [
              Color(0xffeccfff),
              Color(0xffab8bff),
              Color(0xff564ee9),
              Color(0xff242eaa),
            ];
      final bounds = box.outerRect;
      canvas.drawRect(
        bounds,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: palette,
          ).createShader(bounds),
      );
      for (final k in [0, 1, 2]) {
        final rect = Rect.fromLTWH(-102.0 + k * 18, -36.0 + k * 47, 200, 140);
        canvas.drawOval(
          rect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                palette[0].withValues(alpha: 0.82),
                palette[2].withValues(alpha: 0.12),
                palette[3],
              ],
            ).createShader(rect),
        );
      }
      if (apple) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-12, -68, 24, 7),
            const Radius.circular(5),
          ),
          paint..color = Colors.black,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-13, 66, 26, 1.7),
            const Radius.circular(3),
          ),
          paint..color = Colors.white,
        );
      } else {
        canvas.drawCircle(
          const Offset(0, -65),
          2.3,
          paint..color = Colors.black,
        );
      }
      canvas.restore();
      canvas.restore();
    }

    phone(87, 94, -0.21, false);
    phone(191, 94, 0.21, true);
    canvas.translate(139, 113);
    canvas.drawShadow(
      Path()..addOval(const Rect.fromLTWH(-29, -29, 58, 58)),
      const Color(0x66112e70),
      8,
      false,
    );
    canvas.drawCircle(Offset.zero, 29, paint..color = const Color(0xf8ffffff));
    paint
      ..color = const Color(0xff087efa)
      ..strokeWidth = 3.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (int i = 0; i < 2; i++) {
      canvas.drawPath(
        Path()
          ..moveTo(-12, -6)
          ..lineTo(12, -6)
          ..lineTo(5, -13),
        paint,
      );
      canvas.rotate(3.14159265);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
