import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _frgtCyan = Color(0xFF45E7FF);
const _frgtViolet = Color(0xFF9865FF);

/// NOVA-owned rendering showcase and saved vehicle graphics profile.
/// The painter is a 2D preview; these values become GPU effects only when a
/// NOVA renderer consumes the profile. It never claims to modify other games.
class NovaFrgtVehicleLab extends StatefulWidget {
  const NovaFrgtVehicleLab({super.key});

  @override
  State<NovaFrgtVehicleLab> createState() => _NovaFrgtVehicleLabState();
}

class _NovaFrgtVehicleLabState extends State<NovaFrgtVehicleLab> with SingleTickerProviderStateMixin {
  late final AnimationController _motion;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(vsync: this, duration: const Duration(seconds: 7))..repeat();
    _loadProfile();
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  // Profile loading is kept separate from the animation lifecycle.
  bool _pbr = true;
  bool _planar = true;
  bool _bloom = true;
  bool _fog = true;
  bool _rayTracing = false;
  bool _grading = true;
  double _roughness = .22;
  double _fogDensity = .38;
  double _bloomIntensity = .62;
  double _exposure = .1;
  String _preset = 'Cinematic';
  bool _loading = true;

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _pbr = prefs.getBool('frgt.car.pbr') ?? _pbr;
      _planar = prefs.getBool('frgt.car.planar') ?? _planar;
      _bloom = prefs.getBool('frgt.car.bloom') ?? _bloom;
      _fog = prefs.getBool('frgt.car.fog') ?? _fog;
      _rayTracing = prefs.getBool('frgt.car.rayTracing') ?? _rayTracing;
      _grading = prefs.getBool('frgt.car.grading') ?? _grading;
      _roughness = prefs.getDouble('frgt.car.roughness') ?? _roughness;
      _fogDensity = prefs.getDouble('frgt.car.fogDensity') ?? _fogDensity;
      _bloomIntensity = prefs.getDouble('frgt.car.bloomIntensity') ?? _bloomIntensity;
      _exposure = prefs.getDouble('frgt.car.exposure') ?? _exposure;
      _loading = false;
    });
  }

  Future<void> _saveProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('frgt.car.pbr', _pbr);
    await prefs.setBool('frgt.car.planar', _planar);
    await prefs.setBool('frgt.car.bloom', _bloom);
    await prefs.setBool('frgt.car.fog', _fog);
    await prefs.setBool('frgt.car.rayTracing', _rayTracing);
    await prefs.setBool('frgt.car.grading', _grading);
    await prefs.setDouble('frgt.car.roughness', _roughness);
    await prefs.setDouble('frgt.car.fogDensity', _fogDensity);
    await prefs.setDouble('frgt.car.bloomIntensity', _bloomIntensity);
    await prefs.setDouble('frgt.car.exposure', _exposure);
    await prefs.setString('frgt.car.preset', _preset);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم حفظ ملف رسوميات سيارة NOVA FRGT')),
    );
  }

  void _setPreset(String preset) {
    setState(() {
      _preset = preset;
      if (preset == 'Performance') {
        _pbr = true; _planar = false; _bloom = false; _fog = false;
        _rayTracing = false; _grading = true;
        _roughness = .35; _fogDensity = .1; _bloomIntensity = .15;
      } else if (preset == 'Ultra') {
        _pbr = true; _planar = true; _bloom = true; _fog = true;
        _rayTracing = true; _grading = true;
        _roughness = .12; _fogDensity = .52; _bloomIntensity = .82;
      } else {
        _pbr = true; _planar = true; _bloom = true; _fog = true;
        _rayTracing = false; _grading = true;
        _roughness = .22; _fogDensity = .38; _bloomIntensity = .62;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF101827),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _frgtViolet.withOpacity(.38)),
        boxShadow: [BoxShadow(color: _frgtViolet.withOpacity(.10), blurRadius: 22)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.directions_car_filled_rounded, color: _frgtCyan),
          const SizedBox(width: 8),
          const Expanded(child: Text('NOVA FRGT • VEHICLE GRAPHICS LAB',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(color: _frgtViolet.withOpacity(.18),
              borderRadius: BorderRadius.circular(20)),
            child: const Text('SHOWCASE', style: TextStyle(color: _frgtCyan,
              fontSize: 9, fontWeight: FontWeight.w900)),
          ),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 190,
            width: double.infinity,
            child: CustomPaint(
              painter: _FrgtCarPainter(
                animation: _motion,
                pbr: _pbr, planar: _planar, bloom: _bloom, fog: _fog,
                rayTracing: _rayTracing, grading: _grading,
                roughness: _roughness, fogDensity: _fogDensity,
                bloomIntensity: _bloomIntensity, exposure: _exposure,
              ),
              child: const Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: EdgeInsets.all(10),
                  child: Text('FRGT REAL-TIME PROFILE PREVIEW',
                    style: TextStyle(fontSize: 9, letterSpacing: 1.1,
                      fontWeight: FontWeight.w900, color: Colors.white70)),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 7, runSpacing: 7, children: [
          for (final preset in ['Performance', 'Cinematic', 'Ultra'])
            ChoiceChip(
              label: Text(preset),
              selected: _preset == preset,
              onSelected: (_) => _setPreset(preset),
              selectedColor: _frgtViolet.withOpacity(.35),
            ),
        ]),
        const SizedBox(height: 8),
        _toggle('PBR materials • طلاء / زجاج / مطاط / كربون', _pbr,
          (v) => setState(() => _pbr = v)),
        _toggle('Planar reflections • انعكاس الطريق', _planar,
          (v) => setState(() => _planar = v)),
        _toggle('Emissive bloom • توهج المصابيح', _bloom,
          (v) => setState(() => _bloom = v)),
        _toggle('Volumetric fog • الضباب الحجمي', _fog,
          (v) => setState(() => _fog = v)),
        _toggle('Ray tracing • تتبع الأشعة', _rayTracing,
          (v) => setState(() => _rayTracing = v)),
        _toggle('Cinematic color grading • تصحيح الألوان', _grading,
          (v) => setState(() => _grading = v)),
        _slider('PBR roughness', _roughness, 0, 1,
          (v) => setState(() => _roughness = v)),
        _slider('Fog density', _fogDensity, 0, 1,
          (v) => setState(() => _fogDensity = v)),
        _slider('Emissive intensity', _bloomIntensity, 0, 1,
          (v) => setState(() => _bloomIntensity = v)),
        _slider('Exposure', _exposure, -.5, .5,
          (v) => setState(() => _exposure = v)),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _loading ? null : _saveProfile,
            icon: const Icon(Icons.save_rounded),
            label: const Text('SAVE VEHICLE PROFILE'),
            style: FilledButton.styleFrom(backgroundColor: _frgtViolet),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'حالة التنفيذ: هذه معاينة رسومية ثنائية الأبعاد وملف إعدادات محفوظ. لا تمثل نموذج سيارة 3D أو Ray Tracing فعلياً. تفعيل هذه التأثيرات في مشهد لعبة يتطلب Renderer ثلاثي الأبعاد وGPU backend موثقاً؛ ولا يتم حقنها في ألعاب خارجية.',
          style: TextStyle(color: Colors.orangeAccent, fontSize: 10, height: 1.45),
        ),
      ]),
    );
  }

  Widget _toggle(String title, bool value, ValueChanged<bool> onChanged) =>
    SwitchListTile(
      dense: true, contentPadding: EdgeInsets.zero,
      title: Text(title, style: const TextStyle(fontSize: 11)),
      value: value, onChanged: onChanged, activeColor: _frgtCyan,
    );

  Widget _slider(String label, double value, double min, double max,
      ValueChanged<double> onChanged) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 11))),
        Text(value.toStringAsFixed(2),
          style: const TextStyle(color: _frgtCyan, fontWeight: FontWeight.w800)),
      ]),
      Slider(value: value, min: min, max: max, onChanged: onChanged,
        activeColor: _frgtCyan),
    ],
  );
}

