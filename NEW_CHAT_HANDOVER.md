# ASTRALIUM – Chat-Handover

**Stand:** 30.11.2026  
**Repository:** https://github.com/firetvstick2k2-afk/ASTRALIUM  
**Branch:** `development`  
**Letzter dokumentierter Code-Commit:** `7378d69165299c4ff048f4b57b7eee93a598763b`  
**Dokumentationscommit:** wird durch diese Aktualisierung erzeugt.  
**Geräteprüfung:** Nutzer bestätigt, dass der Release-Download nach dem Manifest-Fix funktioniert. DE442 wurde über „Datei speichern unter …“ erfolgreich exportiert. Aktueller grüner CI-Lauf für den letzten Code-Commit ist noch nicht verifiziert.  
**Main:** unverändert lassen.

## Neuester Stand – 30.11.2026: Release-Download und Offline-Export
- Debug lud die JPL-Dateien, Release zuvor nicht. Im CI-Workflow wird nach `flutter create .` jetzt ausdrücklich `android.permission.INTERNET` in `android/app/src/main/AndroidManifest.xml` ergänzt und geprüft.
- Nutzer bestätigt: Der Fix hat geholfen; Release-Download funktioniert wieder.
- Exportknopf **„Datei speichern unter …“** wurde in den Ephemeriden-Karten ergänzt.
- Export über Android-Ordnerauswahl / SAF, blockweises Kopieren (kein vollständiges Einlesen der ca. 115 MB in RAM), SHA-256-Prüfung der lokalen Quelldatei vor Export.
- Nutzer bestätigt erfolgreichen vollständigen Export von `de442.bsp`; Erfolgsmeldung in ASTRALIUM sichtbar.
- DE440s-Export separat noch nicht getestet. Aktueller CI-Lauf zum letzten Commit ebenfalls noch nicht verifiziert.
- Geänderte Dateien: `.github/workflows/flutter-ci.yml`, `pubspec.yaml`, `lib/screens/settings_screen.dart`, `lib/infrastructure/ephemeris/ephemeris_runtime.dart`, `lib/services/ephemeris_download_service.dart`.
- Lizenzsystem, TSL1-Schlüssel, Licence Studio und Topf Secret Admin-Aktivierung nicht verändert. `main` bleibt unangetastet.

## Aktueller Stand
- Globale Lizenzsperre in `MaterialApp.builder`: Ohne wiederhergestellte und aktive TSL1-Lizenz wird die Lizenzseite über sämtliche App-Routen gelegt. Ungültige Lizenz, fehlende Lizenz und Speicherfehler sperren den Zugang (fail closed). Bei Deaktivierung wird der App-Inhalt ebenfalls sofort verdeckt. Verifier, privater Schlüssel, Licence Studio und Produkt-Claim blieben unverändert.
- Lizenzbildschirmtext erläutert jetzt, dass ASTRALIUM nur mit gültiger Lizenz nutzbar ist.
- Geburtsprofile speichern optionalen Geburtsnamen sowie `BirthTimeAccuracy` (`exact`, `approximate`, `unknown`); alte gespeicherte Profile bleiben kompatibel.
- Profileingabe bietet genaue, ungefähre oder unbekannte Geburtszeit. Unbekannte Zeit wird ohne erfundene Uhrzeit gespeichert und die Radix-Berechnung wird dafür blockiert. Ungefähre Zeit wird in der Radix-Ansicht sichtbar als Näherung markiert.
- Regressionstests für Geburtsname, ungefähre Zeitgenauigkeit und Legacy-Kompatibilität ergänzt.
- Geburtsortsuche mit auswählbaren Treffern speichert Koordinaten, Land und IANA-Zeitzone im Geburtsprofil.
- Profil-Tap führt über `CalculateProfileRadix`, historische IANA-Zeitauflösung und aktive Ephemeriden-Engine zur Radix-Berechnung.
- Fehlende Geburtszeit sowie DST-Lücken/-Dopplungen werden nicht geraten.
- Radix-Ergebnis enthält echte Engine-Positionen, ASC, MC und Häuserdaten, soweit geliefert.
- Hauptaspekte sind integriert: Konjunktion, Sextil, Quadrat, Trigon und Opposition.
- Aspektberechnung erfolgt in `CalculateRadix` an der Anwendungsgrenze, nicht in der Ephemeriden-Engine.
- `ChartCalculationResult` speichert die unveränderliche Aspektliste; Profilberechnungen verwenden denselben Use Case.
- Radix-Grafik zeichnet die gelieferten Planetenpositionen und berechneten Aspektverbindungen. Die Ergebnisansicht listet Aspekte und Orben.
- `RadixScreen` akzeptiert ein Ergebnis nur noch bei `ChartCalculationResult.isValid`; ungültige Ergebnisse werden nicht mehr fälschlich als erfolgreiche Berechnung angezeigt und lösen die neutrale Radix-Platzhalteransicht aus.
- Regressionstest ergänzt: ungültiges Ergebnis (leere Engine-ID) darf weder „Berechnung erfolgreich“ noch Engine-Daten anzeigen.
- Standard-Orben (Konjunktion 8°, Sextil 6°, Quadrat 7°, Trigon 7°, Opposition 8°) sind Anwendungs-Defaults und keine universellen Regeln.
- Keine applying/separating-Aussage, da Geschwindigkeitsdaten im Positionsmodell fehlen.
- CI #158 auf HEAD `175cec2c018dfb694abb1c0b14744a42ce9c3aba` vollständig grün: Android-Analyse, Tests, Debug-APK sowie iOS-Analyse, Tests, unsigned Build.
- `docs/FUNKTIONEN.md` enthält den fachlichen Funktionskatalog; Planung und implementierter Stand sind getrennt.
- `docs/HANDOFF.md` ist die ausführlichere technische Übergabe.

