import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'firebase_bootstrap.dart';
import 'widgets/nova_auth_panel.dart';
import 'widgets/nova_controller_panel.dart';
import 'widgets/nova_settings_hub.dart';
import 'widgets/nova_frgt_vehicle_lab.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'engine/nova_engine.dart';
import 'engine/nova_frgt_engine.dart';
import 'engine/nova_frgt_core.dart';
import 'engine/nova_frgt_backend.dart';
import 'engine/nova_uhd_reconstruction.dart';
import 'engine/nova_smart_engine.dart';
import 'stores/store_web_view.dart';
import 'social/nova_discord_hub.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NovaFirebaseBootstrap.initialize();
  runApp(const NovaGamesApp());
}
const bg = Color(0xFF080B14), panel = Color(0xFF141B2B), violet = Color(0xFF8B5CF6), cyan = Color(0xFF22D3EE);

class NovaGamesApp extends StatelessWidget {
  const NovaGamesApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'NOVA CLOUD GAMING', debugShowCheckedModeBanner: false,
    theme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(seedColor: violet, brightness: Brightness.dark), useMaterial3: true),
    home: const NovaHome());
}

class GameEntry {
  final String name, genre, platform, store, url;
  final bool free;
  final String? packageName;
  final String? steamAppId;
  const GameEntry(this.name,this.genre,this.platform,this.store,this.url,{this.free=false,this.packageName,this.steamAppId});
}
const games = <GameEntry>[
  // Curated free and open-source titles. Links point to official project pages.
  GameEntry('SuperTuxKart','سباق كارت','PC / Linux','Open Source','https://supertuxkart.net/',free:true),
  GameEntry('0 A.D.','استراتيجية تاريخية','PC / Linux','Open Source','https://play0ad.com/',free:true),
  GameEntry('OpenTTD','محاكاة وإدارة نقل','PC / Linux','Open Source','https://www.openttd.org/',free:true),
  GameEntry('The Battle for Wesnoth','استراتيجية تبادلية','PC / Linux','Open Source','https://www.wesnoth.org/',free:true),
  GameEntry('Mindustry','استراتيجية ودفاع أبراج','PC / Android','Open Source','https://mindustrygame.github.io/',free:true),
  GameEntry('Luanti','Sandbox / Voxel','PC / Android','Open Source','https://www.luanti.org/',free:true),
  GameEntry('Xonotic','تصويب Arena','PC / Linux','Open Source','https://xonotic.org/',free:true),
  GameEntry('OpenRA','استراتيجية RTS','PC / Linux','Open Source','https://www.openra.net/',free:true),
  GameEntry('Unciv','استراتيجية 4X','PC / Android','Open Source','https://uncivgame.com/',free:true),
  GameEntry('Endless Sky','استكشاف فضائي','PC / Linux','Open Source','https://endless-sky.github.io/',free:true),
  GameEntry('Freeciv','استراتيجية حضارات','PC / Linux','Open Source','https://www.freeciv.org/',free:true),
  GameEntry('DDNet','منصات / Multiplayer','PC / Linux','Open Source','https://ddnet.org/',free:true),
  GameEntry('Shattered Pixel Dungeon','Roguelike','Android / PC','Open Source','https://shatteredpixel.com/shatteredpd/',free:true),
  GameEntry('Counter-Strike 2','FPS تنافسي','PC','Steam','https://store.steampowered.com/app/730/CounterStrike_2/',free:true,steamAppId: '730'),
  GameEntry('Dota 2','MOBA','PC','Steam','https://store.steampowered.com/app/570/Dota_2/',free:true,steamAppId: '570'),
  GameEntry('Apex Legends','Battle Royale','PC / Console','Steam','https://store.steampowered.com/app/1172470/Apex_Legends/',free:true,steamAppId: '1172470'),
  GameEntry('Team Fortress 2','FPS','PC','Steam','https://store.steampowered.com/app/440/Team_Fortress_2/',free:true,steamAppId: '440'),
  GameEntry('Warframe','Action RPG','PC / Console','Steam','https://store.steampowered.com/app/230410/Warframe/',free:true,steamAppId: '230410'),
  GameEntry('THE FINALS','FPS','PC / Console','Steam','https://store.steampowered.com/app/2073850/THE_FINALS/',free:true,steamAppId: '2073850'),
  GameEntry('PUBG: BATTLEGROUNDS','Battle Royale','PC / Console','Steam','https://store.steampowered.com/app/578080/PUBG_BATTLEGROUNDS/',free:true,steamAppId: '578080'),
  GameEntry('Marvel Rivals','Hero Shooter','PC / Console','Steam','https://store.steampowered.com/app/2767030/Marvel_Rivals/',free:true,steamAppId: '2767030'),
  GameEntry('VALORANT','تصويب تكتيكي','PC','Riot Games','https://playvalorant.com/',free:true),
  GameEntry('League of Legends','MOBA','PC','Riot Games','https://www.leagueoflegends.com/',free:true),
  GameEntry('Fortnite','Battle Royale','PC / Console / Mobile','Epic Games','https://store.epicgames.com/en-US/p/fortnite',free:true),
  GameEntry('Rocket League','رياضة وسيارات','PC / Console','Epic Games','https://store.epicgames.com/en-US/p/rocket-league',free:true),
  GameEntry('Genshin Impact','عالم مفتوح RPG','PC / Mobile / Console','HoYoverse','https://genshin.hoyoverse.com/',free:true),
  GameEntry('Honkai: Star Rail','RPG','PC / Mobile / Console','HoYoverse','https://hsr.hoyoverse.com/',free:true),
  GameEntry('Fall Guys','Party','PC / Console','Epic Games','https://store.epicgames.com/en-US/p/fall-guys',free:true),
  GameEntry('The Sims 4','محاكاة','PC / Console','EA app','https://www.ea.com/games/the-sims/the-sims-4',free:true),
  GameEntry('Brawlhalla','قتال','PC / Console / Mobile','Ubisoft','https://www.brawlhalla.com/',free:true),
  GameEntry('Call of Duty: Warzone','Battle Royale','PC / Console','Steam','https://store.steampowered.com/app/1962663/Call_of_Duty_Warzone/',free:true,steamAppId: '1962663'),
  GameEntry('Minecraft','Sandbox','PC / Console / Mobile','Minecraft','https://www.minecraft.net/'),
  GameEntry('Roblox','منصة ألعاب','PC / Mobile / Console','Roblox','https://www.roblox.com/download',free:true),
  GameEntry('Grand Theft Auto V Enhanced','عالم مفتوح','PC / Console','Steam','https://store.steampowered.com/app/3240220/Grand_Theft_Auto_V_Enhanced/',steamAppId: '3240220'),
  GameEntry('Grand Theft Auto V Legacy','عالم مفتوح','PC / Console','Steam','https://store.steampowered.com/app/271590/Grand_Theft_Auto_V_Legacy/',steamAppId: '271590'),
  GameEntry('Red Dead Redemption 2','عالم مفتوح','PC / Console','Steam','https://store.steampowered.com/app/1174180/Red_Dead_Redemption_2/',steamAppId: '1174180'),
  GameEntry('Red Dead Redemption','أكشن ومغامرة','PC / Console','Steam','https://store.steampowered.com/app/2668510/Red_Dead_Redemption/',steamAppId: '2668510'),
  GameEntry('Grand Theft Auto: San Andreas','عالم مفتوح / أكشن','PC','Steam','https://store.steampowered.com/app/12120/Grand_Theft_Auto_San_Andreas/',steamAppId: '12120'),
  GameEntry('Max Payne','أكشن / تصويب','PC','Steam','https://store.steampowered.com/app/12140/Max_Payne/',steamAppId: '12140'),
  GameEntry('Max Payne 2: The Fall of Max Payne','أكشن / تصويب','PC','Steam','https://store.steampowered.com/app/12150/Max_Payne_2_The_Fall_of_Max_Payne/',steamAppId: '12150'),
  GameEntry('Max Payne 3','أكشن / تصويب','PC','Steam','https://store.steampowered.com/app/204100/Max_Payne_3/',steamAppId: '204100'),

  // Paid PC / console titles; artwork is fetched from official Steam product data.
  GameEntry('Hogwarts Legacy','Action RPG','PC / PlayStation / Xbox','Steam','https://store.steampowered.com/app/990080/Hogwarts_Legacy/',steamAppId: '990080'),
  GameEntry('Cyberpunk 2077','Open World RPG','PC / PlayStation / Xbox','Steam','https://store.steampowered.com/app/1091500/Cyberpunk_2077/',steamAppId: '1091500'),
  GameEntry('Elden Ring','Action RPG','PC / PlayStation / Xbox','Steam','https://store.steampowered.com/app/1245620/ELDEN_RING/',steamAppId: '1245620'),
  GameEntry('Baldur’s Gate 3','RPG','PC / PlayStation / Xbox','Steam','https://store.steampowered.com/app/1086940/Baldurs_Gate_3/',steamAppId: '1086940'),
  GameEntry('God of War','Action Adventure','PC / PlayStation','Steam','https://store.steampowered.com/app/1593500/God_of_War/',steamAppId: '1593500'),
  GameEntry('God of War Ragnarök','Action Adventure','PC / PlayStation','Steam','https://store.steampowered.com/app/2322010/God_of_War_Ragnarok/',steamAppId: '2322010'),
  GameEntry('Marvel’s Spider-Man Remastered','Action Adventure','PC / PlayStation','Steam','https://store.steampowered.com/app/1817070/Marvels_SpiderMan_Remastered/',steamAppId: '1817070'),
  GameEntry('Marvel’s Spider-Man 2','Action Adventure','PC / PlayStation','Steam','https://store.steampowered.com/app/2651280/Marvels_SpiderMan_2/',steamAppId: '2651280'),
  GameEntry('Ghost of Tsushima DIRECTOR’S CUT','Action Adventure','PC / PlayStation','Steam','https://store.steampowered.com/app/2215430/Ghost_of_Tsushima_DIRECTORS_CUT/',steamAppId: '2215430'),
  GameEntry('Horizon Forbidden West Complete Edition','Action RPG','PC / PlayStation','Steam','https://store.steampowered.com/app/2420110/Horizon_Forbidden_West_Complete_Edition/',steamAppId: '2420110'),
  GameEntry('The Last of Us Part I','Action Adventure','PC / PlayStation','Steam','https://store.steampowered.com/app/1888930/The_Last_of_Us_Part_I/',steamAppId: '1888930'),
  GameEntry('STAR WARS Jedi: Survivor','Action Adventure','PC / PlayStation / Xbox','Steam','https://store.steampowered.com/app/1774580/STAR_WARS_Jedi_Survivor/',steamAppId: '1774580'),
  GameEntry('Resident Evil 4','Horror / Action','PC / PlayStation / Xbox','Steam','https://store.steampowered.com/app/2050650/Resident_Evil_4/',steamAppId: '2050650'),
  GameEntry('Monster Hunter Wilds','Action RPG','PC / PlayStation / Xbox','Steam','https://store.steampowered.com/app/2246340/Monster_Hunter_Wilds/',steamAppId: '2246340'),
  GameEntry('Forza Horizon 5','Racing','PC / Xbox','Steam','https://store.steampowered.com/app/1551360/Forza_Horizon_5/',steamAppId: '1551360'),
  GameEntry('The Witcher 3: Wild Hunt','Open World RPG','PC / PlayStation / Xbox','Steam','https://store.steampowered.com/app/292030/The_Witcher_3_Wild_Hunt/',steamAppId: '292030'),
  GameEntry('Sekiro: Shadows Die Twice','Action Adventure','PC / PlayStation / Xbox','Steam','https://store.steampowered.com/app/814380/Sekiro_Shadows_Die_Twice/',steamAppId: '814380'),
  GameEntry('Black Myth: Wukong','Action RPG','PC / PlayStation','Steam','https://store.steampowered.com/app/2358720/Black_Myth_Wukong/',steamAppId: '2358720'),
  GameEntry('Final Fantasy VII Remake Intergrade','RPG','PC / PlayStation','Steam','https://store.steampowered.com/app/1462040/FINAL_FANTASY_VII_REMAKE_INTERGRADE/',steamAppId: '1462040'),

  GameEntry('PUBG Mobile','Battle Royale','Mobile','Google Play','https://play.google.com/store/apps/details?id=com.tencent.ig',free:true,packageName: 'com.tencent.ig'),
  GameEntry('Call of Duty: Mobile','FPS / Battle Royale','Mobile','Google Play','https://play.google.com/store/apps/details?id=com.activision.callofduty.shooter',free:true,packageName: 'com.activision.callofduty.shooter'),
  GameEntry('Garena Free Fire','Battle Royale','Mobile','Google Play','https://play.google.com/store/apps/details?id=com.dts.freefireth',free:true,packageName: 'com.dts.freefireth'),
  GameEntry('Free Fire MAX','Battle Royale','Mobile','Google Play','https://play.google.com/store/apps/details?id=com.dts.freefiremax',free:true,packageName: 'com.dts.freefiremax'),
  GameEntry('Mobile Legends: Bang Bang','MOBA','Mobile','Google Play','https://play.google.com/store/apps/details?id=com.mobile.legends',free:true,packageName: 'com.mobile.legends'),
  GameEntry('Honor of Kings','MOBA','Mobile','Google Play','https://play.google.com/store/apps/details?id=com.levelinfinite.sgameGlobal',free:true,packageName: 'com.levelinfinite.sgameGlobal'),
  GameEntry('League of Legends: Wild Rift','MOBA','Mobile','Google Play','https://play.google.com/store/apps/details?id=com.riotgames.league.wildrift',free:true,packageName: 'com.riotgames.league.wildrift'),
  GameEntry('Brawl Stars','Action','Mobile','Google Play','https://play.google.com/store/apps/details?id=com.supercell.brawlstars',free:true,packageName: 'com.supercell.brawlstars'),
  GameEntry('Clash of Clans','Strategy','Mobile','Google Play','https://play.google.com/store/apps/details?id=com.supercell.clashofclans',free:true,packageName: 'com.supercell.clashofclans'),
  GameEntry('Clash Royale','Strategy','Mobile','Google Play','https://play.google.com/store/apps/details?id=com.supercell.clashroyale',free:true,packageName: 'com.supercell.clashroyale'),
  GameEntry('Genshin Impact','Open World RPG','Mobile / PC','HoYoverse','https://genshin.hoyoverse.com/',free:true),
  GameEntry('Honkai: Star Rail','RPG','Mobile / PC','HoYoverse','https://hsr.hoyoverse.com/',free:true),
  GameEntry('Wuthering Waves','Open World RPG','Mobile / PC','Kuro Games','https://wutheringwaves.kurogames.com/',free:true),
  GameEntry('Zenless Zone Zero','Action RPG','Mobile / PC','HoYoverse','https://zenless.hoyoverse.com/',free:true),
  GameEntry('Roblox Mobile','منصة ألعاب','Mobile','Google Play','https://play.google.com/store/apps/details?id=com.roblox.client',free:true,packageName: 'com.roblox.client'),
  GameEntry('Minecraft','Sandbox','PC / Console / Mobile','Minecraft','https://www.minecraft.net/'),
  GameEntry('EA SPORTS FC Mobile','Football','Mobile','Google Play','https://play.google.com/store/apps/details?id=com.ea.gp.fifamobile',free:true,packageName: 'com.ea.gp.fifamobile'),
  GameEntry('eFootball','Football','Mobile / PC / Console','Konami','https://www.konami.com/efootball/',free:true),
  GameEntry('Asphalt Legends','Racing','Mobile / PC / Console','Google Play','https://play.google.com/store/apps/details?id=com.gameloft.android.ANMP.GloftA9HM',free:true,packageName: 'com.gameloft.android.ANMP.GloftA9HM'),
  GameEntry('Real Racing 3','Racing','Mobile','Google Play','https://play.google.com/store/apps/details?id=com.ea.games.r3_row',free:true,packageName: 'com.ea.games.r3_row'),
  GameEntry('Rocket League Sideswipe','Sports Racing','Mobile','Epic Games','https://sideswipe.rocketleague.com/',free:true),
  GameEntry('Subway Surfers','Endless Runner','Mobile','Google Play','https://play.google.com/store/apps/details?id=com.kiloo.subwaysurf',free:true,packageName: 'com.kiloo.subwaysurf'),
  GameEntry('Among Us','Social Deduction','Mobile / PC','Google Play','https://play.google.com/store/apps/details?id=com.innersloth.spacemafia'),
  GameEntry('Candy Crush Saga','Puzzle','Mobile','Google Play','https://play.google.com/store/apps/details?id=com.king.candycrushsaga',free:true,packageName: 'com.king.candycrushsaga'),
  GameEntry('Stumble Guys','Party','Mobile / PC','Google Play','https://play.google.com/store/apps/details?id=com.kitkagames.fallbuddies',free:true,packageName: 'com.kitkagames.fallbuddies'),
  GameEntry('Pokémon GO','AR Adventure','Mobile','Google Play','https://play.google.com/store/apps/details?id=com.nianticlabs.pokemongo',free:true,packageName: 'com.nianticlabs.pokemongo'),
  GameEntry('Asphalt 8','Racing','Mobile','Google Play','https://play.google.com/store/apps/details?id=com.gameloft.android.ANMP.GloftA8HM',free:true,packageName: 'com.gameloft.android.ANMP.GloftA8HM'),
  GameEntry('Call of Duty: Warzone Mobile','Battle Royale','Mobile','Activision','https://www.callofduty.com/warzonemobile'),
];


