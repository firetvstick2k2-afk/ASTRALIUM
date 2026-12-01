import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:horoskopium/main.dart';
import 'package:horoskopium/services/tsl1_license_service.dart';

void main() {
  testWidgets('Astralium home screen renders its main categories',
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
    expect(find.text('Mundanastrologie'), findsOneWidget);
    expect(find.text('Mond & Zyklen'), findsOneWidget);
    expect(find.text('Astrologie-Wissen'), findsOneWidget);
    expect(find.text('Astrogeografie'), findsOneWidget);
    expect(find.text('Planeten & Transite'), findsOneWidget);
  });
}

class _ActiveLicenseService extends Tsl1LicenseService {
  @override
  bool get isRestored => true;

  @override
  LicenseStatus get status => LicenseStatus.active;
}
