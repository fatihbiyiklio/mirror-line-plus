import 'dart:io';
import 'package:mirrorline/features/iphone/iphone_app.dart';
import 'package:mirrorline/shared/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:mirrorline/app.dart';
import 'package:mirrorline/core/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isIOS) {
    runApp(const IphoneApp());
    return;
  }
  try {
    await NotificationService.init();
  } catch (e) {
    Logger().e('NotificationService init failed: $e');
  }

  // Role-specific permission requests are initiated from the setup screen.
  runApp(const ProviderScope(child: MirrorLineApp()));
}
