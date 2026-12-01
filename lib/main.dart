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
      ),
      home: HomeScreen(runtime: runtime, licenseService: licenseService),
    );
  }
}
