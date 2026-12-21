# Architecture — UNDERTALE: OVERWRITE

Godot **4.6**, GDScript, rendu *GL Compatibility*, viewport 640×480 (fenêtre 1280×960, filtre nearest).
Tout l'affichage passe par `_draw()` ; les scènes `.tscn` sont minimales (un nœud racine + script).

## Arborescence

```
UndertaleAfter/
├── project.godot                 config (autoloads, input map, 640x480, nearest, GL Compatibility)
├── icon.svg
├── README.md
├── docs/
│   ├── ARCHITECTURE.md
│   └── ASSETS.md
├── autoloads/                    singletons (ordre de chargement = project.godot)
│   ├── GameState.gd              stats joueur, items, flags, checkpoint, to_save_dict/apply_save_dict
│   ├── SaveConflict.gd           Dual-SAVE, stability, pressure, corruption, interférence, conflit, erase/reset
│   ├── Settings.gd               volumes musique/SFX + plein écran, persistés dans user://settings.cfg
│   ├── Audio.gd                  musiques .ogg LMMS (boucle) + SFX WAV (round-robin, volumes Settings)
│   ├── Glitch.gd                 intensité globale du post-process (pulse, boost, base_override)
│   └── Dialog.gd                 façade de dialogue (box, say(), corrupt_text())
├── data/
│   ├── rooms.gd                  class_name Rooms — 5 rooms (fond réel, blockers, énigmes, NPC, SAVE, échos, items, sorties)
│   ├── enemies.gd                class_name Enemies — 4 ennemis secondaires (stats, ACT, attaques, dialogues)
│   └── story.gd                  class_name Story — chapitres, textes d'intro, Sans, fin, boss
├── scenes/                       .tscn minimales
│   ├── Main.tscn                 racine du jeu (machine d'états + calque post-process + tour --tour)
│   ├── Title.tscn                écran-titre
│   ├── Overworld.tscn            overworld (Player + RoomRenderer + HUD + DialogBox + SavePanel + fade)
│   ├── Battle.tscn               combat classique
│   ├── BossFrisk.tscn            boss Frisk 3 phases
│   └── Ending.tscn               choix final + épilogue + résumé
├── scripts/
│   ├── main.gd                   états Title/Overworld/Battle/Boss/Ending, Game Over, reload, --start-at, --tour
│   ├── title.gd                  logo, sous-titre OVERWRITE/CONFLICT, menu BEGIN/CONTINUE/QUIT
│   ├── overworld.gd              déplacement/collisions, interactions, énigmes, échos, SAVE, NPC, pression, sorties
│   ├── player.gd                 CharacterBody2D du joueur — AnimatedSprite2D « Nova » (Pixellab, idle/walk 4 dirs, 64×64)
│   ├── frisk_actor.gd            AnimatedSprite2D Frisk overworld (sprites d'origine 2×, idle/walk 4 dirs)
│   ├── options_menu.gd           panneau OPTIONS (volumes, plein écran, retour)
│   ├── room_renderer.gd          class_name RoomRenderer — fond réel + shader, énigmes, sorties scellées, PNJ, échos, corruption
│   ├── overworld_hud.gd          stabilité, prompt d'interaction, bannière de chapitre
│   ├── dialog_box.gd             boîte de dialogue machine à écrire (portraits, blips, texte glitché)
│   ├── save_panel.gd             panneau SAVE instable (bascule vers les stats de Frisk, interférence)
│   ├── battle.gd                 combat classique (états, menus, boîte, âme, attaques, DOUBLE TIMELINE)
│   ├── boss_frisk.gd             boss 3 phases (Miroir, Vol d'interface, Guerre du SAVE)
│   ├── game_over.gd              Game Over + « But it refused. » + conflit de timeline
│   ├── ending.gd                 choix ERASE / RESET, épilogue, résumé
│   ├── ui_kit.gd                 class_name UiKit — couleurs, police pixel, draw_text(_center), cœur, boîte, barre HP
│   └── glitch_layer.gd           ColorRect plein écran → shader VHS
├── shaders/
│   ├── vhs_glitch.gdshader       déchirures, aberration chromatique, scanlines, grain, vignette
│   └── room_bg.gdshader          corruption du décor (corrupt, sat, t, seed) selon stabilité/pression
├── assets/                       voir docs/ASSETS.md
├── screenshots/                  48 PNG 1280×960 générés par --tour
├── tests/
│   ├── TestRunner.tscn
│   └── test_runner.gd            suite headless (401 assertions)
└── tools/
    ├── cut_frisk_sheet.py        découpe la spritesheet de Frisk en 17 PNG
    ├── process_backgrounds.py    retraite les captures raw/ en décors 1280×960 vieillis/glitchés
    ├── extract_nova.py           recadre les frames Pixellab de Nova (84×84 → 64×64)
    └── generate_audio.py         synthétise les 20 WAV SFX (musiques : .ogg LMMS)
```

