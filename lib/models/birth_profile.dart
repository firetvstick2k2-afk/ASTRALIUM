enum BirthTimeAccuracy { exact, approximate, unknown }

class BirthProfile {
  const BirthProfile({
    required this.id,
    required this.name,
    required this.birthDate,
    this.birthName,
    this.birthTime,
    BirthTimeAccuracy? birthTimeAccuracy,
    this.birthPlace,
    this.birthPlaceLatitude,
    this.birthPlaceLongitude,
    this.birthPlaceTimeZoneId,
    this.birthPlaceCountry,
  }) : birthTimeAccuracy = birthTime == null
            ? BirthTimeAccuracy.unknown
            : birthTimeAccuracy ?? BirthTimeAccuracy.exact;

  final String id;

  /// Current/display name of the person.
  final String name;

  /// Optional surname/name at birth; never used for astronomical calculations.
  final String? birthName;
  final DateTime birthDate;
  final String? birthTime;
  final BirthTimeAccuracy birthTimeAccuracy;
  final String? birthPlace;

  /// Coordinates and IANA zone are persisted from the user's selected result.
  /// Older profiles without these fields remain readable and can be resolved
  /// through the geocoder when needed.
  final double? birthPlaceLatitude;
  final double? birthPlaceLongitude;
  final String? birthPlaceTimeZoneId;
  final String? birthPlaceCountry;

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'birthName': birthName,
        'birthDate': birthDate.toIso8601String(),
        'birthTime': birthTime,
        'birthTimeAccuracy': birthTimeAccuracy.name,
        'birthPlace': birthPlace,
        'birthPlaceLatitude': birthPlaceLatitude,
        'birthPlaceLongitude': birthPlaceLongitude,
        'birthPlaceTimeZoneId': birthPlaceTimeZoneId,
        'birthPlaceCountry': birthPlaceCountry,
      };

  factory BirthProfile.fromJson(Map<String, dynamic> json) {
    final birthTime = json['birthTime'] as String?;
    final rawAccuracy = json['birthTimeAccuracy'] as String?;
    final accuracy = BirthTimeAccuracy.values.where(
      (value) => value.name == rawAccuracy,
    );
    return BirthProfile(
      id: json['id'] as String,
      name: json['name'] as String,
      birthName: json['birthName'] as String?,
      birthDate: DateTime.parse(json['birthDate'] as String),
      birthTime: birthTime,
      birthTimeAccuracy: accuracy.isEmpty
          ? (birthTime == null
              ? BirthTimeAccuracy.unknown
              : BirthTimeAccuracy.exact)
          : accuracy.first,
      birthPlace: json['birthPlace'] as String?,
      birthPlaceLatitude: (json['birthPlaceLatitude'] as num?)?.toDouble(),
      birthPlaceLongitude: (json['birthPlaceLongitude'] as num?)?.toDouble(),
      birthPlaceTimeZoneId: json['birthPlaceTimeZoneId'] as String?,
      birthPlaceCountry: json['birthPlaceCountry'] as String?,
    );
  }
}
