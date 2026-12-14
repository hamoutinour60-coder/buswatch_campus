import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'data/db_web_stub.dart'
    if (dart.library.js_interop) 'data/db_web.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  await configurerBaseWeb(); // seulement utile dans Chrome
  runApp(const BusWatchApp());
}

class BusWatchApp extends StatelessWidget {
  const BusWatchApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF1E3A8A); // bleu du cahier des charges
    return MaterialApp(
      title: 'BusWatch Campus',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        appBarTheme: const AppBarTheme(
          backgroundColor: seed,
          foregroundColor: Colors.white,
          centerTitle: false,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