## Branchement des événements

```
Title.tscn ──start_new──▶ Main.start_new_game() ─▶ GameState.new_run() ─▶ Overworld
           ──continue_game──▶ Main.continue_game() ─▶ SaveConflict.load_player_into_state()
           ──quit_game──▶ get_tree().quit()

Overworld.gd ──battle_requested(enemy_id, npc_id)──▶ Main.start_battle()
             ──boss_requested──▶ Main.start_boss(1)
             ──title_requested──▶ Main.show_title()

Battle.gd ──finished({outcome: spare|kill|flee|dead, enemy, npc_id})──▶ Main._on_battle_finished()
   spare → GameState.mark_helped + stability +15 → retour overworld (checkpoint) + dialogue de résultat
   kill  → flag killed_ + stability −10 → retour overworld
   dead  → Main._handle_death()

BossFrisk.gd ──finished({outcome: overwritten|dead})──▶ Main._on_boss_finished()
   overwritten → show_ending() ; dead → _handle_death()

Main._handle_death() ─▶ GameOverLayer (game_over.gd) ──done──▶ LOAD du checkpoint → Boss ou Overworld

Ending.gd ──finished──▶ Main.show_title()
```

- `Main` possède aussi le calque `PostProcess` (CanvasLayer 100 + `glitch_layer.gd`) : le shader est
  appliqué par-dessus toutes les scènes et lit `Glitch.get_intensity()`.
- `Dialog` (autoload) garde la référence de la boîte active ; `Dialog.say(lines, {speed})` est
  awaitable et se résout quand le joueur a fait défiler toutes les lignes.
- `SaveConflict` émet `stability_changed`, `frisk_pressure_changed`, `frisk_interference`,
  `timeline_conflict_started/finished`, `suppression_changed`, `frisk_erased_signal` ; le HUD, le
  panneau SAVE, le Game Over et le boss s'y abonnent.
- `Overworld._interact()` est un `match` sur `kind` : `save` (panneau), `echo`, `item`, `npc`, `frisk`.
  Les interactions de test/tour passent par `Overworld.debug_interact(id)`.

## Système Dual-SAVE (`SaveConflict`)

- `user://player_save.json` (sauvegarde du joueur) et `user://frisk_save.json` (celle de Frisk :
  `LV 15`, `0:42:18`, `kills: toriel, papyrus, undyne, mettaton, asgore`, `corrupted: true`).
- `determination_stability` 0–100 (départ 35), `frisk_pressure` 0–100, `suppression` (secondes).
- `get_corruption()` = `clamp((50 − stabilité)/50, 0, 1)×0.22 + pression/100×0.85 − suppression` :
  ~0,07 au départ, ~0,9 près de Frisk.
- `maybe_interfere()` : à chaque écriture de SAVE, chance = `clamp(0.50 − stabilité/220 + pression/300,
  0.12, 0.85)` → interférence (message corrompu, glitch, −2 stabilité).
- `timeline_conflict()` : animation de conflit à la mort (glitch/overwrite/refuse), avant le rechargement.
- `erase_frisk_save()` / `risky_reset()` : les deux fins, persistées dans les deux fichiers.

## Overworld

- `Player` (CharacterBody2D) : vitesses 4 directions, collisions générées par room (`StaticBody2D` des
  murs, props, NPC), animations de marche via sprites `spr_maincharad_0..3/l/r/u`.
- `RoomRenderer` : palette désaturée selon la stabilité (`sat = 0.55 + 0.45×stabilité/100`), sol en
  damier, murs, props (maison, arbre, table, rocher, fissure, herbe, trou), SAVE (étoile jaune),
  échos (fissure magenta ou fleur), items, NPC, Frisk du couloir, fantôme d'écho, particules par
  chapitre, puis surcouche de corruption (scanlines, barres rouges/noires, flash) si corruption > 0.06.
