# Assets — origine, dimensions, découpes

Les assets d'origine restent dans `/Volumes/DISQUE/Undertale After/Assets/` (non modifiés, non
déplacés). Le projet en contient une copie de travail sous `UndertaleAfter/assets/` (7,6 Mo).
Aucun son, AUCUNE police n'étaient présents dans les assets d'origine : voir « Audio » et « Police ».

## Overworld (`assets/overworld/`)

| Fichier | Dimensions | Usage |
| --- | --- | --- |
| `frisk/spr_maincharad_0..3.png` | 20×30 | Marche bas du joueur |
| `frisk/spr_maincharal_0..1.png` | 20×30 | Marche gauche |
| `frisk/spr_maincharar_0..1.png` | 20×30 | Marche droite |
| `frisk/spr_maincharau_0..3.png` | 20×30 | Marche haut |
| `frisk/spr_mainchara_lie_0.png` | 30×30 | Frisk allongé (non utilisé en jeu, conservé) |
| `frisk/spr_maincharad_pranked_0.png`, `spr_maincharad_shadow_0.png` | 20×30 | Variantes (non utilisées) |
| `chars/monster_kid.png` | 22×29 | Monster Kid (Snowdin, fuit) |
| `chars/papyrus.png` | 27×44 | Fantôme de Papyrus (écho Snowdin) |
| `chars/papyrus_scarf.png` | 27×44 | Écharpe rouge dans la neige |
| `chars/sans.png`, `chars/sans_dark.png` | 25×32 | Sans (PNJ Hotland, version sombre dans la pénombre) |
| `chars/toriel.png` | 32×58 | Toriel (copié, non affiché) |
| `chars/flowey.png` | 25×25 | Flowey (copié, non affiché) |
| `chars/dummy.png` | 20×30 | Mannequin (copié, non affiché) |

## Portraits (`assets/portraits/`)

| Fichier | Dimensions | Usage |
| --- | --- | --- |
| `sans_neutral.png`, `sans_blink.png`, `sans_empty.png` | 40×40 | Portraits de Sans dans la boîte de dialogue (agrandis ×2, 80×80) |
| `papyrus_neutral.png`, `papyrus_mad.png` | 33×50 | Copiés (non affichés) |
| `toriel_neutral.png`, `toriel_mad.png` | 32×32 | Copiés (non affichés) |
| `alphys_neutral.png` | 52×43 | Copié (non affiché) |

## Interface de combat (`assets/battle/ui/`)

| Fichier | Dimensions | Usage |
| --- | --- | --- |
| `battlebg_0.png`, `battlebg_1.png` | 640×480 | Fond du boss (damier sombre) |
| `garbagebg_0.png` | 320×152 | Motif répété (2×2) autour du bouton SAVE en phase 3 |
| `gameoverbg.png` | 640×240 | Fond du Game Over |
| `undertale_title.png` | 320×240 | Logo du titre (affiché à 320×240, centré) |
| `spr_fightbt_0/1.png` | 110×42 | Bouton FIGHT (normal / sélection) |
| `spr_fightbt_center_0/1.png` | — | Variante centre (copiée) |
| `spr_actbt_center_0/1.png` | 110×42 | Bouton ACT |
| `spr_itembt_0/1.png` | 110×42 | Bouton ITEM |
| `spr_sparebt_0/1.png` | 110×42 | Bouton MERCY |
| `spr_savebt_0/1.png` | 110×42 | Bouton SAVE (boss / SAVE points) |
| `spr_mercybutton_normal_0.png`, `spr_talkbt_0/1.png` | — | Copiés (non utilisés) |
| `heart_red_0.png`, `heart_red_1.png` | 16×16 | Âme rouge (curseur de menu / âme en combat) |
| `heart_yellow_0.png`, `heart_blue_0.png`, `heartbreak_0.png` | 16×16 | Copiés (non utilisés) |
| `hpname.png`, `krmeter.png`, `target.png`, `border.png` | — | Copiés (non utilisés ; barres et cadres dessinés en code) |

## Ennemis (`assets/battle/enemies/`)

