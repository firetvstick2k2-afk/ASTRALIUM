import '../../domain/astrology/chart_calculation_input.dart';
import '../../models/animal_companion.dart';
import '../../models/birth_profile.dart';
import '../ports/ephemeris_engine.dart';

typedef StoryChapter = ({String title, String body});

class CompanionReading {
  const CompanionReading(this.chapters, this.note);

  final List<StoryChapter> chapters;
  final String note;

  // A civil day anywhere from UTC+14 to UTC-12. The geocentric Sun
  // moves monotonically by far less than one sign in this interval.
  static Future<int?> _sun(EphemerisEngine engine, DateTime date) async {
    final day = DateTime.utc(date.year, date.month, date.day);
    try {
      int? sign;
      for (final offset in [-14, 36]) {
        final chart = await engine.calculate(ChartCalculationInput(
          utcDateTime: day.add(Duration(hours: offset)),
          // The adapter requires coordinates. Only its location-independent
          // solar longitude is read, never the angles or houses.
          latitudeDegrees: 0,
          longitudeDegrees: 0,
        ));
        final longitude = chart.positions.singleWhere(
          (p) => p.bodyId == 'sun',
        ).longitudeDegrees;
        if (!longitude.isFinite || longitude < 0 || longitude >= 360) return null;
        final current = longitude ~/ 30;
        if (sign != null && sign != current) return null;
        sign = current;
      }
      return sign;
    } catch (_) {
      // A date outside the installed kernel must not hide the story.
      return null;
    }
  }

