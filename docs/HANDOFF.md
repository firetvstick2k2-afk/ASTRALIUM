# ASTRALIUM – Handoff

**Stand:** 30.11.2026  
**Repository:** firetvstick2k2-afk/ASTRALIUM  
**Arbeitsbranch:** `development`  
**Letzter dokumentierter Commit:** `7378d69165299c4ff048f4b57b7eee93a598763b`  
**Geräteprüfung:** Nutzer bestätigt, dass der Release-Download nach dem Manifest-Fix funktioniert. Der DE442-Export über „Datei speichern unter …“ wurde auf dem Android-Gerät erfolgreich abgeschlossen. Ein aktueller grüner CI-Lauf für den letzten Commit ist noch nicht verifiziert.  
**Main:** unverändert lassen.

## Neuester Stand – Ephemeriden-Download und Export (30.11.2026)
- Debug-APK lud die JPL-Ephemeriden, Release-APK zuvor nicht. Der Workflow erzeugt die Android-Plattformprojekte dynamisch mit `flutter create .`.
- `.github/workflows/flutter-ci.yml` ergänzt nach der Projekterzeugung ausdrücklich `android.permission.INTERNET` im Hauptmanifest, prüft das Vorhandensein und gibt das Manifest im CI-Log aus. Der Nutzer bestätigte anschließend, dass der Release-Download-Fix geholfen hat.
- Neue Android-Funktion in den Ephemeriden-Einstellungen: **„Datei speichern unter …“**. Nutzer bestätigte den vollständigen Export von `de442.bsp`.
- Export wird blockweise ausgeführt, damit die ca. 115-MB-Datei nicht vollständig in den Arbeitsspeicher geladen werden muss. Vor dem Export wird die lokal installierte Quelldatei über den bestehenden SHA-256-Check validiert.
- Export verwendet Android Storage Access Framework / Ordnerauswahl; die UI zeigt Fortschritt und eine Erfolgsmeldung.
- Relevante Dateien: `lib/screens/settings_screen.dart`, `lib/infrastructure/ephemeris/ephemeris_runtime.dart`, `lib/services/ephemeris_download_service.dart`, `pubspec.yaml`, `.github/workflows/flutter-ci.yml`.
- Wichtige Abgrenzung: Release-Download-Fix und DE442-Export wurden vom Nutzer auf dem Gerät bestätigt. Ein separater DE440s-Exporttest und der aktuelle CI-Status des letzten Commits sind noch offen.
- Ephemeriden-URLs, Prüfsummen und bestehende Download-/Importvalidierung wurden nicht absichtlich geändert. Lizenzsystem, Schlüssel und Licence Studio blieben unangetastet.

## Aktueller technischer Stand

### Geburtsprofile und Radix
- Geburtsprofile speichern optional den Geburtsnamen und die Genauigkeit der Uhrzeit (`exact`, `approximate`, `unknown`). JSON-Altbestände ohne diese Felder bleiben lesbar; vorhandene Uhrzeiten werden als exakt interpretiert, fehlende als unbekannt.
- Die Profileingabe bietet die drei Zeitgenauigkeitsoptionen. Bei unbekannter Uhrzeit wird keine Uhrzeit geraten und die Radix-Berechnung blockiert; bei ungefährer Uhrzeit wird die Radix sichtbar als Näherung gekennzeichnet (ASC/MC/Häuser können abweichen).
- Geburtsortsuche mit auswählbaren Treffern speichert Koordinaten, Land und IANA-Zeitzone im Geburtsprofil.
- `CalculateProfileRadix` führt Profile über `IanaBirthChartInputResolver` und die aktive Ephemeriden-Engine zur Berechnung.
- Historische IANA-Zeitzonen werden für die Umrechnung lokaler Geburtszeit nach UTC verwendet. Fehlende Geburtszeit sowie nicht eindeutige/nicht existente DST-Zeiten werden nicht geraten.
- Radix-Ergebnis enthält reale Engine-Positionen, Aszendent, MC und Häuserspitzen, soweit von der Berechnung geliefert.
- `RadixPreview` zeichnet echte Positionen, Tierkreisring, vorhandene Häuserspitzen, ASC/MC-Achsen und jetzt auch berechnete Hauptaspekt-Verbindungen.
- `RadixScreen` listet zusätzlich erkannte Hauptaspekte mit Orbis.
- Fehlerkorrektur vom 29.11.2026: `RadixScreen` wertet `ChartCalculationResult.isValid` aus, bevor Ergebnisdetails als erfolgreich dargestellt werden. Ungültige Ergebnisse werden wie ein nicht vorhandenes Ergebnis behandelt; die Radix-Vorschau zeigt den neutralen Platzhalter.
- Regressionstest in `test/widgets/radix_preview_test.dart` deckt diesen Fall ab (ungültige Engine-ID).

### Hauptaspekte – neu integriert
- `lib/domain/astrology/aspect_calculator.dart`: Konjunktion, Sextil, Quadrat, Trigon und Opposition.
- Standard-Orben: 8° / 6° / 7° / 7° / 8°. Das sind konfigurierbare Anwendungs-Defaults, keine universellen astrologischen Regeln.
- `CalculateRadix` berechnet Aspekte an der Anwendungsgrenze aus den vom Engine-Ergebnis gelieferten ekliptischen Längenpositionen.
- `ChartCalculationResult` enthält eine unveränderliche Aspektliste und `withAspects` zur Anreicherung.
- `CalculateProfileRadix` verwendet bereits `CalculateRadix`; damit durchläuft auch der Profil-Workflow die Aspektberechnung.
- Die Ephemeriden-Engine und ihr Port/Vertrag wurden für diese Funktion nicht geändert.
- Applying/separating wird nicht behauptet, da die aktuelle Positionsstruktur keine Längengeschwindigkeit bereitstellt.
- Aspekte werden nur aus real gelieferten Positionen berechnet; es gibt keine geschätzten Aspektlinien.

## Letzter CI-Stand
- CI #169, Run `46306718429`, HEAD `7dec92c5f32d11307dea92a048b19fb6a07c2190`: vollständig erfolgreich.
- Android: Analyse, Tests, Debug-APK-Build und Upload des Artefakts `astralium-android-debug` erfolgreich.
- iOS: Analyse, Tests und unsigned Build erfolgreich.
- CI #162, Run `46191504426`, war der vorherige vollständig grüne Vorgängerstand.
- Frühere CI-Läufe #152, #153 und #158 sind historische Zwischenstände; CI #169 ist der aktuelle maßgebliche grüne Stand.

