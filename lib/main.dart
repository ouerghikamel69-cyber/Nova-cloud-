import 'package:flutter/material.dart';

void main() => runApp(const NovaGamesApp());

const bg = Color(0xFF090D18);
const panel = Color(0xFF151D2E);
const violet = Color(0xFF8B5CF6);
const cyan = Color(0xFF22D3EE);

class NovaGamesApp extends StatelessWidget {
  const NovaGamesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NOVA GAMES',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: violet,
          brightness: Brightness.dark,
          surface: panel,
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const NovaHome(),
    );
  }
}

class Game {
  final String title;
  final String category;
  final String platform;
  final int points;
  final IconData icon;
  const Game(this.title, this.category, this.platform, this.points, this.icon);
}

const games = <Game>[
  Game('Rocket League', 'رياضة وسيارات', 'PC • Console', 900, Icons.sports_soccer),
  Game('Stardew Valley', 'مغامرات ومحاكاة', 'PC • Android', 450, Icons.agriculture),
  Game('Hades', 'أكشن ومغامرات', 'PC • Console', 700, Icons.local_fire_department),
  Game('Celeste', 'منصات', 'PC • Console', 550, Icons.landscape),
];

class NovaHome extends StatefulWidget {
  const NovaHome({super.key});

  @override
  State<NovaHome> createState() => _NovaHomeState();
}

class _NovaHomeState extends State<NovaHome> {
  int tab = 0;
  int points = 250;
  final List<String> history = ['مرحباً بك في NOVA GAMES'];

  void addDemoPoints() {
    setState(() {
      points += 100;
      history.insert(0, '+100 نقطة — مكافأة تجريبية');
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('أضيفت 100 نقطة تجريبية إلى رصيد العرض.')),
    );
  }

