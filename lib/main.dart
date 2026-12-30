import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/store.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PayrollStore.instance.init();
  final prefs = await SharedPreferences.getInstance();
  AppSettings.darkMode = prefs.getBool('darkMode') ?? false;
  runApp(const PayrollApp());
}

class AppSettings {
  static bool darkMode = false;
}

class PayrollApp extends StatefulWidget {
  const PayrollApp({super.key});
  @override
  State<PayrollApp> createState() => _PayrollAppState();
}

class _PayrollAppState extends State<PayrollApp> {
  final _themeNotifier = ValueNotifier<bool>(AppSettings.darkMode);

  @override
  void initState() {
    super.initState();
    AppSettings.toggleCallback = () async {
      final newVal = !AppSettings.darkMode;
      AppSettings.darkMode = newVal;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('darkMode', newVal);
      _themeNotifier.value = newVal;
    };
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _themeNotifier,
      builder: (context, isDark, _) {
        return MaterialApp(
          title: 'نظام رواتب الموظفين',
          debugShowCheckedModeBanner: false,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          theme: _buildTheme(Brightness.light),
          darkTheme: _buildTheme(Brightness.dark),
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
          home: const HomeScreen(),
        );
      },
    );
  }

  ThemeData _buildTheme(Brightness b) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF1a73e8),
      brightness: b,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Tahoma',
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        filled: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
      cardTheme: CardTheme(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}