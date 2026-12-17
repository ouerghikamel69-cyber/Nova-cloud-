import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'nova_steam_link_panel.dart';

import '../firebase_bootstrap.dart';

const _panel = Color(0xFF141B2B);
const _cyan = Color(0xFF22D3EE);
const _violet = Color(0xFF8B5CF6);

class NovaAuthPanel extends StatefulWidget {
  const NovaAuthPanel({super.key});

  @override
  State<NovaAuthPanel> createState() => _NovaAuthPanelState();
}

class _NovaAuthPanelState extends State<NovaAuthPanel> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;
  bool _hidePassword = true;
  String? _message;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _busy = true; _message = null; });
    try {
      final auth = FirebaseAuth.instance;
      UserCredential credential;
      if (_register) {
        credential = await auth.createUserWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
        final user = credential.user;
        if (user != null) {
          await user.updateDisplayName(_name.text.trim());
          await user.sendEmailVerification();
        }
        await auth.signOut();
        if (mounted) {
          setState(() => _message = 'تم إنشاء الحساب. أكّد بريدك الإلكتروني أولاً، ثم سجّل الدخول.');
        }
      } else {
        credential = await auth.signInWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
        if (credential.user != null) {
          await credential.user!.reload();
          final verifiedUser = auth.currentUser;
          if (verifiedUser == null || !verifiedUser.emailVerified) {
            await auth.signOut();
            if (mounted) {
              setState(() => _message = 'يجب تأكيد البريد الإلكتروني قبل استخدام حساب NOVA. تحقق من رسالة التأكيد ثم أعد تسجيل الدخول.');
            }
            return;
          }
          await _saveProfile(verifiedUser, verifiedUser.displayName ?? '');
        }
      }
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _message = _authError(error.code));
    } catch (_) {
      if (mounted) setState(() => _message = 'تعذر إكمال العملية. تحقق من الاتصال وإعدادات Firebase.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveProfile(User user, String displayName) async {
    final profile = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final existing = await profile.get();
    final data = <String, dynamic>{
      'uid': user.uid,
      'email': user.email ?? '',
      'displayName': displayName,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (!existing.exists) data['createdAt'] = FieldValue.serverTimestamp();
    await profile.set(data, SetOptions(merge: true));
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _message = 'أدخل بريدك الإلكتروني أولاً.');
      return;
    }
    setState(() { _busy = true; _message = null; });
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) setState(() => _message = 'أرسلنا رابط إعادة تعيين كلمة المرور إلى بريدك.');
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _message = _authError(error.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _authError(String code) {
    switch (code) {
      case 'email-already-in-use': return 'هذا البريد مستخدم بالفعل.';
      case 'invalid-email': return 'صيغة البريد الإلكتروني غير صحيحة.';
      case 'weak-password': return 'اختر كلمة مرور أقوى.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential': return 'بيانات الدخول غير صحيحة.';
      case 'too-many-requests': return 'محاولات كثيرة. انتظر قليلاً ثم أعد المحاولة.';
      case 'network-request-failed': return 'تحقق من اتصال الإنترنت.';
      case 'operation-not-allowed': return 'فعّل تسجيل البريد وكلمة المرور من Firebase Console.';
      default: return 'تعذر تسجيل الدخول حالياً. تحقق من إعدادات Firebase.';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!NovaFirebaseBootstrap.ready) {
      return ListView(padding: const EdgeInsets.all(16), children: [
        const Text('NOVA ACCOUNT', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        Card(color: _panel, child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(NovaFirebaseBootstrap.message ?? 'Firebase غير متاح على هذه المنصة.'),
        )),
        const Text('تطبيق Android مسجل في مشروع Firebase الخاص بـ NOVA. منصات Windows والويب تحتاج إعداد تطبيق Firebase منفصل قبل تفعيل تسجيل الدخول عليها.',
          style: TextStyle(color: Colors.orangeAccent, fontSize: 12)),
      ]);
    }

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        final user = snapshot.data;
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (user != null) return _signedIn(user);
        return _signInForm();
      },
    );
  }

  Widget _signInForm() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('NOVA ACCOUNT', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
    const SizedBox(height: 6),
    const Text('حساب NOVA موحد لتسجيل الدخول وحفظ ملفك الشخصي بأمان.'),
    const SizedBox(height: 16),
    Card(color: _panel, child: Padding(
      padding: const EdgeInsets.all(16),
      child: Form(key: _formKey, child: Column(children: [
        if (_register) ...[
          TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'الاسم الظاهر', prefixIcon: Icon(Icons.person_outline)),
            validator: (value) => (value == null || value.trim().isEmpty) ? 'أدخل اسماً ظاهراً.' : null),
          const SizedBox(height: 10),
        ],
        TextFormField(controller: _email, keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'البريد الإلكتروني', prefixIcon: Icon(Icons.email_outlined)),
          validator: (value) => (value == null || !value.trim().contains('@')) ? 'أدخل بريداً إلكترونياً صحيحاً.' : null),
        const SizedBox(height: 10),
        TextFormField(controller: _password, obscureText: _hidePassword,
          decoration: InputDecoration(labelText: 'كلمة المرور', prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(icon: Icon(_hidePassword ? Icons.visibility : Icons.visibility_off),
              onPressed: () => setState(() => _hidePassword = !_hidePassword))),
          validator: (value) => (value == null || value.length < 8) ? 'استخدم 8 أحرف على الأقل.' : null),
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, child: FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : Text(_register ? 'إنشاء حساب NOVA' : 'تسجيل الدخول'),
        )),
        TextButton(onPressed: _busy ? null : () => setState(() { _register = !_register; _message = null; }),
          child: Text(_register ? 'لديك حساب؟ تسجيل الدخول' : 'إنشاء حساب جديد')),
        if (!_register) TextButton(onPressed: _busy ? null : _resetPassword, child: const Text('نسيت كلمة المرور؟')),
        if (_message != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_message!, style: const TextStyle(color: _cyan))),
      ])),
    )),
    const SizedBox(height: 10),
    const Text('لا تشارك كلمة المرور مع أي شخص. بيانات حساب NOVA منفصلة عن كلمات مرور Steam وEpic وPlayStation.',
      style: TextStyle(color: Colors.white60, fontSize: 12)),
    const SizedBox(height: 18),
    _platforms(),
  ]);

  Widget _signedIn(User user) => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('NOVA ACCOUNT', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
    const SizedBox(height: 12),
    Card(color: _panel, child: Padding(padding: const EdgeInsets.all(16), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.account_circle, color: _cyan, size: 48),
        const SizedBox(height: 8),
        Text(user.displayName?.isNotEmpty == true ? user.displayName! : 'لا يوجد اسم ظاهر',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(user.email ?? 'لا يوجد بريد مرتبط'),
        const SizedBox(height: 8),
        Text(user.emailVerified ? 'البريد الإلكتروني مؤكد' : 'البريد الإلكتروني غير مؤكد',
          style: TextStyle(color: user.emailVerified ? _cyan : Colors.orangeAccent)),
        const SizedBox(height: 14),
        if (!user.emailVerified) OutlinedButton(
          onPressed: _busy ? null : () async {
            setState(() => _busy = true);
            try {
              await user.sendEmailVerification();
              if (mounted) setState(() => _message = 'أعدنا إرسال رسالة التأكيد.');
            } catch (_) {
              if (mounted) setState(() => _message = 'تعذر إرسال رسالة التأكيد.');
            } finally { if (mounted) setState(() => _busy = false); }
          },
          child: const Text('إعادة إرسال رسالة التأكيد'),
        ),
        if (_message != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_message!, style: const TextStyle(color: _cyan))),
        const Divider(height: 28),
        SizedBox(width: double.infinity, child: OutlinedButton.icon(
          onPressed: _busy ? null : () => FirebaseAuth.instance.signOut(),
          icon: const Icon(Icons.logout), label: const Text('تسجيل الخروج'),
        )),
      ],
    ))),
    const SizedBox(height: 8),
    const Text('ملف NOVA الشخصي يُحفظ في Firestore تحت معرّف حسابك. ربط مكتبات Steam وEpic وPlayStation يحتاج موافقات OAuth مستقلة.',
      style: TextStyle(color: Colors.white60, fontSize: 12)),
    const SizedBox(height: 18),
    _platforms(),
  ]);

  Widget _platforms() => Card(color: _panel, child: Padding(
    padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('مركز حسابات منصات الألعاب', style: TextStyle(color: _cyan, fontWeight: FontWeight.bold, fontSize: 17)),
      const SizedBox(height: 6),
      const Text('Steam لديه مسار تحقق هوية على خادم NOVA. بقية المنصات غير مفعّلة حتى تتوفر موافقات المطور وبيانات OAuth الرسمية واختبارات التحقق.',
        style: TextStyle(color: Colors.white60, fontSize: 12)),
      const SizedBox(height: 10),
      const NovaSteamLinkPanel(),
      _platformGrid(),
      const Divider(height: 24),
      const Text('لا تدخل كلمة مرور أي منصة داخل NOVA. ربط الهوية لا يعني تلقائياً توفر واجهة لاستيراد مكتبة الألعاب أو تشغيل الألعاب المدفوعة.',
        style: TextStyle(color: Colors.orangeAccent, fontSize: 12)),
    ]),
  ));


  Future<void> _openOfficialPlatform(String name, String url) async {
    try {
      final opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر فتح الموقع الرسمي لـ $name.')));
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر فتح الموقع الرسمي لـ $name.')));
    }
  }

  Widget _platformGrid() {
    final platforms = [
      ['Epic Games', 'EPIC', 'https://store.epicgames.com/', 'hex'],
      ['Riot Games', 'RIOT', 'https://www.riotgames.com/', 'shield'],
      ['PlayStation', 'PS', 'https://www.playstation.com/', 'game'],
      ['Xbox', 'XBOX', 'https://www.xbox.com/', 'game'],
      ['EA app', 'EA', 'https://www.ea.com/ea-app', 'circle'],
      ['Ubisoft Connect', 'UBI', 'https://www.ubisoft.com/', 'sync'],
      ['Battle.net', 'B.NET', 'https://battle.net/', 'cloud'],
      ['GOG', 'GOG', 'https://www.gog.com/', 'all'],
      ['Rockstar Games', 'R*', 'https://www.rockstargames.com/', 'star'],
      ['Amazon Games', 'AMZ', 'https://www.amazongames.com/', 'game'],
      ['Google Play', 'PLAY', 'https://play.google.com/store/games', 'android'],
    ];
    final colors = [
      const Color(0xFFB8C4D8), const Color(0xFFFF4655), const Color(0xFF4A8DFF),
      const Color(0xFF79C900), const Color(0xFFFF7657), const Color(0xFF49B7FF),
      const Color(0xFF35B8FF), const Color(0xFFB18CFF), const Color(0xFFFFC247),
      const Color(0xFF69C9FF), const Color(0xFF4DD0A5),
    ];
    final icons = [
      Icons.hexagon_outlined, Icons.shield_outlined, Icons.sports_esports,
      Icons.gamepad_outlined, Icons.circle_outlined, Icons.change_circle_outlined,
      Icons.blur_circular, Icons.all_inclusive, Icons.star_border,
      Icons.sports_esports, Icons.android,
    ];
    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth >= 560 ? 3 : 2;
      final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: List.generate(platforms.length, (i) {
          final item = platforms[i];
          final color = colors[i];
          return SizedBox(
            width: width,
            child: Material(
              color: const Color(0xFF1B263A),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _openOfficialPlatform(item[0], item[2]),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: color.withOpacity(0.32)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        width: 38, height: 38, alignment: Alignment.center,
                        decoration: BoxDecoration(color: color.withOpacity(0.13), borderRadius: BorderRadius.circular(10)),
                        child: Text(item[1], style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 11)),
                      ),
                      const Spacer(),
                      Icon(icons[i], color: color, size: 19),
                    ]),
                    const SizedBox(height: 12),
                    Text(item[0], maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                    const SizedBox(height: 5),
                    const Row(children: [
                      Icon(Icons.open_in_new, size: 13, color: _cyan),
                      SizedBox(width: 4),
                      Text('فتح المنصة الرسمية', style: TextStyle(color: _cyan, fontSize: 10)),
                    ]),
                  ]),
                ),
              ),
            ),
          );
        }),
      );
    });
  }

}
