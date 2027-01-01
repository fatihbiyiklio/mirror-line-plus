import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  // Both the phone listening for pairing and the scanner need LAN access.
  // Keep this separate from the source-only telephony permission flow.
  static Future<bool> localNetworkAccess({required bool request}) async {
    if (!Platform.isAndroid) return true;
    try {
      if ((await DeviceInfoPlugin().androidInfo).version.sdkInt < 37) {
        return true;
      }
      const permission = Permission.accessLocalNetwork;
      if (await permission.isGranted) return true;
      return request && (await permission.request()).isGranted;
    } on PlatformException {
      // Another permission dialog can still be active during onboarding.
      return false;
    }
  }

  static final List<Permission> _permissions = [
    Permission.phone,
    Permission.sms,
    Permission.contacts,
    Permission.notification,
  ];

  static Future<bool> requestNotifications() async {
    final status = await Permission.notification.request();
    return status.isGranted;
  }

  static Future<bool> areAllGranted() async {
    final results = await Future.wait(_permissions.map((p) => p.isGranted));
    return results.every((isGranted) => isGranted);
  }

  static Future<bool> isBatteryOptimizationIgnored() =>
      Permission.ignoreBatteryOptimizations.isGranted;

  static Future<bool> requestIgnoreBatteryOptimizations() async {
    if (await isBatteryOptimizationIgnored()) return true;
    return await Permission.ignoreBatteryOptimizations.request().isGranted;
  }

  /// Opens this app's system "App info" screen so the user can turn off
  /// Android's "Remove permissions if app isn't used" (unused-app
  /// hibernation, Android 11+; shown as "Uygulama kullanılmıyorsa..." on
  /// Xiaomi HyperOS). There's no programmatic toggle for this -- only a
  /// deep link to the screen it lives on. If left on, Android can silently
  /// revoke this app's SMS/phone permissions and freeze its background
  /// service after a few months without the app being opened directly,
  /// breaking mirroring even though the devices are still paired.
  static Future<bool> openAppInfoSettings() => openAppSettings();
}
