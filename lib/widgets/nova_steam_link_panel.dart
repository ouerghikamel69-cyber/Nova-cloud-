import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

const _novaApiBase = String.fromEnvironment('NOVA_API_BASE_URL');

class NovaSteamLinkPanel extends StatefulWidget {
  const NovaSteamLinkPanel({super.key});
  @override
  State<NovaSteamLinkPanel> createState() => _NovaSteamLinkPanelState();
}

class _NovaSteamLinkPanelState extends State<NovaSteamLinkPanel> {
  bool _busy = false;
  bool? _connected;
  String? _steamId;
  String? _message;

  Uri? get _baseUri {
    if (_novaApiBase.isEmpty) return null;
    final uri = Uri.tryParse(_novaApiBase);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    return uri;
  }

  Future<String> _token() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('سجّل الدخول إلى حساب NOVA أولاً.');
    if (!user.emailVerified) throw Exception('أكّد بريد NOVA الإلكتروني أولاً.');
    return (await user.getIdToken(true)) ?? (throw Exception('تعذر تأكيد جلسة NOVA.'));
  }

  Future<void> _refresh() async {
    final base = _baseUri;
    if (base == null) return;
    setState(() { _busy = true; _message = null; });
    try {
      final token = await _token();
      final response = await http.get(base.resolve('/api/v1/auth/steam/status'),
        headers: {'authorization': 'Bearer $token'}).timeout(const Duration(seconds: 15));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200) throw Exception(data['error'] ?? 'تعذر قراءة حالة Steam.');
      if (!mounted) return;
      setState(() { _connected = data['connected'] == true; _steamId = data['steamId'] as String?; });
    } catch (error) {
      if (mounted) setState(() => _message = error.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _connect() async {
    final base = _baseUri;
    if (base == null) { setState(() => _message = 'خادم الربط غير مضبوط.'); return; }
    setState(() { _busy = true; _message = null; });
    try {
      final token = await _token();
      final response = await http.post(base.resolve('/api/v1/auth/steam/start'),
        headers: {'authorization': 'Bearer $token', 'content-type': 'application/json'},
        body: '{}').timeout(const Duration(seconds: 15));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200) throw Exception(data['error'] ?? 'تعذر بدء ربط Steam.');
      final authUrl = Uri.parse(data['authorizationUrl'] as String);
      if (authUrl.scheme != 'https' || authUrl.host != 'steamcommunity.com') {
        throw Exception('رابط تفويض Steam غير صالح.');
      }
      if (!await launchUrl(authUrl, mode: LaunchMode.externalApplication)) {
        throw Exception('تعذر فتح صفحة Steam الرسمية.');
      }
      if (mounted) setState(() => _message = 'أكمل التفويض على Steam، ثم ارجع واضغط تحديث الحالة.');
    } catch (error) {
      if (mounted) setState(() => _message = error.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _unlink() async {
    final base = _baseUri;
    if (base == null) return;
    setState(() { _busy = true; _message = null; });
    try {
      final token = await _token();
      final response = await http.post(base.resolve('/api/v1/auth/steam/unlink'),
        headers: {'authorization': 'Bearer $token', 'content-type': 'application/json'},
        body: '{}').timeout(const Duration(seconds: 15));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200) throw Exception(data['error'] ?? 'تعذر فصل Steam.');
      if (mounted) setState(() { _connected = false; _steamId = null; _message = 'تم فصل حساب Steam عن NOVA.'; });
    } catch (error) {
      if (mounted) setState(() => _message = error.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  void initState() {
    super.initState();
    if (_baseUri != null && FirebaseAuth.instance.currentUser != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = FirebaseAuth.instance.currentUser != null;
    final configured = _baseUri != null;
    return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.sports_esports, color: Color(0xFF22D3EE)),
          const SizedBox(width: 8),
          const Expanded(child: Text('Steam', style: TextStyle(fontWeight: FontWeight.bold))),
          Text(_connected == true ? 'مرتبط' : 'غير مرتبط',
            style: TextStyle(color: _connected == true ? Colors.greenAccent : Colors.orangeAccent)),
        ]),
        if (_steamId != null) Text('Steam ID: $_steamId', style: const TextStyle(color: Colors.white60, fontSize: 12)),
        const SizedBox(height: 8),
        Text(!configured ? 'بانتظار عنوان خادم NOVA الآمن.'
          : !signedIn ? 'سجّل الدخول إلى NOVA لربط Steam.'
          : 'تأكيد هوية Steam عبر OpenID الرسمي والتحقق على خادم NOVA.',
          style: const TextStyle(color: Colors.white60, fontSize: 12)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton(onPressed: _busy || !configured || !signedIn || _connected == true ? null : _connect,
            child: _busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('ربط Steam')),
          OutlinedButton(onPressed: _busy || !configured || !signedIn ? null : _refresh, child: const Text('تحديث الحالة')),
          if (_connected == true) TextButton(onPressed: _busy ? null : _unlink, child: const Text('فصل الحساب')),
        ]),
        if (_message != null) Padding(padding: const EdgeInsets.only(top: 8),
          child: Text(_message!, style: const TextStyle(color: Color(0xFF22D3EE), fontSize: 12))),
      ])));
  }
}
