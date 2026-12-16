import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Native bridge for device capabilities and NOVA-owned app-window settings.
/// Native device tuning is Android-only; other platforms use safe app defaults.
class NovaEngine {
  static const _channel = MethodChannel('com.nova.cloud/engine');

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<Map<String, dynamic>> inspectDevice() async {
    if (!_isAndroid) {
      return {
        'supported': false,
        'message': 'فحص العتاد الأصلي متاح حالياً على Android فقط.',
      };
    }
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>('inspectDevice');
      return result ?? {
        'supported': false,
        'message': 'تعذر قراءة معلومات الجهاز.',
      };
    } on PlatformException catch (error) {
      return {'supported': false, 'message': error.message ?? 'تعذر فحص الجهاز.'};
    }
  }

  static Future<Map<String, dynamic>> applyAppProfile({
    required String profile,
    required bool keepScreenOn,
    required bool preferHighRefreshRate,
  }) async {
    if (!_isAndroid) {
      return {
        'applied': false,
        'message': 'إعدادات العتاد الأصلية غير متاحة على هذا النظام.',
      };
    }
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'applyAppProfile',
        {
          'profile': profile,
          'keepScreenOn': keepScreenOn,
          'preferHighRefreshRate': preferHighRefreshRate,
        },
      );
      return result ?? {
        'applied': false,
        'message': 'لم يرجع محرك Android نتيجة.',
      };
    } on PlatformException catch (error) {
      return {'applied': false, 'message': error.message ?? 'تعذر تطبيق الملف.'};
    }
  }

  static Future<bool> launchOfficialApp(String packageName) async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'launchOfficialApp',
            {'packageName': packageName},
          ) ??
          false;
    } on PlatformException {
      return false;
    }
  }
}
