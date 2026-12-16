import 'dart:io';
import 'package:flutter/services.dart';

/// Native bridge for device capabilities and NOVA's supported app-window settings.
/// It does not inject settings into third-party games or bypass anti-cheat.
class NovaEngine {
  static const _channel = MethodChannel('com.nova.games/engine');

  static Future<Map<String, dynamic>> inspectDevice() async {
    if (!Platform.isAndroid) {
      return {'supported': false, 'message': 'فحص العتاد الأصلي متاح حالياً على Android فقط.'};
    }
    final result = await _channel.invokeMapMethod<String, dynamic>('inspectDevice');
    return result ?? {'supported': false, 'message': 'تعذر قراءة معلومات الجهاز.'};
  }

  static Future<Map<String, dynamic>> applyAppProfile({
    required String profile,
    required bool keepScreenOn,
    required bool preferHighRefreshRate,
  }) async {
    if (!Platform.isAndroid) {
      return {'applied': false, 'message': 'تطبيق إعدادات نافذة NOVA الأصلية متاح حالياً على Android فقط.'};
    }
    final result = await _channel.invokeMapMethod<String, dynamic>('applyAppProfile', {
      'profile': profile,
      'keepScreenOn': keepScreenOn,
      'preferHighRefreshRate': preferHighRefreshRate,
    });
    return result ?? {'applied': false, 'message': 'لم يرجع محرك Android نتيجة.'};
  }

  static Future<bool> launchOfficialApp(String packageName) async {
    if (!Platform.isAndroid) return false;
    return await _channel.invokeMethod<bool>('launchOfficialApp', {'packageName': packageName}) ?? false;
  }
}
