# Was von Empires of Revelation in Age of Empires IV geht

Stand 28.12.2026. Grundlage sind [die erste Partie](https://github.com/TonyR600/empires-of-revelation/blob/main/docs/spielen.md) und die Regeln in `sim/src` des Hauptprojekts. Verglichen habe ich mit der SCAR-Doku, die mit dem Spiel installiert ist (`scardocs`, 2865 Funktionen).

Der Spielmodus läuft im Spiel. Dort geprüft sind alle vier Reiche mit allen Truppen bis Zeitalter IV, Aufstieg, Nachschub, Kampfpunkte, Bündnisse, Sieg, Speichern und Aufgeben. Offen sind Netzpartien und lange Partien (siehe [Prüfstand](README.md#prüfstand)).

**Grundsatz:** Regeln, Bedienung und Namen kommen von Empires of Revelation. Kosten, Zeiten, Lebenspunkte und Kampfwerte bleiben die von AoE4, weil sie dort aufeinander abgestimmt sind.

- **geht**: im Mod umgesetzt
- **bringt AoE4 mit**: das Spiel hat es selbst, der Mod ändert nichts daran
- **teilweise**: umgesetzt mit den genannten Abstrichen
- **offen**: möglich, aber nicht gebaut
- **AoE4 gilt**: möglich, aber absichtlich nicht übernommen
- **geht nicht**: mit offiziellen Mod-Wegen nicht machbar

## Regeln und Werte

| Funktion | Urteil | Wie oder warum |
| --- | --- | --- |
| Gleiche Namen auf Deutsch und Englisch | teilweise | Einheiten, Gebäude, Zeitalter, Einsätze und alle eigenen Texte. Namen hängen in AoE4 am Bauplan. Wo zwei unserer Linien denselben Bauplan teilen, gilt für alle Stufen der Name der Volkstruppe, zum Beispiel Yeoman beim englischen Schützen ab III. |
| Vier Völker | geht | England, Frankreich, HRR und Byzanz haben unsere Namen und die volle Leiste. Andere Völker laufen mit, aber ohne Arbeiter- und Produktionsknöpfe. |
| Startvorrat, sechs Dorfbewohner, keine Späher | geht | |
| Kosten, Zeiten, Lebenspunkte, Angriff, Rüstung, Boni | AoE4 gilt | Das Schere-Stein-Papier der Truppen ist dort ausbalanciert. Unsere Zahlen dazwischen würden es stören. |
| Vier Zeitalter mit unseren Kosten, Aufstieg im Dorfzentrum | geht | Ein eigener Knopf ersetzt die Wahrzeichen. Fehlt noch Vorrat, wird der Aufstieg vorgemerkt. |
| Stufen erforschen | AoE4 gilt | Forschung, Kosten und Zeitalter wie in AoE4, die Stufen tragen unsere Namen. |
| Armbrust ab Ringwall | AoE4 gilt | Kommt wie dort ab Festung. Dafür gibt es den Sergent in England ab Zeitalter I und den Chevalier in Frankreich ab II. |
| Volksvorteile | AoE4 gilt | Jedes Volk hat dort schon eigene Stärken. |
| Volkstruppen (Yeoman, Chevalier, Landsknecht, Waräger) | teilweise | Vorhanden, werden aber in den Gebäuden von AoE4 ausgebildet, nicht in der Burg. |
| Schmiede, Universität, Burgforschung, vier Lehren | AoE4 gilt | Inhalt und Zeitpunkt sind die von AoE4. Unsere vier Lehren würden das Gleichgewicht verschieben und fallen weg. |
| Sieg über das letzte fertige Dorfzentrum, genau ein Sieger | geht | Auch bei gleichzeitigem Fall. Baustellen retten nicht. |
| Offene Karte, höchstens 200 Bevölkerung | geht | |
| Schere-Stein-Papier-Modus | geht | Knopf im Startfenster, dann gibt es nur Speer, Bogen, Reiter und Belagerung. |
| Hühnerhof und Hennen | teilweise | Schafe übernehmen die Rolle: zwei zum Start, Nachwuchs bis vier. Das Tempo ist geschätzt. |
| Rehe, Beeren, Felder | bringt AoE4 mit | |
| Fallen (Hufschlinge, Trittgeflecht) | geht nicht | Im installierten Spiel gibt es keinen Bauplan für Fallen. |
| Mauer, Tor, Turm, Palisade | bringt AoE4 mit | |
| Tarnwald | bringt AoE4 mit | |

## Produktion und Arbeiter

| Funktion | Urteil | Wie oder warum |
| --- | --- | --- |
| Dauerproduktion | geht | ∞ in der Leiste links, auch für mehrere Gebäude. Höchstens eine Einheit wird im Voraus bezahlt. Ein Knopf hält alles an. |
| Vormerken bei fehlendem Vorrat oder Wohnraum | geht | |
| Nachschub zur Auswahl | geht | Truppen wählen, Ziel merken, bestellen. |
| Fünf auf einmal mit Umschalt | geht | |
| Produktionsliste | teilweise | Zeigt vier Vormerkungen, × streicht, ↑ zieht eine an die Spitze. Ziehen mit der Maus und die drei Ansichten fehlen. |
| Arbeiter mit einem Klick verteilen | geht | + und − je Rohstoff. Erst Untätige, dann Leute vom stärksten Rohstoff. Schafe und Wild lässt der Knopf aus, die schickst du von Hand. |
| Arbeiter suchen sich selbst Folgearbeit | bringt AoE4 mit | Nach den Regeln von AoE4, nicht nach unseren. |

## Bedienung und Meldungen

| Funktion | Urteil | Wie oder warum |
| --- | --- | --- |
| Meldung bei untätiger Produktion und knappem Wohnraum | geht | Ein Klick springt zum Ort. |
| Angriffsmeldung | bringt AoE4 mit | |
| Gruppen, Angriffsmarsch, Streife, Stellung halten, Aufstellungen, Befehlskette, Übersichtskarte, Besatzung, Reparatur | bringt AoE4 mit | |
| Bewachen einer eigenen Einheit | offen | Kein fertiger Befehl in der Doku. Ein Skript müsste ständig nachsteuern. |
| Empfohlener Aufbau als Liste | geht | Elf Schritte bis zum Ringwall unten in der Leiste. Sie haken sich selbst ab, × schließt die Liste. |
| Konternetz, Technologiebaum, Feldhandbuch | offen | Im Prinzip als weitere Fenster möglich, das wäre viel Arbeit. |
| Eigene Tasten, Optionen und Ton | geht nicht | Es gelten die Einstellungen von AoE4. Ich fand keine Funktion, mit der ein Mod Tasten anlegen kann. |
| Eigene Mauszeiger | offen | Nicht untersucht. |
| Sprachsteuerung | geht nicht | Skripte haben keinen Zugang zu Mikrofon, eigenen Programmen oder Modellen. Eine Steuerung von außen ist ausgeschlossen. |

## Computergegner

| Funktion | Urteil | Wie oder warum |
| --- | --- | --- |
| Vier Stufen | teilweise | Einsteiger, Leicht, Mittel, Schwer liegen auf den vier Stufen der Lobby. |
| Tempo je Stufe | geht | Zahl der Arbeiter, Zeitpunkt der Aufstiege und frühester Angriff (15, 12, gut 11 Minuten). |
| Taktik (Konter, Hinterhalte, Rückzug) | teilweise | Sie kommt von AoE4. Das Innere dieser KI ist [für Mods nicht offen](https://forums.ageofempires.com/t/ai-modding-in-aoe4/230269). |

## Diplomatie, Punkte, Partie

| Funktion | Urteil | Wie oder warum |
| --- | --- | --- |
| Bündnis anbieten, annehmen, kündigen mit Fristen | geht | 60 Sekunden Angebot, 30 Sekunden Kündigungsfrist und Sperre. Der Computer nimmt an, wenn ein drittes Reich vorn liegt. |
| Punkte und Rangliste | teilweise | Gleiche Regeln. Abgeliefertes wird am Zuwachs der Vorräte gemessen, daher zählt gelegentlich etwas zu wenig. |
| Statistik mit Verlauf und Tabellen | teilweise | Am Ende stehen Punkte in der Leiste, sonst gilt die Auswertung von AoE4. |
| Netzpartie bis acht Spieler | teilweise | Über die Lobby von AoE4. Unsere Klicks gehen dann als Nachricht an alle Rechner, gegen den Computer wirken sie direkt. Mit zwei Rechnern ungetestet. |
| Wiedereinstieg nach Verbindungsabbruch | geht nicht | Dafür gibt es keine Funktion, es gilt das Verhalten von AoE4. |
| Speichern und Laden | teilweise | Über AoE4. Nach dem Laden baut der Mod seine Oberfläche neu auf. Zeitalter und Punkte speichert AoE4 mit. |
| Automatisch alle fünf Minuten speichern | geht nicht | Laut Doku ist automatisches Speichern nur für die Originalkampagne da. |
| Kartentypen mit Startwert | teilweise | Es gelten Karten und Lobby von AoE4. Unsere Kartentypen sind nicht nachgebaut. |
| Eigene Figuren, Gebäude, Musik, Stimmen | offen | Der Mod nutzt nur, was AoE4 mitbringt. Bilder für die Oberfläche kann ein Projekt aufnehmen. Für Figuren und Klänge fand ich noch keinen Weg. |

## Kampagne

**Ruht.** Die Einsätze sind gebaut, stehen aber nicht im Startfenster und liefen noch nie im Spiel ([wieder einschalten](README.md#5-die-ruhende-kampagne)).

Start im Fenster zu Beginn der Partie, mit genau einem Menschen und einem Computergegner. Aufstellung, Vorräte und Aufträge kommen aus `sim/src/campaign`.

| Einsatz | Urteil | Abstriche |
| --- | --- | --- |
| 1, 2, 4, 6 (feste Karten) | teilweise | Aufstellung, Aufträge und Ortswachen mit unserem Takt sind da. Fels, Wald, Straßen und Vorkommen muss man im Editor auf eine Karte malen. Ohne sie fehlt der Engpass am Tor. |
| 3 und 5 (ganze Partien) | teilweise | Spielbar auf jeder Karte. In 5 stehen die beiden Wachdörfer, Ottos Entsatz fehlt. |
| Herrscher mit Vorteil im Umkreis | teilweise | Nur der Name des Gegners. Boni und eigene Figuren fehlen. |
| Vorspann | geht | Sieben Seiten Text im Startfenster, ohne Bilder. |
| Fortschritt, Stadtplan, Wahl des Baus | offen | Ob ein Mod zwischen Partien etwas merken darf, ist ungeklärt. Alle sechs Einsätze sind darum sofort frei. |
