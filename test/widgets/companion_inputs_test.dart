import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:horoskopium/infrastructure/location/open_meteo_birth_place_geocoder.dart';
import 'package:horoskopium/widgets/companion_inputs.dart';

void main() {
  test('German date inserts dots, allows deletion and checks calendar limits', () {
    final formatter = GermanDateFormatter();
    var value = TextEditingValue.empty;
    String edit(String text) {
      value = formatter.formatEditUpdate(value, TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      ));
      return value.text;
    }
    expect(edit('2'), '2');
    expect(edit('26'), '26.');
    expect(edit('26'), '26');
    expect(edit('260'), '26.0');
    expect(edit('26.03'), '26.03.');
    expect(edit('26032020'), '26.03.2020');
    expect(value.selection.extentOffset, 10);
    expect(GermanDateFormatter.parse(value.text), DateTime(2020, 3, 26));
    expect(GermanDateFormatter.parse('29.02.2023'), isNull);
    expect(GermanDateFormatter.parse('29.02.2024'), DateTime(2024, 2, 29));
    expect(GermanDateFormatter.parse('26.03.'), isNull);
  });

  testWidgets('Münster results show state and postal codes before selection', (tester) async {
    final place = TextEditingController();
    final country = TextEditingController();
    addTearDown(place.dispose);
    addTearDown(country.dispose);
    final service = OpenMeteoBirthPlaceGeocoder(getJson: (_) async => {
      'results': [
        for (final entry in {'Hessen': '64839', 'Nordrhein-Westfalen': '48143'}.entries)
          {
            'name': 'Münster', 'country': 'Deutschland', 'admin1': entry.key,
            'postcodes': [entry.value], 'latitude': 51, 'longitude': 7,
            'timezone': 'Europe/Berlin',
          },
      ],
    });
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CompanionPlaceField(
      controller: place, country: country, label: 'Geburtsort', geocoder: service,
    ))));
    await tester.enterText(find.byType(TextFormField), 'Münster');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('PLZ 64839'), findsOneWidget);
    expect(find.textContaining('Hessen'), findsOneWidget);
    await tester.tap(find.text('PLZ 48143'));
    await tester.pumpAndSettle();
    expect(place.text, 'Münster, Nordrhein-Westfalen, Deutschland');
    expect(country.text, 'Deutschland');
    expect(find.text('PLZ 64839'), findsNothing);
  });
}
