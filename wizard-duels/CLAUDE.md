# Wizard Duels: werkafspraken

Godot 4.7-project (GL Compatibility, GDScript), staand, voor Android. Duels van tovenaar tegen tovenaar: je tekent runen met je vinger om spreuken te doen. Werktitel: Wizard Duels.

- Bouwplan en status: `PLAN.md`
- Deze map is de broncode. De speelbare versie op de website staat in `../game/`; zo werk je die bij:
  1. `tools/build_web.sh <godot>` (maakt `build/web`)
  2. `python3 tools/build_for_site.py build/web ../game`
- Deze repo is openbaar: zet hier geen sleutels, wachtwoorden of persoonlijke informatie in.

## Voor Claude
- Praat Nederlands met de gebruiker, kort en concreet. Alles in de game en de code is Engels.
- Test eerst zelf (hieronder), daarna speelt de gebruiker op pc en telefoon.
- Balansgetallen staan in `balance/` (.tres), niet in code.
- Spreuken volgen op verzoek van de gebruiker (26 dec) Hogwarts Legacy. De namen staan alleen in `balance/spell_names.txt`: `use = 1` is de originele namen, `use = 2` onze eigen. Zet hem op 2 vóór een Play Store-versie. In code en bestandsnamen alleen neutrale ids. Neem geen beelden, geluiden of logo's uit die games over.
- Geen schermtrillen.
- Een spreuk moet leesbaar zijn: tegenstanders tonen hun rune voordat hij vliegt.

## Opbouw
- `scripts/duel/duel_state.gd`: alle spelregels, zonder beeld (ook gebruikt door tests en simulatie). Kant 0 = speler, 1 = tegenstander. Meldt gebeurtenissen via `happened`.
- `scripts/duel/duel_ai.gd` + `balance/opponents/`: computertegenstanders.
- `scripts/duel/rune_recognizer.gd`: vingerstreep naar veeg of rune.
- Spreuken: `balance/spells/` (soort, schade, effecten), `spell_book.gd` (keuze van 4), `spell_screen.gd` (keuzescherm). Vast erbij: `spark` en `shield`. Een nieuwe rune hoort in `SHAPES` van `rune_recognizer.gd`; de test controleert of hij niet op een andere lijkt.
- Spreuken vrijspelen: `challenge` en `goal` in `balance/spells/*.tres`, teksten en tellers in `scripts/challenges.gd`, opslag in `progress.gd`. De effecttekst in het spreukenboek wordt uit de getallen gemaakt (`SpellData.effects()`).
- Spelers van de duelwebsite: `scripts/players.gd`. De site stuurt per postMessage `{type: "wizard-duels-players", me, players: [{id, name}]}` nadat de game `wizard-duels-ready` meldt; het script daarvoor zit in `tools/build_web.sh`. Alleen id en naam, behandel ze als onbetrouwbare tekst. De computer speelt ze.
- Schermen: `start_screen.gd` (start), `menu_screen.gd` (ladder en dagelijks duel), `spell_screen.gd` (spreukenboek), `players_screen.gd`.
- Goed kijken moet lonen: mana terug voor een spreuk verslaan, op tijd uit de baan stappen en een laat schild (`COUNTER_MANA`, `DODGE_MANA`, `PERFECT_MANA` in `duel_state.gd`). Wie gehaast blijft aanvallen (`haste`) wordt door tegenstanders gelezen. Controleer na elke balanswijziging dat blind spreuken gooien minder oplevert dan goed kijken.
- Moeilijkheid: `OpponentData.eased()`. Ladder: 25% milder per verlies tegen de volgende tovenaar; spelers van de site beginnen mild en worden 15% sterker per gewonnen duel. Nooit in het dagelijkse duel.
- Uitleg = een oefenduel (`practice_screen.gd`), eenmalig voor het eerste duel en via "How to play".
- Kleine spreuknamen: minstens 18 px in de 720-breedte; een `~` in `spell_names.txt` is de plek waar een lang woord mag breken.
- Combo's moeten per mana meer opleveren dan één sterke spreuk herhalen; een test bewaakt dat, en `tests/balance_sim.gd -- loadouts` vergelijkt ze in duels.
- Een dagelijks duel telt zodra het begint (`Progress.begin_daily`), daarna schrijft `finish_daily` de uitslag.
- Ladder: op verzoek van de gebruiker (26 dec) docenten en bekende tovenaars uit Harry Potter. Namen, titels en eventueel een ander plaatje staan in `balance/names.txt`, met dezelfde schakelaar als de spreuken: `use = 2` geeft onze eigen namen. Zet beide bestanden op 2 vóór een Play Store-versie. Teken geen gezichten van acteurs na.
- Na winst van een lid van de site staat er een uitdaging klaar om in Discord te plakken (`scripts/challenge.gd`, met de link naar de site). Namen zijn vrije tekst: haal er alles uit wat iemand kan pingen of opmaak geeft.
- `scripts/ladder.gd`: volgorde van de tovenaars. Namen: zie hierboven.
- Vechtstijlen: groep "Fighting style" in `opponent_data.gd`; tests in `tests/unit/test_styles.gd`.
- `scripts/daily.gd`: datum (UTC) bepaalt tegenstander, twist en dobbelstenen. De eerste poging telt. Verander de ladder of twists niet midden op een dag: dan krijgt niet iedereen hetzelfde duel.
- `scripts/ui/duel_screen.gd`: tekent het duel; `menu_screen.gd`: menu; `main.gd`: wisselt schermen.
- Geluid: `scripts/sfx.gd`. Hoe hard: `Progress.volume` (alles, duels, knoppen; 75% = de sterktes in `SOUNDS`), in te stellen in `scripts/ui/sound_panel.gd` vanaf het startscherm en het pauzemenu. Komt er muziek bij, geef die daar een eigen schuif.
- `scripts/progress.gd`: opslag in `user://progress.json`.