## Nächste Schritte
1. **Als nächstes gemeinsam priorisieren, welches App-Modul umgesetzt wird.** Den Funktionskatalog `docs/FUNKTIONEN.md` als Grundlage verwenden und einen klar abgegrenzten nächsten Arbeitsschritt festlegen.
2. Radix-Kreis fachlich/visuell prüfen: Orientierung, Häuser, Glyphen-Kollisionen und Aspektlinien. Die Quellcode-Prüfung bestätigt aktuell ASC links und die Zuordnung der Längengrade relativ zum ASC; die tatsächliche optische Wirkung und Kollisionen müssen noch anhand einer Geräteansicht geprüft werden.
2. Gezielte Tests für Aspektdarstellung und Geometrie ergänzen.
3. Ephemeriden- und Häusersystem-Referenztests vervollständigen.
4. Native `flutter_secure_storage`-Funktion auf echten Android-/iOS-Geräten prüfen.
5. Open-Meteo-Bedingungen/Attribution und Fixstern-Datenrechte vor kommerziellem Einsatz klären.
6. Funktionskatalog gemeinsam priorisieren.

## Wichtige fachliche Anforderungen
- Klassische, traditionelle und moderne Astrologie getrennt führen.
- Partnerhoroskop, Familienhoroskop, Kinderhoroskop und Tierhoroskop sind gewünschte Kernbereiche.
- Weitere geplante Themen: Synastrie, Composite, Davison, Transite, Progressionen, Solar/Lunar Return, Drakonisch, Persona, Harmonische, Fixsterne, Asteroiden, Astrogeografie, Relokation, Local Space, Horary, Electional und Mundanastrologie.
- Astrodienst (astro.com) und die Nutzer-PDF „PREISE Astrologie.pdf“ sind Ideen-/Recherchequellen; keine geschützten Texte oder Preise übernehmen.
- Astrologie nicht als Naturwissenschaft oder deterministische Vorhersage darstellen.

## Technische Regeln
- Nur `development`; `main` ausschließlich nach „Bitte Main überschreiben“.
- Vor Änderungen bestehende Datei und Blob-SHA abrufen.
- Package name `horoskopium` und Application-ID nicht eigenmächtig ändern.
- Keine privaten Signierschlüssel oder Kundendaten committen.
- Licence Studio, TSL1-Generator, gemeinsamer Produkt-Claim `topf_secret` und Topf Secret Admin-Aktivierung unverändert lassen.
- Keine CI-/Geräteerfolge behaupten, bevor sie verifiziert sind.

## Neuester Schritt – Radix-Interpretation (30.11.2026)
- Nutzer hat den Start der Radix-Textdeutung mit drei Stufen bestätigt.
- Implementierungsbeginn auf `development`: `lib/domain/astrology/radix_interpreter.dart` als eigenständige, Flutter-freie Domain-Schicht.
- `RadixScreen` zeigt bei gültigem Ergebnis eine Deutungskarte mit Auswahl **Kompakt / Ausführlich / Professionell**.
- Erste Deutungsbausteine nutzen tatsächlich vorhandene Sonne, Mond, Aszendent, bekannte Planetenpositionen, berechnete Hauptaspekte und Hausspitzen (Hauszuordnung nur bei vollständigen zwölf Spitzen).
- Tests hinzugefügt: `test/domain/astrology/radix_interpreter_test.dart`.
- Keine Änderungen an Berechnungs-Engine, Ephemeriden, Lizenzsystem, TSL1, Licence Studio, Topf Secret oder `main`.
- CI/Flutter-Analyse, vollständige Tests und Android-/iOS-Builds sind für diesen neuen Stand noch offen. Vor APK-Bau erst CI prüfen.
- Nächster Schritt: CI ausführen/prüfen, Compiler- und Testfehler beheben; danach Deutung fachlich ausbauen (Herrscher, Würden, Element-/Modalitätsbilanz, Aspektmuster) und Geräteansicht prüfen.

## Neuer Nutzerwunsch – Astrokartografie / persönliche Planetenlinien
- Nutzer möchte eine interaktive Weltkarte mit persönlichen Astro*Carto*Graphy-Linien aus dem Geburtshoroskop.
- Ziel: Städte/Regionen nach astrologischen Themen wie Liebe/Partnerschaft, Beruf/Karriere, Zuhause/Familie und persönlicher Entwicklung vergleichen.
- Fachliche Umsetzungsidee: Planetenlinien getrennt nach ASC, DSC, MC und IC, Filter nach Planet/Achse, Ortssuche, Zoom und Deutung der nahegelegenen Linien.
- Relokationshoroskop für gewählte Orte ergänzend; Local Space als eigenständige Methode getrennt halten.
- In docs/FUNKTIONEN.md ergänzt (Abschnitt 6 und 16.10). Nur vorgemerkt, noch nicht implementiert. Deutung symbolisch und nicht als wissenschaftliche Wohnortempfehlung/Erfolgsgarantie formulieren.


## Radix-Textdeutung – Ausbau am 30.11.2026
- Element- und Modalitätsbilanz aus vorhandenen Positionen der zehn klassischen Planeten ergänzt.
- Traditionelle Zeichenherrscher und Dispositorenketten ergänzt. Moderne Mitherrscher werden methodisch nicht mit traditionellen Herrschern vermischt.
- Fehlende Herrscherpositionen werden ausgewiesen; Zirkelschlüsse in Ketten werden erkannt.
- Regressionstests für die Element-/Modalitätsbilanz und die Herrscherkette ergänzt.
- CI und Flutter-Analyse für diesen Stand noch nicht bestätigt.