- `_update_pressure()` chaque frame : proximité de Frisk (couloir, `frisk_will`), échos, fleurs → `frisk_pressure`.

## Combat classique (`battle.gd`)

États : `INTRO, MENU, ACT_SUB, ITEM_SUB, MERCY_SUB, FIGHT_AIM, ATTACK_ANIM, RESULT, ENEMY_TALK,
ENEMY_ATTACK, WIN, LOSE`. La boîte interpole sa taille (`box`, `box_target`) ; l'âme a des i-frames
(`invuln`). Les attaques sont générées par motifs définis dans `data/enemies.gd` (pluies, cercles,
projectiles ciblés, vagues « memory ») et `debug_no_attacks` permet aux tests/tour de neutraliser les dégâts.
`ACT > OVERWRITE` calme l'ennemi (`enemy_calmed`), appelle `SaveConflict.suppress()` et `stability_add(8)`.

## Boss Frisk (`boss_frisk.gd`)

États : `INTRO(0), MENU(1), ACT_SUB(2), ITEM_SUB(3), MERCY_SUB(4), FIGHT_AIM(5), ATTACK_ANIM(6),
RESULT(7), ENEMY_TALK(8), ENEMY_ATTACK(9), LOAD_GRAB(10), FRISK_ITEM(11), PHASE_TRANSITION(12),
PHASE3(13), VICTORY(14), LOSE(15)`.

- Boucle : `_battle_loop()` (phases 1–2) : `_player_turn()` → `_resolve_action()` → soin éventuel de
  Frisk (`_do_frisk_item`) → `_enemy_turn()` → retour MENU ou `phase_end`.
- `_transition_to_phase(p)` : texte de transition + checkpoint de phase (`SaveConflict.update_checkpoint("boss", …, p)`).
- Phase 1 : `boss_hp` 240, plancher `P1_FLOOR = 160` ; `_should_frisk_heal()` déclenche `FRISK_ITEM`
  (Butterscotch Pie, +34) quand PV ≤ 205.
- Phase 2 : `boss_hp` 160, plancher `P2_FLOOR = 80` ; UI déplacée (`ui_offsets`) et fissurée (`ui_cracks`) ;
  `_load_grab()` après un coup critique ou ≥ 15 dégâts (5 appuis en 2,6 s ; échec → retour au début de phase) ;
  soin « Instant Noodles » (+20) quand PV ≤ 115.
- Phase 3 : `_phase3_loop()` en vue libre : âme déplacée aux flèches/ZQSD, bouton SAVE `Rect2(265,122,110,42)`
  (constante `SAVE_RECT`), `rewrite` +9 %/s en écrivant, burst OVERWRITE (X) si `determination ≥ 100`,
  âme de Frisk à bloquer, rafales d'attaques ; victoire à `rewrite ≥ 100 %` → `VICTORY` → `_finish()`.
  Alternative de victoire : `ACT > OVERWRITE` ×3 puis `MERCY > Overwrite Save` (−24 PV).
- `_draw_frisk()` assemble les parties découpées (`_load_frisk_parts`) : tête (11 expressions),
  torse (plain/knife/wound), jambes a/b, couteau, avec flash, shake et jitter de glitch.

## Sprites de Frisk en combat (animés)

Spritesheet source : `assets/battle/boss/frisk_parts_sheet_original.png` (419×316). Découpée par
`tools/cut_frisk_sheet.py` en 17 PNG dans `assets/battle/boss/frisk_parts/` (dimensions et alignement
dans `docs/ASSETS.md`). Alignement : tête en (0,0), torse en (4,52), jambes en (6 ou 10,100).
Animation : `_frisk_anim_pose(t)` calcule par frame les offsets/rotations des jambes, du torse, de
la tête et du couteau (respiration, sway, lunge d'attaque, dégâts, soin avec rebond `FRISK_ITEM`,
LOSE, VICTORY, secousses phase 2, dérive phase 3) ; `_draw_frisk_part()` applique la rotation
autour des pivots (hanches/cou). `_draw_frisk()` est appelé en 2× (320, −8) et (72, 36) en phase 3.

