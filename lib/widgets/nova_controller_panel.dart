import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  late final AnimationController _pulse = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 1150),
  )..repeat(reverse: true);
  bool _loading = false, _permissionRequired = false, _bluetoothEnabled = false;
  String _message = 'اسمح بالوصول لعرض أذرع التحكم المقترنة والمتصلة.';
  List<Map<String, dynamic>> _paired = [], _connected = [];

  @override
  void initState() { super.initState(); _refresh(); }
  @override
  void dispose() { _pulse.dispose(); super.dispose(); }

  Future<void> _refresh() async {
    setState(() => _loading = true);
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
    await _channel.invokeMethod<bool>('openBluetoothSettings');
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text('NOVA CONTROLLER HUB',
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
      const SizedBox(height: 6),
      const Text('اكتشف أذرع Bluetooth واعرض حالة اتصالها داخل NOVA.'),
      const SizedBox(height: 16),
      AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) => Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(colors: [Color(0xFF202D4B), Color(0xFF123C4D)]),
            border: Border.all(color: _cyan.withOpacity(.35 + _pulse.value * .45)),
            boxShadow: [BoxShadow(color: _cyan.withOpacity(.06 + _pulse.value * .12),
              blurRadius: 14 + _pulse.value * 12)],
          ),
          child: Row(children: [
            Transform.scale(scale: .96 + _pulse.value * .08,
              child: const Icon(Icons.gamepad_rounded, size: 54, color: _cyan)),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('BLUETOOTH GAMEPADS',
                style: TextStyle(fontWeight: FontWeight.w900, color: _cyan)),
              const SizedBox(height: 6), Text(_message),
            ])),
            if (_loading) const SizedBox(width: 20, height: 20,
              child: CircularProgressIndicator(strokeWidth: 2)),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      if (_permissionRequired) FilledButton.icon(
        onPressed: _loading ? null : _requestPermission,
        icon: const Icon(Icons.bluetooth),
        label: const Text('السماح بالوصول إلى Bluetooth')),
      OutlinedButton.icon(onPressed: _openSettings,
        icon: const Icon(Icons.settings_bluetooth),
        label: const Text('فتح إعدادات Bluetooth لاقتران الذراع')),
      OutlinedButton.icon(onPressed: _loading ? null : _refresh,
        icon: const Icon(Icons.refresh), label: const Text('تحديث الأجهزة')),
      const SizedBox(height: 18),
      _sectionTitle('أذرع التحكم المتصلة', _connected.length),
      if (_connected.isEmpty) _empty('وصّل ذراعاً متوافقاً من إعدادات Bluetooth ليظهر هنا.')
      else ..._connected.map((d) => _deviceCard(
        d['name']?.toString() ?? 'Game controller',
        'متصل • يتعرف عليه Android كذراع ألعاب', Icons.sports_esports, true)),
      const SizedBox(height: 16),
      _sectionTitle('أجهزة Bluetooth المقترنة', _paired.length),
      if (_paired.isEmpty) _empty('لا توجد أجهزة مقترنة ظاهرة.')
      else ..._paired.map((d) => _deviceCard(
        d['name']?.toString() ?? 'Bluetooth device',
        'مقترن بالجهاز • ليس بالضرورة ذراع ألعاب', Icons.bluetooth, false)),
      const SizedBox(height: 12),
      const Text('الاقتران يتم من إعدادات Android. يعرض NOVA أذرع الإدخال التي يتعرف عليها النظام؛ ولا يضمن أن كل ذراع يدعم كل لعبة.',
        style: TextStyle(color: Colors.white60, fontSize: 12)),
    ],
  );

  Widget _sectionTitle(String title, int count) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(children: [
      Expanded(child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
      Chip(label: Text(count.toString()), visualDensity: VisualDensity.compact),
    ]),
  );
  Widget _empty(String text) => Card(color: _panel,
    child: Padding(padding: const EdgeInsets.all(16),
      child: Text(text, style: const TextStyle(color: Colors.white60))));
  Widget _deviceCard(String name, String detail, IconData icon, bool connected) => Card(
    color: _panel,
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: connected ? _cyan.withOpacity(.16) : Colors.white10,
        child: Icon(icon, color: connected ? _cyan : Colors.white70)),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(detail),
      trailing: Icon(connected ? Icons.check_circle : Icons.bluetooth_connected,
        color: connected ? Colors.greenAccent : Colors.white54),
    ),
  );
}