class NovaGameMedia {
  static final Map<String, Future<List<String>>> _cache = {};
  static Future<List<String>> images(GameEntry game) {
    final key = game.steamAppId ?? game.url;
    return _cache.putIfAbsent(key, () => game.steamAppId != null
        ? _fetchSteam(game.steamAppId!)
        : _fetchOfficialPage(game.url));
  }
  static Future<List<String>> _fetchSteam(String id) async {
    try {
      final uri = Uri.https('store.steampowered.com', '/api/appdetails',
          {'appids': id, 'l': 'english'});
      final response = await http.get(uri).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return const [];
      final root = jsonDecode(response.body) as Map<String, dynamic>;
      final entry = root[id];
      if (entry is! Map || entry['success'] != true || entry['data'] is! Map) return const [];
      final data = entry['data'] as Map;
      final urls = <String>[];
      final header = data['header_image'];
      if (header is String && header.startsWith('https://')) urls.add(header);
      final shots = data['screenshots'];
      if (shots is List) {
        for (final shot in shots) {
          if (shot is Map) {
            final url = shot['path_full'];
            if (url is String && url.startsWith('https://') && !urls.contains(url)) urls.add(url);
          }
        }
      }
      return urls;
    } catch (_) { return const []; }
  }
  static Future<List<String>> _fetchOfficialPage(String pageUrl) async {
    try {
      final uri = Uri.parse(pageUrl);
      final response = await http.get(uri, headers: {'User-Agent': 'Mozilla/5.0 NOVACloudGaming'})
          .timeout(const Duration(seconds: 15));
      if (response.statusCode < 200 || response.statusCode >= 400) return const [];
      final tags = RegExp(r'<meta\b[^>]*>', caseSensitive: false).allMatches(response.body);
      for (final tag in tags) {
        final value = tag.group(0)!;
        final property = RegExp(r'''(?:property|name)\s*=\s*["'](?:og:image|twitter:image)["']''',
            caseSensitive: false).hasMatch(value);
        if (!property) continue;
        final match = RegExp(r'''content\s*=\s*["']([^"']+)["']''',
            caseSensitive: false).firstMatch(value);
        if (match == null) continue;
        final raw = match.group(1)!.replaceAll('&amp;', '&');
        final image = uri.resolve(raw);
        if (image.scheme == 'https') return [image.toString()];
      }
      return const [];
    } catch (_) { return const []; }
  }
}

