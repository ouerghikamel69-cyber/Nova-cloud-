import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _bg = Color(0xFF080B14);
const _surface = Color(0xFF111827);
const _surface2 = Color(0xFF182235);
const _cyan = Color(0xFF45D9F5);
const _violet = Color(0xFF9270FF);
const _muted = Color(0xFF9AA8BD);

class NovaControllerPanel extends StatefulWidget {
  const NovaControllerPanel({super.key});
  @override
  State<NovaControllerPanel> createState() => _NovaControllerPanelState();
}

class _NovaControllerPanelState extends State<NovaControllerPanel>
    with SingleTickerProviderStateMixin {
  static const _channel = MethodChannel('com.nova.cloud/engine');
  static const _storageKey = 'nova_controller_profile_v1';
  bool get _isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get _isWindows => !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  late final AnimationController _pulse = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);
  final FocusNode _captureFocus = FocusNode(debugLabel: 'NOVA controller mapping capture');
  bool _loading = false, _permissionRequired = false, _bluetoothEnabled = false;
  bool _invertX = false, _invertY = false, _capturing = false;
  double _sensitivity = 1.0, _deadZone = 0.12;
  String _message = 'اربط ذراع التحكم لبدء التخصيص.';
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
  void dispose() {
    _pulse.dispose();
    _captureFocus.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || !mounted) return;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      setState(() {
        _sensitivity = (data['sensitivity'] as num? ?? 1).toDouble().clamp(.25, 2.5).toDouble();
        _deadZone = (data['deadZone'] as num? ?? .12).toDouble().clamp(0, .4).toDouble();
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

  Future<void> _resetDefaults() async {
    setState(() {
      _sensitivity = 1.0;
      _deadZone = .12;
      _invertX = false;
      _invertY = false;
      _capturing = false;
      _captureTarget = '';
      _mapping
        ..clear()
        ..addAll({
          'A': 'Game Button A', 'B': 'Game Button B',
          'X': 'Game Button X', 'Y': 'Game Button Y',
          'L1': 'Game Button L1', 'R1': 'Game Button R1',
          'Start': 'Enter', 'Back': 'Escape',
        });
    });
    await _saveProfile();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('تمت استعادة إعدادات NOVA الافتراضية وحفظها.'),
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  Future<void> _refresh() async {
    if (mounted) setState(() => _loading = true);
    if (!_isAndroid) {
      _permissionRequired = false;
      _bluetoothEnabled = false;
      _paired = [];
      _connected = [];
      _message = _isWindows
          ? 'اربط يد التحكم من Windows Settings. تخصيص NOVA المحلي متاح؛ اكتشاف أجهزة Windows المباشر يحتاج جسرًا أصليًا.'
          : 'استخدم إعدادات Bluetooth في جهازك لربط يد التحكم.';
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
          ? 'يلزم إذن Bluetooth لعرض الأجهزة.'
          : !_bluetoothEnabled ? 'Bluetooth متوقف. فعّله من إعدادات الجهاز.'
          : _connected.isEmpty ? 'لا يوجد ذراع متصل. اربطه من إعدادات Bluetooth.'
          : 'تم اكتشاف ${_connected.length} ذراع تحكم متصل.';
    } on PlatformException catch (e) {
      _message = e.message ?? 'تعذر قراءة أجهزة Bluetooth.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _requestPermission() async {
    if (!_isAndroid) return;
    try {
      final granted = await _channel.invokeMethod<bool>('requestBluetoothPermission') ?? false;
      if (!mounted) return;
      if (granted) {
        await _refresh();
      } else {
        setState(() => _message = 'لم يتم منح إذن Bluetooth. يمكنك تغييره من إعدادات التطبيق.');
      }
    } on PlatformException catch (e) {
      if (mounted) setState(() => _message = e.message ?? 'تعذر طلب الإذن.');
    }
  }

  Future<void> _openSettings() async {
    if (_isAndroid) {
      await _channel.invokeMethod<bool>('openBluetoothSettings');
    } else if (_isWindows) {
      final opened = await launchUrl(Uri.parse('ms-settings:bluetooth'),
          mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        setState(() => _message = 'افتح Windows Settings ثم Bluetooth & devices.');
      }
    } else if (mounted) {
      setState(() => _message = 'افتح إعدادات Bluetooth في نظام التشغيل.');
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
  Widget build(BuildContext context) {
    final isConnected = _connected.isNotEmpty;
    return Container(
      color: _bg,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          _header(),
          const SizedBox(height: 18),
          _connectionHero(isConnected),
          const SizedBox(height: 14),
          _quickActions(),
          if (_isAndroid && _permissionRequired) ...[
            const SizedBox(height: 12),
            _actionButton('السماح بالوصول إلى Bluetooth', Icons.bluetooth,
                _requestPermission, primary: true),
          ],
          const SizedBox(height: 24),
          _sectionHeader('أجهزة التحكم', 'CONTROLLERS', trailing: _loading
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : _countPill(_connected.length)),
          const SizedBox(height: 10),
          if (!_isAndroid)
            _infoCard(_isWindows
                ? 'بعد توصيل الذراع من إعدادات Windows، يمكنك تخصيص ملف NOVA أدناه. عرض الأجهزة المتصلة مباشرة غير متاح بعد.'
                : 'اربط ذراع التحكم من إعدادات Bluetooth في نظام التشغيل.')
          else if (_connected.isEmpty)
            _emptyDevice()
          else
            ..._connected.map((d) => _deviceTile(
                d['name']?.toString() ?? 'Game controller',
                'متصل • تعرّف عليه Android كذراع ألعاب', true)),
          if (_isAndroid) ...[
            const SizedBox(height: 18),
            _sectionHeader('أجهزة مقترنة', 'PAIRED DEVICES',
                trailing: _countPill(_paired.length)),
            const SizedBox(height: 10),
            if (_paired.isEmpty)
              _infoCard('لا توجد أجهزة مقترنة ظاهرة.')
            else
              ..._paired.map((d) => _deviceTile(
                  d['name']?.toString() ?? 'Bluetooth device',
                  'مقترن • ليس بالضرورة ذراع ألعاب', false)),
          ],
          const SizedBox(height: 26),
          _sectionHeader('تخصيص التحكم', 'CONTROL PROFILE',
              trailing: _countPill('NOVA')),
          const SizedBox(height: 6),
          const Text('اضبط استجابة العصا والمحاور وتعيين الأزرار. تحفظ التغييرات محليًا.',
              style: TextStyle(color: _muted, fontSize: 12, height: 1.5)),
          const SizedBox(height: 14),
          _settingsCard(),
          const SizedBox(height: 14),
          _mappingCard(),
          const SizedBox(height: 16),
          _resetCard(),
          const SizedBox(height: 14),
          _infoCard('هذه تفضيلات محفوظة داخل NOVA. تطبيقها على لعبة خارجية يتطلب تكاملًا مع محرك الإدخال الخاص بتلك اللعبة أو جلسة تشغيل متوافقة.'),
        ],
      ),
    );
  }

  Widget _header() => Row(
    children: [
      Container(
        width: 48, height: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          gradient: const LinearGradient(colors: [_violet, Color(0xFF3D8DFF)]),
          boxShadow: [BoxShadow(color: _violet.withOpacity(.25), blurRadius: 18)],
        ),
        child: const Icon(Icons.sports_esports_rounded, color: Colors.white, size: 27),
      ),
      const SizedBox(width: 12),
      const Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('CONTROLLER HUB', style: TextStyle(
            fontSize: 19, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
          SizedBox(height: 3),
          Text('NOVA GAMING EXPERIENCE',
              style: TextStyle(color: _muted, fontSize: 10, letterSpacing: 1.4)),
        ],
      )),
      _countPill('NOVA'),
    ],
  );

  Widget _connectionHero(bool connected) => AnimatedBuilder(
    animation: _pulse,
    builder: (context, child) => Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        gradient: const LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFF24204C), Color(0xFF12384A), Color(0xFF111827)],
        ),
        border: Border.all(color: _cyan.withOpacity(.16 + _pulse.value * .22)),
        boxShadow: [BoxShadow(color: _cyan.withOpacity(.04 + _pulse.value * .07),
            blurRadius: 22, spreadRadius: 1)],
      ),
      child: Row(
        children: [
          Container(
            width: 66, height: 66,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.07),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(Icons.gamepad_rounded, size: 39,
                color: connected ? _cyan : Colors.white70),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(connected ? 'CONTROLLER CONNECTED' : 'READY TO PLAY',
                  style: const TextStyle(color: _cyan, fontSize: 11,
                      fontWeight: FontWeight.w900, letterSpacing: .8)),
              const SizedBox(height: 7),
              Text(_message, style: const TextStyle(
                  color: Colors.white, fontSize: 12, height: 1.45)),
            ],
          )),
          if (_loading)
            const SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2)),
        ],
      ),
    ),
  );

  Widget _quickActions() => Row(
    children: [
      Expanded(child: _actionButton(
          _isWindows ? 'Bluetooth Windows' : 'إعدادات Bluetooth',
          Icons.bluetooth_searching_rounded, _openSettings)),
      const SizedBox(width: 9),
      Expanded(child: _actionButton(
          'تحديث الأجهزة', Icons.refresh_rounded, _loading ? null : _refresh)),
    ],
  );

  Widget _sectionHeader(String title, String eyebrow, {Widget? trailing}) =>
      Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(eyebrow, style: const TextStyle(color: _cyan, fontSize: 9,
                fontWeight: FontWeight.w800, letterSpacing: 1.5)),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(fontSize: 19,
                fontWeight: FontWeight.w900)),
          ])),
        if (trailing != null) trailing,
      ]);

  Widget _settingsCard() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _surface, borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withOpacity(.06)),
    ),
    child: Column(children: [
      _sliderTile('حساسية العصا', 'STICK SENSITIVITY',
          _sensitivity, .25, 2.5,
          (v) { setState(() => _sensitivity = v); _saveProfile(); },
          '${_sensitivity.toStringAsFixed(2)}x', Icons.tune_rounded),
      const Divider(color: Colors.white12, height: 24),
      _sliderTile('منطقة عدم الاستجابة', 'DEAD ZONE',
          _deadZone, 0, .4,
          (v) { setState(() => _deadZone = v); _saveProfile(); },
          '${(_deadZone * 100).round()}%', Icons.radio_button_checked_rounded),
      const Divider(color: Colors.white12, height: 24),
      _switchTile('عكس المحور الأفقي', 'INVERT X AXIS', _invertX,
          (v) { setState(() => _invertX = v); _saveProfile(); }),
      _switchTile('عكس المحور العمودي', 'INVERT Y AXIS', _invertY,
          (v) { setState(() => _invertY = v); _saveProfile(); }),
    ]),
  );

  Widget _sliderTile(String title, String eyebrow, double value,
      double min, double max, ValueChanged<double> onChanged,
      String valueLabel, IconData icon) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [
        _smallIcon(icon),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(eyebrow, style: const TextStyle(color: _muted,
                fontSize: 9, letterSpacing: 1.1, fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          ])),
        Text(valueLabel, style: const TextStyle(color: _cyan,
            fontWeight: FontWeight.w900, fontSize: 13)),
      ]),
      SliderTheme(
        data: SliderTheme.of(context).copyWith(
          activeTrackColor: _cyan, inactiveTrackColor: Colors.white12,
          thumbColor: Colors.white, overlayColor: _cyan.withOpacity(.12),
          trackHeight: 3,
        ),
        child: Slider(value: value.clamp(min, max).toDouble(), min: min, max: max,
            onChanged: onChanged),
      ),
    ],
  );

  Widget _switchTile(String title, String eyebrow, bool value,
      ValueChanged<bool> onChanged) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
    subtitle: Text(eyebrow, style: const TextStyle(
        color: _muted, fontSize: 9, letterSpacing: 1.1)),
    value: value, onChanged: onChanged,
    activeColor: _cyan, activeTrackColor: _cyan.withOpacity(.35),
  );

  Widget _mappingCard() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _surface, borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withOpacity(.06)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          const Expanded(child: Text('تعيين الأزرار',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900))),
          _countPill('${_mapping.length} BUTTONS'),
        ]),
        const SizedBox(height: 5),
        const Text('اختر تعيينًا ثم اضغط المفتاح المطلوب لالتقاطه.',
            style: TextStyle(color: _muted, fontSize: 11)),
        const SizedBox(height: 14),
        Focus(
          focusNode: _captureFocus,
          onKeyEvent: _handleKey,
          child: GridView.count(
            crossAxisCount: MediaQuery.of(context).size.width > 600 ? 4 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 9, crossAxisSpacing: 9, childAspectRatio: 2.35,
            children: _mapping.entries.map((entry) {
              final active = _capturing && _captureTarget == entry.key;
              return InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: () => _capture(entry.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                  decoration: BoxDecoration(
                    color: active ? _violet.withOpacity(.2) : _surface2,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: active ? _violet : Colors.white10),
                  ),
                  child: Row(children: [
                    Container(
                      width: 30, height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: active ? _violet : Colors.white.withOpacity(.08),
                        borderRadius: BorderRadius.circular(9)),
                      child: Text(entry.key, style: const TextStyle(
                          fontWeight: FontWeight.w900, fontSize: 10)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(active ? 'اضغط الآن…' : entry.value,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10,
                            color: active ? Colors.white : _muted,
                            fontWeight: FontWeight.w700))),
                    if (active) const Icon(Icons.radar_rounded, size: 16, color: _cyan)
                    else const Icon(Icons.edit_rounded, size: 14, color: _muted),
                  ]),
                ),
              );
            }).toList(),
          ),
        ),
        if (_capturing) ...[
          const SizedBox(height: 12),
          Row(children: [
            const Icon(Icons.sensors_rounded, color: _cyan, size: 17),
            const SizedBox(width: 8),
            const Expanded(child: Text('بانتظار إدخال المفتاح…',
                style: TextStyle(color: _cyan, fontSize: 12))),
            TextButton(onPressed: () => setState(() {
              _capturing = false; _captureTarget = '';
            }), child: const Text('إلغاء')),
          ]),
        ],
      ],
    ),
  );

  Widget _resetCard() => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: const Color(0xFF251C2B),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFFFB86B).withOpacity(.25)),
    ),
    child: Row(children: [
      Container(width: 42, height: 42,
        decoration: BoxDecoration(color: const Color(0xFFFFB86B).withOpacity(.12),
            borderRadius: BorderRadius.circular(13)),
        child: const Icon(Icons.restart_alt_rounded, color: Color(0xFFFFB86B))),
      const SizedBox(width: 11),
      const Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('إعادة الإعدادات الافتراضية',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
          SizedBox(height: 3),
          Text('إرجاع الحساسية والمحاور والأزرار إلى قيم NOVA الأصلية',
              style: TextStyle(color: _muted, fontSize: 10)),
        ],
      )),
      const SizedBox(width: 8),
      FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFFFFB86B),
          foregroundColor: const Color(0xFF21170D),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        ),
        onPressed: _resetDefaults,
        child: const Text('RESET', style: TextStyle(fontWeight: FontWeight.w900)),
      ),
    ]),
  );

  Widget _emptyDevice() => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: _surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white.withOpacity(.06))),
    child: const Row(children: [
      Icon(Icons.gamepad_outlined, size: 34, color: _muted),
      SizedBox(width: 12),
      Expanded(child: Text('لا يوجد ذراع متصل حاليًا. اربط ذراعًا متوافقًا من إعدادات Bluetooth.',
          style: TextStyle(color: _muted, fontSize: 12, height: 1.45))),
    ]),
  );

  Widget _deviceTile(String name, String detail, bool connected) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: _surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white.withOpacity(.06))),
    child: Row(children: [
      CircleAvatar(backgroundColor: _cyan.withOpacity(.12),
        child: Icon(connected ? Icons.sports_esports : Icons.bluetooth,
            color: _cyan)),
      const SizedBox(width: 11),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text(detail, style: const TextStyle(color: _muted, fontSize: 10)),
        ])),
      Icon(connected ? Icons.check_circle_rounded : Icons.bluetooth_connected,
          color: connected ? Colors.greenAccent : _muted, size: 19),
    ]),
  );

  Widget _infoCard(String text) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: _surface2,
      borderRadius: BorderRadius.circular(14)),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.info_outline_rounded, color: _cyan, size: 18),
      const SizedBox(width: 9),
      Expanded(child: Text(text, style: const TextStyle(
          color: _muted, fontSize: 11, height: 1.5))),
    ]),
  );

  Widget _actionButton(String label, IconData icon,
      VoidCallback? onPressed, {bool primary = false}) => OutlinedButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, size: 17),
    label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
    style: OutlinedButton.styleFrom(
      foregroundColor: primary ? Colors.white : _cyan,
      backgroundColor: primary ? _violet.withOpacity(.2) : _surface,
      side: BorderSide(color: primary ? _violet : Colors.white12),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
    ),
  );

  Widget _smallIcon(IconData icon) => Container(
    width: 34, height: 34,
    decoration: BoxDecoration(color: _cyan.withOpacity(.1),
        borderRadius: BorderRadius.circular(10)),
    child: Icon(icon, color: _cyan, size: 18),
  );

  Widget _countPill(Object value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(color: _cyan.withOpacity(.09),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: _cyan.withOpacity(.18))),
    child: Text(value.toString(), style: const TextStyle(
        color: _cyan, fontWeight: FontWeight.w900, fontSize: 10)),
  );
}