| Fichier | Dimensions | Usage |
| --- | --- | --- |
| `spr_froggit_0/1.png` | 112×112 | Froggit survivant (combat + PNJ Ruines) |
| `spr_migosp_0.png` | 104×104 | Migosp survivant (combat + PNJ Snowdin) |
| `spr_loox_0/1.png` | 104×120 | Loox survivant (combat + PNJ Waterfall) |
| `spr_vegetoid_0/1.png` | 104×120 | Vegetoid survivant (combat + PNJ Hotland) |
| `spr_moldsmal_0/1.png`, `spr_whimsun_0/1.png`, `spr_dummybattle_0/1.png` | 102×84 / 104×104 / 98×106 | Copiés (non utilisés) |
| `spr_flybullet_0.png`, `spr_butterflybllt_0.png`, `spr_carrotbullet_0.png`, `spr_vegbullet_0.png`, `spr_smallfrogbullet_0.png` | 12×12 à 40×40 | Projectiles (copiés ; les attaques sont dessinées en code) |

## Boss (`assets/battle/boss/`)

| Fichier | Dimensions | Usage |
| --- | --- | --- |
| `spr_strike_0/1.png` | 26×110 | Couteau de Frisk (slash, bullets « knife ») |
| `spr_slice_o_0..5.png` | 26×110 | Éclats de coupe (bullets « slash ») |
| `frisk_parts_sheet_original.png` | 419×316 | Spritesheet source de Frisk en combat (fan art, non modifiée) |
| `frisk_parts/*.png` | voir ci-dessous | 17 parties découpées, utilisées par le boss |

### Découpe de la spritesheet de Frisk

`tools/cut_frisk_sheet.py` (Pillow, grille mesurée par composantes connexes) découpe la planche en
régions fixes (x, y, w, h dans la planche 419×316) :

| Partie | Fichier(s) | Dimensions | Origine (x, y) dans la planche |
| --- | --- | --- | --- |
| Têtes (11 expressions) | `head_smile_red`, `head_neutral_red`, `head_happy`, `head_calm`, `head_blood_red`, `head_smile_red2`, `head_serious_red`, `head_smirk`, `head_shock`, `head_blood_closed`, `head_blood_smirk` | 72×62 | (0,0), (72,0), (178,0), (250,0), (346,8), (0,64), (72,64), (178,64), (250,64), (346,113), (346,204) |
| Torses (3) | `torso_wound`, `torso_plain`, `torso_knife` | 66×52 | (3,150), (70,150), (239,145) |
| Jambes (2) | `legs_a`, `legs_b` | 54×46 / 62×46 | (9,237), (71,238) |
| Corps complet | `full_body.png` | 72×146 | (146,138) |

Alignement d'assemblage dans `boss_frisk.gd::_draw_frisk()` : tête à (0, 0), torse à (4, 52),
jambes à (6 ou 10, 100). Le découpage a été vérifié visuellement (transparence et alignement) et
est utilisé pour le portrait de combat, le dialogue du boss et le Game Over.

## Décors réels (`assets/backgrounds/`)

Les décors ne sont plus dessinés en code : ce sont de vraies captures de pièces d'Undertale
(640×480, PNG) récupérées sur **undertale.wiki** (pages de lieux : Ruins, Snowdin, Waterfall,
Hotland, CORE, Last Corridor, New Home) et conservées telles quelles dans
`assets/backgrounds/raw/` (non modifié, 17 captures ; les photos « 10th anniversary » de stream
ont été écartées).

| Room / écran | Capture source (`raw/`) | Sortie (`assets/backgrounds/`) |
| --- | --- | --- |
| Ruines (`ruins_entry`) | `Ruins_location_Home.png` | `ruins_entry.png` |
| Snowdin (`snowdin`) | `Snowdin_Town_location.png` | `snowdin.png` |
| Waterfall (`waterfall`) | `Waterfall_location_crystal.png` | `waterfall.png` |
| Hotland / CORE (`hotland`) | `Hotland_location.png` | `hotland.png` |
| Dernier Couloir (`corridor`) | `Last_Corridor_location.png` | `corridor.png` |
| Titre | `Ruins_location_beginning.png` | `title_ruins.png` |
| Épilogue | `New_Home_location_Throne_Room.png` | `ending_hall.png` |