class NovaGameCover extends StatelessWidget {
  final GameEntry game;
  final double height;
  const NovaGameCover({super.key, required this.game, required this.height});
  Widget _fallback() => Container(
    height: height, color: panel,
    alignment: Alignment.center,
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.image_not_supported_outlined, size: 38, color: cyan),
      const SizedBox(height: 8),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(game.name, textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold))),
      const Text('الصورة الرسمية غير متاحة حالياً',
        style: TextStyle(color: Colors.white54, fontSize: 11)),
    ]),
  );
  @override
  Widget build(BuildContext context) => FutureBuilder<List<String>>(
    future: NovaGameMedia.images(game),
    builder: (context, snapshot) {
      final urls = snapshot.data ?? const <String>[];
      if (urls.isEmpty) return _fallback();
      return Image.network(urls.first, height: height, width: double.infinity,
        fit: BoxFit.cover, errorBuilder: (_, __, ___) => _fallback());
    },
  );
}

class NovaGameGallery extends StatelessWidget {
  final GameEntry game;
  const NovaGameGallery({super.key, required this.game});
  Widget _fallback() => Container(
    height: 205, width: double.infinity, color: panel,
    alignment: Alignment.center,
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.image_not_supported_outlined, size: 42, color: cyan),
      const SizedBox(height: 8),
      Text(game.name, style: const TextStyle(fontWeight: FontWeight.bold)),
      const Text('لا تتوفر صور رسمية لهذا العنوان حالياً',
        style: TextStyle(color: Colors.white54, fontSize: 11)),
    ]),
  );
  @override
  Widget build(BuildContext context) => FutureBuilder<List<String>>(
    future: NovaGameMedia.images(game),
    builder: (context, snapshot) {
      final urls = snapshot.data ?? const <String>[];
      if (urls.isEmpty) return _fallback();
      return SizedBox(height: 205, child: PageView.builder(
        itemCount: urls.length,
        itemBuilder: (context, index) => ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Image.network(urls[index], width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _fallback()),
        ),
      ));
    },
  );
}


/// Animated NOVA RGB backdrop with subtle PC, console, handheld and mobile silhouettes.
class NovaAnimatedBackdrop extends StatefulWidget {
  const NovaAnimatedBackdrop({super.key});
  @override
  State<NovaAnimatedBackdrop> createState() => _NovaAnimatedBackdropState();
}
class _NovaAnimatedBackdropState extends State<NovaAnimatedBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this, duration: const Duration(seconds: 18),
  )..repeat();
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (_, __) => CustomPaint(
      painter: NovaBackdropPainter(_controller.value),
      child: const SizedBox.expand(),
    ),
  );
}

class NovaBackdropPainter extends CustomPainter {
  NovaBackdropPainter(this.phase);
  final double phase;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Color(0xFF070B18), Color(0xFF0B1021), Color(0xFF090817)],
    ).createShader(rect));
    final p = phase * math.pi * 2;
    void glow(Offset center, double radius, Color color) {
      canvas.drawCircle(center, radius, Paint()
        ..shader = RadialGradient(colors: [color.withOpacity(.20), color.withOpacity(.035), Colors.transparent])
          .createShader(Rect.fromCircle(center: center, radius: radius)));
    }
    glow(Offset(size.width * (.18 + .06 * math.sin(p)), size.height * .18), size.width * .52, const Color(0xFF8B5CF6));
    glow(Offset(size.width * (.84 + .05 * math.cos(p)), size.height * .62), size.width * .55, const Color(0xFF06D9F5));
    glow(Offset(size.width * .48, size.height * (.94 + .025 * math.sin(p * 2))), size.width * .42, const Color(0xFFFF3DBB));
    final grid = Paint()..color = const Color(0xFF9BA9D8).withOpacity(.055)..strokeWidth = 1;
    const step = 34.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final devicePaint = Paint()..color = const Color(0xFF8EDFFF).withOpacity(.12)
      ..style = PaintingStyle.stroke..strokeWidth = 2;
    final accentPaint = Paint()..color = const Color(0xFFB77BFF).withOpacity(.13)
      ..style = PaintingStyle.stroke..strokeWidth = 2;
    final monitor = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * .70, size.height * .16, size.width * .19, size.height * .12),
      const Radius.circular(9));
    canvas.drawRRect(monitor, devicePaint);
    canvas.drawLine(Offset(size.width * .795, size.height * .28),
      Offset(size.width * .795, size.height * .315), devicePaint);
    canvas.drawLine(Offset(size.width * .755, size.height * .315),
      Offset(size.width * .835, size.height * .315), devicePaint);
    final handheld = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * .06, size.height * .52, size.width * .22, size.height * .105),
      const Radius.circular(18));
    canvas.drawRRect(handheld, accentPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * .125, size.height * .535, size.width * .09, size.height * .075),
      const Radius.circular(5)), devicePaint);
    canvas.drawLine(Offset(size.width * .09, size.height * .565),
      Offset(size.width * .09, size.height * .595), devicePaint);
    canvas.drawLine(Offset(size.width * .075, size.height * .58),
      Offset(size.width * .105, size.height * .58), devicePaint);
    final phone = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * .84, size.height * .72, size.width * .075, size.height * .15),
      const Radius.circular(12));
    canvas.drawRRect(phone, accentPaint);
    canvas.drawLine(Offset(size.width * .865, size.height * .85),
      Offset(size.width * .895, size.height * .85), devicePaint);
    final console = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * .43, size.height * .78, size.width * .07, size.height * .16),
      const Radius.circular(8));
    canvas.drawRRect(console, devicePaint);
    canvas.drawCircle(Offset(size.width * .465, size.height * .805), 3, accentPaint);
  }
  @override
  bool shouldRepaint(covariant NovaBackdropPainter oldDelegate) => oldDelegate.phase != phase;
}