class _FrgtCarPainter extends CustomPainter {
  _FrgtCarPainter({
    required this.animation,
    required this.pbr, required this.planar, required this.bloom,
    required this.fog, required this.rayTracing, required this.grading,
    required this.roughness, required this.fogDensity,
    required this.bloomIntensity, required this.exposure,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final bool pbr, planar, bloom, fog, rayTracing, grading;
  final double roughness, fogDensity, bloomIntensity, exposure;

  @override
  void paint(Canvas canvas, Size size) {
    final phase = animation.value * math.pi * 2;
    final drift = math.sin(phase) * size.width * .018;
    final base = grading ? const Color(0xFF080D25) : const Color(0xFF18202B);
    canvas.drawRect(Offset.zero & size, Paint()..shader = LinearGradient(
      colors: [base, const Color(0xFF182D50), const Color(0xFF080A12)],
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
    ).createShader(Offset.zero & size));

    final horizon = size.height * .68;
    final road = Paint()..shader = const LinearGradient(
      colors: [Color(0xFF182238), Color(0xFF05070D)],
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
    ).createShader(Rect.fromLTWH(0, horizon, size.width, size.height - horizon));
    canvas.drawRect(Rect.fromLTWH(0, horizon, size.width, size.height - horizon), road);

    final linePaint = Paint()..color = _frgtCyan.withOpacity(.35)
      ..strokeWidth = 1.2;
    for (int i = -3; i <= 3; i++) {
      canvas.drawLine(Offset(size.width / 2 + i * 13, horizon),
        Offset(size.width / 2 + i * 55, size.height), linePaint);
    }
    canvas.drawLine(Offset(0, horizon), Offset(size.width, horizon),
      Paint()..color = _frgtViolet.withOpacity(.4)..strokeWidth = 1.5);

    canvas.save();
    canvas.translate(drift, math.sin(phase * .5) * 2.0);
    final body = Path()
      ..moveTo(size.width * .17, size.height * .70)
      ..lineTo(size.width * .25, size.height * .57)
      ..quadraticBezierTo(size.width * .34, size.height * .48, size.width * .47, size.height * .49)
      ..lineTo(size.width * .68, size.height * .53)
      ..quadraticBezierTo(size.width * .79, size.height * .55, size.width * .86, size.height * .68)
      ..lineTo(size.width * .90, size.height * .73)
      ..lineTo(size.width * .83, size.height * .79)
      ..lineTo(size.width * .20, size.height * .79)
      ..close();

    final bodyColor = pbr ? const Color(0xFF172B62) : const Color(0xFF30343B);
    canvas.drawPath(body, Paint()..shader = LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color.lerp(bodyColor, Colors.white, (.28 + exposure.clamp(-.5,.5) * .15).toDouble())!,
        bodyColor, const Color(0xFF050914)],
    ).createShader(body.getBounds()));
    canvas.drawPath(body, Paint()
      ..color = _frgtCyan.withOpacity(pbr ? .82 : .3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (1.1 + (1 - roughness) * .8));

    final glass = Path()
      ..moveTo(size.width * .31, size.height * .57)
      ..quadraticBezierTo(size.width * .38, size.height * .49, size.width * .48, size.height * .52)
      ..lineTo(size.width * .63, size.height * .55)
      ..lineTo(size.width * .69, size.height * .62)
      ..lineTo(size.width * .28, size.height * .62)
      ..close();
    canvas.drawPath(glass, Paint()..shader = const LinearGradient(
      colors: [Color(0xFF9CEBFF), Color(0xFF111C3C), Color(0xFF030713)],
    ).createShader(glass.getBounds()));

    final wheelPaint = Paint()..color = const Color(0xFF03050A);
    final rimPaint = Paint()..color = _frgtCyan.withOpacity(.9)
      ..style = PaintingStyle.stroke..strokeWidth = 3;
    for (final x in [size.width * .31, size.width * .74]) {
      final c = Offset(x, size.height * .76);
      canvas.drawCircle(c, size.height * .105, wheelPaint);
      canvas.drawCircle(c, size.height * .075, rimPaint);
      canvas.drawCircle(c, size.height * .025, Paint()..color = Colors.white70);
    }

    final lamp = Paint()..color = bloom ? _frgtCyan : Colors.white70
      ..strokeWidth = 3.5..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(size.width * .77, size.height * .66),
      Offset(size.width * .86, size.height * .68), lamp);
    canvas.drawLine(Offset(size.width * .19, size.height * .68),
      Offset(size.width * .25, size.height * .66),
      Paint()..color = const Color(0xFFFF2F83)..strokeWidth = 3);

    if (bloom && bloomIntensity > 0) {
      final glow = Paint()..color = _frgtCyan.withOpacity(.12 + bloomIntensity * .22)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 + bloomIntensity * 13);
      canvas.drawCircle(Offset(size.width * .82, size.height * .67), 18, glow);
    }
    if (planar) {
      canvas.save();
      canvas.translate(0, size.height * 1.55);
      canvas.scale(1, -.55);
      canvas.drawPath(body, Paint()..color = _frgtViolet.withOpacity(.17));
      canvas.restore();
      canvas.drawRect(Rect.fromLTWH(0, horizon, size.width, size.height - horizon),
        Paint()..shader = LinearGradient(
          colors: [Colors.transparent, _frgtViolet.withOpacity(.18)],
        ).createShader(Rect.fromLTWH(0, horizon, size.width, size.height - horizon)));
    }
    if (rayTracing) {
      final ray = Paint()..color = const Color(0xFFB9F7FF).withOpacity(.5)
        ..strokeWidth = 1;
      canvas.drawLine(Offset(size.width * .56, size.height * .08),
        Offset(size.width * .48, size.height * .50), ray);
      canvas.drawLine(Offset(size.width * .56, size.height * .08),
        Offset(size.width * .80, size.height * .63), ray);
    }
    if (fog && fogDensity > 0) {
      canvas.drawRect(Offset.zero & size, Paint()..shader = LinearGradient(
        begin: Alignment.center, end: Alignment.bottomCenter,
        colors: [Colors.transparent, const Color(0xFF8AA9D8).withOpacity(fogDensity * .22),
          const Color(0xFFB6C5E8).withOpacity(fogDensity * .12)],
      ).createShader(Offset.zero & size));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FrgtCarPainter old) =>
    animation.value != old.animation.value ||
    pbr != old.pbr || planar != old.planar || bloom != old.bloom ||
    fog != old.fog || rayTracing != old.rayTracing || grading != old.grading ||
    roughness != old.roughness || fogDensity != old.fogDensity ||
    bloomIntensity != old.bloomIntensity || exposure != old.exposure;

  @override
  bool shouldRebuildSemantics(covariant _FrgtCarPainter oldDelegate) => false;
}
