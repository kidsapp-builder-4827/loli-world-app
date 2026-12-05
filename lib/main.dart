import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'spoken.dart';
import 'store.dart';
import 'widgets.dart';
import 'screens/auth.dart';
import 'packs.dart';

final AppState app = AppState();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  try { await Audio.i.init().timeout(const Duration(seconds: 4)); } catch (_) {}
  try { await app.load().timeout(const Duration(seconds: 4)); } catch (_) {}
  await Packs.loadBundled();
  await Packs.loadCached();
  runApp(const LoliApp());
  Packs.syncRemote();
}

class LoliApp extends StatelessWidget {
  const LoliApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'عالم لولي',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
      builder: (c, child) {
        final mq = MediaQuery.of(c);
        final sc = mq.textScaler.scale(1.0).clamp(0.9, 1.1);
        return MediaQuery(data: mq.copyWith(textScaler: TextScaler.linear(sc)), child: Directionality(textDirection: TextDirection.rtl, child: child!));
      },
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kHoney),
        scaffoldBackgroundColor: kBg,
        appBarTheme: const AppBarTheme(backgroundColor: kHoney, foregroundColor: kBrown, centerTitle: true, titleTextStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: kBrown)),
      ),
      home: const Splash(),
    );
  }
}

class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 2200), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => app.loggedIn && app.hasAccount ? const WhoPlays() : const AuthScreen()));
    });
    Audio.i.sfx('win');
    Future.delayed(const Duration(milliseconds: 600), () => Audio.i.say(Say.welcome));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF81D4FA), Color(0xFFFFF59D)])),
        child: const Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Bee(size: 200),
            SizedBox(height: 10),
            Text('عالم لولي', style: TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: kBrown)),
            Text('Loli World', style: TextStyle(fontSize: 22, color: kBrown)),
            SizedBox(height: 24),
            CircularProgressIndicator(color: kHoneyDark),
          ]),
        ),
      ),
    );
  }
}