## Funktionsplanung
- `docs/FUNKTIONEN.md` ist der lebende fachliche Funktionskatalog.
- Getrennte Bereiche für klassische, traditionelle und moderne Astrologie.
- Gewünschte Bereiche: Partnerhoroskop, Familienhoroskop, Kinderhoroskop, Tierhoroskop; außerdem Synastrie, Composite, Davison, Prognosemethoden, Solar/Lunar Return, Drakonisch, Persona, Harmonische, Fixsterne, Asteroiden, Astrogeografie, Relokation, Local Space, Horary, Electional und Mundanastrologie.
- Planung ist klar von bereits implementierten Funktionen zu unterscheiden.
- Astrodienst (astro.com) und die vom Nutzer bereitgestellte Beispiel-Preisliste dienen als Ideen-/Recherchequellen. Keine Texte, Preise oder geschützten Inhalte übernehmen.

## TSL1-Lizenzintegration
- Globale App-Zugangssperre ist jetzt aktiviert: `MaterialApp.builder` zeigt bei fehlender, ungültiger oder nicht wiederherstellbarer Lizenz ausschließlich die Lizenzseite. Das gilt über alle App-Routen hinweg; auch eine Deaktivierung verdeckt die App unmittelbar. Erst Status `active` gibt den Navigator-Inhalt frei.
- Der Lizenzbildschirm weist darauf hin, dass ASTRALIUM nur mit gültiger Lizenz nutzbar ist.
- Nur der öffentliche EC-Prüfschlüssel wird in ASTRALIUM verwendet. Privater Hauptschlüssel, Licence Studio, Topf Secret und dessen separate Admin-Aktivierung bleiben unverändert.
- Gemeinsamer signierter Produkt-Claim `topf_secret` bleibt unverändert; Generator wird nicht verändert.
- Offline-Prüfer: `lib/infrastructure/licensing/tsl1_license_verifier.dart`; Dienst: `lib/services/tsl1_license_service.dart`.
- Token werden über `flutter_secure_storage` abgelegt und beim Start offline verifiziert.
- Reale Android-/iOS-Geräteprüfung der nativen sicheren Speicherung bleibt offen.

## Verbindliche Regeln
1. Ausschließlich auf `development` arbeiten.
2. `main` nur nach der ausdrücklichen Formulierung „Bitte Main überschreiben“ verändern.
3. Vor Änderungen bestehender Dateien aktuellen GitHub-Inhalt und Blob-SHA abrufen.
4. Keine privaten Schlüssel, Passwörter oder Kundendaten committen.
5. Tests und Builds erst nach bestätigtem CI als erfolgreich bezeichnen.
6. Flutter-Paketkennung `horoskopium` und Application-ID nicht ohne ausdrückliche Entscheidung ändern.
7. Licence Studio, produktiven privaten Schlüssel, gemeinsamen TSL1-Produkt-Claim und Topf Secret Admin-Aktivierung nicht verändern.

## Nächste Schritte
1. Radix-Darstellung fachlich und visuell prüfen: Zeichenring-Orientierung, Hausachsen, Glyphen-Kollisionen und Aspektlinien. Die Quellcode-Prüfung bestätigt aktuell ASC links und die Zuordnung der Längengrade relativ zum ASC; die tatsächliche optische Wirkung und Kollisionen müssen noch anhand einer Geräteansicht geprüft werden.
2. Zusätzliche Tests für Aspektdarstellung/Geometrie und Ergebnisdaten ergänzen.
3. Unabhängige Referenztests für Ephemeriden und Häusersysteme vervollständigen.
4. Native sichere Speicherung auf echten Android-/iOS-Geräten prüfen.
5. Open-Meteo-Nutzungsbedingungen/Attribution für kommerzielle Nutzung klären; ebenso Rechte an Fixstern-Daten vor kommerziellem Einsatz.
6. Funktionskatalog gemeinsam priorisieren.

## Neuester Entwicklungsstand – Radix-Interpretation begonnen
- Neue Domain-Datei `lib/domain/astrology/radix_interpreter.dart`: reine Interpretationsschicht, getrennt von Ephemeriden- und Aspektberechnung.
- Drei auswählbare Tiefen: Kompakt, Ausführlich und Professionell. Die Auswahl sitzt in einer eigenen Deutungskarte in `RadixScreen`.
- Erste Inhalte: Sonne, Mond, Aszendent, bekannte Planetenfaktoren, Zeichenqualitäten, Hauszuordnung nur bei zwölf gelieferten Hausspitzen sowie die bereits berechneten Hauptaspekte.
- Nicht vorhandene Daten werden nicht ergänzt. Rückläufigkeit wird nur erwähnt, wenn sie im Positionsdatensatz markiert ist. Es werden keine Aussagen zu applying/separating erzeugt.
- Symbolische, nicht-deterministische Einordnung ist Teil der Texte.
- Regressionstests neu: `test/domain/astrology/radix_interpreter_test.dart` (Zeichen/Hauszuordnung, Deutungstiefen, fehlende Häuser, ungültiges Ergebnis).
- **Noch nicht verifiziert:** Flutter Analyze, vollständige Test-Suite, Android-/iOS-Build und Geräteansicht. Erst nach CI-Erfolg als abgeschlossen markieren.
- Bewusste Begrenzung des ersten Ausbaus: noch keine Herrscher-/Dispositorenketten, Würden, Element-/Modalitätsbilanz oder komplexen Aspektfiguren.

