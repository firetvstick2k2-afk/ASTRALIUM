import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:horoskopium/widgets/birth_time_input_formatter.dart';

void main() {
  const formatter = BirthTimeInputFormatter();

  TextEditingValue format(String value) => formatter.formatEditUpdate(
        const TextEditingValue(),
        TextEditingValue(
          text: value,
          selection: TextSelection.collapsed(offset: value.length),
        ),
      );

  test('inserts the colon automatically after two hour digits', () {
    expect(format('14').text, '14:');
    expect(format('14:0').text, '14:0');
    expect(format('14:00').text, '14:00');
  });

  test('formats pasted digits and limits input to four digits', () {
    expect(format('1430').text, '14:30');
    expect(format('143059').text, '14:30');
  });

  test('keeps the cursor at the end after formatting', () {
    final result = format('14');
    expect(result.selection, const TextSelection.collapsed(offset: 3));
  });
}
