import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'infrastructure/ephemeris/ephemeris_runtime.dart';
import 'services/ephemeris_download_service.dart';
import 'screens/profiles_screen.dart';
import 'screens/settings_screen.dart';
import 'widgets/radix_preview.dart';
import 'widgets/cosmic_background.dart';
import 'services/tsl1_license_service.dart';
import 'screens/license_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final runtime = EphemerisRuntime(downloads: EphemerisDownloadService());
  final licenseService = Tsl1LicenseService();
  await Future.wait([runtime.restore(), licenseService.restore()]);
  runApp(AstraliumApp(runtime: runtime, licenseService: licenseService));
}

class AstraliumApp extends StatelessWidget {
  AstraliumApp({super.key, EphemerisRuntime? runtime, Tsl1LicenseService? licenseService})
      : runtime = runtime ?? EphemerisRuntime(downloads: EphemerisDownloadService()),
        licenseService = licenseService ?? Tsl1LicenseService();

  final EphemerisRuntime runtime;
  final Tsl1LicenseService licenseService;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF17263D);
    const parchment = Color(0xFFF4EBDD);
    const gold = Color(0xFFB18A4A);

    return MaterialApp(
      title: 'ASTRALIUM',
      locale: const Locale('de', 'DE'),
      supportedLocales: const [Locale('de', 'DE')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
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
        scaffoldBackgroundColor: parchment,
        colorScheme: ColorScheme.fromSeed(
          seedColor: ink,
          brightness: Brightness.light,
          primary: ink,
          secondary: gold,
          surface: const Color(0xFFFBF7EF),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: ink,
          foregroundColor: parchment,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFFFBF7EF),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFDCCBAE)),
          ),
        ),
      ),
      home: HomeScreen(runtime: runtime, licenseService: licenseService),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.runtime, required this.licenseService});

  final EphemerisRuntime runtime;
  final Tsl1LicenseService licenseService;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ASTRALIUM',
          style: TextStyle(
            letterSpacing: 3.2,
            fontWeight: FontWeight.w600,
            fontSize: 17,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Einstellungen',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => SettingsScreen(runtime: runtime, licenseService: licenseService)),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
          IconButton(
            tooltip: 'Profile',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ProfilesScreen(runtime: runtime)),
            ),
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
      body: CosmicBackground(
        child: SafeArea(
          child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: [
            _WelcomeHeader(),
            SizedBox(height: 22),
            _BirthChartCard(runtime: runtime),
            SizedBox(height: 16),
            _SectionHeading(title: 'DEIN UNIVERSUM'),
            SizedBox(height: 10),
            _FeatureTile(
              icon: Icons.public,
              title: 'Geburtshoroskop',
              subtitle: 'Radix, Häuser, Planeten und Aspekte',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ProfilesScreen(runtime: runtime)),
              ),
            ),
            _FeatureTile(
              icon: Icons.favorite_outline,
              title: 'Partnerschaft',
              subtitle: 'Synastrie und Composit-Horoskop',
            ),
            _FeatureTile(
              icon: Icons.auto_awesome,
              title: 'Aktuelle Transite',
              subtitle: 'Die astrologischen Zeitqualitäten',
            ),
            _FeatureTile(
              icon: Icons.menu_book_outlined,
              title: 'Dein persönlicher Bericht',
              subtitle: 'Ausführliche Deutungen und PDF-Ausgabe',
            ),
            SizedBox(height: 18),
            Center(
              child: Text(
                'WISSEN • SYMBOLIK • SELBSTERKENNTNIS',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF82745F),
                  letterSpacing: 1.4,
                  fontSize: 10,
                ),
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Die Sprache der Sterne',
          style: TextStyle(
            color: Color(0xFFFFF3D9),
            fontSize: 27,
            fontWeight: FontWeight.w700,
            shadows: [
              Shadow(color: Color(0xCC050D1B), blurRadius: 12, offset: Offset(0, 2)),
              Shadow(color: Color(0x887A6A9D), blurRadius: 20),
            ],
          ),
        ),
        SizedBox(height: 6),
        Text(
          'Entdecke dein persönliches Himmelsbild.',
          style: TextStyle(
            color: Color(0xFFE0E8F5),
            fontSize: 15,
            shadows: [Shadow(color: Color(0xDD050D1B), blurRadius: 8)],
          ),
        ),
      ],
    );
  }
}

class _BirthChartCard extends StatelessWidget {
  const _BirthChartCard({required this.runtime});

  final EphemerisRuntime runtime;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF182943).withOpacity(0.94),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: const Color(0xFFC6A66C).withOpacity(0.58)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ProfilesScreen(runtime: runtime)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
          children: [
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF0B172B),
                border: Border.all(color: const Color(0xFFD1B477), width: 2),
              ),
              child: const Center(
                child: RadixPreview(size: 96),
              ),
            ),
            const SizedBox(width: 18),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dein Geburtshoroskop',
                    style: TextStyle(
                      color: Color(0xFFF4EBDD),
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 7),
                  Text(
                    'Lege dein Geburtsprofil an und entdecke dein persönliches Radix.',
                    style: TextStyle(
                      color: Color(0xFFC0C9D8),
                      height: 1.4,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'PROFIL ANLEGEN  →',
                    style: TextStyle(
                      color: Color(0xFFD7B879),
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: Color(0xFFD7B879),
        fontWeight: FontWeight.bold,
        letterSpacing: 2,
        fontSize: 11,
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF172943).withOpacity(0.92),
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: const Color(0xFF8192AD).withOpacity(0.24)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF2A3B58),
          foregroundColor: const Color(0xFFD7B879),
          child: Icon(icon),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Color(0xFF17263D),
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: Color(0xFFC0C9D8)),
        ),
        trailing: const Icon(
          Icons.chevron_right,
          color: Color(0xFFD7B879),
        ),
        onTap: onTap,
      ),
    );
  }
}

