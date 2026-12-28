# Empires of Revelation als Mod für Age of Empires IV

[English](README.md)

Ein Spielmodus, der die Regeln und Namen von Empires of Revelation, einem eigenen Strategiespiel, in AoE4 nachbaut. Was geht und was nicht, steht in [FEATURES.md](FEATURES.md).

**Version 0.1** ist seit dem 28.12.2026 im Mod-Portal von AoE4 veröffentlicht. Der Spielmodus **läuft im Spiel**, geprüft gegen den Computer. Was noch offen ist, steht im [Prüfstand](#prüfstand). Zum Spielen reicht es, den Mod im Spiel unter **Mods → Alle Mods** zu suchen und zu abonnieren. Die Schritte 1 bis 3 brauchst du nur, um ihn selbst zu bauen.

## Was hier liegt

| Ort | Inhalt |
| --- | --- |
| `assets/scar/winconditions/eor.scar` | Einstieg |
| `assets/scar/eor/` | Regeln, Produktion, Arbeiter, Diplomatie, Punkte, Gegner, Oberfläche und die ruhende Kampagne |
| `assets/locdb/` | Texte auf Deutsch und Englisch |
| `tools/generate.pl` | erzeugt Baupläne, Einsätze und Texte aus `sim/src` und `game/i18n` des Hauptprojekts |
| `tools/install.ps1` | kopiert alles in dein Editor-Projekt |
| `tools/check_blueprints.pl` | prüft unsere Bauplannamen gegen das installierte Spiel |
| `tests/run.pl` | prüft die Skripte ohne Spiel |
| `tests/probe.scar` | Prüfpartie, die sich im Spiel selbst spielt |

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
2. **AoE4 schließen.** Das laufende Spiel sperrt den Mod, der Editor kann ihn dann nicht ersetzen.
3. **Build → Build Mod**. Am Ende steht „Package [Archive] created“ mit einem grünen Balken. Mit **OK** kopiert der Editor den Mod ins Spiel.

Er liegt danach in `Dokumente\My Games\Age of Empires IV\mods\extension\local`, wo das Spiel ihn sucht.

## 4. Spielen

1. AoE4 starten, **Einzelspieler → Gefecht**, neue Partie anlegen, unter **Spielmodus** **Empires of Revelation** wählen. Lokale Mods tragen einen roten Schraubenschlüssel und laufen nur ohne weitere Mitspieler.
2. Volk England, Frankreich, HRR oder Byzanz, ein Computergegner, eine flache Karte.
3. Im Startfenster **Freies Spiel** oder **Schere, Stein, Papier** wählen. Ohne Wahl beginnt nach einer Minute das freie Spiel.
4. Für das Protokoll das Spiel mit der Startoption `-dev` starten und den Editor über **Attach** verbinden. Unsere Zeilen beginnen mit `[EoR]`.

Die Leiste links verteilt Arbeiter, bestellt Truppen und startet den Aufstieg. Spielstände aus einer älteren Fassung des Mods lädt AoE4 nur mit Warnung.

## 5. Die ruhende Kampagne

Die sechs Einsätze sind gebaut, aber ausgeblendet: Erst zählt der Spielmodus. `EOR_CAMPAIGN = true` in `assets/scar/eor/eor_ui.scar` zeigt sie wieder im Startfenster. Im Spiel getestet sind sie nicht.

Die Einsätze 1, 2, 4 und 6 brauchen Gelände, das ein Skript nicht malen kann. Im Editor eine **Crafted Map** mit zwei Startplätzen und mindestens 192 × 192 Metern anlegen. Unsere Koordinaten (x, z) entsprechen dort (x − 96, 96 − z), die Kartenmitte ist unser (96, 96). Fels, Wald und Vorkommen stehen im Hauptprojekt in `sim/src/campaign`. Bis dahin sind die Einsätze auf einer flachen Karte spielbar, aber leichter und ohne Engstellen.

## 6. Veröffentlichen

Im Spiel unter **Mods → Meine Mods** den gebauten Mod wählen, dann **Mod veröffentlichen**. Ein neuer Stand überschreibt den alten. Version und Beschreibung stehen in `tools/install.ps1` (`$version`, `$about`), das Bild ist `assets\mod.png` im Editor-Projekt. Einspielen und Bauen gehen voraus.

## Prüfstand

| Geprüft | Ergebnis |
| --- | --- |
| Regeln, Oberfläche und Einsätze in der nachgebauten Umgebung | 512 Prüfungen bestanden |
| Funktionsnamen, Zahl und Art der Werte gegen die installierte Doku | keine Abweichung außer den begründeten Ausnahmen in `tests/engine.pl` |
| 234 Bauplannamen gegen das installierte Spiel | alle vorhanden |
| Installationsskript am echten Projekt des Editors | läuft, ein zweiter Lauf ändert nichts |
| Bau im Editor, 28.12.2026 | 19 Dateien, kein Fehler |
| Texte im gebauten Mod | 178 je Sprache, Deutsch und Englisch |

### Im Spiel, 28.12.2026

**Prüfpartie im jetzigen Stand:** England, Frankreich, HRR und Byzanz, von selbst gespielt bis Zeitalter IV ([so geht sie](#im-spiel-prüfen)). 187 Punkte gut, 0 Skriptfehler, drei Abweichungen. Zwei davon waren Fehler im Mod, sind behoben und in einer zweiten Partie bestätigt (7 gut, 0 Fehler).

| Geprüft | Ergebnis |
| --- | --- |
| Truppen | alle 107 Bestellungen quer durch vier Zeitalter und vier Völker werden ausgebildet, zu den Preisen von AoE4 |
| Stufen | 43 von 44 Forschungen schalten die Leiste um. Landsknecht IV war nach 150 Sekunden noch nicht fertig, wohl weil drei Forschungen in derselben Kaserne warten. Nicht nachgemessen |
| Aufstieg | alle vier Reiche erreichen alle vier Zeitalter |
| Nachschub | die neue Einheit rückt zum gemerkten Ort aus |
| Punkte für den Kampf | **war kaputt:** besiegte Einheiten zählten nie. Behoben |
| Sieg | **war kaputt:** Ruinen zählten weiter als Dorfzentrum, besiegte Reiche schieden nicht aus. Behoben, der Letzte gewinnt |
| Diplomatie | Bündnis und Kündigung nach 30 Sekunden |

**Von Hand im jetzigen Stand:** England gegen einen Computergegner, etwa fünf Minuten, kein Skriptfehler.

| Geprüft | Ergebnis |
| --- | --- |
| Wohnraum | **war kaputt:** jedes Reich begann mit Platz für 200, Häuser brachten nichts. Behoben: Start mit 10, Meldung bei 8, Halt bei 10, nach dem ersten Haus 20 |
| Dauerproduktion | wartet bei vollen Häusern und läuft danach von selbst weiter |
| Vormerken | was nicht bezahlbar ist, wartet. Der Knopf ↑ erscheint ab der zweiten Bestellung, gedrückt wurde er nicht |
| Aufbauhilfe | zählt erledigte Schritte mit |

**Von Hand in Stand `2800d8f`:** England gegen einen Computergegner „Mittel“ (Frankreich), Karte Atacama-Wüste, kurze Partien bis etwa sechs Minuten.

| Geprüft | Ergebnis |
| --- | --- |
| Start | beide Spielarten wählbar, ohne Wahl beginnt das freie Spiel nach einer Minute |
| Arbeiter verteilen | + für alle vier Rohstoffe, − für Nahrung, Holz und Stein |
| Bestellen | Preis wird genau einmal abgezogen |
| Dauerproduktion | bildet Dorfbewohner nacheinander aus |
| Aufstieg zum Ringwall | lässt sich vormerken, beginnt von selbst, zieht 400 Nahrung und 200 Gold ab und schaltet die Gebäude aus Zeitalter II frei |
| Speichern und Laden | Zeitalter, Vorräte, Punkte und Leiste bleiben. Einmal standen danach drei von vier Beerensammlern still |
| Aufgeben | die Partie endet, der Gegner gewinnt |

**Noch nicht im Spiel geprüft:** Netzpartie, eine lange Partie gegen die Computergegner.

Was sich dabei über AoE4 gezeigt hat:

- **Nachrichten:** `Network_CallEvent` kommt gegen den Computer nie an. Der Mod führt Klicks dort direkt aus.
- **Rechte obere Ecke:** Knöpfe eines Mods bekamen dort keine Maus, links schon.
- **Plätze:** AoE4 vergibt sie zufällig, der Computer kann Spieler 1 sein.
- **Vorkommen:** `Misc_FindDepositsOfTypeCloseToPosition` leert seine Ergebnisgruppe nicht und liefert auch Schafe und Symbole der Minikarte.
- **Ruinen:** Zerstörte Gebäude bleiben minutenlang im Bestand des Spielers. Erst `Entity_IsAlive` trennt sie von stehenden.
- **Besiegte Einheiten:** `GE_SquadKilled` nennt weder Angreifer noch Besitzer, `GE_EntityKilled` schon.
- **Plätze ohne Team:** Lässt die Lobby das Team offen („?“), bildet AoE4 selbst Teams. Wer jeden gegen jeden will, vergibt verschiedene Teams.
- **Bevölkerung:** `Player_SetMaxPopulation` hebt sofort die aktuelle Grenze, Häuser sind danach wirkungslos.
- **Einreihen:** kostet den Preis selbst. Der Mod erkennt das und zahlt nicht doppelt.

## Im Spiel prüfen

`install.ps1 … -Probe` legt die Prüfpartie mit ins Projekt. Danach bauen und ein Gefecht mit England, Frankreich, HRR und Byzanz starten. Sie bildet in jedem Zeitalter jede Truppe aus, erforscht alle Stufen und prüft Aufstieg, Nachschub, Kampfpunkte, Bündnis und Sieg. Mit `-Probe -Fight` laufen nur Nachschub, Kampf, Bündnis und Sieg. Das Spiel muss mit der Startoption `-dev` laufen, sonst schreibt es kein Protokoll. Das Ergebnis steht unter `LogFiles\AoE4_…\scarlog….txt`, Zeilen mit `[EoR] PRUEF`. **Danach ohne `-Probe` neu einspielen und bauen**, sonst spielt der Mod weiter sich selbst.

## Namen erneuern und prüfen

In Git Bash, in diesem Ordner:

```bash
perl tools/generate.pl
perl tools/check_blueprints.pl
perl tests/run.pl --teil 1/2 & perl tests/run.pl --teil 2/2; wait
```

`generate.pl` erwartet das Hauptprojekt (nicht öffentlich) im Nachbarordner `empires-of-revelation` oder den Pfad als Wert. Die jetzigen Daten stammen aus dessen `main`, Stand a79f72f8.

## Quellen

- Offizielle SCAR-Doku im Spielordner unter `scardocs`
- [Einführung in Mods](https://support.ageofempires.com/hc/en-us/articles/4417116886932-Introduction-to-Age-of-Empires-IV-Mods), [Editor-Grundlagen](https://support.ageofempires.com/hc/en-us/articles/4498212029076-Content-Editor-Basics), [Skripte](https://support.ageofempires.com/hc/en-us/articles/4438362112660-Introduction-to-Scripting), [Fehlersuche](https://support.ageofempires.com/hc/en-us/articles/4467678364052-Script-Debugging). Diese Seiten ließen sich nicht automatisch abrufen, ich kenne sie nur aus Suchergebnissen.
- [Bauplannamen von aoe4world](https://github.com/aoe4world/data)
- [Advanced Game Settings](https://github.com/Woprok/AOE4-AdvancedGameSettings) als Beispiel für den Aufbau eines Projekts. Übernommen ist daraus kein Code.
