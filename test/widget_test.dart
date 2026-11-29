import 'package:flutter_test/flutter_test.dart';

import 'package:horoskopium/main.dart';
import 'package:horoskopium/services/tsl1_license_service.dart';

void main() {
  testWidgets('Astralium home screen renders', (tester) async {
    await tester.pumpWidget(
      AstraliumApp(licenseService: _ActiveLicenseService()),
    );

    expect(find.text('ASTRALIUM'), findsOneWidget);
    expect(find.text('Die Sprache der Sterne'), findsOneWidget);
    expect(find.text('Geburtshoroskop'), findsOneWidget);
  });
}


class _ActiveLicenseService extends Tsl1LicenseService {
  @override
  bool get isRestored => true;

  @override
  LicenseStatus get status => LicenseStatus.active;
}