  void redeem(Game game) {
    if (points < game.points) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('رصيد النقاط غير كافٍ.')),
      );
      return;
    }
    setState(() {
      points -= game.points;
      history.insert(0, 'طلب استبدال تجريبي: ${game.title} (-${game.points})');
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم تسجيل الاستبدال التجريبي داخل التطبيق.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _home(),
      _library(),
      _rewards(),
      _profile(),
    ];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: bg,
          title: const Row(
            children: [
              Icon(Icons.hexagon, color: cyan),
              SizedBox(width: 8),
              Text('NOVA ', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.4)),
              Text('GAMES', style: TextStyle(color: cyan, fontWeight: FontWeight.w900)),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 16),
              child: Center(
                child: _pointsChip(),
              ),
            ),
          ],
        ),
        body: SafeArea(child: pages[tab]),
        bottomNavigationBar: NavigationBar(
          backgroundColor: panel,
          selectedIndex: tab,
          onDestinationSelected: (value) => setState(() => tab = value),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_rounded), label: 'الرئيسية'),
            NavigationDestination(icon: Icon(Icons.sports_esports), label: 'الألعاب'),
            NavigationDestination(icon: Icon(Icons.stars_rounded), label: 'المكافآت'),
            NavigationDestination(icon: Icon(Icons.person), label: 'حسابي'),
          ],
        ),
      ),
    );
  }

  Widget _pointsChip() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: violet.withOpacity(.18),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: violet.withOpacity(.55)),
        ),
        child: Row(
          children: [
            const Icon(Icons.stars, color: Colors.amber, size: 17),
            const SizedBox(width: 5),
            Text('$points', style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      );

  Widget _home() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                colors: [Color(0xFF33206D), Color(0xFF12364D)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('عالم الألعاب يبدأ هنا', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
                SizedBox(height: 8),
                Text('اكتشف ألعابك، تابع مكتبتك، واجمع NOVA POINTS.'),
                SizedBox(height: 18),
                Row(children: [
                  Icon(Icons.bolt, color: Colors.amber),
                  SizedBox(width: 6),
                  Text('العب • اجمع • استبدل', style: TextStyle(fontWeight: FontWeight.bold)),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _sectionTitle('مركز المكافآت', 'كل عملية شراء مؤهلة تكافئك بالنقاط'),
          _actionCard(
            icon: Icons.stars,
            title: 'NOVA POINTS',
            subtitle: 'رصيدك الحالي: $points نقطة',
            button: 'عرض المكافآت',
            onTap: () => setState(() => tab = 2),
          ),
          const SizedBox(height: 18),
          _sectionTitle('خدمات نوفا', 'مساحة واحدة لعالم الألعاب'),
          _actionCard(
            icon: Icons.cloud_queue,
            title: 'NOVA CLOUD',
            subtitle: 'واجهة سحابية تجريبية — تتطلب مزود بث لتشغيل الألعاب فعلياً.',
            button: 'استكشاف',
            onTap: () => _info('NOVA CLOUD', 'هذه واجهة أولية. البث السحابي الفعلي يحتاج خوادم GPU ومزود خدمة مرخصاً واتصالاً آمناً.'),
          ),
          _actionCard(
            icon: Icons.tune,
            title: 'GRAPHICS LAB',
            subtitle: 'إعدادات عرض مقترحة: 720p / 1080p / 1440p / 4K و 30–120 FPS.',
            button: 'فتح الإعدادات',
            onTap: () => _info('GRAPHICS LAB', 'هذه إعدادات واجهة فقط؛ الأداء الفعلي يعتمد على الجهاز واللعبة ومزود البث.'),
          ),
          const SizedBox(height: 18),
          _sectionTitle('مختارة لك', 'ألعاب ومتاجر رسمية'),
          ...games.take(2).map(_gameTile),
        ],
      );

  Widget _library() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text('مكتبة الألعاب', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          const Text('اكتشف الألعاب وتحقق من المنصة والمتجر الرسمي قبل الشراء.'),
          const SizedBox(height: 16),
          ...games.map(_gameTile),
          _actionCard(
            icon: Icons.storefront,
            title: 'متاجر الألعاب الرسمية',
            subtitle: 'Steam و Epic Games Store و Google Play',
            button: 'معلومات',
            onTap: () => _info('المتاجر الرسمية', 'ستتم إضافة روابط المتاجر والتحقق من الشراء بعد ربط خدماتها الرسمية.'),
          ),
        ],
      );

  Widget _gameTile(Game game) => Card(
        color: panel,
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ListTile(
          contentPadding: const EdgeInsets.all(14),
          leading: CircleAvatar(
            backgroundColor: violet.withOpacity(.2),
            child: Icon(game.icon, color: cyan),
          ),
          title: Text(game.title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('${game.category} • ${game.platform}\nاستبدال تجريبي: ${game.points} نقطة'),
          isThreeLine: true,
          trailing: const Icon(Icons.chevron_left),
          onTap: () => _info(game.title, 'هذه بطاقة تعريف تجريبية. لا يتم بيع اللعبة أو منح ترخيص لها من هذا الإصدار. استخدم المتجر الرسمي.'),
        ),
      );

  Widget _rewards() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text('NOVA POINTS', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(colors: [Color(0xFF49318A), Color(0xFF124B62)]),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('رصيد النقاط', style: TextStyle(color: Colors.white70)),
                Text('$points', style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900)),
                const Text('نقطة', style: TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _actionCard(
            icon: Icons.card_giftcard,
            title: 'جرّب نظام النقاط',
            subtitle: 'إضافة 100 نقطة للعرض التجريبي فقط — ليست مكافأة شراء حقيقية.',
            button: 'إضافة نقاط تجريبية',
            onTap: addDemoPoints,
          ),
          const SizedBox(height: 12),
          const Text('ألعاب قابلة للاستبدال (عرض تجريبي)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...games.map((game) => Card(
                color: panel,
                child: ListTile(
                  leading: Icon(game.icon, color: cyan),
                  title: Text(game.title),
                  subtitle: Text('${game.points} نقطة'),
                  trailing: FilledButton.tonal(
                    onPressed: points >= game.points ? () => redeem(game) : null,
                    child: const Text('استبدال'),
                  ),
                ),
              )),
          const SizedBox(height: 12),
          const Text('سجل النقاط', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ...history.map((item) => ListTile(
                dense: true,
                leading: const Icon(Icons.history, color: cyan),
                title: Text(item),
              )),
          const SizedBox(height: 10),
          const Text(
            'تنبيه: النقاط والاستبدال في هذا الإصدار محاكاة محلية للتجربة. التفعيل الحقيقي يتطلب حساب مستخدم وخادماً وقاعدة بيانات وربطاً ببوابة دفع ومتاجر مرخصة.',
            style: TextStyle(color: Colors.orangeAccent, fontSize: 12),
          ),
        ],
      );

  Widget _profile() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const CircleAvatar(radius: 38, child: Icon(Icons.person, size: 42)),
          const SizedBox(height: 12),
          const Center(child: Text('حساب NOVA', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold))),
          const SizedBox(height: 18),
          _actionCard(icon: Icons.stars, title: 'محفظة النقاط', subtitle: '$points نقطة', button: 'عرض', onTap: () => setState(() => tab = 2)),
          _actionCard(icon: Icons.security, title: 'الخصوصية والأمان', subtitle: 'لا توجد مدفوعات حقيقية أو بيانات بطاقة في النسخة التجريبية.', button: 'معلومات', onTap: () => _info('الخصوصية', 'لا تدخل بيانات دفع في هذا الإصدار التجريبي.')),
          _actionCard(icon: Icons.info_outline, title: 'حول التطبيق', subtitle: 'NOVA GAMES • الإصدار التجريبي 1.0', button: 'معلومات', onTap: () => _info('NOVA GAMES', 'تطبيق ألعاب تجريبي لمنصتي Android وWindows.')),
        ],
      );

  Widget _sectionTitle(String title, String subtitle) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
            const SizedBox(height: 3),
            Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 12)),
          ],
        ),
      );

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required String button,
    required VoidCallback onTap,
  }) => Card(
        color: panel,
        margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: cyan, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(onPressed: onTap, child: Text(button)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  void _info(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('حسناً'))],
      ),
    );
  }
}