## Neuer Nutzerwunsch – Astrokartografie / Wohnort-Linien (30.11.2026)
- Nutzer möchte eine Weltkarten-Funktion, die astrologische Planetenlinien zeigt und hilft, Orte im Hinblick auf Liebe/Partnerschaft, Karriere, Zuhause/Familie und persönliche Entwicklung symbolisch zu vergleichen.
- Fachbegriff: Astro*Carto*Graphy / Astrokartografie / Astrogeografie. Geplant sind die persönlichen Linien der Planeten an ASC, DSC, MC und IC, mit Filter nach Planet/Achse, Kartenzoom, Ortssuche und Anzeige nahegelegener Linien.
- Relokationshoroskop für ausgewählte Zielorte als ergänzende Methode; Local Space bleibt davon und von Astro*Carto*Graphy methodisch getrennt.
- Fachliche Einordnung: z. B. Venus-/DSC-Linien für Beziehungsthemen, Sonne-/Jupiter-/MC-Linien für Sichtbarkeit bzw. Wachstum, Mond-/IC-Linien für Zuhause/Familie. Das sind astrologische Deutungstraditionen, keine wissenschaftlichen Orts-Empfehlungen oder Erfolgsgarantien.
- In docs/FUNKTIONEN.md unter Abschnitt 6 sowie als eigener Nutzerwunsch 16.10 ergänzt. Noch reine Planung, keine Implementierung.


## Radix-Textdeutung – nächster Ausbau
- Element- und Modalitätsbilanz ergänzt: gezählt werden ausschließlich vorhandene Positionen der zehn klassischen Planeten; Mondknoten und Lilith bleiben außen vor.
- Traditionelle Zeichenherrscher und Dispositorenketten ergänzt. Die Zuordnung nutzt die klassischen Herrscher der zwölf Zeichen; moderne Mitherrscher werden bewusst nicht vermischt.
- Dispositorenketten werden nur aus tatsächlich vorhandenen Planetenpositionen gebildet, bei fehlenden Herrscherpositionen transparent beendet und bei Zirkelschluss gekennzeichnet.
- Neue Regressionstests prüfen Element-/Modalitätsbilanz und eine konkrete Herrscherkette.
- Weiterhin offen: CI/Flutter Analyze und vollständige Tests für den aktuellen Stand; noch nicht als erfolgreich verifiziert.


## Radix-Deutung – traditionelle wesentliche Würden (30.11.2026)
- Erste Zeichenwürden für Sonne, Mond, Merkur, Venus, Mars, Jupiter und Saturn in `lib/domain/astrology/radix_interpreter.dart`: Domizil, Exil, Erhöhung und Fall.
- Exakte traditionelle Erhöhungsgrade sind hinterlegt; Positionen nahe dem jeweiligen Grad werden gesondert benannt.
- Die Zuordnung wird ausschließlich für vorhandene Positionen der sieben klassischen Planeten ausgegeben. Es werden keine fehlenden Faktoren ergänzt.
- Triplizitäts-, Term- und Dekanwürden sowie ein numerisches Würden-Punktesystem sind noch nicht umgesetzt.
- Regressionstest für Sonne in Erhöhung, Mond in Erhöhung und Mars im Exil ergänzt.
- Zusätzlich wurde ein fehlerhaft escapeter Zeilenumbruch im bestehenden Radix-Regressionstest korrigiert.
- Änderungen ausschließlich auf `development`; Berechnungs-Engine, Ephemeriden, Lizenzsystem, TSL1, Licence Studio, Topf Secret und `main` blieben unangetastet.
- **Noch offen:** Flutter Analyze, vollständige Tests, Android-/iOS-Build und Geräteansicht für diesen aktuellen Stand sind nicht verifiziert.

## Neuer Nutzerwunsch – zusätzliche Horoskopfaktoren (30.11.2026)
- Nutzer und Ehefrau interessieren sich ausdrücklich für Lilith, nördlichen/südlichen Mondknoten und Chiron; Aufnahme in den ASTRALIUM-Funktionsumfang wurde bestätigt.
- Geplant ist ein eigener Bereich für zusätzliche Horoskopfaktoren mit Zeichen, Haus (nur bei vollständigen Hausdaten), tatsächlich berechneten Positionen, vorhandenen Rückläufigkeitsdaten, Aspekten und verständlichen Deutungen in drei Tiefen.
- Schwarze Mond-Lilith: Mean und True/Osculating unterscheiden; Asteroid 1181 Lilith nicht damit verwechseln. Im bestehenden Positionsmodell sind `lilith_mean` und `lilith_osculating` bereits bekannt und vor einer Implementierung zu prüfen.
- Nördlicher und südlicher Mondknoten werden als gegenüberliegende Achse gemeinsam dargestellt und interpretiert.
- Chiron ist als eigenständiger astronomischer Körper (Zentaur/Kleinplanet) zu behandeln.
- Eine gemeinsame Synthese und spätere Wiederverwendung derselben Interpretationsdaten im PDF sind vorgesehen.
- **Status: reine Funktionsplanung, noch keine Code-Implementierung.** Vor Umsetzung Datenmodell, Ephemeriden-Verfügbarkeit und vorhandene Lilith-Berechnung prüfen; keine fehlenden Positionen erfinden und die Ephemeriden-Engine nicht ungeprüft verändern.
- Deutungen bleiben astrologische Symbolik und werden nicht als wissenschaftlich belegte Aussagen oder sichere Vorhersagen dargestellt.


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
- `radix_interpreter.dart` gruppiert den tatsächlich vorhandenen nördlichen Mondknoten mit dem geometrisch gegenüberliegenden südlichen Knoten. Mean/True-Berechnungsvariante wird ausgewiesen.
- Mean Lilith und True/Osculating Lilith werden getrennt benannt und inhaltlich unterschieden; Asteroid 1181 wird ausdrücklich abgegrenzt.
- Tests decken Achsendarstellung und Lilith-Definitionen ab.
- Chiron ist weiterhin nicht implementiert, da er laut Architekturstand noch nicht aus der Ephemeriden-Engine geliefert wird. Ephemeridenkern unverändert.
- CI für diesen Schritt: Run #275 wurde für den Interpreter-Commit gestartet; der Test-Commit folgte unmittelbar und benötigt einen eigenen vollständigen CI-Nachweis.
- Neu: `lib/domain/astrology/classical_lot_calculator.dart` berechnet Glückspunkt und Geistpunkt aus ASC, Sonne und Mond.
- Sect wird aus der tatsächlichen Sonnen-Hausposition abgeleitet: Häuser 7–12 = Tag, Häuser 1–6 = Nacht. Ohne zwölf gültige Hausspitzen oder ohne Sonne/Mond/ASC liefert der Rechner bewusst kein Ergebnis.
- Tag: Glückspunkt ASC + Mond − Sonne; Geistpunkt ASC + Sonne − Mond. Nacht: Formeln umgekehrt. Längen werden normalisiert und die Punkte den vorhandenen Häusern zugeordnet.
- Integration in `radix_interpreter.dart`: Abschnitt „Klassische Lots“ in ausführlicher/professioneller Deutung, mit Zeichen, Grad, Haus, Sect und Formelhinweis.
- Tests neu: `test/domain/astrology/classical_lot_calculator_test.dart`; Integrationstest in `radix_interpreter_test.dart`.
- Keine Änderung an Ephemeridenkern, Lizenzsystem, TSL1, Licence Studio, Topf Secret oder `main`.
- **CI für diesen Schritt noch nicht geprüft.**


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

