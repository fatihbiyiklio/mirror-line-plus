import 'package:mirrorline/shared/material.dart';
import 'package:mirrorline/shared/mobile_surface.dart';

/// Inset group caption, also used for day boundaries in both histories.
class MobileHeading extends StatelessWidget {
  const MobileHeading(this.title, {super.key, this.icon});
  final String title;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(5, 2, 5, 8),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: colors.primary),
              const SizedBox(width: 7),
            ],
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MobileBadge extends StatelessWidget {
  const MobileBadge(
    this.icon, {
    super.key,
    this.color = const Color(0xff007aff),
    this.size = 32,
  });
  final IconData icon;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * .29),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color.lerp(color, Colors.white, .16)!, color],
      ),
    ),
    child: SizedBox.square(
      dimension: size,
      child: Icon(icon, size: size * .60, color: Colors.white),
    ),
  );
}

class PersonBadge extends StatelessWidget {
  const PersonBadge(this.name, {super.key, this.size = 44});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) {
    final pieces = name.trim().split(RegExp(r'\s+'));
    final initial =
        pieces.first.isEmpty || RegExp(r'^[+0-9]').hasMatch(pieces.first)
        ? null
        : pieces.first.characters.first.toUpperCase();
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff96afcd), Color(0xff4d6588)],
          ),
        ),
        child: initial == null
            ? Icon(Icons.person_rounded, color: Colors.white, size: size * .65)
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  initial,
                  style: TextStyle(
                    fontSize: size * .49,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
      ),
    );
  }
}

class MobileEntry extends StatelessWidget {
  const MobileEntry({
    super.key,
    required this.kind,
    required this.title,
    required this.detail,
    this.time,
    this.icon,
    this.onTap,
    this.selected = false,
    this.selecting = false,
    this.count = 1,
    this.detailColor,
    this.action,
    this.pending = false,
    this.expanded = false,
    this.person = false,
  });
  final int kind, count;
  final String title, detail;
  final String? time;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool selected, selecting, pending, expanded, person;
  final Color? detailColor;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final showAction = action != null && !selecting;
    final meta = TextStyle(
      color: c.onSurfaceVariant,
      fontSize: 13,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Semantics(
      selected: selecting ? selected : null,
      child: Card(
        color: selected
            ? Color.alphaBlend(
                c.primary.withValues(alpha: .13),
                c.surfaceContainerHigh,
              )
            : null,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: LayoutBuilder(
              builder: (context, box) {
                final compact =
                    box.maxWidth < 275 ||
                    MediaQuery.textScalerOf(context).scale(16) > 20;
                return Row(
                  children: [
                    if (selecting)
                      Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        color: selected ? c.primary : c.outline,
                        size: 26,
                      )
                    else if (person)
                      PersonBadge(title)
                    else
                      EventIcon(kind, icon: icon),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  maxLines: expanded ? null : 2,
                                  overflow: expanded
                                      ? null
                                      : TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -.25,
                                  ),
                                ),
                              ),
                              if (time != null && !compact) ...[
                                const SizedBox(width: 6),
                                Text(time!, style: meta),
                              ],
                            ],
                          ),
                          if (detail.isNotEmpty || pending || count > 1) ...[
                            const SizedBox(height: 3),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                if (person && icon != null)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 4),
                                    child: Icon(
                                      icon,
                                      color: c.onSurfaceVariant,
                                      size: 15,
                                    ),
                                  ),
                                if (pending)
                                  const Padding(
                                    padding: EdgeInsets.only(right: 6),
                                    child: SizedBox.square(
                                      dimension: 13,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ),
                                Expanded(
                                  child: Text(
                                    detail,
                                    maxLines: expanded ? null : 2,
                                    overflow: expanded
                                        ? null
                                        : TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: detailColor ?? c.onSurfaceVariant,
                                      fontSize: expanded ? 16 : 14,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                                if (count > 1)
                                  Container(
                                    margin: const EdgeInsetsDirectional.only(
                                      start: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(20),
                                      color: c.surfaceContainerHighest,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    child: Text(
                                      '$count',
                                      style: meta.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                          if (time != null && compact)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(time!, style: meta),
                            ),
                          if (showAction)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: action!,
                            ),
                        ],
                      ),
                    ),
                    if (onTap != null && !selecting && !showAction)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 6),
                        child: Icon(
                          Icons.chevron_right_rounded,
                          color: c.outline,
                          size: 19,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class MessageBalloon extends StatelessWidget {
  const MessageBalloon({
    super.key,
    required this.text,
    required this.meta,
    required this.outgoing,
    this.failed = false,
    this.selectable = false,
  });
  final String text, meta;
  final bool outgoing, failed, selectable;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final bg = failed
        ? c.errorContainer
        : outgoing
        ? const Color(0xff0067d7)
        : c.surfaceContainerHigh;
    final fg = failed
        ? c.onErrorContainer
        : outgoing
        ? Colors.white
        : c.onSurface;
    final style = TextStyle(color: fg, fontSize: 16, height: 1.32);
    return Align(
      alignment: outgoing ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.fromLTRB(15, 10, 15, 9),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .80,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(21).copyWith(
            bottomLeft: Radius.circular(outgoing ? 21 : 6),
            bottomRight: Radius.circular(outgoing ? 6 : 21),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (selectable)
              SelectableText(text, style: style)
            else
              Text(text, style: style),
            const SizedBox(height: 4),
            Text(
              meta,
              style: TextStyle(fontSize: 12, color: fg.withValues(alpha: .87)),
            ),
          ],
        ),
      ),
    );
  }
}