Captures gardées comme variantes de rechange (non utilisées en jeu) : `CORE_location.png`,
`CORE_location_Branch.png`, `Hotland_location_Core_View.png`, `New_Home_location.png`,
`Snowdin_Forest_location.png`, `Waterfall_location_Bridge.png`, `Waterfall_location_Hallway.png`,
`Ruins_location_Home.png` (double). Aucun décor de salle du trône séparé n'existe dans le jeu :
l'écran de fin réutilise `New_Home_location_Throne_Room.png`. Le CORE n'a pas de room jouable
propre : le chapitre IV joue Hotland et sa sortie mène au Dernier Couloir.

**Licence** : Undertale © Toby Fox. Projet fan, non commercial, aucune image revendue ni
redistribuée comme asset original ; les captures servent d'hommage/référence. Le code, les textes,
les musiques et les sprites Pixellab sont originaux.

**Retraitement** (`tools/process_backgrounds.py`, déterministe par room, x2 nearest → 1280×960) :
désaturation (0.64), contraste réduit, teinte froide, grain film par pixel, scanlines, vignette
sale, coins brûlés, déchirures horizontales, blocs noirs « manquants », éclats magenta/rouge et
petits décalages chromatiques ; luminosité relevée room par room (couloir ×1.38, waterfall ×1.22)
car certaines captures sont sombres.

**Dynamique** (`shaders/room_bg.gdshader`) : le fond est un `ColorRect` (`bg_rect`, `z_index=-10`)
dans `room_renderer.gd` ; uniforms `bg_tex`, `corrupt`, `sat`, `t`, `seed`. La corruption
(déchirures qui s'ouvrent, grain, décalage RVB, tuiles manquantes) augmente quand la stabilité
baisse et quand le joueur approche de Frisk (pression de Frisk), avec pulsations `Glitch.pulse`.
Fallback procédural conservé si une texture manque.

## Pixellab (serveur MCP pixellab sur le Mac)

| Élément | Source | Fichiers | Usage |
| --- | --- | --- | --- |
| Joueur « Nova » (humain tombé dans les Ruines, écharpe bleue, âme rouge) | Pixellab, personnage `4ef5a3f0-2cac-4115-bfc0-995a9bc14d45` : marche 4 directions (9 frames) + idle 4 directions (5 frames) + poses `rotation_*` | `assets/player/nova/` : `idle_{south,north,west,east}_0..4.png`, `walk_{south,north,west,east}_0..7.png`, `rotation_*.png`, `nova_pixellab.zip` (frames 84×84 recadrées à 64×64 par `tools/extract_nova.py`) | `scripts/player.gd` : `AnimatedSprite2D` « Nova », 1:1, nearest, pieds à y=−28 ; 8 animations `idle_/walk_<dir>` |
| Monstres secondaires | Pixellab (4 sprites) | `assets/battle/enemies/mob_froggit.png`, `mob_migosp.png`, `mob_loox.png`, `mob_vegetoid.png` | Combat (affichés 2×, centrés) et PNJ overworld (2×) |
| Âme du joueur | Pixellab | `assets/battle/ui/soul_heart.png` | Âme en combat (22 px), curseur, boîte de dialogue |
| Bouton fissuré | Pixellab | `assets/battle/ui/cracked_button.png` | Prompt des plaques/SAVE (`overworld_hud.gd`) |
| Icônes d'items | Pixellab | `assets/battle/items/icon_pie.png`, `icon_noodles.png` | Menu ITEM / objets au sol |

Budget Pixellab du jour : 20/20 générations utilisées (Nova 8, monstres 4, extras 8). Frisk
n'a donc pas été régénéré sur Pixellab (il garde ses sprites d'origine, voir ci-dessous) et il
n'y a pas de tuile de glitch Pixellab dédiée (le glitch est produit par le shader et
`glitch_layer.gd`).

## Frisk en overworld et en combat

- **Overworld** : `scripts/frisk_actor.gd` (`AnimatedSprite2D`) utilise les vrais sprites
  d'origine `assets/overworld/frisk/spr_mainchara{d,u,l,r}_*.png` à l'échelle ×2 (nearest),
  8 animations `idle_/walk_<dir>` (4 frames bas/haut, 2 gauche/droite) ; utilisé pour Frisk du
  Dernier Couloir, les échos (fantôme Frisk animé) et les apparitions.