## Persönlichere Radix-Texte – erster Ausbau (01.12.2026)
- Nutzerpräferenz präzisiert: astrologische Fachfaktoren wie Planeten, Zeichen, Häuser, Aspekte, Achsen und Konstellationen sollen ausdrücklich sichtbar bleiben; die Texte müssen diese Faktoren jedoch mit persönlicher Ansprache und möglichen Alltagserfahrungen verbinden.
- Zielstil: fachlich nachvollziehbar, direkt an den Leser gerichtet, differenziert und nicht deterministisch. Mögliche Chancen, innere Spannungsfelder und Reflexionsimpulse sollen aus den tatsächlichen Konstellationen abgeleitet werden, nicht aus austauschbaren Floskeln.
- In `lib/domain/astrology/radix_interpreter.dart` wurden die persönlichen Deutungen von Sonne/Mond sowie die Texte zu weiteren Planetenfaktoren ausgebaut. Die Synthese von Sonne, Mond und Aszendent verbindet nun zusätzlich die tatsächlichen Hausstellungen, sofern zwölf Hausspitzen vorhanden sind.
- Regressionstest in `test/domain/astrology/radix_interpreter_test.dart` prüft die persönliche Ansprache und die Einbindung der tatsächlichen Häuser.
- Änderungen ausschließlich auf `development`. Berechnungs-/Ephemeriden-Engine, Lizenzsystem, TSL1, Licence Studio, Topf Secret und `main` wurden nicht verändert.
- Build #298 (Run `46528618082`) auf Commit `9d70253388021e1e32111e442811ff41f1d06b4c` war vollständig erfolgreich: Android Analyze, Tests, Debug-APK und signierte Release-APK.
- Neuester Code-Stand: Commit `7b95d0d19f6eb4844af14d57ca38ab75d181ab01`. CI für diesen finalen Commit ist noch nicht verifiziert; ein vorheriger Lauf wurde durch nachfolgende Commits abgelöst.
- Nächste Schritte: CI für den aktuellen Stand erfolgreich abschließen, anschließend Aspekttexte und die Verknüpfung weiterer Faktoren weiter personalisieren. Keine Zukunftsprognosen als sichere Ereignisse formulieren; astrologische Ausblicke bleiben symbolische Tendenzen und Reflexionsangebote.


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

## Radix-Deutungen – Qualitätsverbesserung nach Nutzerfeedback (01.12.2026)
- Die Aspektberechnung schließt Vergleiche zwischen alternativen Berechnungsvarianten desselben symbolischen Faktors aus: mittlerer/wahrer Mondknoten sowie mittlere/osculierende Schwarze Mond-Lilith. Diese Varianten sind keine zwei unabhängigen Himmelskörper für einen Aspekt miteinander.
- Die Aspekttexte in `radix_interpreter.dart` nennen die tatsächlich beteiligten Faktoren sowie deren Zeichen und – nur bei vollständigen Hausspitzen – Häuser. Die Deutung erklärt je nach Aspektart die mögliche Dynamik, statt dieselbe allgemeine Erklärung zu wiederholen.
- Der pauschale professionelle Reflexionssatz bei jeder Planetenstellung wurde durch faktorbezogene Reflexionsfragen ersetzt.
- Regressionstests ergänzt: keine Aspekte zwischen alternativen Faktorvarianten; konkrete Aspektdeutung mit Zeichen-/Hauskontext; unterschiedliche Reflexionsfragen für Sonne und Merkur.
- Tierprofil-Syntax-/Strukturreparatur: Geburtszeitvalidator ist vollständig geschlossen und prüft HH:MM; Namensvalidator bleibt ein Namensvalidator. Ein doppelter, nach dem Dialog-Klassenende angehängter Formularrest wurde entfernt.
- Aktueller Branch-HEAD zum Zeitpunkt dieser Notiz: `451ba5e7e646dcca8c8498fcd61fba78a9917251`.
- **CI für diesen HEAD noch nicht verifiziert.** Der letzte sichtbare Actions-Lauf #420 lief auf dem früheren Commit `8ed8b67` und scheiterte an dem inzwischen entfernten doppelten Formularrest in `animal_companions_screen.dart`. Für den aktuellen HEAD liegt noch kein auslesbares Check-Run-Ergebnis vor. Keine APK installieren oder als geprüft bezeichnen.
- Unverändert: Ephemeriden-Engine, Package Name/Application ID, Lizenzsystem, TSL1, Licence Studio, Product Claim, Topf-Secret-Admin-Aktivierung und `main`.



## Geburtshoroskop – verbindliche fachliche Qualitätsanforderung für die individuelle Gesamtauswertung (01.12.2026)

Der Nutzer hat die Anforderungen anhand einer Rückmeldung seiner Kollegin ausdrücklich präzisiert. Es geht **nicht primär um schönere Formulierungen oder weniger Wiederholungen**, sondern darum, dass ASTRALIUM die tatsächlich vorliegenden Horoskopdaten fachlich auswertet und daraus eine individuelle, zusammenhängende Deutung erstellt.

