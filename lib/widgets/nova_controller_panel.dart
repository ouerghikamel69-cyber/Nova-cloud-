import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _cyan = Color(0xFF22D3EE);
const _panel = Color(0xFF141B2B);

class NovaControllerPanel extends StatefulWidget {
  const NovaControllerPanel({super.key});
  @override
  State<NovaControllerPanel> createState() => _NovaControllerPanelState();
}

class _NovaControllerPanelState extends State<NovaControllerPanel>
    with SingleTickerProviderStateMixin {
  static const _channel = MethodChannel('com.nova.cloud/engine');
  bool get _isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get _isWindows => !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;
  static const _storageKey = 'nova_controller_profile_v1';
  late final AnimationController _pulse = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 1150),
  )..repeat(reverse: true);
  final FocusNode _captureFocus = FocusNode(debugLabel: 'NOVA controller mapping capture');
  bool _loading = false, _permissionRequired = false, _bluetoothEnabled = false;
  bool _invertX = false, _invertY = false, _capturing = false;
  double _sensitivity = 1.0, _deadZone = 0.12;
  String _message = 'اسمح بالوصول لعرض أذرع التحكم المقترنة والمتصلة.';
  String _captureTarget = '';
  List<Map<String, dynamic>> _paired = [], _connected = [];
  final Map<String, String> _mapping = {
    'A': 'Game Button A', 'B': 'Game Button B',
    'X': 'Game Button X', 'Y': 'Game Button Y',
    'L1': 'Game Button L1', 'R1': 'Game Button R1',
    'Start': 'Enter', 'Back': 'Escape',
  };

  @override
  void initState() { super.initState(); _loadProfile(); _refresh(); }
  @override
  void dispose() { _pulse.dispose(); _captureFocus.dispose(); super.dispose(); }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || !mounted) return;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      setState(() {
        _sensitivity = (data['sensitivity'] as num? ?? 1).toDouble();
        _deadZone = (data['deadZone'] as num? ?? .12).toDouble();
        _invertX = data['invertX'] == true;
        _invertY = data['invertY'] == true;
        final saved = data['mapping'];
        if (saved is Map) {
          for (final key in _mapping.keys) {
            if (saved[key] is String) _mapping[key] = saved[key] as String;
          }
        }
      });
    } catch (_) {}
  }

  Future<void> _saveProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode({
      'sensitivity': _sensitivity, 'deadZone': _deadZone,
      'invertX': _invertX, 'invertY': _invertY, 'mapping': _mapping,
    }));
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    if (!_isAndroid) {
      _permissionRequired = false;
      _bluetoothEnabled = false;
      _paired = [];
      _connected = [];
      _message = _isWindows
          ? 'Windows: اربط ذراع التحكم من Settings > Bluetooth & devices. يدعم NOVA هنا حفظ التعيين والحساسية؛ فحص الأجهزة المباشر يحتاج جسر Windows أصلياً.'
          : 'فحص Bluetooth الأصلي متاح حالياً على Android. يمكنك استخدام إعدادات التخصيص وحفظها على هذا الجهاز.';
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final data = await _channel.invokeMapMethod<String, dynamic>('getBluetoothControllers');
      if (!mounted) return;
      _permissionRequired = data?['permissionRequired'] == true;
      _bluetoothEnabled = data?['bluetoothEnabled'] == true;
      _paired = (data?['pairedDevices'] as List? ?? []).whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e)).toList();
      _connected = (data?['connectedControllers'] as List? ?? []).whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e)).toList();
      _message = _permissionRequired
          ? 'يلزم منح إذن Bluetooth لقراءة الأجهزة المقترنة.'
          : !_bluetoothEnabled ? 'Bluetooth متوقف. فعّله من إعدادات الجهاز.'
          : _connected.isEmpty ? 'لا يوجد ذراع ألعاب متصل حالياً. اربطه من إعدادات Bluetooth أولاً.'
          : 'تم اكتشاف ' + _connected.length.toString() + ' ذراع تحكم متصل.';
    } on PlatformException catch (e) {
      _message = e.message ?? 'تعذر قراءة أجهزة Bluetooth.';
    } finally { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _requestPermission() async {
    if (!_isAndroid) return;
    try {
      final granted = await _channel.invokeMethod<bool>('requestBluetoothPermission') ?? false;
      if (!mounted) return;
      if (granted) { await _refresh(); }
      else { setState(() => _message = 'لم يتم منح إذن Bluetooth. يمكنك تغييره من إعدادات التطبيق.'); }
    } on PlatformException catch (e) {
      if (mounted) setState(() => _message = e.message ?? 'تعذر طلب الإذن.');
    }
  }

  Future<void> _openSettings() async {
    if (_isAndroid) {
      await _channel.invokeMethod<bool>('openBluetoothSettings');
    } else if (_isWindows) {
      final opened = await launchUrl(Uri.parse('ms-settings:bluetooth'), mode: LaunchMode.externalApplication);
      if (!opened && mounted) setState(() => _message = 'افتح Windows Settings ثم Bluetooth & devices يدوياً.');
    } else if (mounted) {
      setState(() => _message = 'افتح إعدادات Bluetooth في نظام التشغيل لربط ذراع التحكم.');
    }
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (!_capturing || event is! KeyDownEvent) return KeyEventResult.ignored;
    final label = event.logicalKey.keyLabel.trim().isNotEmpty
        ? event.logicalKey.keyLabel
        : (event.logicalKey.debugName ?? 'Controller key');
    setState(() {
      _mapping[_captureTarget] = label;
      _capturing = false;
      _captureTarget = '';
    });
    _saveProfile();
    return KeyEventResult.handled;
  }

  void _capture(String target) {
    setState(() { _captureTarget = target; _capturing = true; });
    FocusScope.of(context).requestFocus(_captureFocus);
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text('NOVA CONTROLLER HUB', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
      const SizedBox(height: 6),
      Text(_isAndroid
          ? 'اكتشاف Bluetooth وتخصيص ملف تحكم محفوظ على هذا الجهاز.'
          : 'إعدادات تحكم مشتركة بين Android وWindows مع حفظ محلي على الجهاز.'),
      const SizedBox(height: 16),
      AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) => Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(colors: [Color(0xFF202D4B), Color(0xFF123C4D)]),
            border: Border.all(color: _cyan.withOpacity(.35 + _pulse.value * .45)),
            boxShadow: [BoxShadow(color: _cyan.withOpacity(.06 + _pulse.value * .12), blurRadius: 14 + _pulse.value * 12)],
          ),
          child: Row(children: [
            Transform.scale(scale: .96 + _pulse.value * .08,
              child: const Icon(Icons.gamepad_rounded, size: 54, color: _cyan)),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('NOVA GAME CONTROLLERS', style: TextStyle(fontWeight: FontWeight.w900, color: _cyan)),
              const SizedBox(height: 6), Text(_message),
            ])),
            if (_loading) const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      if (_isAndroid && _permissionRequired) FilledButton.icon(
        onPressed: _loading ? null : _requestPermission,
        icon: const Icon(Icons.bluetooth), label: const Text('السماح بالوصول إلى Bluetooth')),
      OutlinedButton.icon(onPressed: _openSettings,
        icon: const Icon(Icons.settings_bluetooth), label: Text(_isWindows ? 'فتح إعدادات Bluetooth في Windows' : 'فتح إعدادات Bluetooth لاقتران الذراع')),
      OutlinedButton.icon(onPressed: _loading ? null : _refresh,
        icon: const Icon(Icons.refresh), label: const Text('تحديث الأجهزة')),
      const SizedBox(height: 18),
      _sectionTitle('أذرع التحكم المتصلة', _connected.length),
      if (!_isAndroid) _empty(_isWindows
          ? 'على Windows: بعد الاقتران من إعدادات النظام، جرّب تعيين الأزرار أدناه. قائمة الأجهزة والاتصال المباشر ستضاف عند توفير جسر Windows أصلي.'
          : 'استخدم إعدادات النظام لربط الذراع. عرض قائمة الأجهزة غير متاح على هذه المنصة حالياً.')
      else if (_connected.isEmpty) _empty('وصّل ذراعاً متوافقاً من إعدادات Bluetooth ليظهر هنا.')
      else ..._connected.map((d) => _deviceCard(d['name']?.toString() ?? 'Game controller',
        'متصل • يتعرف عليه Android كذراع ألعاب', Icons.sports_esports, true)),
      if (_isAndroid) ...[
        const SizedBox(height: 16),
        _sectionTitle('أجهزة Bluetooth المقترنة', _paired.length),
        if (_paired.isEmpty) _empty('لا توجد أجهزة مقترنة ظاهرة.')
        else ..._paired.map((d) => _deviceCard(d['name']?.toString() ?? 'Bluetooth device',
          'مقترن بالجهاز • ليس بالضرورة ذراع ألعاب', Icons.bluetooth, false)),
      ],
      const SizedBox(height: 20),
      const Text('تخصيص الذراع', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      const SizedBox(height: 4),
      const Text('اضغط تعيين ثم اضغط الزر المطلوب على الذراع. تُحفظ القيم كملف NOVA محلي.',
        style: TextStyle(color: Colors.white60, fontSize: 12)),
      Focus(
        focusNode: _captureFocus,
        onKeyEvent: _handleKey,
        child: Card(color: _panel, child: Column(children: [
          ..._mapping.entries.map((entry) => ListTile(
            dense: true, title: Text('زر ' + entry.key),
            subtitle: Text(entry.value, style: const TextStyle(color: _cyan)),
            trailing: TextButton(onPressed: () => _capture(entry.key),
              child: Text(_capturing && _captureTarget == entry.key ? 'اضغط الزر الآن…' : 'تعيين')),
          )),
          if (_capturing) Padding(padding: const EdgeInsets.all(12), child: Row(children: [
            const Expanded(child: Text('بانتظار إشارة الزر…')),
            TextButton(onPressed: () => setState(() { _capturing = false; _captureTarget = ''; }),
              child: const Text('إلغاء')),
          ])),
        ])),
      ),
      _slider('حساسية العصا', _sensitivity, .25, 2.5,
        (v) { setState(() => _sensitivity = v); _saveProfile(); }, _sensitivity.toStringAsFixed(2) + 'x'),
      _slider('منطقة عدم الاستجابة (Dead Zone)', _deadZone, 0, .4,
        (v) { setState(() => _deadZone = v); _saveProfile(); }, (_deadZone * 100).round().toString() + '%'),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('عكس المحور الأفقي X'),
        value: _invertX, onChanged: (v) { setState(() => _invertX = v); _saveProfile(); }),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('عكس المحور العمودي Y'),
        value: _invertY, onChanged: (v) { setState(() => _invertY = v); _saveProfile(); }),
      OutlinedButton.icon(onPressed: () {
        setState(() {
          _sensitivity = 1; _deadZone = .12; _invertX = false; _invertY = false;
          _mapping.addAll({'A':'Game Button A','B':'Game Button B','X':'Game Button X',
            'Y':'Game Button Y','L1':'Game Button L1','R1':'Game Button R1','Start':'Enter','Back':'Escape'});
        });
        _saveProfile();
      }, icon: const Icon(Icons.restart_alt), label: const Text('إعادة الإعدادات الافتراضية')),
      const SizedBox(height: 12),
      const Text('مهم: إعدادات التعيين والحساسية تُحفظ في NOVA، لكنها لا تعيد برمجة الذراع ولا تفرض هذه الخريطة على ألعاب خارجية. تفعيلها داخل اللعب يحتاج أن تستقبل جلسة اللعبة أحداث الإدخال من محرك تشغيل NOVA.',
        style: TextStyle(color: Colors.orangeAccent, fontSize: 12)),
    ],
  );

  Widget _slider(String title, double value, double min, double max,
      ValueChanged<double> onChanged, String trailing) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Expanded(child: Text(title)), Text(trailing, style: const TextStyle(color: _cyan, fontWeight: FontWeight.bold))]),
      Slider(value: value.clamp(min, max), min: min, max: max, onChanged: onChanged),
    ]),
  );

  Widget _sectionTitle(String title, int count) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(children: [
      Expanded(child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
      Chip(label: Text(count.toString()), visualDensity: VisualDensity.compact),
    ]),
  );
  Widget _empty(String text) => Card(color: _panel,
    child: Padding(padding: const EdgeInsets.all(16), child: Text(text, style: const TextStyle(color: Colors.white60))));
  Widget _deviceCard(String name, String detail, IconData icon, bool connected) => Card(
    color: _panel,
    child: ListTile(
      leading: CircleAvatar(backgroundColor: connected ? _cyan.withOpacity(.16) : Colors.white10,
        child: Icon(icon, color: connected ? _cyan : Colors.white70)),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(detail),
      trailing: Icon(connected ? Icons.check_circle : Icons.bluetooth_connected,
        color: connected ? Colors.greenAccent : Colors.white54),
    ),
  );
}
