import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(const NovaGamesApp());
const bg = Color(0xFF080B14), panel = Color(0xFF141B2B), violet = Color(0xFF8B5CF6), cyan = Color(0xFF22D3EE);

class NovaGamesApp extends StatelessWidget {
  const NovaGamesApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'NOVA GAMES', debugShowCheckedModeBanner: false,
    theme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(seedColor: violet, brightness: Brightness.dark), useMaterial3: true),
    home: const NovaHome());
}

class GameEntry {
  final String name, genre, platform, store, url;
  final bool free;
  const GameEntry(this.name,this.genre,this.platform,this.store,this.url,{this.free=false});
}
const games = <GameEntry>[
  GameEntry('Counter-Strike 2','FPS تنافسي','PC','Steam','https://store.steampowered.com/app/730/CounterStrike_2/',free:true),
  GameEntry('Dota 2','MOBA','PC','Steam','https://store.steampowered.com/app/570/Dota_2/',free:true),
  GameEntry('Apex Legends','Battle Royale','PC / Console','Steam','https://store.steampowered.com/app/1172470/Apex_Legends/',free:true),
  GameEntry('Team Fortress 2','FPS','PC','Steam','https://store.steampowered.com/app/440/Team_Fortress_2/',free:true),
  GameEntry('Warframe','Action RPG','PC / Console','Steam','https://store.steampowered.com/app/230410/Warframe/',free:true),
  GameEntry('THE FINALS','FPS','PC / Console','Steam','https://store.steampowered.com/app/2073850/THE_FINALS/',free:true),
  GameEntry('PUBG: BATTLEGROUNDS','Battle Royale','PC / Console','Steam','https://store.steampowered.com/app/578080/PUBG_BATTLEGROUNDS/',free:true),
  GameEntry('Marvel Rivals','Hero Shooter','PC / Console','Steam','https://store.steampowered.com/app/2767030/Marvel_Rivals/',free:true),
  GameEntry('VALORANT','تصويب تكتيكي','PC','Riot Games','https://playvalorant.com/',free:true),
  GameEntry('League of Legends','MOBA','PC','Riot Games','https://www.leagueoflegends.com/',free:true),
  GameEntry('Fortnite','Battle Royale','PC / Console / Mobile','Epic Games','https://store.epicgames.com/en-US/p/fortnite',free:true),
  GameEntry('Rocket League','رياضة وسيارات','PC / Console','Epic Games','https://store.epicgames.com/en-US/p/rocket-league',free:true),
  GameEntry('Genshin Impact','عالم مفتوح RPG','PC / Mobile / Console','HoYoverse','https://genshin.hoyoverse.com/',free:true),
  GameEntry('Honkai: Star Rail','RPG','PC / Mobile / Console','HoYoverse','https://hsr.hoyoverse.com/',free:true),
  GameEntry('Fall Guys','Party','PC / Console','Epic Games','https://store.epicgames.com/en-US/p/fall-guys',free:true),
  GameEntry('The Sims 4','محاكاة','PC / Console','EA app','https://www.ea.com/games/the-sims/the-sims-4',free:true),
  GameEntry('Brawlhalla','قتال','PC / Console / Mobile','Ubisoft','https://www.brawlhalla.com/',free:true),
  GameEntry('Call of Duty: Warzone','Battle Royale','PC / Console','Steam','https://store.steampowered.com/app/1962663/Call_of_Duty_Warzone/',free:true),
  GameEntry('Minecraft','Sandbox','PC / Console / Mobile','Minecraft','https://www.minecraft.net/'),
  GameEntry('Roblox','منصة ألعاب','PC / Mobile / Console','Roblox','https://www.roblox.com/download',free:true),
];