## Radix-Deutung – traditionelle wesentliche Würden (30.11.2026)
- Erste Zeichenwürden für die sieben klassischen Planeten ergänzt: Domizil, Exil, Erhöhung und Fall.
- Die traditionellen exakten Erhöhungsgrade sind hinterlegt; Nähe zum exakten Grad wird gekennzeichnet.
- Nur tatsächlich vorhandene Positionen von Sonne, Mond, Merkur, Venus, Mars, Jupiter und Saturn werden bewertet. Moderne Planeten und zusätzliche Punkte erhalten keine erfundene klassische Würdenzuordnung.
- Triplizität, Term, Dekanat und numerische Würden-Punktesysteme sind noch offen.
- Regressionstest für Sonne/Mond in Erhöhung und Mars im Exil ergänzt. Fehlerhaft escapeter Zeilenumbruch in der bestehenden Testdatei ebenfalls korrigiert.
- CI/Flutter Analyze, vollständige Tests und Android-/iOS-Builds für den aktuellen Stand noch nicht bestätigt.

## Neuer Nutzerwunsch – zusätzliche Horoskopfaktoren (30.11.2026)
- Nutzer und Ehefrau finden Lilith, nördlichen/südlichen Mondknoten und Chiron besonders interessant; die Aufnahme in den ASTRALIUM-Funktionsumfang wurde ausdrücklich bestätigt.
- Geplant: eigener Bereich für zusätzliche Horoskopfaktoren mit Zeichen, Haus (nur bei vollständigen Hausdaten), real berechneter Position, vorhandener Rückläufigkeitsinformation, Aspekten und verständlicher Interpretation in Kompakt / Ausführlich / Professionell.
- Schwarze Mond-Lilith: Mean und True/Osculating klar unterscheiden; Asteroid 1181 Lilith ist ein anderes Objekt. Vorhandene Modellfaktoren `lilith_mean` und `lilith_osculating` vor Implementierung prüfen.
- Nördlichen und südlichen Mondknoten als zusammengehörige gegenüberliegende Achse deuten.
- Chiron als eigenständigen astronomischen Körper (Zentaur/Kleinplanet) behandeln.
- Gemeinsame Synthese der Faktoren und spätere Wiederverwendung der Interpretationsdaten im PDF vorsehen.
- **Noch nicht implementiert:** zunächst Datenmodell und tatsächliche Ephemeriden-Verfügbarkeit prüfen. Keine erfundenen Positionen; Berechnung und Interpretation getrennt halten.
- Symbolische astrologische Deutung, keine wissenschaftlich belegte Diagnose oder Vorhersage.


## Radix-Deutung – erste komplexe Aspektfiguren (30.11.2026)
- Neu: `lib/domain/astrology/aspect_pattern_detector.dart` erkennt geometrisch T-Quadrat, Großes Trigon, Yod und Drachenfigur aus den tatsächlichen ekliptikalen Positionen.
- Enge Standardorbes: Trigon 5°, Opposition 6°, Quadrat 5°, Sextil 4°, Quinkunx 3°. Der Quinkunx wird für das Yod separat aus den Positionen geprüft; er ist noch kein regulärer Hauptaspekt des bestehenden AspectCalculator.
- Erkannte Muster werden als eigener Abschnitt in der ausführlichen und professionellen Radix-Deutung ausgegeben. Keine Figur wird ergänzt, wenn die nötigen Winkelbeziehungen fehlen.
- Neue Tests: `test/domain/astrology/aspect_pattern_detector_test.dart`; zusätzlich Integrationstest in `radix_interpreter_test.dart`.
- Interpretationen bleiben symbolisch und nicht-deterministisch. Die Orben sind zunächst feste, konservative Standardwerte; unterschiedliche astrologische Schulen und individuelle Orben sind noch nicht konfigurierbar.
- Änderungen ausschließlich auf `development`. Berechnungs-Engine, Ephemeriden, Lizenzsystem, TSL1, Licence Studio, Topf Secret und `main` bleiben unangetastet.
- **CI für diesen neuen Stand: noch ausstehend / nicht verifiziert.** Erst nach erfolgreichem Run als grün markieren.


## Radix-Deutung – klassische Lots (30.11.2026)

## Radix-Deutung – Mondknotenachse und Lilith
- Mondknoten werden als Achse dargestellt: vorhandener nördlicher Knoten plus mathematisch gegenüberliegender südlicher Knoten. Mittlere/wahre Variante wird benannt.
- Schwarze Mond-Lilith: Mean und True/Osculating sind separat erklärt; nicht mit Asteroid 1181 Lilith verwechseln.
- Regressionstests für Knotenachse und beide Lilith-Definitionen ergänzt.
- Chiron bleibt offen, da die aktuelle Ephemeriden-Engine ihn noch nicht liefert. Keine Änderung am Ephemeridenkern.
- CI für den letzten Test-Commit noch ausstehend.
- Implementiert: Glückspunkt und Geistpunkt in `lib/domain/astrology/classical_lot_calculator.dart`.
- Tag-/Nachtzuordnung aus der Sonnenposition in den tatsächlichen Hausspitzen; Häuser 7–12 Tag, 1–6 Nacht. Fehlen vollständige Hausspitzen oder Sonne/Mond/ASC, wird nichts berechnet.
- Tagformeln: Glückspunkt ASC + Mond − Sonne; Geistpunkt ASC + Sonne − Mond. Nachtformeln umgekehrt.
- Die ausführliche und professionelle Radix-Deutung zeigt Zeichen, Grad, Haus, Tag-/Nachtstatus und Formelhinweis im Abschnitt „Klassische Lots“.
- Neue Tests für Tag/Nacht, Formelwerte, Hauszuordnung und fehlende Daten; Integrationstest ergänzt.
- CI für den aktuellen Commit-Stand noch ausstehend.


