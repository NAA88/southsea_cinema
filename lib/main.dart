import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/views/basket_view.dart';
import 'package:southsea_cinema/views/home_view.dart';
import 'package:southsea_cinema/views/settings_view.dart';

bool isSupportedPlatform() {
  if (kIsWeb) {
    return false;
  }
  if (defaultTargetPlatform == TargetPlatform.android) {
    return true;
  }
  return false;
}

void main() {
  if (isSupportedPlatform()) {
    runApp(const SouthseaCinemaApp());
  } else {
    runApp(const UnsupportedPlatformApp());
  }
}

class UnsupportedPlatformApp extends StatelessWidget {
  const UnsupportedPlatformApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'This app saves bookings with SQLite and is set up to run on '
              'Android only. Stop the app and run it on an Android emulator '
              'or device instead.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

final ThemeData cinemaDarkTheme = ThemeData.dark().copyWith(
  scaffoldBackgroundColor: cinemaBackground,
  colorScheme: ColorScheme.fromSeed(
    seedColor: cinemaBrand,
    brightness: Brightness.dark,
    primary: cinemaBrand,
    surface: cinemaSurface,
  ),
  appBarTheme: AppBarTheme(
    backgroundColor: cinemaSurface,
    iconTheme: const IconThemeData(color: cinemaBrand),
    titleTextStyle: cinemaHeaderStyle.copyWith(color: cinemaFontWhite),
    elevation: 0,
  ),
  cardTheme: const CardThemeData(color: cinemaSurface),
  drawerTheme: const DrawerThemeData(backgroundColor: cinemaBackground),
);

final ThemeData cinemaLightTheme = ThemeData.light().copyWith(
  scaffoldBackgroundColor: cinemaLightBackground,
  colorScheme: ColorScheme.fromSeed(
    seedColor: cinemaBrand,
    brightness: Brightness.light,
    primary: cinemaBrand,
    surface: cinemaLightSurface,
  ),
  appBarTheme: AppBarTheme(
    backgroundColor: cinemaLightSurface,
    iconTheme: const IconThemeData(color: cinemaBrand),
    titleTextStyle: cinemaHeaderStyle.copyWith(color: cinemaFontDark),
    elevation: 0,
  ),
  cardTheme: const CardThemeData(color: cinemaLightSurface),
  drawerTheme: const DrawerThemeData(backgroundColor: cinemaLightBackground),
);

class SouthseaCinemaApp extends StatefulWidget {
  const SouthseaCinemaApp({super.key});

  @override
  State<SouthseaCinemaApp> createState() {
    return _SouthseaCinemaAppState();
  }
}

class _SouthseaCinemaAppState extends State<SouthseaCinemaApp> {
  bool _lightMode = false;

  @override
  void initState() {
    super.initState();
    _loadThemeMode();
  }

  Future<void> _loadThemeMode() async {
    final SharedPreferencesAsync prefs = SharedPreferencesAsync();
    final bool? savedLightMode = await prefs.getBool(prefLightMode);
    if (!mounted) {
      return;
    }
    setState(() {
      _lightMode = savedLightMode ?? false;
    });
  }

  void _updateLightMode(bool lightMode) {
    setState(() {
      _lightMode = lightMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeMode themeMode;
    if (_lightMode) {
      themeMode = ThemeMode.light;
    } else {
      themeMode = ThemeMode.dark;
    }

    return MaterialApp(
      title: 'Southsea Cinema & Arts Centre',
      debugShowCheckedModeBanner: false,
      theme: cinemaLightTheme,
      darkTheme: cinemaDarkTheme,
      themeMode: themeMode,
      initialRoute: '/',
      routes: <String, WidgetBuilder>{
        '/': (BuildContext context) {
          return const HomeView();
        },
        '/basket': (BuildContext context) {
          return const BasketView();
        },
        '/settings': (BuildContext context) {
          return SettingsView(
            lightMode: _lightMode,
            onLightModeChanged: _updateLightMode,
          );
        },
      },
    );
  }
}