### Verbindliches Ziel
- Vollständige, individuelle und tiefgehende Deutung des konkreten Geburtshoroskops – keine Sammlung isolierter Standardbeschreibungen.
- Vorhandene Planetenstellungen, Zeichen, Häuser, Aspekte und Orben müssen tatsächlich miteinander verknüpft und im Gesamtbild interpretiert werden.
- Allgemeine Ausweichsätze wie „Die genaue Bedeutung hängt von Häuserstellung, Aspekten und dem Zusammenspiel mit anderen Planeten ab“ sind zu vermeiden, wenn die dafür nötigen Daten im vorliegenden Horoskop bereits vorhanden sind. Genau diese Zusammenhänge sollen dann untersucht und erklärt werden.
- Für sämtliche Planeten und wichtigen Konstellationen sollen die Wechselwirkungen betrachtet werden: gegenseitige Verstärkung, Abschwächung, Veränderung, Unterstützung und Konflikt.
- Herrscherverhältnisse und Dispositorenketten sollen nicht nur separat aufgelistet, sondern dort, wo die Datengrundlage es trägt, in die konkrete Deutung der jeweiligen Planetenstellung einfließen.
- Einzeldeutungen müssen am Ende zu einer nachvollziehbaren Gesamtsynthese zusammengeführt werden.

### Beispiel für die erwartete Arbeitsweise
Bei „Jupiter im Löwen im 12. Haus“ darf ASTRALIUM nicht bei einer allgemeinen Jupiter-/Löwe-/12.-Haus-Beschreibung stehen bleiben. Es soll die tatsächlich berechneten Aspekte Jupiters zu anderen Faktoren, die relevanten Herrscherverhältnisse und seine Rolle im gesamten Radix prüfen und erläutern, wie diese Faktoren seine symbolische Bedeutung konkret verändern. Das Beispiel ist eine methodische Vorgabe, keine Aussage über ein bestimmtes gespeichertes Nutzerhoroskop.

### Gewünschte Themen der Gesamtauswertung
- Persönlichkeit und Grundprägung
- innere Widersprüche und Spannungsfelder
- emotionale Bedürfnisse
- Beziehungen und Bindungsmuster
- Stärken und unterstützende Anlagen
- Schwierigkeiten und wiederkehrende Herausforderungen
- Entwicklungsthemen und wiederkehrende Lebensmuster
- abschließende Synthese, die die wichtigsten Konstellationen und ihre Wechselwirkungen zu einem Gesamtbild verbindet

### Daten- und Qualitätsregeln
1. Zuerst feststellen, welche konkreten Positionen, Häuser, Achsen und Aspekte aus den tatsächlich vorliegenden Horoskopdaten eindeutig verfügbar sind.
2. Fehlende Zusammenhänge nur dann berechnen, wenn die notwendigen Daten und vorhandenen Berechnungsmöglichkeiten dies zuverlässig erlauben.
3. Keine Positionen, Aspekte, Häuser, Orben, Herrscher oder Lebensmuster erfinden.
4. Bei unvollständiger oder nicht zuverlässiger Datengrundlage die konkrete Lücke benennen und nur die davon betroffenen Aussagen begrenzen.
5. Fakten aus Berechnung/Datenmodell, astrologische Deutung und vorsichtige Hypothesen sprachlich unterscheidbar halten.
6. Astrologie ausdrücklich als symbolisches Deutungssystem behandeln, nicht als wissenschaftlich bewiesene Persönlichkeitsdiagnostik oder sichere Prognose.

### Konsequenz für die bestehende Implementierung
- Die bereits ergänzten aspektbezogenen Texte mit beteiligten Faktoren sowie Zeichen-/Hauskontext sind ein erster Schritt, erfüllen dieses Gesamtziel allein aber noch nicht.
- Auch faktorbezogene Reflexionsfragen, Element-/Modalitätsbilanz, Würden, Dispositorenketten, Aspektfiguren und die Synthese von Sonne, Mond und Aszendent ersetzen keine echte horoskopweite Verknüpfung.
- Der nächste fachliche Ausbau muss deshalb von einer bloßen Textbaustein-Erweiterung zu einer datengetriebenen Interpretations- und Syntheseschicht führen: Sie soll die vorhandenen Radix-Fakten strukturiert erfassen, relevante Wechselwirkungen erkennen und daraus konkrete, belegbare Deutungsaussagen ableiten.
- Vor Implementierung zunächst den aktuellen `radix_interpreter.dart`, die verfügbaren Radix-/Positions-/Aspektmodelle und die vorhandenen Tests auf `development` prüfen. Bestehende Berechnungsdaten wiederverwenden; keine parallele oder ungeprüfte Neuberechnung einführen.
- Ephemeriden-Engine und ihr Vertrag bleiben unverändert. Lizenzsystem, TSL1, Licence Studio, Product Claim, Topf-Secret-Admin-Aktivierung, Package Name/Application ID und `main` bleiben ebenfalls unangetastet.
- Die konkrete Auswertung soll ausführlich, verständlich und direkt sein – ohne ständige theoretische Vorbehalte oder wiederholte Standardfloskeln. Unsicherheit wird nur dort benannt, wo sie aufgrund der tatsächlichen Datenlage besteht.

**Status:** Fachliche Anforderung und Qualitätsziel verbindlich dokumentiert. Eine vollständige horoskopweite Synthese ist damit noch nicht als implementiert oder getestet zu verstehen. Nächster Schritt ist die Prüfung der bestehenden Datenmodelle und Interpretationslogik auf `development`, anschließend ein schrittweiser Ausbau mit Regressionstests und verifiziertem GitHub-Actions-Lauf.


## Build-Korrektur – ungenutzte Aspect-Hilfsfunktion (01.12.2026)

- Der Analyze-Fehler `unused_element` in `lib/domain/astrology/radix_interpreter.dart` wurde behoben.
- Die ausschließlich deklarierte und nirgends verwendete private Methode `_aspectArticle` wurde entfernt; die bestehende Aspektinterpretation bleibt unverändert.
- Code-Commit: `1019bc08475c5cb390fc4b805db666ac41ed2394`.
- Der Commit über die GitHub-Inhalts-API hat keinen neuen Actions-Lauf ausgelöst. Diese Handoff-Aktualisierung dient zugleich als regulärer Push-Trigger für die CI-Prüfung.
- Ausstehend: Analyze, Tests und Android-Build anhand des neuen Actions-Laufs verifizieren.


## Radix-Ausbau – faktorbezogene Verknüpfung von Aspekten und Herrschern (02.12.2026)

