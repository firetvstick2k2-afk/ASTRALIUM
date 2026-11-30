import 'package:flutter/services.dart';

/// Formats numeric birth-time input as HH:MM and inserts the colon
/// automatically after the hour digits.
class BirthTimeInputFormatter extends TextInputFormatter {
  const BirthTimeInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\\D'), '');
    final limited = digits.length > 4 ? digits.substring(0, 4) : digits;

    final formatted = limited.length <= 2
        ? (limited.length == 2 ? '$limited:' : limited)
        : '${limited.substring(0, 2)}:${limited.substring(2)}';

    final selectionOffset = formatted.length;
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: selectionOffset),
      composing: TextRange.empty,
    );
  }
}
