import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../application/ports/birth_place_geocoder.dart';
import '../domain/location/geocoded_birth_place.dart';

class GermanDateFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final raw = newValue.text;
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 8) return oldValue;
    final cursor = newValue.selection.extentOffset;
    final before = cursor < 0 ? digits.length :
        raw.substring(0, cursor).replaceAll(RegExp(r'[^0-9]'), '').length;
    final deletingDot = oldValue.text == '$raw.' && oldValue.text.length > raw.length;
    final buffer = StringBuffer();
    var offset = 0;
    for (var i = 1; i <= digits.length; i++) {
      buffer.write(digits[i - 1]);
      if ((i == 2 || i == 4) && !(deletingDot && i == digits.length)) {
        buffer.write('.');
      }
      if (i == before) offset = buffer.length;
    }
    return TextEditingValue(text: buffer.toString(), selection: TextSelection.collapsed(offset: offset));
  }

  static DateTime? parse(String value) {
    if (!RegExp(r'^\d{2}\.\d{2}\.\d{4}$').hasMatch(value)) return null;
    final parts = value.split('.').map(int.parse).toList();
    final date = DateTime(parts[2], parts[1], parts[0]);
    if (date.year < 1900 || date.isAfter(DateTime.now()) ||
        date.month != parts[1] || date.day != parts[0]) return null;
    return date;
  }
}

class CompanionPlaceField extends StatefulWidget {
  const CompanionPlaceField({
    super.key, required this.controller, required this.label,
    required this.geocoder, this.country,
  });

  final TextEditingController controller;
  final TextEditingController? country;
  final String label;
  final BirthPlaceGeocoder geocoder;

  @override
  State<CompanionPlaceField> createState() => _CompanionPlaceFieldState();
}

class _CompanionPlaceFieldState extends State<CompanionPlaceField> {
  Timer? _timer;
  int _request = 0;
  List<GeocodedBirthPlace> _places = [];
  String? _message;
  String? _filledCountry;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _changed(String value) {
    _timer?.cancel();
    final request = ++_request;
    final query = value.trim();
    if (_filledCountry != null && widget.country?.text == _filledCountry) {
      widget.country?.clear();
    }
    _filledCountry = null;
    setState(() {
      _places = [];
      _message = query.length >= 3 ? 'Suche Orte …' : null;
    });
    if (query.length < 3) return;
    _timer = Timer(const Duration(milliseconds: 450), () async {
      try {
        final results = await widget.geocoder.search(query);
        if (!mounted || request != _request) return;
        setState(() {
          _places = results;
          _message = results.isEmpty ? 'Kein Treffer. Du kannst den Ort selbst eintragen.' : null;
        });
      } catch (_) {
        if (mounted && request == _request) {
          setState(() => _message = 'Ortssuche nicht verfügbar. Freie Eingabe möglich.');
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(widget.label, style: const TextStyle(color: Color(0xFFE5C98F), fontSize: 14)),
      const SizedBox(height: 8),
      TextFormField(
        controller: widget.controller,
        decoration: const InputDecoration(hintText: 'Ort oder PLZ', helperText: 'Online-Suche ab 3 Zeichen · Open-Meteo', helperMaxLines: 2),
        onChanged: _changed,
      ),
      if (_message != null) Text(_message!),
      if (_places.isNotEmpty) ...[
        const SizedBox(height: 8),
        const Text('Welchen Ort meinst du?', style: TextStyle(color: Color(0xFFE5C98F))),
        for (final place in _places)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(place.displayName),
            subtitle: Text(place.postcodes.isEmpty
                ? '${place.latitudeDegrees.toStringAsFixed(3)}, ${place.longitudeDegrees.toStringAsFixed(3)}'
                : 'PLZ ${place.postcodes.join(', ')}'),
            onTap: () {
              widget.controller.text = place.displayName;
              if (widget.country != null && place.country != null) {
                _filledCountry = place.country;
                widget.country!.text = place.country!;
              }
              FocusScope.of(context).unfocus();
              setState(() => _places = []);
            },
          ),
      ],
    ],
  );
}