## Radix-Text – integrierte Grundsignatur
- Neu in `radix_interpreter.dart`: ausführliche und professionelle Deutung erhalten nach der Einzelbeschreibung von Sonne, Mond und Aszendent einen eigenen Syntheseabschnitt „Das Zusammenspiel deiner Grundpfeiler“.
- Die Synthese verbindet die drei tatsächlich vorhandenen Zeichenpositionen und vergleicht ihre Elemente. Sie formuliert Gemeinsamkeiten bzw. unterschiedliche Erfahrungsweisen vorsichtig und nicht-deterministisch.
- Fehlt Sonne, Mond oder Aszendent, wird keine vollständige Dreier-Synthese erzeugt. Häuser, Herrscher und Aspekte werden nicht vorgetäuscht, sondern als notwendige nächste Vertiefung benannt.
- Integrationstest prüft die konkrete Verbindung der drei Grundfaktoren. Ephemeridenkern und Berechnungslogik unverändert.


## Neuer Wunsch – Mundanastrologie als eigene Kategorie
- Nutzerwunsch aufgenommen: **Mundanastrologie** soll in ASTRALIUM eine eigene Kategorie/einen eigenen Bereich erhalten, nicht nur als einzelner Horoskoptyp in einer allgemeinen Liste stehen.
- Inhaltliche Richtung: Horoskope für Länder und Städte sowie kollektive Ereignisse und gesellschaftliche Entwicklungen. Referenzdaten und astrologische Methode müssen später transparent festgelegt werden.
- Als geplante Funktion dokumentiert; aktuell keine Umsetzung und keine Änderung an Berechnung oder Radix-Priorität. Zuerst bleibt die professionelle, zusammenhängende Radix-Textdeutung vorrangig.


## Radix-Deutung – Herrscher des Aszendenten (30.11.2026)
- Die ausführliche und professionelle Deutung enthält jetzt einen eigenen Abschnitt zum traditionellen Herrscher des Aszendenten.
- Grundlage ist das tatsächliche Aszendentenzeichen und dessen klassischer Herrscher. Wenn dessen Position vorhanden ist, werden Zeichen, Haus (nur bei vollständigen Hausspitzen), vorhandene Hauptaspekte und Rückläufigkeitsmarkierung einbezogen.
- Fehlt die Herrscherposition, wird dies ausdrücklich benannt; Zeichen-, Haus- und Aspektdeutung werden nicht erfunden.
- Tests prüfen eine vorhandene Mars-Position im Zeichen Waage/Haus 7 sowie den fehlenden Venus-Datensatz.
- Änderungen bleiben auf `development`; Ephemeriden-Engine, Lizenzsystem, TSL1, Licence Studio, Topf Secret und `main` bleiben unangetastet.
- CI für diesen Schritt: nachfolgender Workflow-Lauf ist maßgeblich.


## Neuer Produktentscheid – Startseite, Begrüßung und Navigation (01.12.2026)
**Status: verbindlich geplantes UX-Konzept, noch nicht implementiert.** Der Nutzer möchte, dass Ideen, Entscheidungen und offene Punkte laufend in den Handoff-Dateien festgehalten werden.

### Persönliche Startseite
- Hauptnavigation auf der Startseite mit **Symbolen/Icons und kurzen Beschreibungen**, nicht mit großen Bildkacheln.
- Dunkles Navy-/Schwarzblaues Erscheinungsbild mit goldenen Akzenten passend zum bestehenden ASTRALIUM-Auftritt.
- Oben ASTRALIUM-Branding und Drei-Striche-Menü.
- Zentral eine persönliche Begrüßung mit echtem Vornamen, einem wechselnden astrologischen Titel und einem poetischen Sternengedanken.
- Beispielaufbau: **„Guten Abend, Sandra“** / **„Sternenwanderin ✨“** / darunter ein wechselnder Spruch. Den Vornamen nur einmal nennen; niemals „Guten Abend, Sandra“ plus „Seelenleserin Sandra“ direkt darunter.
- Begrüßungssprüche bzw. Titel sollen automatisch rotieren, z. B. beim Öffnen der Startseite. Möglichst keine direkte Wiederholung der zuletzt angezeigten Kombination. Tageszeitabhängige Begrüßung (Guten Morgen/Tag/Abend/Nacht).
- Beim ersten Start nach dem Vornamen fragen; den Namen lokal im Nutzerprofil speichern und später änderbar machen.
- Für wechselnde Titel eine passende Anredeform berücksichtigen (z. B. Seelenleserin/Seelenleser, Sternenwanderin/Sternenwanderer, Himmelsdeuterin/Himmelsdeuter, Hüterin/Hüter der Sterne). Die Auswahl/Ermittlung der Anredeform muss respektvoll und änderbar sein; nicht aus dem Vornamen ableiten.
- Beispiel-Sternengedanke: „Der Mond bewahrt die Geheimnisse der Nacht – und die Sterne laden dich ein, deine eigene Geschichte zu entdecken.“
- Begrüßungsbild/Illustration mit Mond und Sternenhimmel ist als Designidee vorgemerkt; Rechte/Lizenz für verwendete Assets beachten.

### Geplante Hauptkategorien auf der Startseite
Die Navigation soll sechs oder weniger klare Haupteinstiege mit Icons bieten. **„Horoskope“ ist eine übergeordnete Hauptkategorie**, unter der die verschiedenen Horoskoparten als Untermenü/Übersicht erscheinen. Der Nutzer hat ausdrücklich klargestellt, dass Geburtshoroskop, Partnerhoroskop, Tierhoroskop und Mensch-Tier-Horoskop nicht als voneinander isolierte gleichrangige Startkacheln verteilt werden sollen, sondern unter dem gemeinsamen Bereich „Horoskope“ zusammengehören.

