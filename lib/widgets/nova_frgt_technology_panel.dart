import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _cyan = Color(0xFF4DEBFF);
const _violet = Color(0xFF8B5CF6);
const _panel = Color(0xFF111827);

/// User-facing controls and honest capability labels for NOVA FRGT.
/// These are persisted preferences; they only affect rendering paths that
/// explicitly integrate the NOVA FRGT SDK.
class NovaFrgtTechnologyPanel extends StatefulWidget {
  const NovaFrgtTechnologyPanel({super.key});

  @override
  State<NovaFrgtTechnologyPanel> createState() => _NovaFrgtTechnologyPanelState();
}

class _NovaFrgtTechnologyPanelState extends State<NovaFrgtTechnologyPanel> {
  bool _superResolution = true;
  bool _frameGeneration = true;
  bool _rayReconstruction = false;
  bool _antiAliasing = true;
  bool _dynamicQuality = true;
  double _renderScale = .67;
  double _sharpness = .35;
  double _frameTarget = 60;
  String _preset = 'Balanced';
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _superResolution = p.getBool('frgt.superResolution') ?? _superResolution;
      _frameGeneration = p.getBool('frgt.frameGeneration') ?? _frameGeneration;
      _rayReconstruction = p.getBool('frgt.rayReconstruction') ?? _rayReconstruction;
      _antiAliasing = p.getBool('frgt.antiAliasing') ?? _antiAliasing;
      _dynamicQuality = p.getBool('frgt.dynamicQuality') ?? _dynamicQuality;
      _renderScale = p.getDouble('frgt.renderScale') ?? _renderScale;
      _sharpness = p.getDouble('frgt.sharpness') ?? _sharpness;
      _frameTarget = p.getDouble('frgt.frameTarget') ?? _frameTarget;
      _preset = p.getString('frgt.preset') ?? _preset;
      _loaded = true;
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('frgt.superResolution', _superResolution);
    await p.setBool('frgt.frameGeneration', _frameGeneration);
    await p.setBool('frgt.rayReconstruction', _rayReconstruction);
    await p.setBool('frgt.antiAliasing', _antiAliasing);
    await p.setBool('frgt.dynamicQuality', _dynamicQuality);
    await p.setDouble('frgt.renderScale', _renderScale);
    await p.setDouble('frgt.sharpness', _sharpness);
    await p.setDouble('frgt.frameTarget', _frameTarget);
    await p.setString('frgt.preset', _preset);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ إعدادات NOVA FRGT على هذا الجهاز')),
      );
    }
  }

  void _applyPreset(String value) {
    setState(() {
      _preset = value;
      _renderScale = value == 'Performance' ? .58 : value == 'Quality' ? .85 : .67;
      _sharpness = value == 'Quality' ? .25 : .4;
      _frameTarget = value == 'Performance' ? 90 : 60;
      _dynamicQuality = value != 'Quality';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _intro(),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['Performance', 'Balanced', 'Quality'].map((v) =>
              ChoiceChip(label: Text(v), selected: _preset == v,
                onSelected: (_) => _applyPreset(v),
                selectedColor: _violet.withOpacity(.3))).toList(),
          ),
          const SizedBox(height: 12),
          _techCard(
            title: 'NOVA Super Resolution',
            subtitle: 'رفع الدقة وإعادة بناء التفاصيل من صورة منخفضة الدقة.',
            status: 'نموذج أولي • يحتاج نموذجاً مدرّباً',
            icon: Icons.high_quality_outlined,
            diagram: _ResolutionDiagram(),
            enabled: _superResolution,
            onChanged: (v) => setState(() => _superResolution = v),
            controls: [
              _slider('Render scale', _renderScale, .5, 1,
                (v) => setState(() => _renderScale = v),
                '${(_renderScale * 100).round()}%'),
              _slider('Sharpness', _sharpness, 0, 1,
                (v) => setState(() => _sharpness = v),
                '${(_sharpness * 100).round()}%'),
            ],
          ),
          _techCard(
            title: 'NOVA Frame Generation',
            subtitle: 'توليد إطارات وسيطة باستخدام بيانات الحركة لتنعيم العرض.',
            status: 'CPU prototype • GPU pipeline قيد التطوير',
            icon: Icons.animation,
            diagram: _FrameDiagram(),
            enabled: _frameGeneration,
            onChanged: (v) => setState(() => _frameGeneration = v),
            controls: [
              _slider('Target preference', _frameTarget, 30, 120,
                (v) => setState(() => _frameTarget = v),
                '${_frameTarget.round()} FPS'),
            ],
          ),
          _techCard(
            title: 'NOVA Ray Reconstruction',
            subtitle: 'تحسين إعادة بناء الإضاءة والانعكاسات مع بيانات تتبع الأشعة.',
            status: 'Capability probe فقط • غير مفعّل كمسار عرض',
            icon: Icons.light_mode_outlined,
            diagram: _RayDiagram(),
            enabled: _rayReconstruction,
            onChanged: (v) => setState(() => _rayReconstruction = v),
            controls: const [],
          ),
          _techCard(
            title: 'NOVA AI Anti-Aliasing',
            subtitle: 'تقليل التعرجات وتحسين ثبات الحواف في المشاهد.',
            status: 'مخطط للتكامل • لا يوجد backend مستقل بعد',
            icon: Icons.blur_on,
            diagram: _EdgeDiagram(),
            enabled: _antiAliasing,
            onChanged: (v) => setState(() => _antiAliasing = v),
            controls: const [],
          ),
          _card(
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _dynamicQuality,
              onChanged: (v) => setState(() => _dynamicQuality = v),
              activeColor: _cyan,
              title: const Text('Adaptive Quality',
                style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: const Text('تغيير الجودة حسب ميزانية زمن الإطار عند دعمها.',
                style: TextStyle(color: Colors.white60, fontSize: 11)),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _loaded ? _save : null,
            icon: const Icon(Icons.save_outlined),
            label: const Text('حفظ إعدادات NOVA FRGT'),
            style: FilledButton.styleFrom(backgroundColor: _violet,
              padding: const EdgeInsets.symmetric(vertical: 15)),
          ),
          const SizedBox(height: 10),
          const Text(
            'مهم: الإعدادات تحفظ محلياً الآن. لا تُفعّل ميزة رسومية داخل لعبة خارجية إلا عند وجود تكامل رسمي مع NOVA FRGT ودعم فعلي من الجهاز.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54, fontSize: 11, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _intro() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _cyan.withOpacity(.25)),
      gradient: const LinearGradient(
        colors: [Color(0xFF25204C), Color(0xFF102D3A), Color(0xFF101827)],
      ),
    ),
    child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('NOVA FRGT AI CONTROL', style: TextStyle(
        color: _cyan, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
      SizedBox(height: 6),
      Text('تحكم متقدم في تقنيات الرسوميات',
        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
      SizedBox(height: 5),
      Text('شرح مصوّر لكل تقنية، مع إعدادات قابلة للتعديل وحفظ محلي.',
        style: TextStyle(color: Colors.white70, fontSize: 12)),
    ]),
  );

  Widget _techCard({
    required String title, required String subtitle, required String status,
    required IconData icon, required Widget diagram, required bool enabled,
    required ValueChanged<bool> onChanged, required List<Widget> controls,
  }) => _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [
      Icon(icon, color: _cyan),
      const SizedBox(width: 8),
      Expanded(child: Text(title, style: const TextStyle(
        fontSize: 16, fontWeight: FontWeight.w900))),
      Switch(value: enabled, onChanged: onChanged, activeColor: _cyan),
    ]),
    Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 12)),
    const SizedBox(height: 10),
    ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(height: 112, child: diagram)),
    const SizedBox(height: 8),
    Text(status, style: const TextStyle(color: _cyan, fontSize: 11,
      fontWeight: FontWeight.w700)),
    ...controls,
  ]));

  Widget _card({required Widget child}) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: _panel,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white10)),
    child: child,
  );

  Widget _slider(String label, double value, double min, double max,
      ValueChanged<double> onChanged, String valueText) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [Expanded(child: Text(label)), Text(valueText,
        style: const TextStyle(color: _cyan, fontWeight: FontWeight.w800))]),
      Slider(value: value, min: min, max: max, onChanged: onChanged,
        activeColor: _cyan),
    ],
  );
}