  static Future<CompanionReading> create(
    BirthProfile human,
    AnimalCompanion animal,
    EphemerisEngine? engine,
  ) async {
    if (human.id != animal.humanProfileId) {
      throw ArgumentError('Das Tier gehört zu einem anderen Profil.');
    }
    final start = animal.sharedStartDate;
    final birth = animal.birthDateAccuracy == AnimalDateAccuracy.exact
        ? animal.birthDate
        : null;
    final event = start == null || engine == null ? null : await _sun(engine, start);
    final pet = birth == null || engine == null ? null : await _sun(engine, birth);
    final person = engine == null ? null : await _sun(engine, human.birthDate);
    const signs = [
      'Widder', 'Stier', 'Zwillinge', 'Krebs', 'Löwe', 'Jungfrau',
      'Waage', 'Skorpion', 'Schütze', 'Steinbock', 'Wassermann', 'Fische',
    ];
    const beginnings = [
      'Wer von euch hat den ersten Schritt gewagt?',
      'Wann wurde aus einem ungewohnten Ort ein vertrauter Platz?',
      'Welches kleine Zeichen habt ihr zuerst voneinander verstanden?',
      'Woran hast du zum ersten Mal gespürt, dass ihr zusammengehört?',
      'Was hat dich damals zum ersten Mal laut lachen lassen?',
      'Welche kleine Handbewegung wurde ganz selbstverständlich zur täglichen Fürsorge?',
      'Wann habt ihr zum ersten Mal euren eigenen Rhythmus gefunden?',
      'Was brauchte Zeit, bevor ihr einander vertrauen konntet?',
      'Was hast du durch eure Begegnung zum ersten Mal ausprobiert?',
      'Welche neue Verantwortung ist dir mit der Zeit ans Herz gewachsen?',
      'Was lief zwischen euch ganz anders, als du es dir vorgestellt hattest?',
      'Wann hattest du das Gefühl, ohne Worte verstanden zu werden?',
    ];
    const elements = ['Feuer', 'Erde', 'Luft', 'Wasser'];
    const gestures = [
      'eine Einladung zum Spielen', 'ein verlässliches Ritual',
      'ein neugieriger Blick', 'ein stiller Moment der Nähe',
    ];
    final name = animal.name.trim();
    final subject = animal.sex == AnimalSex.unknown ? name : animal.pronounSubject;
    final story = animal.relationshipStory.trim();
    final character = animal.characterDescription.trim();
    final give = animal.whatHumanGives.trim();
    final receive = animal.whatAnimalGives.trim();
    final place = animal.sharedStartPlace?.trim() ?? '';
    final beginning = switch (animal.sharedStartType) {
      SharedStartType.movedIn => 'der Einzug',
      SharedStartType.adopted => 'die Adoption',
      SharedStartType.transferred => 'die Übergabe',
      SharedStartType.firstMet => 'eure erste Begegnung',
      SharedStartType.other => 'euer gemeinsamer Anfang',
    };
    final date = start == null ? '' : '${start.day}.${start.month}.${start.year}';
    final words = '$receive $story'.toLowerCase();
    final comfort = RegExp(r'\b(trost|tröstet|halt|einsamkeit|trau(e)?r)\b').hasMatch(words);
    final joy = RegExp(r'\b(lachen|freude|spielen|spaß|lustig)\b').hasMatch(words);
    final quiet = RegExp(r'\b(ruhe|still|stille|gemütlich|entspannung)\b').hasMatch(words);
    final connection = comfort
        ? 'Vielleicht kennst du diesen Unterschied. Jemand fragt, wie es dir geht, '
            'und du suchst erst einmal nach Worten. Bei $name darf die Antwort '
            'auch ein tiefer Atemzug sein.'
        : joy
            ? 'Kannst du dich an einen Moment erinnern, in dem du wegen $name '
                'mitten in einem ganz gewöhnlichen Tag lachen musstest? '
                'Für einen Augenblick hatte alles andere Zeit.'
            : quiet
                ? 'Wie klingt es bei euch, wenn es ruhig wird? Vielleicht würdest '
                    'du unter hundert Geräuschen genau das eine heraushören, '
                    'das dir sagt, dass $name in der Nähe ist.'
                : 'Woran würdest du $name erkennen, wenn du nur ein paar Sekunden '
                    'lang zuhören könntest? Und woran, glaubst du, erkennt $subject dich?';
    final chapters = <StoryChapter>[];
    void add(String title, List<String> paragraphs) {
      chapters.add((title: title, body: paragraphs.join('\n\n')));
    }

    add('Der Anfang eurer Geschichte', [
      if (start != null)
        'Du hast für $name und dich einen Tag festgehalten. Der $date'
        '${place.isEmpty ? '' : ' in $place'} – $beginning.'
      else
        'Welches Bild kommt dir als Erstes in den Sinn, wenn du an den Anfang mit $name denkst?',
      if (event != null)
        'Am Tag eures gemeinsamen Anfangs stand die Sonne im Zeichen ${signs[event]}. '
        'Als Bild für euren ersten gemeinsamen Abschnitt lädt es zu einer Frage ein. '
        '${beginnings[event]}'
      else if (start != null)
        'Wenn du diesen Tag noch einmal für eine Minute besuchen könntest, '
        'wohin würdest du schauen? Auf $name oder auf dich selbst, '
        'damals, als du noch so wenig über euch beide wusstest?',
    ]);
    final gifts = [
      'Du könntest $name Mut schenken. Wenn du dich auf etwas Neues einlässt '
          'und dabei in der Nähe bleibst, darf $name im eigenen Tempo folgen.',
      'Deine Stärke könnte in der Verlässlichkeit liegen. Für dich ist es '
          'vielleicht nur derselbe Handgriff jeden Morgen. Für $name kann '
          'er bedeuten, dass die Welt wieder in Ordnung ist.',
      'Du könntest $name das Gefühl geben, gehört zu werden. Du hältst kurz '
          'inne, weil du eine kleine Veränderung bemerkst, und gibst $name '
          'Zeit für eine Antwort.',
      'Du schenkst $name vielleicht einen sicheren Rückzugsort. Auch wenn '
          'du selbst Nähe suchst, lässt du Raum, bis $subject von sich aus kommt.',
    ];
    final returns = [
      '$name könnte dir ein Stück Unbeschwertheit zurückgeben. Mitten in '
          'deinen Plänen ist plötzlich Platz für ein paar Minuten Spiel.',
      '$name könnte dich zurück in den Augenblick holen. Ein vertrautes '
          'Geräusch genügt vielleicht, und du merkst, wie sich deine Schultern entspannen.',
      '$name könnte dir einen neuen Blick auf Vertrautes schenken. Du bleibst '
          'stehen, weil $subject etwas entdeckt hat, an dem du sonst vorbeigehst.',
      'Bei $name darfst du vielleicht aufhören, für alle stark zu sein. '
          'Du musst nichts erklären, um in diesem Moment Nähe zu spüren.',
    ];
    add('Was ihr euch gegenseitig gebt', [
      if (person != null)
        'Deine Sonne im Zeichen ${signs[person]} legt dieses Bild nahe. ${gifts[person % 4]}'
      else
        'Du könntest $name etwas schenken, das leicht übersehen wird. '
        'Indem du auf die kleinen Zeichen achtest und darauf reagierst, '
        'lässt du $name spüren, dass es einen Unterschied macht, was $subject braucht.',
      if (pet != null)
        'Zur Geburtssonne von $name im Zeichen ${signs[pet]} passt ein zweites Bild. '
        '${returns[pet % 4]}'
      else if (event != null)
        'Die Sonne im Zeichen ${signs[event]} am Tag eures Anfangs gibt '
        'eurer Verbindung eine eigene Farbe. ${returns[event % 4]}'
      else if (joy)
        '$name schenkt dir vielleicht die Freiheit, für einen Moment '
        'alles stehen zu lassen und von Herzen zu lachen.'
      else if (comfort || quiet)
        'Im Gegenzug könnte $name dir einen Ort der Ruhe schenken. '
        'Gerade an schweren Tagen darfst du hier einfach da sein.'
      else
        'Und $name könnte dir das Gefühl schenken, erwartet zu werden. '
        'Wie viel es bedeuten kann, dass jemand ausgerechnet deine Schritte kennt.',
      if (give.isNotEmpty) 'So hast du es selbst beschrieben: „$give“',
      if (receive.isNotEmpty) 'Was du von $name empfängst, nennst du „$receive“.',
    ]);
    add('Eure unsichtbare Verbindung', [
      if (character.isNotEmpty) 'So beschreibst du $name in deinen eigenen Worten: „$character“',
      connection,
      if (pet != null)
        'Zu ${signs[pet]} und dem Element ${elements[pet % 4]} passt als Bild ${gestures[pet % 4]}. '
        'Erkennst du darin etwas von $name wieder?',
      if (person != null && pet != null)
        '${signs[person]} und ${signs[pet]} – ${person % 4 == pet % 4 ? 'Ihr teilt in dieser Symbolik das Element ${elements[person % 4]}. Wann findet ihr ganz von selbst denselben Takt?' : 'Für dich steht hier ${gestures[person % 4]} als Bild. Wie antwortet $name darauf?'}',
    ]);
    add('Was ihr voneinander lernen könnt', [
      'Wie zeigt dir $name, dass es für heute genug ist? Vielleicht liegt '
      'gerade im Innehalten eine feine Form von Vertrauen. Du lässt $name '
      'die Wahl, wann $subject wieder auf dich zukommt.',
      'Und umgekehrt – wann erlaubt dir die Gegenwart von $name, '
      'selbst einmal eine Pause zu machen?',
    ]);
    add('Eure gemeinsame Geschichte', [
      if (story.isNotEmpty) '„$story“',
      if (story.isNotEmpty)
        'Das sind deine Worte. Wer euch beide kennt, liest darin vielleicht '
        'noch etwas, das sich kaum aufschreiben lässt. Den Klang deiner '
        'Stimme, wenn du den Namen $name sagst.'
      else
        'Stell dir vor, du könntest einen ganz gewöhnlichen Augenblick '
        'mit $name aufheben. Welcher wäre es?',
      if (comfort)
        'Vielleicht ist das euer stillstes Geschenk aneinander. Einer von euch '
        'darf gerade so sein, wie er ist. Und der andere bleibt in der Nähe.'
      else if (joy)
        'Vielleicht würdest du genau dieses Lachen aufheben. Und den winzigen '
        'Moment davor, den nur $name und du verstehen.'
      else
        'Für andere ist $name ein Name. Für dich steckt darin eine Geschichte, '
        'die nur ihr beide von innen kennt.',
    ]);
    return CompanionReading(chapters, [
      'Persönliche Lesung aus euren Angaben.',
      if (engine == null) 'Ohne aktive Ephemeriden bleibt die astrologische Ebene offen.',
      if (birth == null) 'Für die Geburtssonne von $name fehlt ein gesichertes Geburtsdatum.',
      if (engine != null)
        'Sonnenzeichen werden nur bei eindeutiger Berechnung über den gesamten '
        'möglichen Kalendertag gezeigt. Die Bilder sind symbolisch.',
      if (engine != null && start != null && event == null)
        'Das Sonnenzeichen für euren Anfang ließ sich nicht sicher bestimmen.',
      if (engine != null && birth != null && pet == null)
        'Die Geburtssonne von $name ließ sich nicht sicher bestimmen.',
    ].join(' '));
  }
}
