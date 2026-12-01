enum AnimalSex { male, female, unknown }
enum AnimalDateAccuracy { exact, approximate, unknown }
enum SharedStartType { movedIn, adopted, transferred, firstMet, other }

class AnimalCompanion {
  const AnimalCompanion({
    required this.id,
    required this.humanProfileId,
    required this.name,
    required this.species,
    this.sex = AnimalSex.unknown,
    this.birthDate,
    this.birthDateAccuracy = AnimalDateAccuracy.unknown,
    this.birthTime,
    this.birthPlace,
    this.birthCountry,
    this.sharedStartDate,
    this.sharedStartType = SharedStartType.firstMet,
    this.sharedStartPlace,
    this.characterDescription = '',
    this.whatHumanGives = '',
    this.whatAnimalGives = '',
    this.relationshipStory = '',
  });

  final String id;
  final String humanProfileId;
  final String name;
  final String species;
  final AnimalSex sex;
  final DateTime? birthDate;
  final AnimalDateAccuracy birthDateAccuracy;
  final String? birthTime;
  final String? birthPlace;
  final String? birthCountry;
  final DateTime? sharedStartDate;
  final SharedStartType sharedStartType;
  final String? sharedStartPlace;
  final String characterDescription;
  final String whatHumanGives;
  final String whatAnimalGives;
  final String relationshipStory;

  String get pronounSubject => switch (sex) {
        AnimalSex.male => 'er',
        AnimalSex.female => 'sie',
        AnimalSex.unknown => 'dein Tier',
      };

  String get genderedLabel => switch (sex) {
        AnimalSex.male => switch (species.toLowerCase()) {
          'katze' => 'Kater',
          'hund' => 'Rüde',
          'pferd' => 'Hengst',
          _ => species,
        },
        AnimalSex.female => switch (species.toLowerCase()) {
          'katze' => 'Katze',
          'hund' => 'Hündin',
          'pferd' => 'Stute',
          _ => species,
        },
        AnimalSex.unknown => species,
      };

  Map<String, Object?> toJson() => {
        'id': id,
        'humanProfileId': humanProfileId,
        'name': name,
        'species': species,
        'sex': sex.name,
        'birthDate': birthDate?.toIso8601String(),
        'birthDateAccuracy': birthDateAccuracy.name,
        'birthTime': birthTime,
        'birthPlace': birthPlace,
        'birthCountry': birthCountry,
        'sharedStartDate': sharedStartDate?.toIso8601String(),
        'sharedStartType': sharedStartType.name,
        'sharedStartPlace': sharedStartPlace,
        'characterDescription': characterDescription,
        'whatHumanGives': whatHumanGives,
        'whatAnimalGives': whatAnimalGives,
        'relationshipStory': relationshipStory,
      };

  factory AnimalCompanion.fromJson(Map<String, dynamic> json) {
    T enumValue<T extends Enum>(List<T> values, Object? raw, T fallback) {
      for (final value in values) {
        if (value.name == raw) return value;
      }
      return fallback;
    }
    DateTime? date(Object? value) =>
        value is String && value.isNotEmpty ? DateTime.tryParse(value) : null;
    return AnimalCompanion(
      id: json['id'] as String,
      humanProfileId: json['humanProfileId'] as String,
      name: json['name'] as String,
      species: json['species'] as String,
      sex: enumValue(AnimalSex.values, json['sex'], AnimalSex.unknown),
      birthDate: date(json['birthDate']),
      birthDateAccuracy: enumValue(
        AnimalDateAccuracy.values,
        json['birthDateAccuracy'],
        AnimalDateAccuracy.unknown,
      ),
      birthTime: json['birthTime'] as String?,
      birthPlace: json['birthPlace'] as String?,
      birthCountry: json['birthCountry'] as String?,
      sharedStartDate: date(json['sharedStartDate']),
      sharedStartType: enumValue(
        SharedStartType.values,
        json['sharedStartType'],
        SharedStartType.firstMet,
      ),
      sharedStartPlace: json['sharedStartPlace'] as String?,
      characterDescription: json['characterDescription'] as String? ?? '',
      whatHumanGives: json['whatHumanGives'] as String? ?? '',
      whatAnimalGives: json['whatAnimalGives'] as String? ?? '',
      relationshipStory: json['relationshipStory'] as String? ?? '',
    );
  }
}