Frisk en overworld : `scripts/frisk_actor.gd` (`AnimatedSprite2D`, 8 animations, échelle ×2,
nearest) à partir de `assets/overworld/frisk/` ; utilisé pour Frisk du couloir, le fantôme des échos
et les apparitions (remplace l'ancien dessin procédural).

## Décor, shader et collisions

`scripts/room_renderer.gd` crée un `ColorRect` `bg_rect` (`z_index=-10`) avec
`shaders/room_bg.gdshader` (uniforms `bg_tex`, `corrupt`, `sat`, `t`, `seed`), alimenté par l'image
de la room (`Rooms.rooms[id].bg`, PNG 1280×960 issu de `tools/process_backgrounds.py`) ; le reste
(runes, lanternes, chimes, keypad, sorties scellées, PNJ, objets, échos, particules) est dessiné
par-dessus dans `_draw()`. Les collisions sont les `blockers` de `data/rooms.gd` (murs, obstacles
alignés sur les décors) + la barrière des sorties scellées + les PNJ (retirés quand a.h.p. est aidé).

## Énigmes (`overworld.gd`, `data/rooms.gd`)

Chaque room (sauf le couloir) a un `puzzle` : `{type, flag, hint, ...}`. Types : `runes` (3 plaques
à activer en marchant dessus, `_check_plates`/`debug_check_plates`), `lanterns` (3 interrupteurs qui
basculent aussi leurs voisins, cible `[1,1,1]`), `chimes` (séquence `order`, une erreur remet la
séquence à zéro), `code` (pavé 3 chiffres `code`, `_code_input_frame`/`_code_input` ; verrouillé
tant que `vegetoid_hotland` n'est pas aidé). La résolution (`_solve_puzzle`) pose le flag, +5 de
stabilité, reconstruit collisions/interactables et affiche `solved_lines`. Les sorties portent un
`gate` (flag requis) ; sinon `_do_gate` affiche « THE WAY IS SEALED » + l'indice. Pendant la saisie
du code, `_process` appelle `_code_input_frame()` et n'accepte plus les déplacements du joueur.

## Options (`Settings`, `options_menu.gd`)

`autoloads/Settings.gd` : `music_volume`, `sfx_volume`, `fullscreen`, `load_settings()`,
`save_settings()` (`user://settings.cfg`), `set_*` (clamp + apply + save), `apply()` (met à jour
`Audio.apply_volumes()` et le mode fenêtre, sans effet en headless). `scripts/options_menu.gd` :
overlay OPTIONS (4 lignes), `open_menu()`, `close_menu()`, `_adjust()`, `debug_press()` pour les
tests ; ouvert par `title.gd` (item OPTIONS) et par `overworld.gd` (touche `cancel` quand
`nearest` est vide).

## Audio (`.ogg` LMMS + WAV SFX)

`autoloads/Audio.gd` : `MUSIC_NAMES` (11 noms), `_load_stream(name)` essaie `.ogg` puis `.wav`,
force `loop` sur `AudioStreamOggVorbis`, `play_music(name)` (relance aussi sur `finished`),
`play_sfx(name, db)` (round-robin 6 players), `apply_volumes()` (base −9 dB musique + `Settings`).
Musiques : `title`, `ruins`, `snowdin`, `waterfall`, `hotland`, `corridor`, `boss_mirror`,
`boss_interface`, `boss_save`, `ending`, `gameover` (ce dernier joué par `game_over.gd` ;
`corridor` par le chapitre V via `Story.CHAPTERS[5].music`).

## Tour de captures (`--tour`)

`Main._run_tour()` enchaîne les scènes réelles (titre, Ruines, écho, SAVE, dialogue + combat Froggit
avec FIGHT, ACT > OVERWRITE, MERCY > SPARE, Snowdin, Waterfall, Hotland/Sans, Couloir, boss phases 1→3,
fin) en pilotant le jeu avec `Input.parse_input_event` (événements d'action) et en attendant les états
(le timing de la barre de visée est piloté par `boss.aim_x`). Chaque capture attend
`RenderingServer.frame_post_draw` (avec délai de garde de 900 ms) puis lit la texture du viewport
(1280×960) et l'écrit dans `screenshots/`. Le tour couvre 48 captures (01 → 36, dont options 01b, deux frames idle successives du boss 24a/24b,
énigmes 03b/03c/15b/17b/17c/19a–19d, et la fenêtre de mort 35/36 via `bd.debug_hurt(99)`). Sous macOS, lancer avec `--write-movie` pour empêcher le
gel du rendu quand la fenêtre est masquée.
