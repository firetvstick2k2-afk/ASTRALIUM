import 'package:flutter_test/flutter_test.dart';

import 'package:horoskopium/models/animal_companion.dart';

void main() {
  group('AnimalCompanion', () {
    test('preserves both birth and shared-start dates independently', () {
      final original = AnimalCompanion(
        id: 'animal-1',
        humanProfileId: 'human-1',
        name: 'Gizmo',
        species: 'Katze',
        sex: AnimalSex.male,
        birthDate: DateTime(2017, 4, 12),
        birthDateAccuracy: AnimalDateAccuracy.approximate,
        sharedStartDate: DateTime(2020, 9, 3),
        sharedStartType: SharedStartType.movedIn,
        whatHumanGives: 'Ein sicheres Zuhause',
        whatAnimalGives: 'Nähe und Trost',
      );

      final restored = AnimalCompanion.fromJson(original.toJson());

      expect(restored.birthDate, DateTime(2017, 4, 12));
      expect(restored.birthDateAccuracy, AnimalDateAccuracy.approximate);
      expect(restored.sharedStartDate, DateTime(2020, 9, 3));
      expect(restored.sharedStartType, SharedStartType.movedIn);
      expect(restored.whatHumanGives, 'Ein sicheres Zuhause');
      expect(restored.whatAnimalGives, 'Nähe und Trost');
    });

    test('uses the selected sex for natural German animal naming', () {
      final maleCat = AnimalCompanion(
        id: 'm',
        humanProfileId: 'h',
        name: 'Gizmo',
        species: 'Katze',
        sex: AnimalSex.male,
      );
      final femaleDog = AnimalCompanion(
        id: 'f',
        humanProfileId: 'h',
        name: 'Luna',
        species: 'Hund',
        sex: AnimalSex.female,
      );
      final unknown = AnimalCompanion(
        id: 'u',
        humanProfileId: 'h',
        name: 'Tierchen',
        species: 'Kaninchen',
      );

      expect(maleCat.genderedLabel, 'Kater');
      expect(maleCat.pronounSubject, 'er');
      expect(femaleDog.genderedLabel, 'Hündin');
      expect(femaleDog.pronounSubject, 'sie');
      expect(unknown.genderedLabel, 'Kaninchen');
      expect(unknown.pronounSubject, 'dein Tier');
    });
  });
}
