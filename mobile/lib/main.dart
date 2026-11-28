import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';

import 'firebase_options.dart';
import 'store.dart';
import 'wallet_screen.dart';

const kAccent = Color(0xFF0D8263);
const kBg = Color(0xFFFAF9F6);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  Store.instance.start();
  runApp(const ShopCardApp());
}

class ShopCardApp extends StatelessWidget {
  const ShopCardApp({super.key});

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: kAccent, primary: kAccent, surface: kBg),
      scaffoldBackgroundColor: kBg,
    );
    return MaterialApp(
      title: 'ショップカード',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ja'),
      supportedLocales: const [Locale('ja')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: base.copyWith(
        textTheme: GoogleFonts.getTextTheme('Noto Sans JP', base.textTheme),
        appBarTheme: const AppBarTheme(backgroundColor: kBg, surfaceTintColor: Colors.transparent, centerTitle: false),
      ),
      home: const WalletScreen(),
    );
  }
}