class NovaHome extends StatefulWidget {
  const NovaHome({super.key});
  @override
  State<NovaHome> createState() => _NovaHomeState();
}
class _NovaHomeState extends State<NovaHome> {
  int tab = 0;
  String filter = 'الكل', search = '';
  String qualityProfile = 'الخدمة المجانية';
  double renderScale = 1.0, motionBlur = 0, shadowQuality = 2, textureQuality = 2, rayTracing = 0, fpsTarget = 45;
  bool autoResolution = true, reflections = true, antiAliasing = true, framePacing = true;
  bool keepScreenOn = true, preferHighRefreshRate = true;
  String engineStatus = 'لم يتم فحص الجهاز بعد';
  String deviceSummary = '';
  String smartPolicySummary = 'لم يتم إنشاء توصية بعد';
  bool frgtDemoRunning = false;
  String frgtDemoStatus = 'النموذج جاهز للاختبار — لم تُعالج إطارات لعبة بعد';
  String storeUrl = 'https://store.steampowered.com/';
  Future<void> openLink(String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر فتح الرابط.')));
  }
  @override
  Widget build(BuildContext context) {
    final pages = [_home(), _downloads(), _library(), const NovaControllerPanel(), _booster(), _stores(), _accounts(), const NovaDiscordHub(), const NovaSettingsHub()];
    return Directionality(textDirection: TextDirection.rtl, child: Scaffold(
      extendBody: true,
      appBar: AppBar(
        backgroundColor: const Color(0xCC080B18),
        elevation: 0,
        titleSpacing: 18,
        title: const Row(children: [
          Icon(Icons.hexagon, color: cyan), SizedBox(width: 8),
          Text('NOVA', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5)),
          SizedBox(width: 7),
          Text('GAMING', style: TextStyle(color: cyan, fontWeight: FontWeight.w900, letterSpacing: 1.1, fontSize: 12)),
        ]),
        actions: [
          IconButton(
            tooltip: 'الحساب',
            onPressed: () => setState(() => tab = 6),
            icon: const Icon(Icons.account_circle_outlined, color: Colors.white70, size: 25),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: Stack(children: [
        const Positioned.fill(child: NovaAnimatedBackdrop()),
        SafeArea(child: pages[tab]),
      ]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xE6101425),
        indicatorColor: const Color(0x5537DDF5),
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.download), label: 'التنزيلات'),
          NavigationDestination(icon: Icon(Icons.sports_esports), label: 'المكتبة'),
          NavigationDestination(icon: Icon(Icons.gamepad), label: 'الأذرع'),
          NavigationDestination(icon: Icon(Icons.speed), label: 'Booster'),
          NavigationDestination(icon: Icon(Icons.storefront), label: 'المتاجر'),
          NavigationDestination(icon: Icon(Icons.link), label: 'الحسابات'),
          NavigationDestination(icon: Icon(Icons.forum_rounded), label: 'Discord'),
          NavigationDestination(icon: Icon(Icons.settings_rounded), label: 'الإعدادات'),
        ]),
    ));
  }

  Widget _heroChip(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(color: Colors.black.withOpacity(.24), borderRadius: BorderRadius.circular(30), border: Border.all(color: cyan.withOpacity(.28))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 15, color: cyan), const SizedBox(width: 5), Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold))]),
  );

  Widget _home() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 112),
    children: [
      // Console-style profile strip.
      Row(children: [
        Container(
          width: 46, height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(colors: [Color(0xFF54D7F2), Color(0xFF7761F6)]),
            boxShadow: [BoxShadow(color: cyan.withOpacity(.25), blurRadius: 18)],
          ),
          child: const Icon(Icons.person_rounded, color: Color(0xFF07111D), size: 26),
        ),
        const SizedBox(width: 11),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('مرحباً بك في NOVA', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          SizedBox(height: 2),
          Text('جاهز لجلسة لعب جديدة؟', style: TextStyle(color: Colors.white60, fontSize: 11)),
        ])),
        _statusPill(Icons.circle, 'SYSTEM READY', const Color(0xFF65E6B2)),
        const SizedBox(width: 6),
        IconButton(
          tooltip: 'الإعدادات',
          onPressed: () => setState(() => tab = 8),
          icon: const Icon(Icons.settings_outlined, color: Colors.white70),
        ),
      ]),
      const SizedBox(height: 20),
      // Main PlayStation-inspired feature panel, using NOVA's own identity.
      Container(
        height: 286,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFF7D9CFF).withOpacity(.35)),
          gradient: const LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF243D78), Color(0xFF151D43), Color(0xFF090D1A)],
          ),
          boxShadow: [BoxShadow(color: const Color(0xFF4778FF).withOpacity(.18), blurRadius: 32, spreadRadius: 1)],
        ),
        child: Stack(children: [
          Positioned(right: -24, top: 4, child: Icon(Icons.sports_esports_rounded, size: 220, color: Colors.white.withOpacity(.055))),
          Positioned(left: -30, bottom: -72, child: Container(
            width: 230, height: 230,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: cyan.withOpacity(.12), width: 2)),
          )),
          Positioned(left: 28, bottom: 22, child: Icon(Icons.hexagon_rounded, size: 112, color: cyan.withOpacity(.08))),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.hexagon_rounded, color: cyan, size: 19),
                const SizedBox(width: 7),
                const Text('NOVA CONSOLE EXPERIENCE', style: TextStyle(color: cyan, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                const Spacer(),
                _statusPill(Icons.bolt_rounded, 'NEXT GEN', const Color(0xFFB8A3FF)),
              ]),
              const Spacer(),
              const Text('PLAY
WITHOUT LIMITS', style: TextStyle(fontSize: 31, height: 1.03, fontWeight: FontWeight.w900, letterSpacing: .4)),
              const SizedBox(height: 8),
              const Text('مركز ألعابك وأدواتك وأداء جهازك، بتجربة تحكم واحدة.', style: TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(height: 17),
              Wrap(spacing: 9, runSpacing: 8, children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFFEAF7FF), foregroundColor: const Color(0xFF101A36)),
                  onPressed: () => setState(() => tab = 2),
                  icon: const Icon(Icons.grid_view_rounded),
                  label: const Text('مكتبة الألعاب'),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: BorderSide(color: Colors.white.withOpacity(.35))),
                  onPressed: () => setState(() => tab = 4),
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('NOVA FRGT'),
                ),
              ]),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 23),
      Row(children: [
        const Expanded(child: Text('مركز التحكم', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900))),
        Text('CONTROL CENTER', style: TextStyle(color: cyan.withOpacity(.9), fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w900)),
      ]),
      const SizedBox(height: 11),
      GridView.count(
        shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10,
        childAspectRatio: 1.55,
        children: [
          _consoleTile(Icons.speed_rounded, 'NOVA FRGT', 'محرك الرسوم والأداء', 'ENGINE', const Color(0xFF8C79FF), () => setState(() => tab = 4)),
          _consoleTile(Icons.gamepad_rounded, 'Controller', 'إعدادات يد التحكم', 'ACCESSORIES', const Color(0xFF55D9EE), () => setState(() => tab = 3)),
          _consoleTile(Icons.download_rounded, 'Downloads', 'التنزيلات والتحديثات', 'LIBRARY', const Color(0xFF65D9A8), () => setState(() => tab = 1)),
          _consoleTile(Icons.storefront_rounded, 'Game Stores', 'متاجر الألعاب الرسمية', 'DISCOVER', const Color(0xFFFFB86B), () => setState(() => tab = 5)),
        ],
      ),
      const SizedBox(height: 23),
      Row(children: [
        const Expanded(child: Text('حالة نظام NOVA', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900))),
        _statusPill(Icons.shield_rounded, 'SAFE MODE', const Color(0xFF65E6B2)),
      ]),
      const SizedBox(height: 11),
      Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: const Color(0xD9141B2D),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(.07)),
        ),
        child: Column(children: [
          _systemRow(Icons.memory_rounded, 'Smart Engine', 'إدارة موارد الجهاز', const Color(0xFF8C79FF)),
          const Divider(height: 20, color: Color(0x223B4B68)),
          _systemRow(Icons.auto_awesome_rounded, 'FRGT Lab', 'اختبارات المحرك متاحة من قسم Booster', cyan),
          const Divider(height: 20, color: Color(0x223B4B68)),
          _systemRow(Icons.verified_user_outlined, 'Protected Launch', 'التشغيل عبر المتاجر والعملاء الرسميين', const Color(0xFF65D9A8)),
        ]),
      ),
      const SizedBox(height: 17),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF11182A), borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cyan.withOpacity(.13)),
        ),
        child: const Row(children: [
          Icon(Icons.tips_and_updates_outlined, color: cyan, size: 19),
          SizedBox(width: 9),
          Expanded(child: Text('اختر أي قسم من شريط التنقل للوصول إلى مكتبتك ومتاجرك وأدواتك. هذه واجهة NOVA مستقلة وليست نسخة من علامة تجارية أخرى.', style: TextStyle(color: Colors.white60, fontSize: 10, height: 1.4))),
        ]),
      ),
    ],
  );

  Widget _statusPill(IconData icon, String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: color.withOpacity(.10), borderRadius: BorderRadius.circular(30),
      border: Border.all(color: color.withOpacity(.25)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 9, color: color),
      const SizedBox(width: 5),
      Text(label, style: TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: .7)),
    ]),
  );

  Widget _consoleTile(IconData icon, String title, String subtitle, String tag, Color accent, VoidCallback onTap) => Material(
    color: const Color(0xD9141B2D),
    borderRadius: BorderRadius.circular(19),
    child: InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(19),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: accent.withOpacity(.19)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: accent, size: 22),
            const Spacer(),
            Icon(Icons.arrow_outward_rounded, color: Colors.white.withOpacity(.35), size: 15),
          ]),
          const Spacer(),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
          const SizedBox(height: 2),
          Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 9)),
          const SizedBox(height: 6),
          Text(tag, style: TextStyle(color: accent, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1)),
        ]),
      ),
    ),
  );

  Widget _systemRow(IconData icon, String title, String detail, Color accent) => Row(children: [
    Container(
      width: 36, height: 36,
      decoration: BoxDecoration(color: accent.withOpacity(.12), borderRadius: BorderRadius.circular(11)),
      child: Icon(icon, color: accent, size: 19),
    ),
    const SizedBox(width: 11),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
      const SizedBox(height: 2),
      Text(detail, style: const TextStyle(color: Colors.white54, fontSize: 10)),
    ])),
    const Icon(Icons.chevron_left_rounded, color: Colors.white38),
  ]);

  Widget _quickTile(IconData icon, String title, String subtitle, VoidCallback action) => Material(
    color: panel, borderRadius: BorderRadius.circular(17),
    child: InkWell(onTap: action, borderRadius: BorderRadius.circular(17), child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [
      Icon(icon, color: cyan, size: 25), const SizedBox(width: 9),
      Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
        Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 10)),
      ])),
    ]))),
  );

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
      final match = filter == 'الكل' || (filter == 'مجانية' && g.free) || (filter == 'مدفوعة' && !g.free) || (filter == 'Open Source' && g.store == 'Open Source') ||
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
      Wrap(spacing: 8, children: ['الكل','مجانية','مدفوعة','Open Source','PC','جوال','Console'].map((f) =>
        ChoiceChip(label: Text(f), selected: filter == f, onSelected: (_) => setState(() => filter = f)).toWidget()).toList()),
      const SizedBox(height: 12),
      Text(list.length.toString() + ' لعبة في الكتالوج الحالي', style: const TextStyle(color: Colors.white60)),
      ...list.map(_gameTile),
      const SizedBox(height: 8),
      const Text('تضم المكتبة ألعاباً مجانية رسمية ومشاريع Open Source. الروابط تقود إلى المصادر الرسمية؛ التنزيل والتشغيل يعتمدان على نظامك وتوافق اللعبة.', style: TextStyle(color: Colors.orangeAccent, fontSize: 12)),
    ]);
  }

  Widget _booster() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('NOVA GAME BOOSTER', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
    const SizedBox(height: 8),
    const Text('اختر ملفاً وعدّل المؤثرات. جسر Android الأصلي يقرأ قدرات الجهاز ويضبط نافذة NOVA؛ أما إعدادات الرسوم داخل الألعاب فتحتاج دعماً خاصاً بكل محرك أو طبقة توافق.'),
    const SizedBox(height: 14),
    _frgtPanel(),
    const NovaFrgtVehicleLab(),
    const SizedBox(height: 14),
    Wrap(spacing: 8, runSpacing: 8, children: [
      ChoiceChip(label: const Text('ULTRA • 4K / 120 FPS'), selected: qualityProfile == 'NOVA ULTRA', onSelected: (_) => setState(() { qualityProfile = 'NOVA ULTRA'; renderScale = 1; fpsTarget = 120; motionBlur = 0; rayTracing = 2; shadowQuality = 3; textureQuality = 3; reflections = true; antiAliasing = true; autoResolution = true; framePacing = true; })),
      ChoiceChip(label: const Text('مجاني • 1080p / 45 FPS'), selected: qualityProfile == 'الخدمة المجانية', onSelected: (_) => setState(() { qualityProfile = 'الخدمة المجانية'; renderScale = 1; fpsTarget = 45; motionBlur = 0; rayTracing = 0; shadowQuality = 1; })),
      ChoiceChip(label: const Text('متوسط • 4K / 60 FPS'), selected: qualityProfile == 'جهاز متوسط', onSelected: (_) => setState(() { qualityProfile = 'جهاز متوسط'; renderScale = 1; fpsTarget = 60; motionBlur = 0; rayTracing = 1; shadowQuality = 2; })),
      ChoiceChip(label: const Text('ضعيف • أولوية السلاسة'), selected: qualityProfile == 'جهاز ضعيف', onSelected: (_) => setState(() { qualityProfile = 'جهاز ضعيف'; renderScale = .65; fpsTarget = 60; motionBlur = 0; rayTracing = 0; shadowQuality = 0; reflections = false; })),
    ]),
    const SizedBox(height: 12),
    Card(color: panel, child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('ملف الجودة النشط', style: TextStyle(color: cyan, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Text(qualityProfile, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      Text(qualityProfile == 'NOVA ULTRA' ? 'هدف العرض: 3840×2160 • حتى 120 FPS (حسب دعم الجهاز واللعبة)' : qualityProfile == 'الخدمة المجانية' ? 'هدف العرض: 1920×1080 • حتى 45 FPS' : qualityProfile == 'جهاز متوسط' ? 'هدف العرض: 3840×2160 • حتى 60 FPS' : 'تلقائي • أولوية ثبات الإطارات وتقليل التقطيع'),
    ]))),
    const SizedBox(height: 14),
    const Text('إعدادات التصيير', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
    SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('الدقة الذكية'), subtitle: const Text('تغيير دقة التصيير عند الحاجة للحفاظ على السلاسة'), value: autoResolution, onChanged: (v) => setState(() => autoResolution = v)),
    _sliderSetting('مقياس دقة التصيير', renderScale, .5, 1, (v) => setState(() => renderScale = v), '${(renderScale * 100).round()}%'),
    _sliderSetting('هدف الإطارات', fpsTarget, 30, 120, (v) => setState(() => fpsTarget = v), '${fpsTarget.round()} FPS'),
    SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('تثبيت توقيت الإطارات'), subtitle: const Text('يساعد على انتظام عرض الإطارات إذا دعمته اللعبة'), value: framePacing, onChanged: (v) => setState(() => framePacing = v)),
    const Divider(),
    const Text('المؤثرات البصرية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
    _sliderSetting('ضبابية الحركة', motionBlur, 0, 3, (v) => setState(() => motionBlur = v), ['إيقاف','خفيف','متوسط','عالٍ'][motionBlur.round()]),
    _sliderSetting('جودة الظلال', shadowQuality, 0, 3, (v) => setState(() => shadowQuality = v), ['إيقاف','منخفض','متوسط','عالٍ'][shadowQuality.round()]),
    _sliderSetting('جودة الخامات', textureQuality, 0, 3, (v) => setState(() => textureQuality = v), ['منخفضة','متوسطة','عالية','فائقة'][textureQuality.round()]),
    _sliderSetting('تتبع الأشعة', rayTracing, 0, 2, (v) => setState(() => rayTracing = v), ['إيقاف','متوسط','عالٍ'][rayTracing.round()]),
    SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('الانعكاسات'), value: reflections, onChanged: (v) => setState(() => reflections = v)),
    SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('تنعيم الحواف'), value: antiAliasing, onChanged: (v) => setState(() => antiAliasing = v)),
    Card(color: panel, child: const Padding(padding: EdgeInsets.all(14), child: Text('وضع الجهاز الضعيف يعطي الأولوية لتوقيت الإطارات ويقترح خفض المؤثرات الثقيلة. لا يمكن ضمان عدم هبوط الإطارات؛ كما أن 4K وتتبع الأشعة يعتمدان على دعم GPU واللعبة. رفع الدقة لا يعوّض قدرة المعالج الرسومي.', style: TextStyle(color: Colors.orangeAccent, fontSize: 12)))),
    const SizedBox(height: 8),
    const SizedBox(height: 14),
    const Text('المحرك الأصلي للجهاز', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
    Card(color: panel, child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(engineStatus, style: const TextStyle(color: cyan, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Text('NOVA SMART POLICY: ' + smartPolicySummary),
      if (deviceSummary.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(deviceSummary)),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('إبقاء شاشة NOVA مستيقظة'), value: keepScreenOn, onChanged: (v) => setState(() => keepScreenOn = v)),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('تفضيل أعلى تردد شاشة مدعوم'), value: preferHighRefreshRate, onChanged: (v) => setState(() => preferHighRefreshRate = v)),
      FilledButton.icon(onPressed: _applyNativeEngine, icon: const Icon(Icons.tune), label: const Text('فحص الجهاز وتطبيق إعداد NOVA')),
    ]))),
    const SizedBox(height: 8),
    const Text('NOVA SMART ENGINE يقرأ حالة الحرارة التي يوفّرها Android. عند الحالة المتوسطة أو الأعلى، يمنع المحرك اختيار أعلى تردد شاشة تلقائياً لتقليل الحمل. هذه حماية استرشادية وليست تبريداً فعلياً أو ضماناً لحرارة ثابتة. تعديل الرسوم داخل لعبة خارجية يحتاج تكاملاً خاصاً.', style: TextStyle(color: Colors.orangeAccent, fontSize: 12)),
    const SizedBox(height: 8),
    const Text('الجلسات: لا يضع NOVA حداً زمنياً أو عدداً أقصى للجلسات في تصميمه. قد تظل هناك حدود من اللعبة أو المتجر أو نظام التشغيل أو الإنترنت.', style: TextStyle(color: Colors.white70, fontSize: 12)),
  ]);


  Widget _frgtPanel() => Card(
    color: const Color(0xD9141830),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: const Color(0xFFB66CFF).withOpacity(.55)),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.auto_awesome, color: Color(0xFFCA8BFF), size: 25),
          SizedBox(width: 9),
          Expanded(child: Text('NOVA FRGT', style: TextStyle(
            fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 1.2))),
          Chip(label: Text('LAB / Prototype', style: TextStyle(fontSize: 10))),
        ]),
        const SizedBox(height: 5),
        const Text('Frame Generation • Ray Tracing • Graphics Quality',
          style: TextStyle(color: Color(0xFF8DEBFF), fontSize: 11, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        _frgtFeature(Icons.movie_filter, 'Frame Generation',
          'توليد إطار وسيط على CPU مع تقدير حركة أمامي/عكسي وقياس الثقة؛ GPU والألعاب الخارجية غير مربوطين بعد.'),
        _frgtFeature(Icons.blur_on, 'Ray Tracing',
          'أضيفت إضاءة diffuse/specular إلى shaders؛ يلزم بناء TLAS وBLAS وربط Vulkan RT بعارض NOVA قبل التشغيل.'),
        _frgtFeature(Icons.auto_awesome, 'AI UHD Super Resolution',
          'أضيف مسار CNN GPU بدقة 2x، لكن الأوزان المدرّبة غير مرفقة؛ AI غير مفعّل. يتوفر CPU fallback غير ذكي للاختبار.'),
        _frgtFeature(Icons.high_quality, 'Graphics Quality',
          'ملفات جودة ودقة مستهدفة داخل NOVA؛ تطبيقها على لعبة خارجية يتطلب تكاملاً خاصاً.'),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: frgtDemoRunning ? null : _runFrgtDemo,
            icon: frgtDemoRunning
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.bolt),
            label: Text(frgtDemoRunning ? 'NOVA FRGT يعمل...' : 'تشغيل NOVA FRGT الآن • اختبار فعلي'),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: frgtDemoRunning ? null : _runUhdDemo,
            icon: const Icon(Icons.hd),
            label: const Text('اختبار NOVA UHD 2x Reconstruction'),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: const Color(0xFF101B2C), borderRadius: BorderRadius.circular(10)),
          child: Text(frgtDemoStatus, style: const TextStyle(color: Colors.white70, fontSize: 11, height: 1.4)),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF321C4A).withOpacity(.55),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            'الحالة الحالية: نموذج Frame Interpolation مرجعي على CPU فقط. لا نعلن عن 4K أو 120 FPS أو دعم كل الألعاب قبل بناء مسارات GPU واختبارها على Windows وAndroid.',
            style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.45),
          ),
        ),
      ]),
    ),
  );

  Widget _frgtFeature(IconData icon, String title, String detail) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: cyan, size: 19),
      const SizedBox(width: 9),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(detail, style: const TextStyle(color: Colors.white60, fontSize: 11, height: 1.35)),
      ])),
    ]),
  );

  Future<void> _runFrgtDemo() async {
    setState(() {
      frgtDemoRunning = true;
      frgtDemoStatus = 'يولّد NOVA FRGT صورتين اختباريتين ويحسب إطاراً وسيطاً بخوارزمية مطابقة الكتل على CPU...';
    });
    await Future<void>.delayed(const Duration(milliseconds: 20));
    try {
      const width = 96;
      const height = 96;
      final frameA = Uint8List(width * height * 4);
      final frameB = Uint8List(width * height * 4);
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          final sx = (x - 4).clamp(0, width - 1);
          final a = (y * width + x) * 4;
          final b = (y * width + x) * 4;
          final stripeA = ((x ~/ 12) % 2 == 0) ? 210 : 35;
          final stripeB = ((sx ~/ 12) % 2 == 0) ? 210 : 35;
          frameA[a] = stripeA; frameA[a + 1] = (y * 2) % 256; frameA[a + 2] = 230 - stripeA ~/ 2; frameA[a + 3] = 255;
          frameB[b] = stripeB; frameB[b + 1] = (y * 2) % 256; frameB[b + 2] = 230 - stripeB ~/ 2; frameB[b + 3] = 255;
        }
      }
      final result = await compute(_computeNovaFrgtMidpoint, <String, Object>{'frameA': frameA, 'frameB': frameB, 'width': width, 'height': height});
      if (!mounted) return;
      setState(() {
        frgtDemoRunning = false;
        frgtDemoStatus = 'نجح اختبار Frame Generation المرجعي: ' + result.width.toString() + '×' + result.height.toString() +
          ' • إطار وسيط مولّد: ' + result.generatedFrames.toString() +
          ' • متجهات الحركة: ' + result.motionVectors.length.toString() +
          ' • ثقة الحركة: ' + (result.averageMotionConfidence * 100).toStringAsFixed(1) + '%' +
          ' • كتل احتياطية: ' + result.lowConfidenceBlocks.toString() +
          ' • زمن المعالجة: ' + (result.processingTime.inMicroseconds / 1000.0).toStringAsFixed(2) + ' ms' +
          ' • المعالج: ' + result.backend +
          '. هذا اختبار صور داخل NOVA، وليس التقاطاً مباشراً من لعبة.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() { frgtDemoRunning = false; frgtDemoStatus = 'فشل اختبار FRGT: ' + error.toString(); });
    }
  }

  Future<void> _runUhdDemo() async {
    setState(() {
      frgtDemoRunning = true;
      frgtDemoStatus = 'ينفّذ NOVA اختبار UHD 2x على صورة اختبار داخلية...';
    });
    try {
      const width = 64;
      const height = 64;
      final input = Uint8List(width * height * 4);
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          final i = (y * width + x) * 4;
          input[i] = (x * 4).clamp(0, 255).toInt();
          input[i + 1] = (y * 4).clamp(0, 255).toInt();
          input[i + 2] = ((x + y) * 2).clamp(0, 255).toInt();
          input[i + 3] = 255;
        }
      }
      final result = await compute(_computeNovaUhd, <String, Object>{
        'input': input, 'width': width, 'height': height,
      });
      if (!mounted) return;
      setState(() {
        frgtDemoRunning = false;
        frgtDemoStatus = 'نجح اختبار UHD reconstruction: ' +
          result.width.toString() + '×' + result.height.toString() + ' • ' +
          (result.processingTime.inMicroseconds / 1000.0).toStringAsFixed(2) +
          ' ms • ' + result.backend + ' • AI=' + result.isAi.toString() +
          '. هذا CPU fallback وليس نموذج AI مدرّباً ولا اختبار أداء GPU.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        frgtDemoRunning = false;
        frgtDemoStatus = 'فشل اختبار UHD: ' + error.toString();
      });
    }
  }

  static NovaUhdResult _computeNovaUhd(Map<String, Object> args) {
    return const NovaUhdReconstruction().upscale2x(
      input: args['input'] as Uint8List,
      width: args['width'] as int,
      height: args['height'] as int,
    );
  }

  static NovaFrgtPlatform _novaFrgtPlatform() {
    if (kIsWeb) return NovaFrgtPlatform.web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return NovaFrgtPlatform.android;
      case TargetPlatform.windows:
        return NovaFrgtPlatform.windows;
      case TargetPlatform.linux:
        return NovaFrgtPlatform.linux;
      case TargetPlatform.macOS:
        return NovaFrgtPlatform.macos;
      case TargetPlatform.iOS:
        return NovaFrgtPlatform.ios;
      case TargetPlatform.fuchsia:
        return NovaFrgtPlatform.unknown;
    }
  }

  static NovaFrgtResult _computeNovaFrgtMidpoint(Map<String, Object> args) {
    return NovaFrgtCore(platform: _novaFrgtPlatform()).generateFrame(
      previousFrame: args['frameA'] as Uint8List,
      currentFrame: args['frameB'] as Uint8List,
      width: args['width'] as int,
      height: args['height'] as int,
    );
  }
  Future<void> _applyNativeEngine() async {
    setState(() { engineStatus = 'يفحص الجهاز ويطبّق إعدادات نافذة NOVA...'; });
    try {
      final info = await NovaEngine.inspectDevice();
      final policy = NovaSmartEngine.recommend(
        device: info, profile: qualityProfile, requestedFps: fpsTarget.round(),
        requestedScale: renderScale, autoResolution: autoResolution,
        framePacing: framePacing,
      );
      await NovaSmartEngine.saveGameProfile('global', policy);
      final applied = await NovaEngine.applyAppProfile(profile: qualityProfile, keepScreenOn: keepScreenOn, preferHighRefreshRate: preferHighRefreshRate);
      final rates = (info['refreshRates'] as List?)?.join(', ') ?? 'غير متاح';
      setState(() {
        final thermal = (info['thermalStatus'] as num?)?.toInt() ?? -1;
        final thermalLabel = thermal < 0 ? 'حالة الحرارة غير متاحة' : thermal == 0 ? 'طبيعية' : thermal == 1 ? 'خفيفة' : thermal == 2 ? 'متوسطة' : thermal == 3 ? 'مرتفعة' : thermal == 4 ? 'حرجة' : thermal == 5 ? 'طارئة' : 'إيقاف حراري';
        deviceSummary = info['supported'] == true ? '${info['manufacturer']} ${info['model']} • Android ${info['androidVersion']} • RAM ${(info['ramGb'] as num? ?? 0).toStringAsFixed(1)} GB • ترددات الشاشة: $rates Hz • الحرارة: $thermalLabel' : (info['message']?.toString() ?? 'معلومات الجهاز غير متاحة');
        smartPolicySummary = 'FPS ' + policy['targetFps'].toString() + ' • Render ' + (policy['renderScale'] as num).toStringAsFixed(2) + 'x • ' + policy['reason'].toString();
        engineStatus = applied['applied'] == true ? 'تم فحص الجهاز وحفظ ملف الأداء. إعدادات نافذة NOVA فقط.' : (applied['message']?.toString() ?? 'تعذر تطبيق الإعدادات');
      });
    } catch (e) { setState(() { engineStatus = 'تعذر تشغيل جسر المحرك: $e'; }); }
  }

  Widget _stores() {
    final stores = <({String name, String url})>[
      // Major PC storefronts and publisher launchers.
      (name: 'Steam', url: 'https://store.steampowered.com/'),
      (name: 'Epic Games', url: 'https://store.epicgames.com/'),
      (name: 'Rockstar Games', url: 'https://store.rockstargames.com/'),
      (name: 'EA app', url: 'https://www.ea.com/ea-app'),
      (name: 'Ubisoft Connect', url: 'https://www.ubisoft.com/en-us/ubisoft-connect'),
      (name: 'Battle.net', url: 'https://shop.battle.net/'),
      (name: 'Riot Games', url: 'https://www.riotgames.com/'),
      (name: 'GOG', url: 'https://www.gog.com/'),
      (name: 'Xbox / PC Game Pass', url: 'https://www.xbox.com/games'),
      (name: 'Microsoft Store', url: 'https://apps.microsoft.com/'),
      (name: 'Amazon Games', url: 'https://www.amazongames.com/'),
      (name: 'itch.io', url: 'https://itch.io/'),
      (name: 'Humble Store', url: 'https://www.humblebundle.com/store'),
      (name: 'Fanatical', url: 'https://www.fanatical.com/'),
      (name: 'Green Man Gaming', url: 'https://www.greenmangaming.com/'),
      (name: 'IndieGala', url: 'https://www.indiegala.com/'),
      (name: 'Game Jolt', url: 'https://gamejolt.com/'),
      (name: 'Minecraft', url: 'https://www.minecraft.net/'),
      (name: 'Roblox', url: 'https://www.roblox.com/'),
      // Console and mobile storefronts.
      (name: 'PlayStation Store', url: 'https://store.playstation.com/'),
      (name: 'Nintendo eShop', url: 'https://www.nintendo.com/us/store/'),
      (name: 'Google Play', url: 'https://play.google.com/store/games'),
      (name: 'Google Play Games PC', url: 'https://play.google.com/googleplaygames'),
    ];
    return Column(children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        color: panel,
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('NOVA ALL-GAMES HUB', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
          SizedBox(height: 5),
          Text('استكشف كتالوجات المتاجر الرسمية من مكان واحد. اختر المنصة لعرض ألعابها المتاحة.',
            style: TextStyle(color: Colors.white70, fontSize: 12)),
        ]),
      ),
      SizedBox(
        height: 58,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          scrollDirection: Axis.horizontal,
          children: stores.map((store) => Padding(
            padding: const EdgeInsetsDirectional.only(end: 7),
            child: ChoiceChip(
              label: Text(store.name),
              selected: storeUrl == store.url,
              onSelected: (_) => setState(() => storeUrl = store.url),
            ),
          )).toList(),
        ),
      ),
      Expanded(child: StoreWebView(key: ValueKey(storeUrl), url: storeUrl)),
    ]);
  }

  Widget _accounts() => Column(children: [
    Container(width: double.infinity, color: panel, padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('منصات الألعاب الرسمية', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
        const SizedBox(height: 5),
        const Text('افتح الصفحات الرسمية. هذه الروابط لا تعني أن الحساب مرتبط أو أن مكتبة الألعاب مستوردة؛ الربط يتطلب موافقة API وتحققاً آمناً من خادم NOVA.',
          style: TextStyle(color: Colors.white70, fontSize: 11)),
        const SizedBox(height: 8),
        Wrap(spacing: 7, runSpacing: 7, children: [
          ('Steam','https://store.steampowered.com/login/'),
          ('Epic Games','https://www.epicgames.com/id/login'),
          ('Rockstar','https://signin.rockstargames.com/'),
          ('EA','https://www.ea.com/'),
          ('Ubisoft','https://account.ubisoft.com/'),
          ('Battle.net','https://account.battle.net/'),
          ('Riot','https://account.riotgames.com/'),
          ('GOG','https://www.gog.com/'),
          ('Xbox','https://www.xbox.com/'),
          ('PlayStation','https://www.playstation.com/'),
          ('Amazon Games','https://www.amazongames.com/'),
          ('itch.io','https://itch.io/'),
          ('Humble','https://www.humblebundle.com/'),
          ('Microsoft','https://account.microsoft.com/'),
          ('Nintendo','https://accounts.nintendo.com/'),
          ('Roblox','https://www.roblox.com/login'),
          ('Minecraft','https://www.minecraft.net/'),
        ].map((p) => ActionChip(label: Text(p.$1),
          onPressed: () => openLink(p.$2))).toList()),
      ])),
    const Expanded(child: NovaAuthPanel()),
  ]);

  Widget _sliderSetting(String title, double value, double min, double max, ValueChanged<double> onChanged, String trailing) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Expanded(child: Text(title)), Text(trailing, style: const TextStyle(color: cyan, fontWeight: FontWeight.bold))]),
      Slider(value: value.clamp(min, max), min: min, max: max, divisions: ((max - min) * 2).round(), onChanged: onChanged),
    ]),
  );

  Future<void> _playGame(GameEntry game) async {
    // Prepare and persist a per-game recommendation before attempting launch.
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('NOVA BOOSTER: يجهّز ملف ${game.name}...'),
          duration: const Duration(seconds: 2)),
      );
    }
    try {
      final device = await NovaEngine.inspectDevice();
      final policy = NovaSmartEngine.recommend(
        device: device,
        profile: (device['supported'] == true && ((device['ramGb'] as num?)?.toDouble() ?? 0) < 4)
            ? 'جهاز ضعيف' : 'جهاز متوسط',
        requestedFps: 60,
        requestedScale: .85,
        autoResolution: true,
        framePacing: true,
      );
      await NovaSmartEngine.saveGameProfile(_gameProfileKey(game), policy);
    } catch (_) {
      // Launch remains available even if device inspection or profile storage fails.
    }

    // Launch only through installed/official clients; never bypass a purchase or DRM.
    if (game.packageName != null && !kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final launched = await NovaEngine.launchOfficialApp(game.packageName!);
      if (launched) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم تجهيز ملف NOVA للعبة ${game.name}.')));
        return;
      }
    }
    if (game.steamAppId != null && !kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
      final launched = await launchUrl(
        Uri.parse('steam://run/${game.steamAppId}'),
        mode: LaunchMode.externalApplication,
      );
      if (launched) return;
    }
    await openLink(game.url);
    if (mounted) {
      final message = game.packageName != null
        ? 'اللعبة غير مثبتة أو تعذر تشغيلها؛ فُتحت صفحة المصدر الرسمي.'
        : game.steamAppId != null
          ? 'تعذر فتح عميل Steam؛ فُتحت صفحة اللعبة الرسمية.'
          : 'تم تجهيز توصية Booster وفتح المصدر الرسمي. التشغيل المحلي لهذه المنصة غير متاح تلقائياً.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _purchaseGame(GameEntry game) async {
    // Purchases stay inside the publisher's official storefront/client.
    if (game.steamAppId != null) {
      final clientUri = Uri.parse('steam://store/${game.steamAppId}');
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
        final opened = await launchUrl(clientUri, mode: LaunchMode.externalApplication);
        if (opened) return;
      }
      await openLink(game.url);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أكمل الشراء داخل Steam الرسمي؛ لا تدخل كلمة مرور Steam داخل NOVA.')));
      return;
    }
    await openLink(game.url);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('أكمل التنزيل أو الشراء عبر المتجر الرسمي للناشر.')));
  }

  Future<void> _installGame(GameEntry game) async {
    if (game.steamAppId != null) {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
        final opened = await launchUrl(Uri.parse('steam://install/${game.steamAppId}'),
            mode: LaunchMode.externalApplication);
        if (opened) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم إرسال طلب التثبيت إلى Steam. أكمل اختيار القرص والتثبيت في عميل Steam.')));
          return;
        }
      }
      await _purchaseGame(game);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تثبيت ألعاب Steam للكمبيوتر يتطلب عميل Steam على Windows.')));
      return;
    }
    // Android packages are installed only by Google Play / the publisher.
    await openLink(game.url);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('افتح صفحة المتجر الرسمي واضغط تثبيت هناك.')));
  }

  String _gameProfileKey(GameEntry game) =>
      game.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

  String _gameCoverUrl(GameEntry g) {
    if (g.steamAppId != null) return 'https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/${g.steamAppId}/header.jpg';
    return '';
  }

  void _openGame(GameEntry g) => Navigator.push(context, MaterialPageRoute(
    builder: (_) => NovaGameDetailsPage(game: g, coverUrl: _gameCoverUrl(g),
      onLaunch: () => _playGame(g),
      onPurchase: () => _purchaseGame(g),
      onInstall: () => _installGame(g))));

  Widget _gameTile(GameEntry g) => Card(
    color: panel, clipBehavior: Clip.antiAlias, margin: const EdgeInsets.only(top: 12),
    child: InkWell(onTap: () => _openGame(g), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(height: 148, child: Stack(fit: StackFit.expand, children: [
          NovaGameCover(game: g, height: 148),
          Positioned(top: 10, right: 10, child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: Colors.black.withOpacity(.72), borderRadius: BorderRadius.circular(30)),
            child: Text(g.free ? 'FREE' : 'STORE', style: const TextStyle(color: cyan, fontWeight: FontWeight.w900, fontSize: 11)))),
          Positioned(bottom: 10, left: 10, child: FilledButton.tonalIcon(
            onPressed: () => _openGame(g), icon: const Icon(Icons.speed), label: const Text('Booster'))),
        ])),
        Padding(padding: const EdgeInsets.all(13), child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(g.name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            const SizedBox(height: 4),
            Text('${g.genre} • ${g.platform}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
            Text(g.store + ' • ' + (g.free ? 'مجانية' : 'قد تتطلب شراء'), style: const TextStyle(color: cyan, fontSize: 11)),
          ])),
          IconButton(onPressed: () => _playGame(g), icon: const Icon(Icons.play_circle_fill, color: cyan, size: 34)),
        ])),
      ])));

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

