# Empires of Revelation als Mod für Age of Empires IV

Ein Spielmodus, der die Regeln, Namen und die sechs Einsätze von [Empires of Revelation](https://github.com/TonyR600/empires-of-revelation) in AoE4 nachbaut. Was geht und was nicht, steht in [FEATURES.md](FEATURES.md).

Der Mod ist im Content Editor **gebaut**, lief aber **noch nie im Spiel**. Auf Tonys PC sind die Schritte 1 bis 3 erledigt, weiter geht es dort mit Schritt 4.

## Was hier liegt

| Ort | Inhalt |
| --- | --- |
| `assets/scar/winconditions/eor.scar` | Einstieg |
| `assets/scar/eor/` | Regeln, Produktion, Arbeiter, Diplomatie, Punkte, Gegner, Kampagne, Oberfläche |
| `assets/locdb/` | Texte auf Deutsch und Englisch |
| `tools/generate.pl` | erzeugt Werte, Einsätze und Texte aus `sim/src` und `game/i18n` des Hauptprojekts |
| `tools/install.ps1` | kopiert alles in dein Editor-Projekt |
| `tools/check_blueprints.pl` | prüft unsere Bauplannamen gegen das installierte Spiel |
| `tests/run.pl` | prüft die Skripte ohne Spiel |

Dateien von AoE4 liegen nicht hier.

## 1. Projekt im Editor anlegen

Den Content Editor startest du über Steam oder mit `EssenceEditor.exe` im Spielordner.

1. **Create A New Mod**, dann **Game Mode**, dann **Next**.
2. Template **template with examples**, Game Mode Name `Empires of Revelation`, **Next**.
3. Eine Beschreibung eintragen, sie ist Pflicht. Unter Location steht der Ort (Vorgabe: Dokumente), unter Locale die Sprache. Nimm **Deutsch** oder **English**, andere lehnt das Installationsskript ab.
4. **Finish**, danach den Editor schließen.

Der Editor legt am gewählten Ort den Ordner `Empires of Revelation` an.

## 2. Unsere Dateien hineinkopieren

In diesem Ordner, mit deinem Projektpfad:

```powershell
powershell -ExecutionPolicy Bypass -File tools\install.ps1 -Project "$HOME\Documents\Empires of Revelation"
```

Das Skript

- trägt die Kennung deines Mods ein und ersetzt das Beispielskript der Vorlage,
- entfernt die Beispieloption „Resources Per Minute“, die bei uns nichts bewirkt,
- ergänzt die zweite Sprache und schreibt alle Texte auf Deutsch und Englisch.

Ersetzte Dateien sichert es unter `eor-backup` im Projekt. Mit `-WhatIf` am Ende zeigt es nur, was es täte. Nach jeder Änderung an den Skripten führst du es bei geschlossenem Editor wieder aus und baust neu.

## 3. Bauen

1. Die `.aoe4mod` im Projektordner öffnen. Unten unter **Output** darf keine rote Zeile zu den Texten stehen. Zwei Meldungen „missing alias“ und „mecommand.lua“ sind normal.
2. **Build → Build Mod**. Am Ende steht „Package [Archive] created“ mit einem grünen Balken.

Der fertige Mod liegt danach auch in `Dokumente\My Games\Age of Empires IV\mods\extension\local`, wo das Spiel ihn sucht.

## 4. Testen

1. AoE4 starten, **Einzelspieler → Gefecht**, neue Partie anlegen, in den Einstellungen den Spielmodus **Empires of Revelation** wählen. Lokale Mods tragen einen roten Schraubenschlüssel und laufen nur ohne weitere Mitspieler.
2. Volk England, Frankreich, HRR oder Byzanz, ein Computergegner, eine flache Karte.
3. Im Startfenster **Freies Spiel** oder einen Einsatz wählen. Ohne Wahl beginnt nach einer Minute das freie Spiel.
4. Für das Protokoll das Spiel mit der Startoption `-dev` starten und den Editor über **Attach** verbinden. Unsere Zeilen beginnen mit `[EoR]`.

Darauf achten:

- Erscheinen Startfenster und Leiste rechts? Reagieren die Knöpfe?
- Meldet der Selbsttest nach zwei Sekunden abweichende Kosten?
- Kostet eine bestellte Einheit genau einmal?
- Steigt das Dorfzentrum auf, und schaltet AoE4 dabei die neuen Gebäude frei?
- Zählen besiegte Einheiten in der Rangliste?
- Endet die Partie, wenn du aufgibst?
- Läuft die Partie nach Speichern und Laden weiter?

## 5. Karten für die Einsätze

Die Einsätze 1, 2, 4 und 6 brauchen Gelände, das ein Skript nicht malen kann. Im Editor eine **Crafted Map** mit zwei Startplätzen und mindestens 192 × 192 Metern anlegen. Unsere Koordinaten (x, z) entsprechen dort (x − 96, 96 − z), die Kartenmitte ist unser (96, 96). Fels, Wald und Vorkommen stehen im Hauptprojekt in `sim/src/campaign`. Bis dahin sind die Einsätze auf einer flachen Karte spielbar, aber leichter und ohne Engstellen.

## 6. Veröffentlichen

Erst nach einem erfolgreichen Test und nur durch dich, denn es braucht dein Konto und die Zustimmung zu den Bedingungen. Der Editor lädt den gebauten Mod ins Mod-Portal hoch. Beschreibung und Bild gibst du dort an.

## Prüfstand

| Geprüft | Ergebnis |
| --- | --- |
| Regeln, Oberfläche und Einsätze in der nachgebauten Umgebung | 453 Prüfungen bestanden |
| Funktionsnamen, Zahl und Art der Werte gegen die installierte Doku | keine Abweichung außer den begründeten Ausnahmen in `tests/engine.pl` |
| 233 Bauplannamen gegen das installierte Spiel | alle vorhanden |
| Installationsskript am echten Projekt des Editors | läuft, ein zweiter Lauf ändert nichts |
| Bau im Editor, 28.12.2026 | 18 Dateien, kein Fehler. Ob der Bau die Skripte auch auf Schreibfehler prüft, ist offen |
| Texte im gebauten Mod | 174 je Sprache, Deutsch und Englisch |
| Lauf im Spiel, allein oder im Netz | **nicht getestet** |

Diese Stellen beruhen auf Annahmen und fallen im ersten Lauf am ehesten auf:

- **Oberfläche:** Aufbau und Verknüpfung der Knöpfe folgen veröffentlichten Mods, die Doku beschreibt sie nicht.
- **Klicks im Netz:** Die Felder der Nachricht sind undokumentiert. Der Mod sucht deshalb nach seinem Kennwort.
- **Bezahlen:** Unklar ist, ob AoE4 beim Einreihen selbst abbucht. Der Mod sieht beim ersten Mal nach.
- **Angreifer bei besiegten Einheiten:** Feldname unbekannt. Im schlechtesten Fall fehlen diese Punkte.
- **Zeitalter:** Ob der Aufstieg per Skript alles freischaltet, was sonst ein Wahrzeichen auslöst.

## Werte erneuern und prüfen

In Git Bash, in diesem Ordner:

```bash
perl tools/generate.pl
perl tools/check_blueprints.pl
perl tests/run.pl --teil 1/2 & perl tests/run.pl --teil 2/2; wait
```

`generate.pl` erwartet das Hauptprojekt im Nachbarordner `empires-of-revelation` oder den Pfad als Wert. Die jetzigen Daten stammen aus dessen `main`, Stand a79f72f8.

## Quellen

- Offizielle SCAR-Doku im Spielordner unter `scardocs`
- [Einführung in Mods](https://support.ageofempires.com/hc/en-us/articles/4417116886932-Introduction-to-Age-of-Empires-IV-Mods), [Editor-Grundlagen](https://support.ageofempires.com/hc/en-us/articles/4498212029076-Content-Editor-Basics), [Skripte](https://support.ageofempires.com/hc/en-us/articles/4438362112660-Introduction-to-Scripting), [Fehlersuche](https://support.ageofempires.com/hc/en-us/articles/4467678364052-Script-Debugging). Diese Seiten ließen sich nicht automatisch abrufen, ich kenne sie nur aus Suchergebnissen.
- [Bauplannamen von aoe4world](https://github.com/aoe4world/data)
- [Advanced Game Settings](https://github.com/Woprok/AOE4-AdvancedGameSettings) als Beispiel für den Aufbau eines Projekts. Übernommen ist kein Code, der Mod steht unter GPL-3.0.