Vorgesehene Inhalte unter **Horoskope** (bestehende Funktionsplanung bündeln und ergänzen):
- Geburtshoroskop / persönliches Radix
- Partnerhoroskop
- Synastrie (als eigene Vergleichsmethode innerhalb/aus dem Partnerhoroskop erreichbar)
- Composite-Horoskop
- Davison-Horoskop
- Familienhoroskop
- Kinderhoroskop
- Tierhoroskop
- Mensch-Tier-Horoskop / Mensch-Tier-Synastrie
- Freundschafts- und weitere Beziehungs-/Gruppenhoroskope
- Jahreshoroskop
- Tages-, Wochen- und Monatshoroskop
- Transit-Horoskop / aktuelle Zeitqualität
- Solarhoroskop (Solar Return) und Lunar Return
- Berufungs-, Berufs- und Finanzthemen
- Seelenplan sowie „Warum bin ich hier?“ als gewünschte persönliche/spirituelle Auswertungsangebote; fachliche Ausgestaltung später gemeinsam definieren.

Weitere mögliche Hauptbereiche der Startseite:
- **Mundanastrologie** als eigener Hauptbereich (bereits früher ausdrücklich gewünscht), nicht nur als Unterpunkt von Horoskope.
- **Planeten & Transite** nur dann als eigene Kategorie, wenn es als Wissens-/Live-Himmel-Bereich klar von den persönlichen Transit-Horoskopen abgegrenzt ist; persönliche Transit-Auswertungen gehören unter Horoskope.
- **Mond & Zyklen** als eigener Wissens-/Kalenderbereich.
- **Astrologie-Wissen** als Nachschlagewerk.
- **Astrogeografie / Astrokartografie** als eigener Bereich oder späterer Einstieg; Relokation und Local Space fachlich getrennt halten.
- **Partnerschaft** kann als direkter Schnellzugriff angeboten werden, soll aber nicht die Partnerhoroskop-Funktion doppelt oder unabhängig vom Horoskope-Bereich verwalten.
- Die endgültige Anzahl und Reihenfolge der Hauptkategorien bleibt gemeinsam zu entscheiden; keine vorzeitige Implementierung.

### Drei-Striche-Menü (Drawer)
- Meine Profile
- Gespeicherte Radixe
- Meine Horoskop-Auswertungen / Berichte
- Favoriten
- Einstellungen
- Erscheinungsbild
- Über ASTRALIUM
- Verwaltungs-/Komfortfunktionen bleiben im Drawer; die astrologischen Hauptfunktionen gehören in die Hauptnavigation.

### UX- und Architekturhinweise
- Begrüßung, Titelrotation und Spruchsammlung als getrennte, lokal verfügbare Bausteine planen (z. B. HomeGreeting/GreetingRepository); offline nutzbar.
- Keine Wiederholung des Vornamens im wechselnden Titel, wenn er bereits in der Hauptbegrüßung steht.
- Startseite soll nach der Begrüßung die Icon-Hauptkategorien zeigen und nicht wie eine Ansammlung beliebiger Einzelmodule wirken.
- Bestehende Radix-Berechnung, Hevelius-/Ephemeriden-Engine, Lizenz-/TSL1-System und Profilberechnungen unverändert lassen, wenn nur die Navigation gebaut wird.
- Umsetzung erst nach gemeinsamer Verfeinerung und Priorisierung der Kategorien. Dieses Konzept ist Planung, kein bereits implementierter Funktionsstand.


## Homescreen- und Horoskop-Navigation – Umsetzung begonnen (01.12.2026)
**Branch: development.** Umsetzung des vom Nutzer priorisierten ersten Schritts.

- Neue Datei lib/screens/home_screen.dart enthält den neuen persönlichen Homescreen und die erste Drawer-/Horoskop-Navigation.
- lib/main.dart startet nach wie vor durch dieselbe Lizenzprüfung und Ephemeriden-Wiederherstellung, routet anschließend aber auf HomeScreen.
- Begrüßung fragt beim ersten Start Vorname und gewünschte Titel-Anrede (weiblich, männlich oder neutral) ab; beide Werte werden lokal mit shared_preferences gespeichert. Begrüßung kann über Stift-Icon bzw. Drawer-Eintrag erneut angepasst werden.
- Begrüßung kombiniert Tageszeit + Vorname, einen automatisch wechselnden Titel und einen wechselnden Sternenspruch. Vorname erscheint nur einmal. Direkte Wiederholung des letzten Spruchs wird durch lokal gespeicherten Index vermieden.
- Hauptbereiche werden als Icon-Karten mit Kurzbeschreibung angezeigt: Horoskope, Mundanastrologie, Mond & Zyklen, Astrologie-Wissen, Astrogeografie, Planeten & Transite.
- Drawer enthält „Profile anlegen“ und eine aufklappbare Kategorie „Horoskope“ mit zunächst nur „Geburtshoroskop“. Weitere Horoskoparten sind im Horoskop-Hub als noch nicht verfügbar markiert, nicht vorgetäuscht.
- Geburtshoroskop führt zur vorhandenen ProfilesScreen; bestehende Profilanlage, Radixberechnung und PDF-Funktionen werden wiederverwendet.
- Einstellungen bleiben über den Drawer erreichbar.
- Bestehende Lizenzprüfung, Ephemeriden-Laufzeit und Berechnung wurden nicht verändert.
- Visueller Mondhimmel ist derzeit als native Flutter-Grafik/Gradient umgesetzt; endgültige Bildillustration kann später mit lizenzgeklärtem Asset ergänzt werden.
- Noch offen: CI/Analyse/Tests/Android-Build für diese Umsetzung verifizieren; Begrüßungsdialog auf echten Geräten prüfen; Icon-Raster und Drawer mit Nutzerfeedback verfeinern. Andere Kategorien sind Navigationseinträge/Platzhalter und noch keine implementierten Funktionen.