class NovaGameDetailsPage extends StatefulWidget {
  final GameEntry game; final String coverUrl; final VoidCallback onLaunch;
  final VoidCallback onPurchase; final VoidCallback onInstall;
  const NovaGameDetailsPage({super.key, required this.game, required this.coverUrl,
    required this.onLaunch, required this.onPurchase, required this.onInstall});
  @override State<NovaGameDetailsPage> createState() => _NovaGameDetailsPageState();
}

class _NovaGameDetailsPageState extends State<NovaGameDetailsPage> {
  String profile = 'جهاز متوسط', status = 'اختر إعداداً واحفظ ملف Booster لهذه اللعبة.';
  double fps = 60, scale = .85;
  bool autoResolution = true, saving = false;
  String get gameKey => widget.game.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

  Future<void> _save() async {
    setState(() { saving = true; status = 'يفحص الجهاز ويحفظ الملف...'; });
    try {
      final device = await NovaEngine.inspectDevice();
      final policy = NovaSmartEngine.recommend(device: device, profile: profile,
        requestedFps: fps.round(), requestedScale: scale,
        autoResolution: autoResolution, framePacing: true);
      await NovaSmartEngine.saveGameProfile(gameKey, policy);
      if (!mounted) return;
      setState(() { saving = false; status = "تم حفظ ملف اللعبة • ${policy['targetFps']} FPS • ${(policy['renderScale'] as num).toStringAsFixed(2)}x • ${policy['reason']}"; });
    } catch (e) {
      if (mounted) setState(() { saving = false; status = 'تعذر الحفظ: $e'; });
    }
  }

