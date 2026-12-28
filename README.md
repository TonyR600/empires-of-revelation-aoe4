# Empires of Revelation for Age of Empires IV

[Deutsch](README.de.md)

A game mode that brings the rules and names of Empires of Revelation, our own strategy game, to Age of Empires IV. Costs, times, hit points and combat values stay those of AoE4, because they are balanced there. All texts in the mod are available in English and German.

**Version 0.1, early release.** Tested in the game against AI opponents only. Multiplayer matches are untested.

## Play

1. In AoE4, open **Mods → All Mods**, search for **Empires of Revelation** and subscribe.
2. Create a skirmish and choose **Empires of Revelation** as the game mode.
3. Play as the English, French, Holy Roman Empire or Byzantines. Other civilizations take part, but without the worker and production buttons.
4. Put opponents on different teams. If teams are left on "?", AoE4 pairs players up on its own.
5. Choose **Free Match** or **Rock, Paper, Scissors** in the start window. Without a choice, the free match starts after one minute.

## What it does

- **Workers:** assign them to food, wood, gold and stone with + and − in the bar on the left.
- **Production:** train units continuously (∞), or reserve them when you lack resources or housing. Reservations start on their own.
- **Reinforcements:** new units march to a point you set.
- **Ages:** advance with a button at the Town Center instead of building a landmark.
- **Diplomacy:** offer, accept and cancel alliances during the match.
- **Victory:** whoever loses their last finished Town Center is out. The last realm standing wins.
- **Points:** a live ranking for gathering, fighting and razing.
- **Rock, Paper, Scissors:** a mode with only spearmen, archers, horsemen and siege.
- **Build guide:** eleven steps to the second age that tick themselves off.

The full comparison with the original game, including what a mod cannot do, is in [FEATURES.md](FEATURES.md) (German).

## Known limits

- Multiplayer and long matches against the AI have not been tested.
- The six campaign missions are in the code but hidden, and have never been run in the game.
- After loading a saved game, some workers stood idle once.

## Build it yourself

You need the AoE4 Content Editor. Create a **Game Mode** project named `Empires of Revelation` in English or German, close the editor, then run this in the folder of this repository:

```powershell
powershell -ExecutionPolicy Bypass -File tools\install.ps1 -Project "$HOME\Documents\Empires of Revelation"
```

Open the project again, close AoE4 and choose **Build → Build Mod**. The [German README](README.de.md) has every step, the test results and what we learned about AoE4 scripting. Code comments are in German.

This repository contains no files from Age of Empires IV. This is a fan project and is not affiliated with Microsoft, World's Edge or Relic Entertainment.
