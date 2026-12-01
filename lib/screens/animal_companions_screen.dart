import 'package:flutter/material.dart';

import '../infrastructure/ephemeris/ephemeris_runtime.dart';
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
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFF293B55),
                            foregroundColor: Color(0xFFE5C98F),
                            child: Icon(Icons.pets),
                          ),
                          title: Text(animal.name, style: const TextStyle(color: Color(0xFFF2E7D2))),
                          subtitle: Text(
                            '${animal.genderedLabel} · mit ${humanName}\n'
                            'Geburt: ${_date(animal.birthDate)} · Gemeinsamer Anfang: ${_date(animal.sharedStartDate)}',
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
  final _humanGives = TextEditingController();
  final _animalGives = TextEditingController();
  final _story = TextEditingController();

  late String _humanId;
  AnimalSex _sex = AnimalSex.unknown;
  AnimalDateAccuracy _birthAccuracy = AnimalDateAccuracy.unknown;
  SharedStartType _startType = SharedStartType.firstMet;
  DateTime? _birthDate;
  DateTime? _startDate;

  @override
  void initState() {
    super.initState();
    _humanId = widget.profiles.first.id;
  }

  @override
  void dispose() {
    for (final controller in [
      _name, _species, _birthTime, _birthPlace, _birthCountry, _startPlace,
      _character, _humanGives, _animalGives, _story,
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
    if (_birthAccuracy == AnimalDateAccuracy.unknown) _birthDate = null;
    final time = _birthTime.text.trim();
    Navigator.of(context).pop(AnimalCompanion(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      humanProfileId: _humanId,
      name: _name.text.trim(),
      species: _species.text.trim(),
      sex: _sex,
      birthDate: _birthDate,
      birthDateAccuracy: _birthDate == null ? AnimalDateAccuracy.unknown : _birthAccuracy,
      birthTime: time.isEmpty ? null : time,
      birthPlace: _birthPlace.text.trim().isEmpty ? null : _birthPlace.text.trim(),
      birthCountry: _birthCountry.text.trim().isEmpty ? null : _birthCountry.text.trim(),
      sharedStartDate: _startDate,
      sharedStartType: _startType,
      sharedStartPlace: _startPlace.text.trim().isEmpty ? null : _startPlace.text.trim(),
      characterDescription: _character.text.trim(),
      whatHumanGives: _humanGives.text.trim(),
      whatAnimalGives: _animalGives.text.trim(),
      relationshipStory: _story.text.trim(),
    ));
  }

  InputDecoration _decoration(String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: Color(0xFFE5C98F)),
      );

  Widget _dateTile(String title, DateTime? date, VoidCallback onTap, {String? subtitle}) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title, style: const TextStyle(color: Color(0xFFF2E7D2))),
        subtitle: Text(
          subtitle ?? _formatDate(date),
          style: const TextStyle(color: Color(0xFFC0C9D8)),
        ),
        trailing: const Icon(Icons.calendar_month, color: Color(0xFFE5C98F)),
        onTap: onTap,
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: _humanId,
                  decoration: _decoration('Zu welchem Menschen gehört dieses Profil?'),
                  items: widget.profiles.map((profile) => DropdownMenuItem(
                    value: profile.id,
                    child: Text(profile.name),
                  )).toList(),
                  onChanged: (value) => setState(() => _humanId = value ?? _humanId),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  decoration: _decoration('Name deines Tieres', hint: 'z. B. Gizmo'),
                  validator: (value) {
                    final time = value?.trim() ?? '';
                    if (time.isEmpty) return null;
                    final valid = RegExp(r'^([01]\\d|2[0-3]):[0-5]\\d$');
                    return valid.hasMatch(time)
                        ? null
                        : 'Bitte eine gültige Uhrzeit im Format HH:MM eingeben';
                  },
                ),
                TextFormField(
                  controller: _species,
                  decoration: _decoration('Tierart', hint: 'z. B. Katze, Hund, Pferd'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Bitte die Tierart eingeben'
                      : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<AnimalSex>(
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
                DropdownButtonFormField<AnimalDateAccuracy>(
                  value: _birthAccuracy,
                  decoration: _decoration('Wie genau ist das Geburtsdatum bekannt?'),
                  items: const [
                    DropdownMenuItem(value: AnimalDateAccuracy.exact, child: Text('Genau bekannt')),
                    DropdownMenuItem(value: AnimalDateAccuracy.approximate, child: Text('Ungefähr / geschätzt')),
                    DropdownMenuItem(value: AnimalDateAccuracy.unknown, child: Text('Unbekannt')),
                  ],
                  onChanged: (value) => setState(() {
                    _birthAccuracy = value ?? AnimalDateAccuracy.unknown;
                    if (_birthAccuracy == AnimalDateAccuracy.unknown) _birthDate = null;
                  }),
                ),
                if (_birthAccuracy != AnimalDateAccuracy.unknown)
                  _dateTile(
                    'Geburtsdatum',
                    _birthDate,
                    () async {
                      final date = await _pickDate(_birthDate, 'Geburtsdatum auswählen');
                      if (date != null) setState(() => _birthDate = date);
                    },
                    subtitle: _birthDate == null ? 'Bitte auswählen' : _formatDate(_birthDate),
                  ),
                TextFormField(
                  controller: _birthTime,
                  decoration: _decoration('Geburtszeit (optional)', hint: 'HH:MM'),
                  keyboardType: TextInputType.datetime,
                  validator: (value) {
                    final time = value?.trim() ?? '';
                    if (time.isEmpty) return null;
                    final valid = RegExp(r'^([01]\\d|2[0-3]):[0-5]\\d$');
                    return valid.hasMatch(time)
                        ? null
                        : 'Bitte eine gültige Uhrzeit im Format HH:MM eingeben';
                  },
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _birthPlace,
                  decoration: _decoration('Geburtsort (optional)', hint: 'Ort oder Region'),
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
                _dateTile(
                  'Datum eures gemeinsamen Anfangs',
                  _startDate,
                  () async {
                    final date = await _pickDate(_startDate, 'Gemeinsamen Anfang auswählen');
                    if (date != null) setState(() => _startDate = date);
                  },
                  subtitle: _startDate == null ? 'Optional – kann später ergänzt werden' : _formatDate(_startDate),
                ),
                DropdownButtonFormField<SharedStartType>(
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
                TextFormField(
                  controller: _startPlace,
                  decoration: _decoration('Ort eures gemeinsamen Anfangs (optional)'),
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
                  controller: _humanGives,
                  decoration: _decoration('Was schenkst du deinem Tier?', hint: 'Sicherheit, Fürsorge, Freiheit …'),
                  minLines: 2,
                  maxLines: 3,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _animalGives,
                  decoration: _decoration('Was schenkt dein Tier dir?', hint: 'Nähe, Trost, Freude, Vertrauen …'),
                  minLines: 2,
                  maxLines: 3,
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
);
                    return valid.hasMatch(time)
                        ? null
                        : 'Bitte eine gültige Uhrzeit im Format HH:MM eingeben';
                  },
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _birthPlace,
                  decoration: _decoration('Geburtsort (optional)', hint: 'Ort oder Region'),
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
                _dateTile(
                  'Datum eures gemeinsamen Anfangs',
                  _startDate,
                  () async {
                    final date = await _pickDate(_startDate, 'Gemeinsamen Anfang auswählen');
                    if (date != null) setState(() => _startDate = date);
                  },
                  subtitle: _startDate == null ? 'Optional – kann später ergänzt werden' : _formatDate(_startDate),
                ),
                DropdownButtonFormField<SharedStartType>(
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
                TextFormField(
                  controller: _startPlace,
                  decoration: _decoration('Ort eures gemeinsamen Anfangs (optional)'),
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
                  controller: _humanGives,
                  decoration: _decoration('Was schenkst du deinem Tier?', hint: 'Sicherheit, Fürsorge, Freiheit …'),
                  minLines: 2,
                  maxLines: 3,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _animalGives,
                  decoration: _decoration('Was schenkt dein Tier dir?', hint: 'Nähe, Trost, Freude, Vertrauen …'),
                  minLines: 2,
                  maxLines: 3,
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