## Art
- Interface (op verzoek van de gebruiker, 26 dec: geïnspireerd op Hogwarts Legacy en Harry Potter): messing, donker leer, perkament en zwevende kaarsen. Alles is eigen werk; neem geen logo's, afdelingswapens of beelden uit de films of games over. `NODE_PATH=$(npm root -g) node tools/ui/build_ui.cjs art/ui` tekent de randen, knoppen en het logo (dubbele grootte; `plate_box.gd` rekt ze uit). Kleuren en bouwstenen staan in `ui_style.gd`; tekst op perkament gebruikt de `PEN`-kleuren.
- Spreukeffecten: `scripts/ui/spell_fx.gd` tekent al het licht (vliegende spreuken, inslagen, schilden, vonken) uit één plaatje, `art/fx/effects.png` (`python tools/fx/build_fx.py art/fx/effects.png`). Maximaal 240 deeltjes en minder op trage telefoons (`detail`). Regels: de kleur van een spreuk blijft altijd herkenbaar, geen schermtrillen, geen herhaald flitsen. Volgorde in het duel: zaal en tovenaars, licht (`_fx`), balken en teksten (`_top`).
- Lettertypes: Cinzel (titels, knoppen) en Alegreya (tekst), beide OFL, in `art/fonts/`. Spelersnamen tonen alleen tekens die Alegreya kent.
- Stijl: tekenfilmachtige 3D-tovenaars (niet realistisch, geen gezichten van acteurs) in een kasteelzaal bij nacht (gotische ramen, rode lopers), met Blender gemaakt en als plaatje in het spel gezet (licht voor telefoons).
- Tovenaars (goedgekeurde stijl, 26 dec 2026): `tools/blender/figures.py` (bouwstenen, McGonagall, Dumbledore, speler) en `tools/blender/looks.py` (alle anderen + `member1`-`member10`, elk als een lijstje kleuren en kenmerken). Maken: `python tools/blender/figures.py <map> [naam,naam|all] [houding|all] [24]`, daarna `python tools/blender/pack_sprites.py <map> art/sprites`. Zet in de `.import` van nieuwe plaatjes `compress/mode=1` en `lossy_quality=0.85`, anders wordt de webversie heel groot. Houdingen: `DuelScreen.POSES`; verplaats je een arm, pas dan `WAND_TIP` aan.
- `python tools/blender/build_arena.py <map>` (nodig: `pip install bpy`). Zet `arena.png` daarna om naar `art/sprites/arena.webp`.
- De plek van de banen staat in `duel_screen.gd`; `build_arena.py` print ze als de camera verandert.

## Testen (Godot 4.7.2)
- `godot --headless --import --path .`
- `godot --headless --path . -s addons/gdUnit4/bin/GdUnitCmdTool.gd --ignoreHeadlessMode -a res://tests/unit`
- `godot --headless --path . --script res://tests/balance_sim.gd`: 60 duels per tegenstander. Richtlijn voor de testspeler (kent de trucs niet): van bijna 100% winst bij de eerste twee naar ongeveer 30% bij de kampioen.
- `xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 720x1280 --script res://tests/visual/screens.gd -- out=/tmp/shots`: speelt met nagemaakte vingers en maakt plaatjes.
- `tools/build_web.sh <godot>`: webversie voor de telefoon in `build/web`.