## Mensch-Tier-Horoskop – verbindliche emotionale und inhaltliche Leitlinie (01.12.2026)

Diese Funktion ist ausdrücklich **mehr als ein Tierhoroskop oder eine technische Mensch-Tier-Synastrie**. Ihr Herzstück ist die persönliche Deutung des gemeinsamen Lebensabschnitts. Der Nutzer möchte, dass dieser Teil deutlich persönlicher und emotional intensiver wird als die normale Geburtshoroskop-Deutung – berührend, nahbar und im besten Sinne herzzerreißend. Die Texte sollen den Leser emotional erreichen, ohne kitschig, beliebig oder manipulativ zu werden.

### Zwei eigenständige astrologische Ebenen
- **Tier-Geburtshoroskop:** beschreibt – soweit die vorhandenen Geburtsdaten es zulassen – symbolische Wesenszüge, Bedürfnisse und Eigenarten des Tieres.
- **Horoskop des gemeinsamen Lebensabschnitts:** betrachtet den Beginn und die Entwicklung der Verbindung (z. B. erste Begegnung, Einzug, Adoption oder Übergabe). Diese Ebene ist kein Ersatz für das Tier-Geburtshoroskop, sondern ein eigenständiger Schwerpunkt und das emotionale Zentrum der Mensch-Tier-Funktion.
- Geburtsdatum und Datum des gemeinsamen Anfangs müssen getrennt gespeichert, klar bezeichnet und unabhängig voneinander interpretierbar bleiben. Das gemeinsame Anfangsdatum kann alternativ genutzt werden, wenn das Geburtsdatum des Tieres unbekannt ist; wenn beide bekannt sind, sollen beide Ebenen berücksichtigt werden.
- Tier-Geburtszeit ist optional und in vielen Fällen unbekannt. Geburtsort/-land sind hilfreich, aber es dürfen keine unbekannten Zeiten oder astrologischen Faktoren erfunden werden. Zeitabhängige Faktoren (z. B. Aszendent und Häuser) nur verwenden, wenn die Datengrundlage sie trägt; Unsicherheiten klar kennzeichnen.

### Gegenseitigkeit ist zwingend
Die Deutung darf nicht nur beschreiben, was der Mensch dem Tier gibt. Sie muss ebenso herausarbeiten, was das Tier dem Menschen schenken könnte – und umgekehrt:
- Was bietet der Mensch dem Tier: Schutz, Sicherheit, Fürsorge, Freiheit, Geduld, ein Zuhause, Verlässlichkeit?
- Was schenkt das Tier dem Menschen: Nähe, Trost, Freude, Vertrauen, Ruhe, Halt, einen neuen Lebensrhythmus, das Gefühl nicht allein zu sein?
- Was entsteht zwischen beiden, das keiner allein mitbringt?
- Welche Reibungspunkte, Bedürfnisse und Lernaufgaben können im Alltag sichtbar werden?
Die persönlichen Angaben des Nutzers zu Charakter, Eigenheiten und gemeinsamer Geschichte sollen in die Deutung einfließen und nicht bloß als Datenfelder gespeichert bleiben.

### Namens- und Geschlechtsanpassung
- Tiername möglichst natürlich und persönlich verwenden, nicht ständig unpersönlich „das Tier“ schreiben.
- Geschlecht bei der Formulierung berücksichtigen: „er“, „sie“, „Kater“, „Katze“, „Rüde“, „Hündin“ usw., soweit passend und bekannt.
- Bei unbekanntem Geschlecht neutral und respektvoll formulieren.
- Grammatik und Bezüge müssen im gesamten Text konsistent bleiben.

### Gewünschter Erzählbogen
Die gemeinsame Deutung soll sich wie eine persönliche Geschichte entfalten und kann mindestens diese Kapitel enthalten:
1. **Der Anfang eurer Geschichte** – was der Zeitpunkt eurer Begegnung/des Einzugs symbolisch für den gemeinsamen Weg eröffnet.
2. **Was ihr euch gegenseitig gebt** – ausdrücklich beide Richtungen betrachten.
3. **Eure unsichtbare Verbindung** – astrologische Verbindungen und das Gefühl von Vertrautheit/Nähe.
4. **Was ihr voneinander lernen könnt** – Vertrauen, Geduld, Verantwortung, Loslassen, Nähe und Freiraum.
5. **Eure gemeinsame Geschichte** – ein persönlicher, emotional starker Abschluss, der die Bedeutung dieser Verbindung würdigt.

Mögliche sensible Themen dürfen behutsam vorkommen, wenn sie aus den Angaben und der Deutung sinnvoll hervorgehen: ein Tier als Halt in einer schwierigen Lebensphase, wieder erlernte Nähe, Trost ohne Worte, die Angst vor einem Abschied und die Endlichkeit gemeinsamer Zeit. Niemals Tod, Lebensdauer oder konkrete Abschiedsereignisse astrologisch vorhersagen oder dem Nutzer eine unbekannte Lebensgeschichte als Tatsache zuschreiben.

### Stilreferenz / gewünschte emotionale Intensität
Der Nutzer hat ein Beispiel mit Mensch und Kater Gizmo geteilt. Daran wird die gewünschte Richtung deutlich: persönliche kosmische Profile, einfühlsame Beschreibung der unterschiedlichen Wesenszüge, die „Kein-Stress-Zone“, gemeinsame Gemütlichkeit, feine Antennen, kleine Reibungspunkte im Alltag und ein gemeinsames Motto. Das Beispiel dient als Stil- und Intensitätsreferenz, nicht als Quelle für erfundene astrologische Fakten. Insbesondere keine Tier-Sonnenzeichen, Mondzeichen oder chinesischen Tierkreiszeichen aus einem ungefähren Alter oder Charakter ableiten, wenn Geburtsdatum/-daten dafür nicht ausreichen.