class MobileCompose extends StatelessWidget {
  const MobileCompose({
    super.key,
    required this.controller,
    required this.hint,
    required this.onSend,
    this.enabled = true,
    this.limit,
    this.tooltip,
  });
  final TextEditingController controller;
  final String hint;
  final String? tooltip;
  final bool enabled;
  final int? limit;
  final VoidCallback? onSend;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            enabled: enabled,
            minLines: 1,
            maxLines: 5,
            maxLength: limit,
            textInputAction: TextInputAction.send,
            onSubmitted: enabled ? (_) => onSend?.call() : null,
            decoration: InputDecoration(
              hintText: hint,
              counterText: '',
              fillColor: c.surfaceContainerHigh,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(color: c.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(color: c.primary, width: 1.5),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          style: IconButton.styleFrom(minimumSize: const Size.square(48)),
          icon: const Icon(Icons.arrow_upward_rounded, size: 25),
          tooltip: tooltip,
          onPressed: enabled ? onSend : null,
        ),
      ],
    );
  }
}

class ScanFrame extends StatelessWidget {
  const ScanFrame({super.key});
  @override
  Widget build(BuildContext context) => const Positioned.fill(
    child: IgnorePointer(child: CustomPaint(painter: _ScanPainter())),
  );
}

class _ScanPainter extends CustomPainter {
  const _ScanPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final width = (size.shortestSide * .78).clamp(0.0, 300.0);
    final frame = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: width,
      height: width,
    );
    final hole = RRect.fromRectAndRadius(frame, const Radius.circular(24));
    final overlay = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(hole);
    canvas.drawPath(overlay, Paint()..color = const Color(0x85000000));
    final outline = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.translate(frame.center.dx, frame.center.dy);
    for (int i = 0; i < 4; i++) {
      final edge = -width / 2;
      canvas.drawPath(
        Path()
          ..moveTo(edge + 48, edge)
          ..lineTo(edge + 24, edge)
          ..arcToPoint(
            Offset(edge, edge + 24),
            radius: const Radius.circular(24),
            clockwise: false,
          )
          ..lineTo(edge, edge + 48),
        outline,
      );
      canvas.rotate(1.5707963267948966);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScanPainter oldDelegate) => false;
}