class _ResolutionDiagram extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _TechPainter(kind: 0),
    child: const Center(child: Text('LOW RES  →  AI RECONSTRUCTION  →  UHD',
      style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900))),
  );
}
class _FrameDiagram extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _TechPainter(kind: 1),
    child: const Center(child: Text('FRAME A  →  GENERATED  →  FRAME B',
      style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900))),
  );
}
class _RayDiagram extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _TechPainter(kind: 2),
    child: const Center(child: Text('LIGHT RAYS  →  SCENE  →  RECONSTRUCTED LIGHT',
      style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900))),
  );
}
class _EdgeDiagram extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _TechPainter(kind: 3),
    child: const Center(child: Text('JAGGED EDGES  →  SMOOTH EDGES',
      style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900))),
  );
}
class _TechPainter extends CustomPainter {
  const _TechPainter({required this.kind});
  final int kind;
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..shader = const LinearGradient(
      colors: [Color(0xFF172554), Color(0xFF164E63), Color(0xFF312E81)],
    ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bg);
    final line = Paint()..color = _cyan.withOpacity(.8)..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final glow = Paint()..color = _violet.withOpacity(.55)
      ..style = PaintingStyle.fill;
    if (kind == 0) {
      for (int i = 0; i < 5; i++) {
        canvas.drawRect(Rect.fromLTWH(12 + i * 13, 18 + i * 3, 35 + i * 10, 58 - i * 5), glow);
      }
      canvas.drawRect(Rect.fromLTWH(size.width - 70, 20, 54, 65), line);
    } else if (kind == 1) {
      for (int i = 0; i < 3; i++) {
        final x = 22.0 + i * (size.width - 60) / 2;
        canvas.drawCircle(Offset(x, 55), 17, line);
        canvas.drawLine(Offset(x + 18, 55), Offset(x + 40, 55), line);
      }
      canvas.drawCircle(Offset(size.width / 2, 55), 8, glow);
    } else if (kind == 2) {
      final center = Offset(size.width / 2, 55);
      canvas.drawCircle(center, 18, glow);
      for (int i = 0; i < 12; i++) {
        final a = i * 3.14159 / 6;
        canvas.drawLine(center, Offset(center.dx + 44 * math.cos(a),
          center.dy + 38 * math.sin(a)), line);
      }
    } else {
      final path = Path()..moveTo(12, 82);
      for (int i = 0; i < 9; i++) {
        path.lineTo(18 + i * 12, i.isEven ? 40 : 70);
      }
      canvas.drawPath(path, line);
      final smooth = Path()..moveTo(size.width / 2, 78)
        ..cubicTo(size.width * .62, 22, size.width * .78, 92, size.width - 12, 38);
      canvas.drawPath(smooth, Paint()..color = Colors.white..strokeWidth = 3
        ..style = PaintingStyle.stroke);
    }
  }
  @override
  bool shouldRepaint(covariant _TechPainter oldDelegate) => oldDelegate.kind != kind;
}