Beispiel für die gewünschte Nähe und Wärme (Stilreferenz, kein festes Textbaustein-Muster):
„Vielleicht kam dieses Tier in dein Leben, ohne dass du damals ahnen konntest, welchen Platz es einmal in deinem Herzen einnehmen würde. Vielleicht waren es zunächst nur kleine gemeinsame Momente. Ein Blick, eine Begrüßung, das leise Gefühl, nicht allein zu sein. Und irgendwann bemerkst du vielleicht, dass dieses Wesen längst mehr geworden ist als ein Begleiter. Es ist Teil deines Alltags, deiner Erinnerungen und deiner Geschichte. Es kennt deine Stimme, deine Gewohnheiten und vielleicht auch jene stillen Momente, in denen du selbst kaum Worte findest. Vielleicht ist genau das eines der schönsten Geschenke eurer Begegnung: Ihr müsst nicht dieselbe Sprache sprechen, um euch nahe zu sein.“

### Qualitätsregeln
- Deutlich persönlicher, konkreter und emotional intensiver als das normale Geburtshoroskop; keine austauschbaren Standardabsätze.
- Astrologische Symbolik und tatsächlich eingegebene Beziehungsdetails miteinander verweben. Die Deutung soll nicht nur Faktoren aufzählen.
- Hypothesen dürfen mutig und berührend formuliert werden („Vielleicht …“, „Es könnte sein …“, „Kennst du das Gefühl …?“), aber unbekannte Erlebnisse oder Eigenschaften nicht als sichere Tatsachen behaupten.
- Bei starker astrologischer Konvergenz darf die Sprache deutlicher werden; bei unsicherer Datenlage offen und fragend bleiben.
- Keine erfundenen Geburtsdaten, Zeichen, Häuser, Aspekte, Tierkreiszeichen oder Charaktereigenschaften. Symbolische Deutung klar von gesicherten Eingaben unterscheiden.
- Die Deutung darf emotional sein, ohne wissenschaftliche Gewissheit, Diagnose oder sichere Zukunftsprognose vorzutäuschen.
- Das Ende soll persönlich sein und die wechselseitige Bedeutung der Verbindung würdigen – kein generischer Horoskop-Schlusssatz.



# Übergabe – Mensch-Tier-Horoskop, Profilverwaltung und UI-Kontrast (01.12.2026)

## Verbindliche Projektregeln
- Ausschließlich Branch development; main nur ändern, wenn der Nutzer ausdrücklich „Bitte Main überschreiben“ sagt.
- Package Name / Android Application ID nicht ändern.
- Lizenzsystem, TSL1-Key, Licence Studio, Product Claim und Topf-Secret-Admin-Aktivierung nicht anfassen.
- Ephemeriden-Berechnungsengine nicht ändern, außer nach ausdrücklicher Zustimmung.
- Nach jeder Änderung aktuellen Stand und SHA aus development abrufen; keine parallelen Änderungen an derselben Datei.
- Builds, Tests und APKs nur dann als erfolgreich bezeichnen, wenn der konkrete Actions-Lauf verifiziert wurde.

## Letzter bekannter Git-Stand
- Branch: development
- Letzter Commit: 4a18a5d8381aa7d3105aabbfe63d8d56d9677210
- Commit-Nachricht: Document emotional Mensch-Tier horoscope vision and writing requirements
- Die emotionale Leitlinie für das Mensch-Tier-Horoskop wurde in NEW_CHAT_HANDOVER.md, docs/HANDOFF.md und docs/FUNKTIONEN.md dokumentiert.

## Mensch-Tier-Horoskop – begonnene Implementierung
- lib/models/animal_companion.dart: Tierprofil-Datenmodell mit Verknüpfung zu Menschenprofil, Name, Tierart, Geschlecht, Geburtsdatum und Genauigkeit, optionaler Geburtszeit/-ort/-land, Datum und Art des gemeinsamen Anfangs, optionalem Ort sowie persönlichen Angaben zu Charakter, gegenseitigem Geben und gemeinsamer Geschichte.
- lib/services/animal_companion_store.dart: lokale Speicherung über SharedPreferences.
- lib/screens/animal_companions_screen.dart: Tierprofil-Übersicht und Formular für Tierprofilanlage.
- lib/screens/home_screen.dart: Menüpunkt Profile anlegen enthält Menschenprofil anlegen und Tierprofil anlegen. Unter Horoskope bleiben Geburtshoroskop und Mensch-Tier-Horoskop.
- Tierprofil anlegen öffnet das Formular direkt über openCreateOnStart: true.
- Geschlechtsformen sind vorgesehen (Katze/Kater, Hund/Hündin, Pferd/Stute; sonst Tierart; unbekannt bleibt neutral).
- Noch NICHT umgesetzt: astrologische Tier-Radixberechnung, Mensch-Tier-Synastrie, Deutung des gemeinsamen Lebensabschnitts, emotionaler Textgenerator und PDF für Mensch-Tier.
- Tier-Geburtsdatum und Datum des gemeinsamen Anfangs sind getrennte Datenpunkte. Einzugs-/Adoptions-/Begegnungsdatum ist kein Ersatz für das Tiergeburtsdatum, kann bei unbekanntem Geburtsdatum aber als eigene gemeinsame Ereignisebene genutzt werden.