- In `radix_interpreter.dart` wurde eine faktorbezogene Beziehungseinordnung ergänzt.
- Jeder Planet/Faktor, für den ein Interpretationsabschnitt erzeugt wird, erhält nun zusätzlich die im `ChartCalculationResult` tatsächlich vorhandenen Aspekte zu anderen Faktoren, sortiert nach Orb und mit der jeweiligen Dynamik (Verbindung, Unterstützung, Spannung oder Polarität).
- Die traditionelle Zeichenherrschaft des Faktors wird in dessen Stellung eingebunden, sofern die Position des Dispositors tatsächlich vorhanden ist.
- Zusätzlich wird sichtbar gemacht, welche vorhandenen klassischen Planeten über ihre Zeichenstellung traditionell von diesem Faktor disponiert werden. Damit wird z. B. Jupiter als Herrscher eines tatsächlich in Schütze stehenden Mars mit diesem Faktor verbunden.
- Es werden ausschließlich bereits gelieferte Positionen und Aspekte verwendet. Keine neuen Aspekte, Häuser oder Ephemeridenpositionen werden berechnet.
- Ein Regressionstest deckt Jupiter im Löwen im 12. Haus mit tatsächlichem Trigon zu Sonne und Mars sowie die Dispositor-Beziehung Jupiter → Mars in Schütze ab.
- Code-Commit: `68efeabcb962fa4bc8226942b8895bc26438c310`.
- Test-Commit: `c3a6bf4f08a84e613a952c099c6fcbb5d104165d`.
- **CI für diesen Stand noch ausstehend.** Der neue Actions-Lauf muss Analyze, Tests und Android-Build bestätigen.
- Nächster fachlicher Schritt nach grüner CI: die faktorbezogenen Aussagen zu einer echten horoskopweiten Gesamtsynthese verdichten, die dominante Verbindungen, wiederkehrende Themen und Spannungs-/Unterstützungsachsen zusammenführt. Die aktuelle Änderung ist ein erster Integrationsschritt, noch nicht die vollständige Gesamtauswertung.


## Radix-Ausbau – horoskopweite Aspekt-Knotenpunkte (02.12.2026)

- Die bestehende Netzwerk-Synthese wurde vertieft: Faktoren mit mindestens zwei tatsächlich gelieferten Aspektverbindungen werden als Knotenpunkte zusammengeführt.
- Verbindungen werden nach Orb sortiert; Zeichen und – sofern die Hausspitzen vollständig vorliegen – Häuser der beteiligten Faktoren werden genannt.
- Unterstützende Aspekte (Sextil/Trigon), Spannungsaspekte (Quadrat/Opposition) und Konjunktionen werden getrennt gezählt und im selben Zusammenhang beschrieben. Der engste Orb wird als geometrische Nähe ausgewiesen, ausdrücklich nicht als objektive Wirkungsstärke.
- Die Synthese verwendet ausschließlich vorhandene Aspekte und Positionen. Keine neue Aspekt- oder Ephemeridenberechnung.
- Regressionstest erweitert: ein Knotenpunkt mit Sonne-Mond-Quadrat und Sonne-Mars-Trigon muss beide Seiten des Netzwerks, Orb-Sortierung und den gemischten Unterstützungs-/Spannungscharakter ausweisen.
- Code-Commit: `eddeecbda9e52ccdb08bbbd771af4a1fed9a8c55`.
- Test-Commit: `5c27086669128b2e3ca699573009ca6d5950f9c9`.
- **CI für diesen Stand noch ausstehend.** Actions-Lauf abwarten und Analyze, Tests sowie Android-Artefakte konkret prüfen.
- Nächster fachlicher Schritt nach grüner CI: wiederkehrende Themen über mehrere Faktoren und Dispositor-Verbindungen stärker in die Synthese integrieren, ohne dieselben Aspektinformationen mehrfach aufzuzählen.

## Radix-Ausbau – wiederkehrende Themen und zusammenlaufende Dispositorwege (02.12.2026)

- Die professionelle und detaillierte Radix-Auswertung ergänzt eine datengetriebene Synthese wiederkehrender Themen.
- Mehrere klassische Planeten im selben Haus werden als gemeinsamer Lebensbereich ausgewiesen, aber nur bei vollständig vorhandenen zwölf Hausspitzen.
- Dispositorwege klassischer Planeten werden anhand der traditionellen Zeichenherrscher verfolgt. Wenn mehrere Wege denselben tatsächlich vorhandenen Herrscher erreichen, wird dieser als gemeinsamer symbolischer Deutungsknoten dargestellt.
- Fehlende Herrscherpositionen werden nicht ergänzt; Zyklen werden begrenzt und nicht als lineare Kausalität dargestellt.
- Die Synthese verwendet nur vorhandene Positionen und Hausspitzen. Ephemeriden-Engine, Aspektberechnung und Berechnungsvertrag bleiben unverändert.
- Regressionstests decken eine Hauskonzentration, zusammenlaufende Dispositorwege und fehlende Hausdaten ab.
- **CI für diesen Stand ausstehend.** Analyze, Tests und Android-Artefakte müssen im neuen Actions-Lauf verifiziert werden.


## Radix-Ausbau – integrierte Gesamtsynthese aus Aspektnetz und Dispositorstruktur (02.12.2026)

- Die neue Sektion **„Gesamtsynthese des Radix“** wird ausschließlich in der ausführlichen und professionellen Deutung ausgegeben. Die kompakte/persönliche Ausgabe bleibt bewusst unverändert.
- Die Synthese verbindet einen Faktor dann ausdrücklich, wenn er sowohl ein horoskopweiter Aspekt-Knotenpunkt (mindestens zwei tatsächlich gelieferte Aspektverbindungen) als auch Ziel mehrerer traditioneller Dispositorwege ist.
- Die Aussage benennt die konkreten Aspektpartner, die Faktoren, deren Dispositorwege zusammenlaufen, sowie die tatsächliche Zeichen- und – sofern verfügbar – Hausstellung des gemeinsamen Faktors.
- Wenn Aspektnetz und Dispositorwege zwar jeweils Schwerpunkte zeigen, aber keinen gemeinsamen Faktor haben, wird diese fehlende Überschneidung ausdrücklich benannt. Es wird keine nicht vorhandene Verbindung konstruiert.
- Es werden nur bestehende Positionen und Aspekte verwendet; keine neue Berechnung, keine Ephemeridenänderung.
- Regressionstest prüft die tatsächliche Verbindung Jupiter–Sonne/Mars und stellt sicher, dass die neue Sektion in der persönlichen/kompakten Ausgabe nicht erscheint.
- Code-Commits: `49ae458b169032d620f03c2cb5c04a8c5d6ea1c8`, `d384aa517a2e57b178e5f8f36c3ebf74ea612bc6`.
- Test-Commit: `de0523aee27b4f44683ba06e5a25017cd916a687`.
- **CI ausstehend:** Analyze, Tests sowie Debug- und signierter Release-APK-Build müssen im Actions-Lauf verifiziert werden.


