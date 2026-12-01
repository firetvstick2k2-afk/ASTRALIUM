import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/animal_companion.dart';

class AnimalCompanionStore {
  static const _storageKey = 'astralium.animal_companions.v1';

  Future<List<AnimalCompanion>> load() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => AnimalCompanion.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList();
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> save(List<AnimalCompanion> companions) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _storageKey,
      jsonEncode(companions.map((item) => item.toJson()).toList()),
    );
  }
}