- **Combat** (`scripts/boss_frisk.gd`) : Frisk est assemblé à partir des parties découpées de
  `assets/battle/boss/frisk_parts/` et animé partie par partie (`_frisk_anim_pose(t)` +
  `_draw_frisk_part` : pivots hanches/cou, rotations sinusoïdales). Idle : respiration
  (`torso_y`), tête qui monte/descend et s'incline (`head_y`, `head_rot`), jambes qui oscillent
  (`legs_x`, `legs_rot`), torse qui balance. Autres poses : attaque au couteau (penché + `knife`),
  dégâts, soin avec tarte/nouilles (`bounce` + `FRISK_ITEM`), LOSE, VICTORY, secousses phase 2,
  dérive glitchée phase 3. Affiché 2× (centre 320, haut −8) et en phase 3 à (72, 36).

## Audio (`assets/audio/`)

- **Musiques : 11 fichiers `.ogg` rendus avec LMMS 1.2.2 via le MCP lmms** (v2, `tools/compose_lmms2.py`
  réorchestre les mélodies/progressions de `tools/compose_lmms.py` ; boucles de 8 ou 16 mesures ;
  sortie WAV de `lmms_render`, puis conversion OGG Vorbis avec `libsndfile` : fondu d'entrée 4 ms,
  nivellement de loudness par soft-clip tanh pour les mixes clairs, crête ramenée à 0,62 avant encodage).

  Instrumentation v2 : `sf2player` + soundfont **UNDERTALE Soundfont 2.sf2** (local, non inclus au
  dépôt : `~/Documents/lmms/samples/soundfonts/`, 498 presets, gain 3) pour piano (patch 29), cordes
  (48), chœur (10), basse (14/35), scie (6), carré (80), glockenspiel (32), xylo (25), tubulaire (44),
  cuivres (3) et kit de batterie (banque 128, patch 0) ; `LB302` (basse drive), `kicker` (kick/hat/
  snare/shaker/rim) et `Nescaline` (secours 8 bits) restent utilisés là où ils sonnent le mieux.
  Chaque thème a 6 à 8 pistes : nappe (cordes + chœur), accords/arpège (piano/glock), basse, lead 1,
  contre-chant lead 2, accents (cuivres/tubulaire) et percussion légère ; vélocités nuancées par
  temps (temps fort +, contretemps −, variation déterministe) et couches ajoutées en 2e moitié.

  | Morceau | Instrumentation retenue | Durée | Peak / RMS mesurés (ogg) | Silence tête/queue |
  | --- | --- | --- | --- | --- |
  | `title` | piano lead + glock contre-chant, nappe chœur + cordes, piano arpège, basse sf2, accents tubulaires | 46,83 s | −4,4 / −23,1 dB | 1 / 0 ms |
  | `ruins` | piano lead + piano arpège, cordes + chœur, basse ronde sf2, glock contre-chant, accents cuivres | 39,18 s | −3,9 / −20,4 dB | 1 / 0 ms |
  | `snowdin` | glock lead + xylo contre-chant, piano arpège, cordes, chœur, basse sf2, batterie légère | 31,47 s | −3,6 / −16,8 dB | 0 / 0 ms |
  | `waterfall` | glock lead + cloches tubulaires, chœur + cordes, arpège glock, basse sf2, piano doux | 41,74 s | −4,1 / −21,1 dB | 1 / 0 ms |
  | `hotland` | scie lead + carré contre-chant, arpège carré, basse LB302 drive, stab cuivres, nappe chœur, batterie | 29,09 s | −2,3 / −18,0 dB | 0 / 0 ms |
  | `corridor` | cloche tubulaire lead + glock réponses, chœur + cordes, basse sf2, nappes cuivres, kick cardiaque/rim | 40,85 s | −4,2 / −21,8 dB | 0 / 0 ms |
  | `boss_mirror` (phase 1, 150 bpm) | scie lead + carré contre-chant, arpège carré, basse acid LB302, nappe cordes, coups cuivres, batterie drive | 25,60 s | −1,9 / −17,0 dB | 0 / 0 ms |
  | `boss_interface` (phase 2, 164 bpm) | idem + arpège glock, chœur + cordes, stabs cuivres toutes les 2 mesures, charley/shaker plus denses | 23,41 s | −1,0 / −15,0 dB | 0 / 0 ms |
  | `boss_save` (phase 3, 178 bpm) | scie + contre-chant + cloches glock + accents tubulaires, cordes + chœur + cuivres, basse 16es, batterie complète | 21,57 s | −1,1 / −13,8 dB | 0 / 0 ms |
  | `ending` | piano lead + halo glock/chœur, harpe (piano), cordes, basse sf2 | 43,64 s | −4,2 / −22,4 dB | 1 / 0 ms |
  | `gameover` | chœur + cordes sombres, cloche tubulaire lead, écho glock, basse lente | 30,00 s | −4,4 / −23,9 dB | 0 / 0 ms |

  Montée en tension du boss : trois thèmes distincts joués phase par phase ; le BPM monte
  150 → 164 → 178 et chaque phase ajoute des couches (phase 1 : 6 pistes, phase 2 : 9, phase 3 : 11)
  et de la densité rythmique ; le RMS mesuré suit : −17,0 → −15,0 → −13,8 dB.

  Bouclage : la coupe tombe sur la frontière de mesure (8 ou 16 mesures), le dernier échantillon
  correspond au début de la boucle suivante ; `Audio.gd` force `loop = true` sur les
  `AudioStreamOggVorbis` et relance aussi le morceau sur `finished`.

  Plugins testés dans cette installation : audibles = `sf2player` (avec soundfont), `malletsstk`,
  `organic`, `tripleoscillator`, `Nescaline`, `LB302`, `kicker`, `papu`, `sid`, `sfxr`, `monstro`,
  `zynaddsubfx` (faible) ; muets ou refusés = `sf2player` sans src, `OpulenZ`, `BitInvader`, `watsyn`,
  `vibedstrings`, `Drumsynth`, `gigplayer`, presets `.xiz` ZynAddSubFX. Les rôles muets ont été
  remappés sur des timbres audibles proches (voir ci-dessus).