## Mensch-Tier-Horoskop – verbindliche emotionale Leitlinie
- Diese Deutung soll emotional intensiver und persönlicher als das normale Geburtshoroskop werden.
- Gegenseitigkeit ist zwingend: nicht nur, was der Mensch dem Tier gibt, sondern ebenso, was das Tier dem Menschen schenkt.
- Beide Richtungen: Schutz, Fürsorge, Zuhause, Vertrauen, Trost, Nähe, Freude, Ruhe, Halt und Veränderung.
- Persönliche Tierangaben (Charakter, Eigenheiten, Vorlieben, Beziehungsgeschichte) in die Deutung integrieren.
- Namen und Geschlecht korrekt und natürlich verwenden: Gizmo/er/Kater, Luna/sie/Katze usw.; bei unbekanntem Geschlecht neutral.
- Erzählbogen: (1) Der Anfang eurer Geschichte, (2) Was ihr euch gegenseitig gebt, (3) Eure unsichtbare Verbindung, (4) Was ihr voneinander lernen könnt, (5) Eure gemeinsame Geschichte mit persönlichem, emotional starkem Schluss.
- Sensible Themen wie Trost in schwierigen Zeiten, Nähe ohne Worte, Angst vor Abschied und Endlichkeit gemeinsamer Zeit behutsam behandeln. Niemals Tod, Lebensdauer oder konkreten Abschied astrologisch vorhersagen.
- Mutige, berührende Hypothesen und Fragen sind erwünscht („Vielleicht …“, „Kennst du das Gefühl …?“), aber unbekannte Lebensereignisse oder Eigenschaften nicht als Fakten behaupten.
- Keine Zeichen, Häuser, Aspekte, Tierkreiszeichen oder Geburtsdaten erfinden. Bei fehlender Geburtszeit keine zeitabhängigen Faktoren vortäuschen.
- Gizmo-Beispiel des Nutzers ist Stilreferenz: kosmische Profile, „Kein-Stress-Zone“, Gemütlichkeit, feine Antennen, kleine liebevolle Reibungspunkte und gemeinsames Motto. Nicht aus ungefährem Alter beliebige westliche oder chinesische Tierkreiszeichen ableiten.
- Beispiel-Stil: „Vielleicht kam dieses Tier in dein Leben, ohne dass du damals ahnen konntest, welchen Platz es einmal in deinem Herzen einnehmen würde … Ihr müsst nicht dieselbe Sprache sprechen, um euch nahe zu sein.“

## UI-Kontrast – aktueller Wunsch
- Nutzer zeigte Foto des Geburtsprofil-Datumsdialogs. Besonders Abbrechen und OK waren kaum lesbar.
- Wunsch: alle Menüs, Untermenüs, Dialoge und Funktionen systematisch auf gute Lesbarkeit prüfen, im dunklen ASTRALIUM-Stil.
- Goldene, kontrastreiche TextButton-Aktionen; Bestätigungsaktionen klar sichtbar; dunkle Dialogflächen, helle cremefarbene Texte.
- Datumsdialog: ausgewähltes Datum gold mit dunkler Schrift; Abbrechen/Bestätigen gut sichtbar gold.
- Eingabefelder: helle Labels/Hinweise, klare Rahmen und deutliche Fokusfarbe.
- Zentrale Theme-Anpassungen wurden in lib/main.dart begonnen; Hinweise im Geburtsprofil in lib/screens/profiles_screen.dart aufgehellt.
- Weitere Screens und Untermenüs müssen noch systematisch geprüft werden. Nicht behaupten, dass alle Menüs bereits geprüft oder angepasst sind.

## AKTUELLER BLOCKER – CI NICHT GRÜN
- Letzter Actions-Lauf: Run #413, ID 46754089330, SHA 4a18a5d8381aa7d3105aabbfe63d8d56d9677210.
- Ergebnis: FAILED bei Analyze. Tests und APK-Build wurden übersprungen.
- Fehler in lib/screens/animal_companions_screen.dart: Zeile 380: RegExp-Ausdruck/String literal beschädigt (unterminated string literal und falscher Rückgabetyp RegExp statt String?). Folgefehler bei Zeilen 381, 451 und 452 (fehlende Tokens/Klammern).
- Frühere Versuche, den beschädigten Dateischwanz zu entfernen, haben die Datei nicht vollständig repariert. Vor neuen Features zuerst die gesamte Datei neu prüfen und syntaktisch korrekt wiederherstellen.
- Actions-URL: https://github.com/firetvstick2k2-afk/ASTRALIUM/actions/runs/46754089330
- Aus diesem fehlgeschlagenen Lauf entstand keine neue APK. Keine APK aus diesem Stand zur Installation empfehlen.

## Empfohlene nächste Schritte
1. Zuerst animal_companions_screen.dart vollständig aus aktuellem development abrufen. Den Regex-Validator korrekt schreiben, z. B. als Dart-Raw-String r'^([01]\\d|2[0-3]):[0-5]\\d$' (im Dart-Quelltext jeweils genau ein Backslash vor d). Datei vollständig auf balancierte Klammern und doppelte/abgeschnittene Klassenenden prüfen.
2. Aktuellen Stand von main.dart, profiles_screen.dart, home_screen.dart, Tiermodell und Store frisch abrufen; Theme-Änderungen und Navigation erhalten.
3. Analyse, Tests, Debug-APK und signierte Release-APK über GitHub Actions abwarten. Erst bei grünem Lauf Installations-APK bereitstellen.
4. Danach systematische UI-Kontrastprüfung: Geburtsprofil-Dialog, Tierprofil-Dialog, Datums-/Zeitdialoge, Ortssuche, Einstellungen, Lizenz, Radix, PDF-Exportdialog, Drawer und Untermenüs. Besonders Abbrechen/OK prüfen.
5. Erst danach astrologische Mensch-Tier-Interpretation beginnen. Bestehende Ephemeriden-Engine nicht verändern; zunächst prüfen, welche vorhandenen Berechnungsfunktionen für Tier- und Ereignisdatum wiederverwendbar sind.
6. PDF-Export des Geburtshoroskops nicht umbauen, solange der Nutzer dies nicht ausdrücklich wünscht.
