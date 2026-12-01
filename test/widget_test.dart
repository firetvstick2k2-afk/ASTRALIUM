import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:horoskopium/main.dart';
import 'package:horoskopium/services/tsl1_license_service.dart';

void main() {
  testWidgets('Astralium home screen renders and opens birth horoscope',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'astralium.home.first_name': 'Alex',
      'astralium.home.address_form': 'neutral',
      'astralium.home.last_greeting': 0,
    });

    await tester.pumpWidget(
      AstraliumApp(licenseService: _ActiveLicenseService()),
    );
    await tester.pumpAndSettle();

    expect(find.text('ASTRALIUM'), findsOneWidget);
    expect(find.text('DEIN WEG DURCH DIE STERNENWELT'), findsOneWidget);
    expect(find.text('Horoskope'), findsOneWidget);

    final horoscopeTile = find.text('Horoskope').first;
    await tester.ensureVisible(horoscopeTile);
    await tester.tap(horoscopeTile);
    await tester.pumpAndSettle();

    expect(find.text('Geburtshoroskop'), findsOneWidget);
  });
}

class _ActiveLicenseService extends Tsl1LicenseService {
  @override
  bool get isRestored => true;

  @override
  LicenseStatus get status => LicenseStatus.active;
}
