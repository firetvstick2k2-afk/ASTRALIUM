import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../infrastructure/ephemeris/ephemeris_runtime.dart';
import '../services/tsl1_license_service.dart';
import '../screens/profiles_screen.dart';
import '../screens/animal_companions_screen.dart' as animal;
import '../screens/settings_screen.dart';
import '../widgets/cosmic_background.dart';

final RouteObserver<PageRoute<dynamic>> astraliumRouteObserver = RouteObserver<PageRoute<dynamic>>();

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.runtime,
    required this.licenseService,
  });

  final EphemerisRuntime runtime;
  final Tsl1LicenseService licenseService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with RouteAware {
  static const _nameKey = 'astralium.home.first_name';
  static const _addressKey = 'astralium.home.address_form';
  static const _lastGreetingKey = 'astralium.home.last_greeting';

  String? _firstName;
  String _addressForm = 'neutral';
  int _greetingIndex = 0;
  bool _loading = true;
  int _wisdomVisit = 0;
  PageRoute<dynamic>? _observedRoute;

  static const _greetings = <_Greeting>[
    _Greeting('Sternenwanderin ✨', 'Sternenwanderer ✨', 'Der Mond bewahrt die Geheimnisse der Nacht – und die Sterne laden dich ein, deine eigene Geschichte zu entdecken.'),
    _Greeting('Seelenleserin ✨', 'Seelenleser ✨', 'Manchmal findest du die wichtigste Antwort nicht am Himmel, sondern in dir selbst.'),
    _Greeting('Himmelsdeuterin ✨', 'Himmelsdeuter ✨', 'Jeder neue Tag öffnet ein kleines Fenster zu neuen Möglichkeiten.'),
    _Greeting('Hüterin der Sterne ✨', 'Hüter der Sterne ✨', 'Auch in stillen Nächten leuchten Wege, die du gestern noch nicht sehen konntest.'),
    _Greeting('Sternensucherin ✨', 'Sternensucher ✨', 'Deine Geschichte ist einzigartig – und jeder Abschnitt darf neu beginnen.'),
    _Greeting('Kosmische Reisende ✨', 'Kosmischer Reisender ✨', 'Die Sterne geben keine fertigen Antworten – sie laden dich ein, Fragen neu zu betrachten.'),
  ];

  @override
  void initState() {
    super.initState();
    _loadWelcome();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic> && route != _observedRoute) {
      if (_observedRoute != null) astraliumRouteObserver.unsubscribe(this);
      _observedRoute = route;
      astraliumRouteObserver.subscribe(this, route);
    }
  }

  @override
  void didPopNext() {
    if (mounted) setState(() => _wisdomVisit++);
  }

  @override
  void dispose() {
    astraliumRouteObserver.unsubscribe(this);
    super.dispose();
  }

  Future<void> _loadWelcome() async {
    final prefs = await SharedPreferences.getInstance();
    var name = prefs.getString(_nameKey)?.trim();
    var form = prefs.getString(_addressKey) ?? 'neutral';
    var last = prefs.getInt(_lastGreetingKey) ?? -1;

    if (name == null || name.isEmpty) {
      final result = await _askForName();
      if (!mounted) return;
      if (result != null) {
        name = result.$1;
        form = result.$2;
        await prefs.setString(_nameKey, name);
        await prefs.setString(_addressKey, form);
      }
    }

    final eligible = List<int>.generate(_greetings.length, (index) => index)
        .where((index) => index != last)
        .toList();
    final selected = eligible[math.Random().nextInt(eligible.length)];
    await prefs.setInt(_lastGreetingKey, selected);

    if (!mounted) return;
    setState(() {
      _firstName = name;
      _addressForm = form;
      _greetingIndex = selected;
      _loading = false;
    });
  }

  Future<(String, String)?> _askForName() async {
    final nameController = TextEditingController();
    var form = 'neutral';
    final result = await showDialog<(String, String)>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF17263D),
          title: const Text('Willkommen bei ASTRALIUM',
              style: TextStyle(color: Color(0xFFF2E7D2))),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Wie dürfen wir dich nennen?',
                style: TextStyle(color: Color(0xFFE5C98F), fontSize: 17),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameController,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Dein Vorname',
                  labelStyle: TextStyle(color: Color(0xFFC0C9D8)),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFFB18A4A)),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: form,
                dropdownColor: const Color(0xFF243650),
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Welche Anrede passt zu dir?',
                  labelStyle: TextStyle(color: Color(0xFFC0C9D8)),
                ),
                items: const [
                  DropdownMenuItem(value: 'feminine', child: Text('Weibliche Titel')),
                  DropdownMenuItem(value: 'masculine', child: Text('Männliche Titel')),
                  DropdownMenuItem(value: 'neutral', child: Text('Neutrale Titel')),
                ],
                onChanged: (value) => setDialogState(() => form = value ?? 'neutral'),
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();
                if (name.isNotEmpty) Navigator.of(dialogContext).pop((name, form));
              },
              child: const Text('Weiter'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    return result;
  }

  String get _greetingPrefix {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Guten Morgen';
    if (hour < 18) return 'Guten Tag';
    if (hour < 22) return 'Guten Abend';
    return 'Gute Nacht';
  }

  _Greeting get _currentGreeting {
    final greeting = _greetings[_greetingIndex];
    final title = switch (_addressForm) {
      'feminine' => greeting.feminineTitle,
      'masculine' => greeting.masculineTitle,
      _ => 'Sternenwesen ✨',
    };
    return _Greeting(title, title, greeting.quote);
  }

  Future<void> _editWelcome() async {
    final prefs = await SharedPreferences.getInstance();
    final result = await _askForName();
    if (result == null) return;
    await prefs.setString(_nameKey, result.$1);
    await prefs.setString(_addressKey, result.$2);
    if (!mounted) return;
    setState(() {
      _firstName = result.$1;
      _addressForm = result.$2;
    });
  }

  void _openProfiles() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProfilesScreen(runtime: widget.runtime)),
    );
  }

  void _openAnimalProfileCreate() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => animal.AnimalCompanionsScreen(
          runtime: widget.runtime,
          openCreateOnStart: true,
        ),
      ),
    );
  }

  void _openAnimalHoroscope() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => animal.AnimalCompanionsScreen(runtime: widget.runtime),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          runtime: widget.runtime,
          licenseService: widget.licenseService,
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final greeting = _currentGreeting;
    return Scaffold(
      backgroundColor: const Color(0xFF0B1424),
      drawer: _AstraliumDrawer(
        onProfiles: _openProfiles,
        onAnimalProfileCreate: _openAnimalProfileCreate,
        onBirthChart: _openProfiles,
        onAnimalHoroscope: _openAnimalHoroscope,
        onSettings: _openSettings,
        onEditWelcome: _editWelcome,
      ),
      body: CosmicBackground(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFFE5C98F)))
              : CustomScrollView(
                  slivers: [
                    SliverAppBar(
                      backgroundColor: Colors.transparent,
                      foregroundColor: const Color(0xFFE5C98F),
                      elevation: 0,
                      pinned: false,
                      title: const Text(
                        'ASTRALIUM',
                        style: TextStyle(
                          color: Color(0xFFE5C98F),
                          letterSpacing: 3.2,
                          fontWeight: FontWeight.w600,
                          fontSize: 17,
                        ),
                      ),
                      centerTitle: true,
                      actions: const [SizedBox(width: 12)],
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          _WelcomePanel(
                            prefix: _greetingPrefix,
                            name: _firstName ?? '',
                            title: greeting.feminineTitle,
                            quote: greeting.quote,
                          ),
                          const SizedBox(height: 28),
                          const Text(
                            'DEIN WEG DURCH DIE STERNENWELT',
                            style: TextStyle(
                              color: Color(0xFFE5C98F),
                              letterSpacing: 1.8,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 14),
                          _AstrologyWisdomCard(
                            key: ValueKey(_wisdomVisit),
                            initialIndex: _wisdomVisit,
                          ),
                          const SizedBox(height: 22),
                          const Center(
                            child: Text(
                              'WISSEN  •  SYMBOLIK  •  SELBSTERKENNTNIS',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFFB9A77F),
                                letterSpacing: 1.2,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _AstrologyWisdomCard extends StatefulWidget {
  const _AstrologyWisdomCard({super.key, required this.initialIndex});

  final int initialIndex;

  @override
  State<_AstrologyWisdomCard> createState() => _AstrologyWisdomCardState();
}

class _AstrologyWisdomCardState extends State<_AstrologyWisdomCard> {
  static const _facts = <(String, String)>[
    ('Lilith – der Schwarze Mond',
      'In der astrologischen Symbolik steht Lilith oft für Eigenständigkeit, Grenzen und jene Seiten, die nicht angepasst oder versteckt werden möchten.'),
    ('Chiron – die verwundete Heilerin',
      'Chiron beschreibt astrologisch eine empfindsame Stelle: ein Thema, an dem Verletzlichkeit wachsen und mit der Zeit Verständnis für andere entstehen kann.'),
    ('Der aufsteigende Mondknoten',
      'Er wird häufig als Symbol für Entwicklung und neue Erfahrungen gelesen – als Einladung, vertraute Muster zu verlassen und Neues zu erproben.'),
    ('Der absteigende Mondknoten',
      'Er steht in der Deutung für vertraute Fähigkeiten und Gewohnheiten. Sie können Halt geben, sollten aber nicht jede neue Möglichkeit begrenzen.'),
    ('Der Aszendent',
      'Der Aszendent beschreibt die Art, wie wir einer neuen Situation begegnen und wie wir spontan auf unsere Umwelt zugehen.'),
    ('Das vierte Haus',
      'Dieses Haus wird mit Wurzeln, Herkunft, Familie und dem inneren Gefühl von Zuhause verbunden – also mit dem, was uns Halt geben kann.'),
    ('Das siebte Haus',
      'Das siebte Haus richtet den Blick auf Begegnungen, Partnerschaften und darauf, was wir in engen Beziehungen suchen und lernen.'),
    ('Saturn',
      'Saturn symbolisiert Grenzen, Verantwortung und Reifung. Seine Themen entwickeln sich oft durch Geduld, Übung und bewusste Entscheidungen.'),
    ('Venus',
      'Venus steht in der astrologischen Symbolsprache für Zuneigung, Werte, Genuss und die Art, wie wir Nähe und Harmonie gestalten.'),
    ('Mars',
      'Mars beschreibt Tatkraft, Mut und Durchsetzung. Er zeigt symbolisch, wie wir Initiative ergreifen und mit Widerständen umgehen.'),
    ('Die Mondphasen',
      'Der Mondzyklus wird oft als Bild für Wandel gelesen: vom Beginn eines Vorhabens über Wachstum und Höhepunkt bis zum Loslassen.'),
    ('Aspekte',
      'Aspekte bezeichnen die Winkelbeziehungen zwischen Planeten. In der Deutung zeigen sie, welche Kräfte leichter zusammenwirken oder Spannung erzeugen können.'),
    ('Rückläufige Planeten',
      'Rückläufigkeit ist eine scheinbare Bewegung aus Sicht der Erde. Astrologisch wird sie oft als Anlass verstanden, Themen zu überprüfen und nach innen zu wenden.'),
    ('Das zehnte Haus',
      'Das zehnte Haus wird mit Berufung, öffentlicher Rolle und dem verbunden, wofür wir Verantwortung übernehmen oder sichtbar werden möchten.'),
    ('Elemente: Feuer, Erde, Luft und Wasser',
      'Die vier Elemente bündeln unterschiedliche Qualitäten: Begeisterung, Beständigkeit, Austausch und Gefühl. Ihr Zusammenspiel prägt die astrologische Symbolik.'),
    ('Die Sonne',
      'Die Sonne steht im Geburtshoroskop symbolisch für Identität, Lebenskraft und die Entwicklung eines eigenen Ausdrucks.'),
    ('Der Mond',
      'Der Mond wird mit Gefühlen, Bedürfnissen, Gewohnheiten und dem verbunden, was uns emotional Sicherheit vermittelt.'),
    ('Jupiter',
      'Jupiter symbolisiert Wachstum, Zuversicht, Sinnsuche und den Wunsch, den eigenen Horizont zu erweitern.'),
  ];

  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex % _facts.length;
  }

  void _next() => setState(() => _index = (_index + 1) % _facts.length);

  @override
  Widget build(BuildContext context) {
    final fact = _facts[_index];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF17263D).withOpacity(.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFB99D68).withOpacity(.58)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.auto_awesome, color: Color(0xFFE5C98F), size: 20),
              SizedBox(width: 9),
              Text('WUSSTEST DU?!',
                style: TextStyle(color: Color(0xFFE5C98F), letterSpacing: 1.8,
                  fontSize: 13, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 13),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: Column(
              key: ValueKey(_index),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(fact.$1, style: const TextStyle(color: Color(0xFFF2E7D2),
                  fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(fact.$2, style: const TextStyle(color: Color(0xFFD5DCE8),
                  fontSize: 14, height: 1.5)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _next,
              icon: const Icon(Icons.autorenew, size: 17),
              label: const Text('Nächstes Wissen'),
              style: TextButton.styleFrom(foregroundColor: const Color(0xFFE5C98F)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Greeting {
  const _Greeting(this.feminineTitle, this.masculineTitle, this.quote);
  final String feminineTitle;
  final String masculineTitle;
  final String quote;
}

class _WelcomePanel extends StatelessWidget {
  const _WelcomePanel({
    required this.prefix,
    required this.name,
    required this.title,
    required this.quote,
  });

  final String prefix;
  final String name;
  final String title;
  final String quote;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 154,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFB99D68).withOpacity(.65)),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF292447), Color(0xFF172B4A), Color(0xFF101A30)],
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: 18,
                child: Icon(Icons.nightlight_round, size: 88, color: Color(0xFFFFE9B7)),
              ),
              Positioned(
                bottom: 17,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.auto_awesome, color: Color(0xFFD8C5ED), size: 17),
                    SizedBox(width: 8),
                    Text('DEIN PERSÖNLICHER STERNENHIMMEL',
                        style: TextStyle(color: Color(0xFFE6D7F2), letterSpacing: 1.1, fontSize: 10)),
                    SizedBox(width: 8),
                    Icon(Icons.auto_awesome, color: Color(0xFFD8C5ED), size: 17),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          '$prefix, $name',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFF1E7FA),
            fontSize: 27,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFE5C98F),
            fontSize: 23,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          '„$quote“',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFD8D3E2),
            fontSize: 17,
            height: 1.5,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }
}

class _AstraliumDrawer extends StatelessWidget {
  const _AstraliumDrawer({
    required this.onProfiles,
    required this.onAnimalProfileCreate,
    required this.onBirthChart,
    required this.onAnimalHoroscope,
    required this.onSettings,
    required this.onEditWelcome,
  });

  final VoidCallback onProfiles;
  final VoidCallback onAnimalProfileCreate;
  final VoidCallback onBirthChart;
  final VoidCallback onAnimalHoroscope;
  final VoidCallback onSettings;
  final VoidCallback onEditWelcome;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFF101A2D),
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1E3150), Color(0xFF111B30)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.auto_awesome, color: Color(0xFFE5C98F), size: 34),
                  SizedBox(height: 12),
                  Text('ASTRALIUM',
                      style: TextStyle(color: Color(0xFFE5C98F), letterSpacing: 2.5, fontSize: 18)),
                  Text('Dein Weg durch die Sternenwelt',
                      style: TextStyle(color: Color(0xFFC0C9D8), fontSize: 12)),
                ],
              ),
            ),
            ExpansionTile(
              leading: const Icon(Icons.person_add_alt_1, color: Color(0xFFE5C98F)),
              title: const Text('Profile anlegen', style: TextStyle(color: Color(0xFFF2E7D2))),
              iconColor: const Color(0xFFE5C98F),
              collapsedIconColor: const Color(0xFFC0C9D8),
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.only(left: 72, right: 16),
                  leading: const Icon(Icons.person_add_alt_1, color: Color(0xFFD8BD83), size: 20),
                  title: const Text('Menschenprofil anlegen',
                      style: TextStyle(color: Color(0xFFE5E0D6))),
                  onTap: () {
                    Navigator.pop(context);
                    onProfiles();
                  },
                ),
                ListTile(
                  contentPadding: const EdgeInsets.only(left: 72, right: 16),
                  leading: const Icon(Icons.pets, color: Color(0xFFD8BD83), size: 20),
                  title: const Text('Tierprofil anlegen',
                      style: TextStyle(color: Color(0xFFE5E0D6))),
                  onTap: () {
                    Navigator.pop(context);
                    onAnimalProfileCreate();
                  },
                ),
              ],
            ),
            ExpansionTile(
              leading: const Icon(Icons.auto_awesome, color: Color(0xFFE5C98F)),
              title: const Text('Horoskope', style: TextStyle(color: Color(0xFFF2E7D2))),
              iconColor: const Color(0xFFE5C98F),
              collapsedIconColor: const Color(0xFFC0C9D8),
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.only(left: 72, right: 16),
                  leading: const Icon(Icons.public, color: Color(0xFFD8BD83), size: 20),
                  title: const Text('Geburtshoroskop',
                      style: TextStyle(color: Color(0xFFE5E0D6))),
                  onTap: () {
                    Navigator.pop(context);
                    onBirthChart();
                  },
                ),
                ListTile(
                  contentPadding: const EdgeInsets.only(left: 72, right: 16),
                  leading: const Icon(Icons.pets, color: Color(0xFFD8BD83), size: 20),
                  title: const Text('Mensch-Tier-Horoskop',
                      style: TextStyle(color: Color(0xFFE5E0D6))),
                  onTap: () {
                    Navigator.pop(context);
                    onAnimalHoroscope();
                  },
                ),
              ],
            ),
            const Divider(color: Color(0xFF3B4960), height: 24),
            ListTile(
              leading: const Icon(Icons.tune, color: Color(0xFFE5C98F)),
              title: const Text('Einstellungen', style: TextStyle(color: Color(0xFFF2E7D2))),
              onTap: () {
                Navigator.pop(context);
                onSettings();
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: Color(0xFFE5C98F)),
              title: const Text('Begrüßung & Anrede', style: TextStyle(color: Color(0xFFF2E7D2))),
              onTap: () {
                Navigator.pop(context);
                onEditWelcome();
              },
            ),
          ],
        ),
      ),
    );
  }
}

