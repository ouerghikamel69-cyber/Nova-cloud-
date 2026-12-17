import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

const _discordCyan = Color(0xFF22D3EE);
const _discordPanel = Color(0xFF141B2B);

/// Discord access hub. Authentication and messaging remain on Discord's
/// official clients/web app; NOVA never collects Discord credentials.
class NovaDiscordHub extends StatelessWidget {
  const NovaDiscordHub({super.key});

  Future<void> _open(BuildContext context, String url) async {
    final opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح Discord. تحقق من الاتصال أو تثبيت التطبيق.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final isWindows = !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                colors: [Color(0xFF5865F2), Color(0xFF20264F), Color(0xFF111827)],
                begin: Alignment.topRight, end: Alignment.bottomLeft,
              ),
            ),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.forum_rounded, size: 42, color: Colors.white),
              SizedBox(height: 12),
              Text('NOVA × DISCORD', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
              SizedBox(height: 8),
              Text('مجتمعك الصوتي والاجتماعي بجانب مكتبة ألعابك.',
                  style: TextStyle(color: Colors.white, fontSize: 14)),
            ]),
          ),
          const SizedBox(height: 16),
          Card(color: _discordPanel, child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Icon(Icons.verified_user_outlined, color: _discordCyan),
                SizedBox(width: 8),
                Text('اتصال آمن عبر Discord الرسمي', style: TextStyle(fontWeight: FontWeight.w900)),
              ]),
              const SizedBox(height: 8),
              const Text('سجّل الدخول في تطبيق Discord أو موقعه الرسمي. لا تكتب كلمة المرور أو رمز التحقق داخل NOVA.',
                  style: TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(height: 14),
              SizedBox(width: double.infinity, child: FilledButton.icon(
                onPressed: () => _open(context, 'https://discord.com/app'),
                icon: const Icon(Icons.open_in_new), label: const Text('فتح Discord'),
              )),
            ]),
          )),
          const SizedBox(height: 12),
          const Text('الوصول حسب جهازك', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          if (isWindows) _ActionCard(
            icon: Icons.desktop_windows_rounded, title: 'Discord للكمبيوتر',
            subtitle: 'تنزيل عميل Windows الرسمي للمكالمات الصوتية ومشاركة الشاشة.',
            action: 'تنزيل Discord',
            onTap: () => _open(context, 'https://discord.com/download'),
          ),
          if (isAndroid) _ActionCard(
            icon: Icons.phone_android_rounded, title: 'Discord للجوال',
            subtitle: 'افتح التطبيق المثبت أو نزّله من Google Play.',
            action: 'فتح صفحة Google Play',
            onTap: () => _open(context, 'https://play.google.com/store/apps/details?id=com.discord'),
          ),
          if (!isWindows && !isAndroid) _ActionCard(
            icon: Icons.language_rounded, title: 'Discord على الويب',
            subtitle: 'استخدم نسخة الويب الرسمية على هذا الجهاز.',
            action: 'فتح Discord Web',
            onTap: () => _open(context, 'https://discord.com/app'),
          ),
          const SizedBox(height: 12),
          const Text('ميزات Discord', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          const _FeatureTile(icon: Icons.chat_bubble_outline, title: 'الرسائل والقنوات',
              subtitle: 'المحادثات النصية والسيرفرات عبر Discord.'),
          const _FeatureTile(icon: Icons.headset_mic_outlined, title: 'الصوت والمكالمات',
              subtitle: 'استخدم عميل Discord الرسمي للحصول على دعم الصوت الكامل.'),
          const _FeatureTile(icon: Icons.screen_share_outlined, title: 'مشاركة الشاشة',
              subtitle: 'متاحة من عميل Discord المدعوم، وليست ميزة ينفذها NOVA بنفسه.'),
          const SizedBox(height: 12),
          const Card(color: _discordPanel, child: Padding(
            padding: EdgeInsets.all(14),
            child: Text(
              'حالة التكامل: NOVA يوفر الآن مركز وصول موحداً وروابط آمنة إلى Discord. تسجيل الدخول المضمّن، مزامنة الحساب، عرض الرسائل داخل NOVA، والإشعارات تحتاج تطبيق Discord OAuth مع خادم آمن وموافقة Discord؛ هذه الوظائف ليست مفعّلة في هذا الإصدار.',
              style: TextStyle(color: Colors.orangeAccent, fontSize: 12),
            ),
          )),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title, subtitle, action;
  final VoidCallback onTap;
  const _ActionCard({required this.icon, required this.title, required this.subtitle,
    required this.action, required this.onTap});
  @override
  Widget build(BuildContext context) => Card(
    color: _discordPanel,
    child: ListTile(leading: Icon(icon, color: _discordCyan, size: 30),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle), trailing: TextButton(onPressed: onTap, child: Text(action))),
  );
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  const _FeatureTile({required this.icon, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Card(
    color: _discordPanel,
    child: ListTile(leading: Icon(icon, color: _discordCyan),
      title: Text(title), subtitle: Text(subtitle)),
  );
}
