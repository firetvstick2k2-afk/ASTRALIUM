import 'package:flutter/material.dart';

import '../application/use_cases/companion_reading.dart';
import '../infrastructure/ephemeris/ephemeris_runtime.dart';
import '../infrastructure/location/open_meteo_birth_place_geocoder.dart';
import '../widgets/companion_inputs.dart';
import '../models/animal_companion.dart';
import '../models/birth_profile.dart';
import '../services/animal_companion_store.dart';
import '../services/profile_store.dart';
import '../widgets/cosmic_background.dart';
import 'profiles_screen.dart';

class AnimalCompanionsScreen extends StatefulWidget {
  const AnimalCompanionsScreen({
    super.key,
    required this.runtime,
    this.openCreateOnStart = false,
  });

  final EphemerisRuntime runtime;
  final bool openCreateOnStart;

  @override
  State<AnimalCompanionsScreen> createState() => _AnimalCompanionsScreenState();
}

class _AnimalCompanionsScreenState extends State<AnimalCompanionsScreen> {
  final _animals = AnimalCompanionStore();
  final _people = ProfileStore();
  List<AnimalCompanion> _companions = [];
  List<BirthProfile> _profiles = [];
  bool _loading = true;
  bool _autoCreateHandled = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final values = await Future.wait([_animals.load(), _people.loadProfiles()]);
    if (!mounted) return;
    setState(() {
      _companions = values[0] as List<AnimalCompanion>;
      _profiles = values[1] as List<BirthProfile>;
      _loading = false;
    });
    if (widget.openCreateOnStart && !_autoCreateHandled) {
      _autoCreateHandled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _addCompanion();
      });
    }
  }

  Future<void> _openPeople() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfilesScreen(runtime: widget.runtime),
      ),
    );
    await _load();
  }

  Future<void> _addCompanion() async {
    if (_profiles.isEmpty) {
      final openProfiles = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Zuerst ein Menschenprofil'),
          content: const Text(
            'Für euer gemeinsames Horoskop benötigen wir zuerst ein Geburtsprofil des Menschen. '
            'Du kannst es jetzt anlegen und danach hier dein Tier hinzufügen.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Später'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Profil anlegen'),
            ),
          ],
        ),
      );
      if (openProfiles == true) await _openPeople();
      return;
    }

    final companion = await showDialog<AnimalCompanion>(
      context: context,
      builder: (_) => _AnimalCompanionDialog(profiles: _profiles),
    );
    if (companion == null) return;
    final updated = [..._companions, companion];
    await _animals.save(updated);
    if (!mounted) return;
    setState(() => _companions = updated);
  }

  Future<void> _delete(AnimalCompanion companion) async {
    final updated = _companions.where((item) => item.id != companion.id).toList();
    await _animals.save(updated);
    if (mounted) setState(() => _companions = updated);
  }

  String _date(DateTime? value) {
    if (value == null) return 'Nicht angegeben';
    return '${value.day.toString().padLeft(2, '0')}.${value.month.toString().padLeft(2, '0')}.${value.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mensch-Tier-Horoskop')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading ? null : _addCompanion,
        icon: const Icon(Icons.pets),
        label: const Text('Tier hinzufügen'),
      ),
      body: CosmicBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _companions.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.pets, size: 58, color: Color(0xFFE5C98F)),
                          const SizedBox(height: 18),
                          const Text(
                            'Zwei Lebenswege. Eine gemeinsame Geschichte.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFFF2E7D2),
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Lege dein Tier an und erzähle uns von seinem Wesen und eurem gemeinsamen Anfang. '
                            'Aus diesen Angaben entsteht Schritt für Schritt euer persönliches Mensch-Tier-Horoskop.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFFC0C9D8), height: 1.5),
                          ),
                          const SizedBox(height: 22),
                          FilledButton.icon(
                            onPressed: _addCompanion,
                            icon: const Icon(Icons.add),
                            label: const Text('Unser erstes Tier anlegen'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 100),
                    itemCount: _companions.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final animal = _companions[index];
                      final human = _profiles.where((p) => p.id == animal.humanProfileId);
                      final humanName = human.isEmpty ? 'Menschenprofil nicht gefunden' : human.first.name;
                      return Card(
                        child: ListTile(
                          onTap: human.isEmpty ? null : () {
                            final reading = CompanionReading.create(
                              human.first, animal, widget.runtime.activeEngine,
                            );
                            Navigator.of(context).push(MaterialPageRoute<void>(
                              builder: (_) => _ReadingPage(
                                title: '$humanName & ${animal.name}',
                                reading: reading,
                              ),
                            ));
                          },
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFF293B55),
                            foregroundColor: Color(0xFFE5C98F),
                            child: Icon(Icons.pets),
                          ),
                          title: Text(animal.name, style: const TextStyle(color: Color(0xFFF2E7D2))),
                          subtitle: Text(
                            '${animal.genderedLabel} · mit ${humanName}\n'
                            'Geburt: ${_date(animal.birthDate)} · Gemeinsamer Anfang: ${_date(animal.sharedStartDate)}'
                            '${human.isEmpty ? '' : '\nEure Geschichte lesen  →'}',
                            style: const TextStyle(color: Color(0xFFC0C9D8), height: 1.4),
                          ),
                          isThreeLine: true,
                          trailing: IconButton(
                            tooltip: 'Tierprofil löschen',
                            onPressed: () => _delete(animal),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

class _AnimalCompanionDialog extends StatefulWidget {
  const _AnimalCompanionDialog({required this.profiles});

  final List<BirthProfile> profiles;

  @override
  State<_AnimalCompanionDialog> createState() => _AnimalCompanionDialogState();
}

class _AnimalCompanionDialogState extends State<_AnimalCompanionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _species = TextEditingController(text: 'Katze');
  final _birthTime = TextEditingController();
  final _birthPlace = TextEditingController();
  final _birthCountry = TextEditingController();
  final _startPlace = TextEditingController();
  final _character = TextEditingController();
  final _geocoder = OpenMeteoBirthPlaceGeocoder();
  final _birthDate = TextEditingController();
  final _startDate = TextEditingController();
  final _story = TextEditingController();

  late String _humanId;
  AnimalSex _sex = AnimalSex.unknown;
  AnimalDateAccuracy _birthAccuracy = AnimalDateAccuracy.unknown;
  SharedStartType _startType = SharedStartType.firstMet;

  @override
  void initState() {
    super.initState();
    _humanId = widget.profiles.first.id;
  }

  @override
  void dispose() {
    for (final controller in [
      _name, _species, _birthTime, _birthPlace, _birthCountry, _startPlace,
      _character, _birthDate, _startDate, _story,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<DateTime?> _pickDate(DateTime? current, String help) async {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: current ?? DateTime(now.year - 5, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: help,
    );
  }

  String _formatDate(DateTime? date) => date == null
      ? 'Nicht angegeben'
      : '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (_birthAccuracy == AnimalDateAccuracy.unknown) _birthDate.clear();
    final time = _birthTime.text.trim();
    Navigator.of(context).pop(AnimalCompanion(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      humanProfileId: _humanId,
      name: _name.text.trim(),
      species: _species.text.trim(),
      sex: _sex,
      birthDate: GermanDateFormatter.parse(_birthDate.text),
      birthDateAccuracy: _birthAccuracy,
      birthTime: time.isEmpty ? null : time,
      birthPlace: _birthPlace.text.trim().isEmpty ? null : _birthPlace.text.trim(),
      birthCountry: _birthCountry.text.trim().isEmpty ? null : _birthCountry.text.trim(),
      sharedStartDate: GermanDateFormatter.parse(_startDate.text),
      sharedStartType: _startType,
      sharedStartPlace: _startPlace.text.trim().isEmpty ? null : _startPlace.text.trim(),
      characterDescription: _character.text.trim(),
      relationshipStory: _story.text.trim(),
    ));
  }

  InputDecoration _decoration(String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: Color(0xFFE5C98F)),
      );

  Widget _question(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            text,
            style: const TextStyle(
              color: Color(0xFFE5C98F),
              fontSize: 14,
              height: 1.35,
            ),
          ),
        ),
      );

  Widget _dateField(String title, TextEditingController controller) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 12),
      _question(title),
      TextFormField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [GermanDateFormatter()],
        decoration: InputDecoration(
          hintText: 'TT.MM.JJJJ',
          suffixIcon: IconButton(
            tooltip: 'Kalender öffnen',
            icon: const Icon(Icons.calendar_month),
            onPressed: () async {
              final date = await _pickDate(GermanDateFormatter.parse(controller.text), title);
              if (mounted && date != null) controller.text = _formatDate(date);
            },
          ),
        ),
        validator: (value) {
          if (controller == _startDate && (value ?? '').isEmpty) return null;
          return GermanDateFormatter.parse(value ?? '') == null
              ? 'Bitte ein gültiges Datum ab 1900 bis heute eingeben.'
              : null;
        },
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ein neues Tierprofil'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _question('Zu welchem Menschen gehört dieses Profil?'),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _humanId,
                  decoration: const InputDecoration(),
                  items: widget.profiles.map((profile) => DropdownMenuItem(
                    value: profile.id,
                    child: Text(profile.name, overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: (value) => setState(() => _humanId = value ?? _humanId),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  decoration: _decoration('Name deines Tieres', hint: 'z. B. Gismo'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Bitte den Namen deines Tieres eingeben'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _species,
                  decoration: _decoration('Tierart', hint: 'z. B. Katze, Hund, Pferd'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Bitte die Tierart eingeben'
                      : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<AnimalSex>(
                  isExpanded: true,
                  value: _sex,
                  decoration: _decoration('Geschlecht'),
                  items: const [
                    DropdownMenuItem(value: AnimalSex.male, child: Text('Männlich – er / Kater')),
                    DropdownMenuItem(value: AnimalSex.female, child: Text('Weiblich – sie / Katze')),
                    DropdownMenuItem(value: AnimalSex.unknown, child: Text('Nicht bekannt / offen')),
                  ],
                  onChanged: (value) => setState(() => _sex = value ?? AnimalSex.unknown),
                ),
                const SizedBox(height: 18),
                const _FormSectionTitle('Geburtsdaten deines Tieres'),
                _question('Wie genau ist das Geburtsdatum bekannt?'),
                DropdownButtonFormField<AnimalDateAccuracy>(
                  isExpanded: true,
                  value: _birthAccuracy,
                  decoration: const InputDecoration(),
                  items: const [
                    DropdownMenuItem(value: AnimalDateAccuracy.exact, child: Text('Genau bekannt')),
                    DropdownMenuItem(value: AnimalDateAccuracy.approximate, child: Text('Ungefähr / geschätzt')),
                    DropdownMenuItem(value: AnimalDateAccuracy.unknown, child: Text('Unbekannt')),
                  ],
                  onChanged: (value) => setState(() {
                    _birthAccuracy = value ?? AnimalDateAccuracy.unknown;
                    if (_birthAccuracy == AnimalDateAccuracy.unknown) _birthDate.clear();
                  }),
                ),
                if (_birthAccuracy != AnimalDateAccuracy.unknown)
                  _dateField('Geburtsdatum', _birthDate),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _birthTime,
                  decoration: _decoration('Geburtszeit (optional)', hint: 'HH:MM'),
                  keyboardType: TextInputType.datetime,
                  validator: (value) {
                    final time = value?.trim() ?? '';
                    if (time.isEmpty) return null;
                    final valid = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');
                    return valid.hasMatch(time)
                        ? null
                        : 'Bitte eine gültige Uhrzeit im Format HH:MM eingeben';
                  },
                ),
                const SizedBox(height: 8),
                CompanionPlaceField(
                  geocoder: _geocoder,
                  controller: _birthPlace,
                  country: _birthCountry,
                  label: 'Geburtsort (optional)',
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _birthCountry,
                  decoration: _decoration('Geburtsland (optional)'),
                ),
                const SizedBox(height: 18),
                const _FormSectionTitle('Euer gemeinsamer Anfang'),
                const Text(
                  'Das Datum eures Einzugs, der Adoption, Übergabe oder ersten Begegnung ist eine eigene Ebene – kein Ersatz für das Geburtsdatum.',
                  style: TextStyle(color: Color(0xFFC0C9D8), height: 1.4, fontSize: 12),
                ),
                _dateField('Datum eures gemeinsamen Anfangs (optional)', _startDate),
                const SizedBox(height: 14),
                DropdownButtonFormField<SharedStartType>(
                  isExpanded: true,
                  value: _startType,
                  decoration: _decoration('Was war dieser Moment?'),
                  items: const [
                    DropdownMenuItem(value: SharedStartType.firstMet, child: Text('Erste Begegnung')),
                    DropdownMenuItem(value: SharedStartType.movedIn, child: Text('Einzug bei mir')),
                    DropdownMenuItem(value: SharedStartType.adopted, child: Text('Adoption')),
                    DropdownMenuItem(value: SharedStartType.transferred, child: Text('Übernahme / Übergabe')),
                    DropdownMenuItem(value: SharedStartType.other, child: Text('Anderer gemeinsamer Anfang')),
                  ],
                  onChanged: (value) => setState(() => _startType = value ?? SharedStartType.firstMet),
                ),
                const SizedBox(height: 8),
                CompanionPlaceField(
                  geocoder: _geocoder,
                  controller: _startPlace,
                  label: 'Ort eures gemeinsamen Anfangs (optional)',
                ),
                const SizedBox(height: 18),
                const _FormSectionTitle('Was macht euch aus?'),
                TextFormField(
                  controller: _character,
                  decoration: _decoration('Wie ist dein Tier?', hint: 'Sein / ihr Wesen, Eigenheiten, Vorlieben …'),
                  minLines: 2,
                  maxLines: 4,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _story,
                  decoration: _decoration('Was ist eure Geschichte?', hint: 'Was macht eure Verbindung so besonders?'),
                  minLines: 2,
                  maxLines: 4,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Abbrechen')),
        FilledButton.icon(
          onPressed: _save,
          icon: const Icon(Icons.favorite_border),
          label: const Text('Tierprofil speichern'),
        ),
      ],
    );
  }
}

class _FormSectionTitle extends StatelessWidget {
  const _FormSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            title.toUpperCase(),
            style: const TextStyle(
              color: Color(0xFFE5C98F),
              letterSpacing: 1.2,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
}

class _ReadingPage extends StatelessWidget {
  const _ReadingPage({required this.title, required this.reading});

  final String title;
  final Future<CompanionReading> reading;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mensch-Tier-Horoskop')),
    body: CosmicBackground(
      child: FutureBuilder<CompanionReading>(
        future: reading,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Die Lesung konnte nicht geöffnet werden.'));
          }
          final result = snapshot.data;
          if (result == null) return const Center(child: CircularProgressIndicator());
          return SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 30, 22, 48),
                  children: [
                    const Icon(Icons.pets, color: Color(0xFFE5C98F), size: 32),
                    const SizedBox(height: 12),
                    Text(title, textAlign: TextAlign.center, style: const TextStyle(
                      color: Color(0xFFF2E7D2), fontSize: 28, fontFamily: 'serif',
                    )),
                    for (final chapter in result.chapters) ...[
                      const SizedBox(height: 32),
                      Text(chapter.title, style: const TextStyle(
                        color: Color(0xFFE5C98F), fontSize: 21, fontWeight: FontWeight.w600,
                      )),
                      const SizedBox(height: 12),
                      SelectableText(chapter.body, style: const TextStyle(
                        color: Color(0xFFF2E7D2), height: 1.55, fontSize: 17,
                      )),
                    ],
                    const SizedBox(height: 32),
                    Text(result.note, style: const TextStyle(
                      color: Color(0xFFC0C9D8), height: 1.5,
                    )),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
