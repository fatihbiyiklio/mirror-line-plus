import 'package:mirrorline/shared/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:mirrorline/app.dart';
import 'package:mirrorline/core/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await NotificationService.init();
  } catch (e) {
    Logger().e('NotificationService init failed: $e');
  }

  // Role-specific permission requests are initiated from the setup screen.
  runApp(const ProviderScope(child: MirrorLineApp()));
}