  Widget _sectionTitle(String title, {IconData? icon}) => Row(children: [
    if (icon != null) ...[Icon(icon, color: cyan, size: 20), const SizedBox(width: 8)],
    Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
  ]);

  Widget _infoCell(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
      const SizedBox(height: 4),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
    ]);

  Widget _frgtStatus(IconData icon, String title, String value, {bool active = false}) =>
    Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
      Icon(icon, color: active ? Colors.lightGreenAccent : Colors.white54, size: 20),
      const SizedBox(width: 10),
      Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))),
      Text(value, style: TextStyle(color: active ? Colors.lightGreenAccent : Colors.orangeAccent,
        fontSize: 12, fontWeight: FontWeight.w700)),
    ]));

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Scaffold(
      backgroundColor: const Color(0xFF090A0F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF090A0F),
        title: const Text('NOVA CLOUD', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2)),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.maybePop(context)),
      ),
      body: Stack(children: [
        Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
          gradient: RadialGradient(center: const Alignment(0, -.35), radius: 1.2,
            colors: [violet.withOpacity(.18), const Color(0xFF090A0F), Colors.black],
            stops: const [0, .55, 1])))),
        ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 28), children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(children: [
              SizedBox(height: 250, width: double.infinity, child: NovaGameGallery(game: widget.game)),
              Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Colors.black.withOpacity(.35), Colors.transparent, Colors.black.withOpacity(.45)])))),
              Positioned(top: 14, left: 14, child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: Colors.black.withOpacity(.6), borderRadius: BorderRadius.circular(20)),
                child: const Text('NOVA GAME GALLERY', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)))),
              Positioned(bottom: 14, right: 14, child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(color: Colors.black.withOpacity(.65), borderRadius: BorderRadius.circular(20)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.photo_library_outlined, size: 15, color: cyan),
                  SizedBox(width: 6), Text('Gallery', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                ]))),
            ]),
          ),
          const SizedBox(height: 22),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.game.name, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900, height: 1.15)),
              const SizedBox(height: 8),
              Text('\${widget.game.genre}  •  \${widget.game.platform}',
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 10),
              Wrap(spacing: 7, runSpacing: 7, children: [
                _tag(widget.game.free ? 'FREE TO PLAY' : 'STORE TITLE', cyan),
                _tag(widget.game.store, violet),
              ]),
            ])),
            const SizedBox(width: 8),
            const Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('NOVA', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: cyan)),
              Text('GAME HUB', style: TextStyle(color: Colors.white54, fontSize: 10, letterSpacing: 1.3)),
            ]),
          ]),
          const SizedBox(height: 20),
          Card(
            color: Colors.white.withOpacity(.055),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: Colors.white.withOpacity(.10))),
            child: Padding(padding: const EdgeInsets.all(16), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
                _sectionTitle('PC Game Engine', icon: Icons.desktop_windows_outlined),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: _infoCell('Platform', widget.game.platform)),
                  Expanded(child: _infoCell('Store / Publisher', widget.game.store)),
                ]),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: _infoCell('Game type', widget.game.genre)),
                  Expanded(child: _infoCell('Availability', widget.game.free ? 'Free' : 'Store purchase')),
                ]),
              ]))),
          const SizedBox(height: 18),
          Card(
            color: const Color(0xFF101A20),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: cyan.withOpacity(.25))),
            child: Padding(padding: const EdgeInsets.all(16), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
                _sectionTitle('NOVA FRGT ENGINE', icon: Icons.memory),
                const SizedBox(height: 4),
                const Text('Graphics capability status', style: TextStyle(color: Colors.white54, fontSize: 12)),
                const SizedBox(height: 8),
                _frgtStatus(Icons.auto_awesome, 'CPU frame interpolation reference', 'Prototype available', active: true),
                _frgtStatus(Icons.bolt, 'GPU Frame Generation', 'Integration in progress'),
                _frgtStatus(Icons.radar, 'Ray Tracing runtime', 'Not enabled yet'),
                _frgtStatus(Icons.high_quality, 'AI UHD reconstruction', 'Safe fallback only'),
                const Divider(color: Colors.white12, height: 18),
                const Text('تُعرض الميزات حسب حالة التنفيذ الفعلية. لا يتم تفعيل ميزات GPU أو Ray Tracing أو AI UHD على لعبة خارجية دون دعم واختبار متوافقين.',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(color: Colors.white60, fontSize: 11, height: 1.5)),
              ]))),
          const SizedBox(height: 20),
          _sectionTitle('Game Introduction', icon: Icons.info_outline),
          const SizedBox(height: 8),
          Text('\${widget.game.name} — \${widget.game.genre}. افتح صفحة الناشر الرسمية لمعرفة تفاصيل الإصدار والمتطلبات والتحديثات المتاحة.',
            textDirection: TextDirection.rtl,
            style: const TextStyle(color: Colors.white70, height: 1.7, fontSize: 14)),
          const SizedBox(height: 20),
          Card(color: panel, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(padding: const EdgeInsets.all(16), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
                _sectionTitle('NOVA BOOSTER', icon: Icons.speed),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: profile, decoration: const InputDecoration(labelText: 'Performance profile'),
                  items: const [
                    DropdownMenuItem(value: 'جهاز ضعيف', child: Text('LOW • Smoothness first')),
                    DropdownMenuItem(value: 'جهاز متوسط', child: Text('BALANCED • Recommended')),
                    DropdownMenuItem(value: 'NOVA ULTRA', child: Text('ULTRA • Device dependent')),
                  ], onChanged: (v) => setState(() => profile = v ?? profile)),
                const SizedBox(height: 8),
                Text('Target FPS: \${fps.round()}'),
                Slider(value: fps, min: 30, max: 120, divisions: 9,
                  onChanged: (v) => setState(() => fps = v)),
                Text('Render scale: \${(scale * 100).round()}%'),
                Slider(value: scale, min: .5, max: 1, divisions: 10,
                  onChanged: (v) => setState(() => scale = v)),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Smart resolution'),
                  value: autoResolution, onChanged: (v) => setState(() => autoResolution = v)),
                FilledButton.icon(onPressed: saving ? null : _save,
                  icon: const Icon(Icons.save), label: Text(saving ? 'Saving...' : 'Save game profile')),
                const SizedBox(height: 8),
                Text(status, style: const TextStyle(color: cyan, fontSize: 12)),
                const SizedBox(height: 6),
                const Text('يُحفظ هذا كملف إعدادات داخل NOVA. لا يغيّر تلقائياً إعدادات لعبة خارجية دون تكامل رسمي.',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(color: Colors.orangeAccent, fontSize: 11, height: 1.5)),
              ]))),
          const SizedBox(height: 18),
          if (widget.game.steamAppId != null) ...[
            OutlinedButton.icon(onPressed: widget.onPurchase,
              icon: const Icon(Icons.storefront), label: const Text('Open official Steam page')),
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: widget.onInstall,
              icon: const Icon(Icons.download), label: const Text('Install through Steam client')),
          ] else ...[
            OutlinedButton.icon(onPressed: widget.onInstall,
              icon: const Icon(Icons.open_in_new), label: const Text('Open official publisher / store')),
          ],
          const SizedBox(height: 82),
        ]),
      ]),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(children: [
          Container(width: 54, height: 54,
            decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16)),
            child: const Icon(Icons.grid_view_rounded, color: Colors.white70)),
          const SizedBox(width: 12),
          Expanded(child: SizedBox(height: 54, child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF087DBD),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 5),
            onPressed: widget.onLaunch,
            icon: const Icon(Icons.play_arrow_rounded, size: 25),
            label: const Text('PLAY', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 1)),
          ))),
        ]),
      ),
    ),
  );

  Widget _tag(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(color: color.withOpacity(.14), borderRadius: BorderRadius.circular(9),
      border: Border.all(color: color.withOpacity(.28))),
    child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800)),
  );
}

extension ChoiceChipWidget on ChoiceChip { Widget toWidget() => this; }