class NovaHome extends StatefulWidget {
  const NovaHome({super.key});
  @override
  State<NovaHome> createState() => _NovaHomeState();
}
class _NovaHomeState extends State<NovaHome> {
  int tab = 0;
  String filter = 'الكل', search = '';
  Future<void> openLink(String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر فتح الرابط.')));
  }
  @override
  Widget build(BuildContext context) {
    final pages = [_home(), _downloads(), _library(), _booster()];
    return Directionality(textDirection: TextDirection.rtl, child: Scaffold(
      appBar: AppBar(backgroundColor: bg, title: const Row(children: [
        Icon(Icons.hexagon, color: cyan), SizedBox(width: 8),
        Text('NOVA ', style: TextStyle(fontWeight: FontWeight.w900)),
        Text('GAMES HUB', style: TextStyle(color: cyan, fontWeight: FontWeight.w900)),
      ])),
      body: SafeArea(child: pages[tab]),
      bottomNavigationBar: NavigationBar(backgroundColor: panel, selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.download), label: 'التنزيلات'),
          NavigationDestination(icon: Icon(Icons.sports_esports), label: 'المكتبة'),
          NavigationDestination(icon: Icon(Icons.speed), label: 'Booster'),
        ]),
    ));
  }

  Widget _home() => ListView(padding: const EdgeInsets.all(16), children: [
    Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(borderRadius: BorderRadius.circular(24),
      gradient: const LinearGradient(colors: [Color(0xFF38206F), Color(0xFF10445A)])),
      child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('كل عالم الألعاب في مكان واحد', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
        SizedBox(height: 8), Text('تنزيل رسمي • مكتبتك • تحسين تجربة اللعب'),
        SizedBox(height: 14), Text('نزّل الألعاب المتوافقة وثبّتها على جهازك من مصادرها الرسمية', style: TextStyle(color: cyan, fontWeight: FontWeight.bold)),
      ])),
    const SizedBox(height: 16),
    _service(Icons.download, 'NOVA DOWNLOAD CENTER', 'اكتشف الألعاب وافتح صفحة تنزيلها الرسمية', 'تصفح', () => setState(() => tab = 1)),
    _service(Icons.speed, 'NOVA GAME BOOSTER', 'أدوات وإرشادات لتحسين تجربة اللعب على جهازك', 'تحسين', () => setState(() => tab = 3)),
    const SizedBox(height: 12), const Text('GAME STORES', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
    _platform('Steam','مكتبة ألعاب الكمبيوتر والألعاب المجانية','https://store.steampowered.com/'),
    _platform('Epic Games Store','ألعاب مجانية وعروض المتجر','https://store.epicgames.com/'),
    _platform('Riot Games','VALORANT وLeague of Legends','https://www.riotgames.com/'),
    _platform('PlayStation','ألعاب PS4 وPS5 والمتجر الرسمي','https://www.playstation.com/'),
    _platform('Google Play','ألعاب Android','https://play.google.com/store/games'),
    const Text('NOVA يجمع الكتالوج والروابط. التنزيل والتشغيل يتم عبر المنصة الرسمية حسب دعم جهازك وبلدك واشتراكك.', style: TextStyle(color: Colors.white60, fontSize: 12)),
  ]);

  Widget _downloads() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('NOVA DOWNLOAD CENTER', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
    const SizedBox(height: 8),
    const Text('نزّل اللعبة إلى جهازك عبر المتجر أو الناشر الرسمي، ثم ثبّتها بالطريقة التي يدعمها نظامك.'),
    const SizedBox(height: 14),
    _platform('Google Play','تنزيل ألعاب Android وتثبيتها على الهاتف','https://play.google.com/store/games'),
    _platform('Steam','تنزيل ألعاب Windows عبر عميل Steam','https://store.steampowered.com/about/'),
    _platform('Epic Games Store','تنزيل ألعاب الكمبيوتر عبر Epic Games Launcher','https://store.epicgames.com/download'),
    _platform('Riot Games','تنزيل ألعاب Riot للكمبيوتر','https://www.riotgames.com/'),
    _platform('PlayStation','اكتشف ألعاب PS4 وPS5؛ التثبيت يتم على جهاز PlayStation','https://www.playstation.com/'),
    const SizedBox(height: 10),
    const Text('مهم: NOVA لا ينسخ ملفات الألعاب المحمية ولا يثبّت ألعاب Windows أو PlayStation مباشرة على Android. كل لعبة تحتاج نسخة متوافقة وترخيصاً ومساحة كافية.', style: TextStyle(color: Colors.orangeAccent, fontSize: 12)),
  ]);

  Widget _library() {
    final list = games.where((g) {
      final match = filter == 'الكل' || (filter == 'مجانية' && g.free) ||
        (filter == 'PC' && g.platform.contains('PC')) ||
        (filter == 'جوال' && g.platform.contains('Mobile')) ||
        (filter == 'Console' && g.platform.contains('Console'));
      return match && g.name.toLowerCase().contains(search.toLowerCase());
    }).toList();
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('GAME LIBRARY', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
      TextField(onChanged: (v) => setState(() => search = v),
        decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: 'ابحث عن لعبة...', filled: true, fillColor: panel,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none))),
      const SizedBox(height: 10),
      Wrap(spacing: 8, children: ['الكل','مجانية','PC','جوال','Console'].map((f) =>
        ChoiceChip(label: Text(f), selected: filter == f, onSelected: (_) => setState(() => filter = f)).toWidget()).toList()),
      const SizedBox(height: 12),
      Text(list.length.toString() + ' لعبة في الكتالوج الحالي', style: const TextStyle(color: Colors.white60)),
      ...list.map(_gameTile),
      const SizedBox(height: 8),
      const Text('هذه مكتبة بداية وليست فهرساً شاملاً لكل الألعاب. توسيعها يحتاج تكاملات متاجر وبيانات مرخصة.', style: TextStyle(color: Colors.orangeAccent, fontSize: 12)),
    ]);
  }

  Widget _booster() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('NOVA GAME BOOSTER', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
    const SizedBox(height: 8),
    const Text('مركز أدوات يساعدك على تجهيز الهاتف قبل اللعب. لا يمكن للتطبيق زيادة قدرة المعالج أو الذاكرة فعلياً، والنتيجة تعتمد على جهازك واللعبة.'),
    const SizedBox(height: 14),
    _setting('وضع اللعب','فعّل وضع عدم الإزعاج من إعدادات Android قبل اللعب'),
    _setting('الأداء','أغلق التطبيقات التي لا تحتاجها يدوياً واترك مساحة تخزين كافية'),
    _setting('الحرارة','تجنب اللعب أثناء شحن الهاتف إذا ارتفعت حرارته'),
    _setting('الشبكة','استخدم اتصالاً مستقراً وأوقف التنزيلات الكبيرة أثناء اللعب'),
    _setting('الشاشة','اختر معدل التحديث المدعوم من إعدادات شاشة جهازك'),
    const SizedBox(height: 12),
    _platform('إعدادات Android','افتح إعدادات الهاتف لإدارة البطارية والشاشة والتطبيقات','https://support.google.com/android/'),
    const Text('NOVA Booster لا يتجاوز قيود Android، ولا ينظف RAM بالقوة أو يَعِد بزيادة FPS غير مضمونة. أدوات التحكم المباشر بالجهاز تتطلب صلاحيات Android واختباراً على كل جهاز.', style: TextStyle(color: Colors.orangeAccent, fontSize: 12)),
  ]);

  Widget _gameTile(GameEntry g) => Card(color: panel, margin: const EdgeInsets.only(top: 9),
    child: ListTile(leading: CircleAvatar(backgroundColor: violet.withOpacity(.2), child: const Icon(Icons.sports_esports, color: cyan)),
      title: Text(g.name, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(g.genre + ' • ' + g.platform + '\n' + g.store + ' • ' + (g.free ? 'مجانية' : 'قد تتطلب شراء')),
      isThreeLine: true, trailing: const Icon(Icons.open_in_new, color: cyan), onTap: () => openLink(g.url)));

  Widget _cloudTile(String name, String desc, String url) => Card(color: panel, margin: const EdgeInsets.only(bottom: 12),
    child: ListTile(leading: const CircleAvatar(child: Icon(Icons.cloud, color: cyan)),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(desc), trailing: const Icon(Icons.open_in_new, color: cyan), onTap: () => openLink(url)));

  Widget _platform(String name, String desc, String url) => Card(color: panel,
    child: ListTile(title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(desc), trailing: const Icon(Icons.open_in_new, color: cyan), onTap: () => openLink(url)));

  Widget _service(IconData icon, String title, String desc, String action, VoidCallback onTap) => Card(color: panel,
    child: ListTile(leading: Icon(icon, color: cyan, size: 30), title: Text(title),
      subtitle: Text(desc), trailing: TextButton(onPressed: onTap, child: Text(action))));

  Widget _setting(String title, String value) => Card(color: panel,
    child: ListTile(leading: const Icon(Icons.display_settings, color: cyan), title: Text(title), subtitle: Text(value)));
}
extension ChoiceChipWidget on ChoiceChip { Widget toWidget() => this; }
