import 'package:mirrorline/shared/material.dart';
import 'package:mirrorline/shared/mobile_components.dart';
import 'package:mirrorline/l10n/app_localizations.dart';

class DateHeader extends StatelessWidget {
  final DateTime date;

  const DateHeader({required this.date, super.key});

  @override
  Widget build(BuildContext context) {
    return MobileHeading(_labelFor(date, AppLocalizations.of(context)));
  }

  String _labelFor(DateTime date, AppLocalizations l) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final day = DateTime(date.year, date.month, date.day);
    if (day == today) return l.commonToday;
    if (day == yesterday) return l.commonYesterday;
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }
}
