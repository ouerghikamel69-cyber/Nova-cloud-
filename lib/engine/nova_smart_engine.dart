import 'package:shared_preferences/shared_preferences.dart';

/// Policy recommendations for NOVA-owned rendering workloads only.
class NovaSmartEngine {
  static Map<String, dynamic> recommend({
    required Map<String, dynamic> device,
    required String profile,
    required int requestedFps,
    required double requestedScale,
    required bool autoResolution,
    required bool framePacing,
  }) {
    final ram = (device['ramGb'] as num?)?.toDouble() ?? 0;
    final freeRam = (device['availableRamGb'] as num?)?.toDouble() ?? 0;
    final thermal = (device['thermalStatus'] as num?)?.toInt() ?? -1;
    var fps = requestedFps.clamp(30, 120);
    var scale = requestedScale.clamp(0.5, 1.0);
    var reason = 'الإعدادات ضمن الحدود المطلوبة';
    if (thermal >= 4) {
      fps = fps.clamp(30, 45); scale = scale.clamp(0.5, 0.7);
      reason = 'حرارة حرجة: خفض الحمل بقوة';
    } else if (thermal >= 2) {
      fps = fps.clamp(30, 60); scale = scale.clamp(0.5, 0.85);
      reason = 'حرارة مرتفعة: خفض الحمل تدريجياً';
    } else if ((ram > 0 && ram < 4) || (freeRam > 0 && freeRam < 0.7)) {
      fps = fps.clamp(30, 45); scale = scale.clamp(0.5, 0.75);
      reason = 'موارد الذاكرة محدودة: أولوية الاستقرار';
    } else if (profile == 'جهاز ضعيف') {
      fps = fps.clamp(30, 60); scale = scale.clamp(0.5, 0.75);
      reason = 'ملف الجهاز الضعيف';
    }
    return {
      'profile': profile,
      'targetFps': fps,
      'renderScale': autoResolution ? scale : requestedScale,
      'autoResolution': autoResolution,
      'framePacingRequested': framePacing,
      'thermalStatus': thermal,
      'reason': reason,
      'frameGeneration': 'غير متاح دون Runtime وGPU متوافقين',
      'rayTracing': 'يتطلب دعماً موثقاً من Runtime وGPU',
      'scope': 'NOVA-owned runtime only',
    };
  }

  static Future<void> saveGameProfile(String gameId, Map<String, dynamic> profile) async {
    final prefs = await SharedPreferences.getInstance();
    final values = profile.entries.map((entry) =>
      entry.key + '=' + entry.value.toString()).join(';');
    await prefs.setString('nova.profile.' + gameId, values);
  }

  static Future<String?> loadGameProfile(String gameId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('nova.profile.' + gameId);
  }
}
