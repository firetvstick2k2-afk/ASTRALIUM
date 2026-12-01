/// Visual skins for the same calculated radix data. No style changes calculations.
enum RadixPdfVisualStyle {
  celestialNoir,
  classicAstrologica,
  modernMinimal,
  mysticCosmos,
  astralAtlas,
}

extension RadixPdfVisualStyleLabel on RadixPdfVisualStyle {
  String get label => switch (this) {
    RadixPdfVisualStyle.celestialNoir => 'Celestial Noir',
    RadixPdfVisualStyle.classicAstrologica => 'Classic Astrologica',
    RadixPdfVisualStyle.modernMinimal => 'Modern Minimal',
    RadixPdfVisualStyle.mysticCosmos => 'Mystic Cosmos',
    RadixPdfVisualStyle.astralAtlas => 'Astral Atlas',
  };

  String get description => switch (this) {
    RadixPdfVisualStyle.celestialNoir => 'Nachtblau · Gold · elegant',
    RadixPdfVisualStyle.classicAstrologica => 'Pergament · klassisch · warm',
    RadixPdfVisualStyle.modernMinimal => 'Klar · reduziert · modern',
    RadixPdfVisualStyle.mysticCosmos => 'Indigo · Violett · Silber',
    RadixPdfVisualStyle.astralAtlas => 'Sternenkarte · technisch · präzise',
  };
}