## Radix-Ausbau – konkrete Häuser der Aspektpartner in Faktor-Deutungen (02.12.2026)

- Die individuelle Faktor-Deutung nennt bei jedem tatsächlich gelieferten Aspekt nun zusätzlich die konkrete Zeichen- und – sofern die zwölf Hausspitzen vorliegen – Hausstellung des Partnerfaktors.
- Damit werden nicht nur die beteiligten astrologischen Themen und der Aspekttyp beschrieben, sondern auch die beiden konkret verbundenen Lebensbereiche sichtbar gemacht.
- Von einem Faktor traditionell beherrschte klassische Planeten werden ebenfalls mit ihrem tatsächlichen Zeichen und, sofern berechenbar, Haus ausgegeben.
- Es werden ausschließlich vorhandene Positionen, Aspekte und Hausspitzen verwendet. Keine neue Berechnung und keine Änderung an der Ephemeriden-Engine.
- Regressionstest erweitert: Jupiter im Löwen/Haus 12 muss die konkreten Zeichen-/Hausstellungen von Sonne und Mars sowie Mars als beherrschten Faktor ausweisen.
- Code-Commit: `8fc61a07d554d2a8cb7c52c86e4affe35b5af6b1`.
- Test-Commit: `1c4ca9a0cdab44032b17ade5a6022a75bef6b0b9`.
- **CI ausstehend:** Analyze, Tests sowie Debug- und signierter Release-APK-Build im nächsten Actions-Lauf verifizieren.



## Radix-Ausbau – gemeinsam beherrschte Häuser in der Gesamtsynthese (03.12.2026)

- Die Synthese wiederkehrender Themen berücksichtigt nun zusätzlich die traditionellen Herrscher der zwölf Hausspitzen.
- Wenn mehrere Häuser im Zeichen desselben klassischen Herrschers beginnen und dessen tatsächliche Planetenposition im Berechnungsergebnis vorhanden ist, werden diese Häuser als symbolisch verbundene Lebensbereiche benannt.
- Die konkrete Zeichen- und – sofern die Hausspitzen vorliegen – Hausstellung des Herrschers wird ergänzt. Seine tatsächlichen Aspekte und seine Dispositorstellung liefern den Radix-Kontext.
- Es werden nur die vorhandenen zwölf Hausspitzen, traditionellen Zeichenherrscher und tatsächlich gelieferten Planetenpositionen verwendet. Fehlende Herrscherpositionen werden nicht ergänzt; bei unvollständigen Hausdaten wird diese Auswertung ausgelassen.
- Regressionstest ergänzt: Bei Whole-Sign-Häusern werden u. a. Haus 1 und Haus 8 als Mars-Häuser erkannt; Mars steht im Testhoroskop tatsächlich in Waage/Haus 7.
- Code-Commit: `08ed0b0a4519ecb71ea634a53cc4c6069d68e7c0`.
- Test-Commit: `56b8073c1ce45e9dae6050dcc076be2c9161f0b7`.
- **CI für diesen Stand ausstehend:** Analyze, Tests sowie Debug- und signierter Release-APK-Build müssen im Actions-Lauf verifiziert werden.


## Radix-Ausbau – Herrscherwege der zwölf Häuser (04.12.2026)

- Neue Synthese `_houseRulerSynthesis` verfolgt für jede der zwölf vorhandenen Hausspitzen den traditionellen Zeichenherrscher bis zu dessen tatsächlicher Radixposition.
- Pro Haus werden Zeichen der Spitze, Herrscherplanet sowie dessen Zeichen- und – wenn bestimmbar – Hausstellung genannt.
- Zusätzlich werden Konvergenzen erkannt: Wenn die Herrscher mehrerer Häuser im selben Radixhaus stehen, wird dieses Zielhaus als gemeinsamer symbolischer Themenbereich beschrieben.
- Die Auswertung läuft nur bei exakt zwölf gelieferten Hausspitzen. Nicht vorhandene Herrscherpositionen werden ausgelassen; es werden keine Positionen, Aspekte oder Hausspitzen berechnet oder ergänzt.
- Die neue Regression prüft u. a., dass die Herrscher von Haus 1 (Widder) und Haus 8 (Skorpion) beide über Mars ins tatsächlich belegte Haus 7 führen.
- Code-Commit: `9949f675b74eb0b065f3a80e59b4469b4e7fc5da`.
- Test-Commit: `5e4f1bad983f8d4ff734f1e9fb8c99ff9f397466`.
- Formatkorrektur: `fe7e7163435f1acd411a066f1dfbd7e3965dca6e`.
- **CI für diesen Stand ausstehend:** Analyze, Tests sowie Debug- und signierter Release-APK-Build müssen im Actions-Lauf verifiziert werden.


## Radix-Textqualität – mittlere Deutung: Kapitel mit konkretem Lebensbezug (23.12.2026)

