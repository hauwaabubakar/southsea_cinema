import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:southsea_cinema/theme/app_theme.dart';
import 'package:southsea_cinema/views/home_view.dart';
import 'package:southsea_cinema/views/basket_screen.dart';
import 'package:southsea_cinema/views/settings_screen.dart';

const String prefThemeMode = 'theme_mode';

void main() {
  runApp(
    isSupportedPlatform()
        ? const SouthseaCinemaApp()
        : const UnsupportedPlatformApp(),
  );
}

bool isSupportedPlatform() {
  return !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
}

class UnsupportedPlatformApp extends StatelessWidget {
  const UnsupportedPlatformApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'This app requires an Android emulator or Android device.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

class SouthseaCinemaApp extends StatefulWidget {
  const SouthseaCinemaApp({super.key});

  @override
  State<SouthseaCinemaApp> createState() => _SouthseaCinemaAppState();
}

class _SouthseaCinemaAppState extends State<SouthseaCinemaApp> {
  ThemeMode _themeMode = ThemeMode.dark;

  @override
  void initState() {
    super.initState();
    _loadThemeMode();
  }

  Future<void> _loadThemeMode() async {
    final SharedPreferencesAsync prefs = SharedPreferencesAsync();
    final String? savedTheme = await prefs.getString(prefThemeMode);

    if (!mounted) {
      return;
    }

    setState(() {
      _themeMode = savedTheme == 'light' ? ThemeMode.light : ThemeMode.dark;
    });
  }

  Future<void> _changeThemeMode(ThemeMode mode) async {
    final SharedPreferencesAsync prefs = SharedPreferencesAsync();
    await prefs.setString(
      prefThemeMode,
      mode == ThemeMode.light ? 'light' : 'dark',
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _themeMode = mode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Southsea Cinema & Arts Centre',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      darkTheme: AppTheme.dark,
      theme: AppTheme.light,
      initialRoute: '/',
      routes: {
        '/': (context) => const HomeView(),
        '/basket': (context) => const BasketScreen(),
        '/settings': (context) => SettingsScreen(
              themeMode: _themeMode,
              onThemeChanged: _changeThemeMode,
            ),
      },
    );
  }
}
