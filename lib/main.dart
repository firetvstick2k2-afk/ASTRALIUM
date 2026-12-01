import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'infrastructure/ephemeris/ephemeris_runtime.dart';
import 'services/ephemeris_download_service.dart';
import 'services/tsl1_license_service.dart';
import 'screens/home_screen.dart';
import 'screens/license_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final runtime = EphemerisRuntime(downloads: EphemerisDownloadService());
  final licenseService = Tsl1LicenseService();
  await Future.wait([runtime.restore(), licenseService.restore()]);
  runApp(AstraliumApp(runtime: runtime, licenseService: licenseService));
}

class AstraliumApp extends StatelessWidget {
  AstraliumApp({
    super.key,
    EphemerisRuntime? runtime,
    Tsl1LicenseService? licenseService,
  })  : runtime = runtime ?? EphemerisRuntime(downloads: EphemerisDownloadService()),
        licenseService = licenseService ?? Tsl1LicenseService();

  final EphemerisRuntime runtime;
  final Tsl1LicenseService licenseService;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF0B1424);
    const parchment = Color(0xFFF4EBDD);
    const gold = Color(0xFFE5C98F);

    return MaterialApp(
      title: 'ASTRALIUM',
      locale: const Locale('de', 'DE'),
      supportedLocales: const [Locale('de', 'DE')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      navigatorObservers: [astraliumRouteObserver],
      builder: (context, child) => AnimatedBuilder(
        animation: licenseService,
        builder: (context, _) {
          if (!licenseService.isRestored) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (licenseService.status != LicenseStatus.active) {
            return LicenseScreen(service: licenseService);
          }
          return child ?? const SizedBox.shrink();
        },
      ),
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: ink,
        colorScheme: ColorScheme.fromSeed(
          seedColor: ink,
          brightness: Brightness.dark,
          primary: const Color(0xFF17263D),
          secondary: gold,
          surface: const Color(0xFF17263D),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF111D31),
          foregroundColor: parchment,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF17263D),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF526078)),
          ),
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: Color(0xFF17263D),
          surfaceTintColor: Color(0xFF17263D),
          titleTextStyle: TextStyle(
            color: parchment,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
          contentTextStyle: TextStyle(color: Color(0xFFD8E0EC), height: 1.45),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: gold,
            disabledForegroundColor: const Color(0xFF8290A4),
            textStyle: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: gold,
            foregroundColor: ink,
            disabledBackgroundColor: const Color(0xFF34445C),
            disabledForegroundColor: const Color(0xFFB8C4D6),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: parchment,
            side: const BorderSide(color: gold),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          labelStyle: const TextStyle(color: gold),
          hintStyle: const TextStyle(color: Color(0xFFB8C4D6)),
          helperStyle: const TextStyle(color: Color(0xFFB8C4D6)),
          errorStyle: const TextStyle(color: Color(0xFFFF9A9A)),
          enabledBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Color(0xFF8293AD)),
            borderRadius: BorderRadius.circular(10),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: gold, width: 1.6),
            borderRadius: BorderRadius.circular(10),
          ),
          errorBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Color(0xFFFF7777)),
            borderRadius: BorderRadius.circular(10),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Color(0xFFFF9A9A), width: 1.6),
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        datePickerTheme: DatePickerThemeData(
          backgroundColor: const Color(0xFF202D43),
          surfaceTintColor: const Color(0xFF202D43),
          headerBackgroundColor: const Color(0xFF111D31),
          headerForegroundColor: parchment,
          weekdayStyle: const TextStyle(color: Color(0xFFD8E0EC)),
          dayStyle: const TextStyle(color: parchment),
          yearStyle: const TextStyle(color: parchment),
          dayForegroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected) ? ink : parchment),
          dayBackgroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected) ? gold : Colors.transparent),
          todayForegroundColor: WidgetStateProperty.all(gold),
          todayBackgroundColor: WidgetStateProperty.all(Colors.transparent),
          cancelButtonStyle: TextButton.styleFrom(foregroundColor: gold),
          confirmButtonStyle: TextButton.styleFrom(foregroundColor: gold),
        ),
      ),
      home: HomeScreen(runtime: runtime, licenseService: licenseService),
    );
  }
}