- **SFX : 20 WAV synthétisés** (`tools/generate_audio.py`, conservés) : `blip`, `blip_low`,
  `select`, `confirm`, `cancel`, `hit`, `hurt`, `slash`, `spare`, `heal`, `save`, `overwrite`,
  `glitch`, `crack`, `dust`, `encounter`, `frisk_item`, `gameover`, `refuse`, `choir`. Les
  anciens WAV de musique restent dans le dossier comme secours.
- `autoloads/Audio.gd` : charge `.ogg` en priorité puis `.wav` (cache), 1 `AudioStreamPlayer`
  musique (relance à `finished`), 6 `AudioStreamPlayer` SFX en round-robin, volumes réglés par
  `Settings` (`apply_volumes()`), `play_music(name)` / `play_sfx(name, db)` / `stop_music()`.

## Options

`autoloads/Settings.gd` (autoload) : `music_volume` (0..1, défaut 0.8), `sfx_volume` (0..1,
0.8), `fullscreen` (false), persistés dans `user://settings.cfg` (clamp 0..1, plein écran ignoré
en headless). `scripts/options_menu.gd` : panneau OPTIONS (MUSIC VOLUME, SFX VOLUME, FULLSCREEN,
BACK), ouvert depuis le titre (item OPTIONS) et depuis l'overworld (touche X quand rien n'est à
portée), flèches pour régler, Z confirmer, X retour.

## Police

`assets/fonts/VCR_OSD_MONO.ttf` (copiée depuis `~/Library/Fonts`, absente des assets d'origine),
utilisée via `UiKit.font()` avec anticrénelage, hinting et subpixel désactivés pour un rendu pixel net.

## Placeholders et éléments dessinés en code

- Décors, props, particules, fissures de timeline, étoiles de SAVE, fleurs d'écho, cœurs, âme de
  secours, barres de HP, boîtes de dialogue/combat, bouton SAVE géant, projectiles et slashes du boss :
  dessinés procéduralement avec `CanvasItem.draw_*` (aucune texture requise).
- Le fantôme de Frisk dans les échos et dans le couloir utilise les sprites overworld de Frisk teintés
  en rouge translucide.
- `pie_placeholder.png` (référencé au départ puis retiré) n'existe pas : la tarte calcinée est dessinée.
- Fichiers copiés mais non utilisés : voir les mentions « copiés (non utilisés) » ci-dessus.