- Fortsetzung auf development nach geprüftem grünen Run #489 (9b0c20f).
- Die mittlere Ebene eröffnet jede klassische Planetenpassage mit einer eigenen Reflexionsfrage und verknüpft den berechneten Planeten, dessen Zeichenqualität und das tatsächlich bekannte Haus mit einem passenden Lebensbezug. Fehlende Häuser bleiben ausgelassen.
- Das repetitive Schema zur Elementfärbung und der gleiche generische Schlusssatz entfallen in diesen Kapiteln; die eigentliche Elementübersicht bleibt erhalten.
- Die lokalen Aspektverbindungen werden nach enger, unterstützender und spannungsreicher Verbindung gruppiert, ohne für jeden Partner die gleiche Formel zu wiederholen. Die ausführliche Aspektsektion bleibt erhalten.
- Regressionstests prüfen die individuellen Hausbezüge, den Verzicht auf wiederkehrende Standardformulierungen, fehlende Hausdaten und die Gruppierung der tatsächlichen Aspektpartner. Kompakt und professionell bleiben in diesem Paket unverändert.
- Keine neue Ephemeriden-, Haus- oder Aspektberechnung. Main, Paket-ID und Lizenzierung unverändert.
- CI für dieses Paket wurde vor dem Commit noch nicht ausgeführt. Den automatisch gestarteten Run des gemeinsamen Code-/Test-/Dokumentations-Commits prüfen; erst nach grünem Lauf das nächste Textpaket beginnen.
- Offen: Redundanz in den Herrscher-/Dispositor-Kapiteln der mittleren Ebene, echte zusammenhängende mittlere Gesamtsynthese, professionelle Gesamtprüfung einschließlich Varianten der Mondknoten und Lilith.


## Radix-Textqualität – mittlere Deutung: Deutungsebenen zusammenführen (23.12.2026)

- CI-Gate des ersten mittleren Textpakets: Run #490 (51220861026), Commit 8893834, vollständig grün. Analyze, Tests, Debug-/Release-APK-Build und Upload erfolgreich.
- Mittlere Herrscherdeutung des Aszendenten erzählt den tatsächlichen Zeichen-/Hausbezug und nennt höchstens die geometrisch engste berechnete Aspektverbindung. Keine erneute Wiedergabe der ausführlichen Aspekttexte.
- Die zwölf Häuserherrscher werden in der mittleren Ebene knapp mit tatsächlichem Zielhaus und dessen Lebensbereich ausgewiesen. Zusammenlaufende Herrscherwege bleiben sichtbar, ihre vollständigen Ketten stehen ausschließlich in der eigenen Dispositor-Sektion statt zusätzlich in der wiederkehrenden Themenübersicht.
- Neuer mittlerer Abschluss „Dein Horoskop im Zusammenhang“: wählt einen konkret aspektverbundenen klassischen Planeten als Ausgangspunkt (Anzahl der vorhandenen Verbindungen, dann kleinster Orb, stabile Reihenfolge; keine behauptete objektive Wirkungsstärke), verbindet unterstützende, herausfordernde und eng verflochtene tatsächliche Faktoren mit ihren verfügbaren Häusern sowie der tatsächlich vorhandenen traditionellen Herrscherstellung. Fehlende Faktoren werden nicht ergänzt; bei fehlenden Aspekten keine erfundene Synthese. Kompakt und professionell bleiben in dieser Änderung unverändert.
- Regression: Jupiter Löwe/Haus 12 mit Sonne in Haus 8 und Mars in Haus 3, Trigon bzw. Quadrat und Zeichenherrscher Sonne. Testet auch fehlende Aspekte und das Entfernen der redundanten Satzschablone in der mittleren Häuserherrscher-Übersicht.
- CI für dieses Paket noch ausstehend; erst nach grünem Run zur professionellen Deutung wechseln. Keine neue Ephemeriden-, Haus- oder Aspektberechnung. Main, Paket-ID und Lizenzierung unverändert.
- Nächste Schritte: professionelle Synthese von Wiederholungen entlasten, aber konkrete Faktoren und technische Tiefe erhalten; Varianten von Mondknoten und Lilith korrekt gemeinsam einordnen; Beispieltexte abschließend prüfen.

## Radix – mittlere und professionelle Texte (23.12.2026)

- Ausgangsstand b786acc, Flutter CI #491 erfolgreich. Nur development.
- Eine Mondknotenachse zeigt alle gelieferten Varianten mit jeweils gegenüberliegendem Südpunkt. Die Fragen greifen die Zeichen beider Pole auf. Lilith behält die beiden Methodentitel und erläutert das gemeinsame Thema einmal. Die professionelle Ebene nennt den kürzesten Längenabstand.
- Die professionelle Planetenbeschreibung verwendet die individuellen Zeichentexte und Hausbezüge. Die Netzbetrachtung erklärt die Orb-Reihenfolge einmal. Der Abschluss benennt Aspektpartner, Wege über traditionelle Dispositoren und verfügbare Häuser.
- Regressionen für den Übergang 359°/1°, gleiche Lilith-Zeichen und den alleinigen wahren Knoten ohne Häuser ergänzt. Keine Änderungen an Ephemeriden, Kompaktmodus oder Lizenzierung. CI zum neuen Commit in Actions prüfen.

## Mensch-Tier-Horoskop – erste persönliche Lesung

- Unter Horoskope → Mensch-Tier-Horoskop ein verknüpftes Tier antippen. Fünf Kapitel verwenden die eigenen Worte aus dem Profil. Die Auswahl der Motive Trost, Ruhe und Freude ist regelbasiert. Die Texte entstehen lokal.
- Mit aktiver Ephemeride werden Anfang und gesicherte Geburt getrennt betrachtet. Ausschließlich geozentrische Sonnenzeichen, sofern beide UTC-Randzeiten des möglichen Kalendertags übereinstimmen. Erste Gegenüberstellung der Sonnenzeichen von Mensch und Tier. Keine erfundene Geburtszeit, keine Häuser. Ohne Ephemeride bleibt die persönliche Lesung zugänglich.
- Offen bleiben der Ausbau der individuellen Erzählungen, vollständiges Tier-Radix, Aspekt-Synastrie, weitere Ereignisfaktoren, PDF und Geräteprüfung. Tests in test/application/use_cases/companion_reading_test.dart.

## Tierprofil – Rückmeldung zum ersten Praxistest

- Namensbeispiel Gismo. Beide Daten unterstützen Zifferneingabe mit automatischen Punkten und Kalender. Geburtsort und gemeinsamer Anfang nutzen ab drei Zeichen die Online-Suche von Open-Meteo mit Region und verfügbaren Postleitzahlen. Freitext bleibt möglich.
- Die beiden Fragen zum gegenseitigen Geben entfallen ausdrücklich. Die Lesung deutet beide Richtungen eigenständig. Frühere Angaben bleiben als Zitate lesbar. Die menschliche Sonne kann auch bei unbekannter Tiergeburt berücksichtigt werden. Ein Ereigniszeichen wird nur der Beziehung zugeordnet.
