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

## Décors : 79 rooms (passe 5)

Chaque room a une capture réelle du wiki Undertale dans `assets/backgrounds/raw/` (69 PNG au
total : 15 d'origine + 55 téléchargées via l'API MediaWiki d'undertale.wiki + 2 fonds de pièce
étroite repris du dossier `Assets/Overworld/Locations/`), retraitée par
`tools/process_backgrounds.py` (dictionnaire `WORLD`) en 1280×960 dans `assets/backgrounds/`.
Aucun décor d'ambiance n'est dessiné à la main. Les deux fonds `Assets/` sont des décors de
room complets en 320×240 (×4 nearest) : `Mansion_bg_livingroom.png` (maison de Toriel →
`ruins_toriel_home.png`) et `Mansion_bg_asgore_livingroom.png` (salon de New Home →
`newhome_living.png`).

**Passe 5** : 13 rooms ajoutées (79 au total) et 5 captures wiki supplémentaires + 1 fond de
pièce composé, tous dans `raw/` (83 PNG) → 81 décors finaux :

- **Snowdin Town** (`snowdin`, historique) porte le nom d'origine ; la ville elle-même (maisons,
  sapin, boutique et auberge) est le décor de `Snowdin_Town_location.png`. Il n'existe pas de
  capture wiki séparée pour la boutique ou l'auberge en intérieur : elles restent en décor.
- **Maison des frères** (`snowdin_brothers_ext` = `Papyrus_Sans_House_location.png`, puis
  `snowdin_brothers_int`, `snowdin_brothers_kitchen`, `snowdin_papyrus_room`, `snowdin_sans_room`
  (frame extraite du `.gif`), `snowdin_workshop`). Papyrus (extérieur) et Sans (chambre, atelier)
  sont des PNJ à sprite d'origine.
- **Labo d'Alphys** (`hotland_lab` = `Lab_location.png`, intérieur du labo ; l'extérieur est dans
  la même capture, pas de décor séparé dans le wiki).
- **Waterfall** : pas de capture wiki dédiée « marsh » ; les 3 lieux demandés sont les rooms
  réassignées `waterfall_hallway` → **Waterfall - The Marsh** (roseaux + eau sombre,
  `Waterfall_location_Hallway.png`), `waterfall_music_box` → **Waterfall - The Statue** (statue,
  boîte à musique, parapluie, `Waterfall_location_music_box.png`) et `waterfall` → **Waterfall -
  Crystals** (`Waterfall_location_crystal.png`).
- **Maison de Toriel** : `ruins_toriel_home` (salon, historique) + `ruins_toriel_hall` (escalier /
  salle, `Toriel_Home_location.png`), `ruins_toriel_kitchen` (cuisine : aucun PNG wiki dédié ;
  composée depuis le fond de pièce `Assets/Overworld/Locations/01 - Ruins/Toriel_s House/
  Backgrounds/bg_kitchen.png` 196×163 → ×2 = 392×326 centré sur un canevas noir 640×480, aucun
  dessin à la main), `ruins_toriel_room` (`Toriel_Home_location_toriel_room.png`). L'extérieur
  de la maison de Toriel est `ruins_entry` (**Ruins - Home**, `Ruins_location_Home.png`).
- **New Home** : `newhome_foyer` (`Asgore_Home_location_foyer.png`), `newhome_hallway`
  (`Asgore_Home_location_hallway.png`, recadrée (480,0,640,480)), `newhome_asgore_room`
  (`Asgore_Home_location_asgore_room.png`), en plus du salon (`newhome_living`, fond `Assets/`) et
  des rooms existantes.

Les noms d'origine et l'ordre de jeu sont dans [`docs/WORLD.md`](WORLD.md) (table générée par
`tools/build_world_rooms.py` : nom, id, chapitre, décor, source).

**Lisibilité** : `tools/process_backgrounds.py` applique `lift_dark()` aux captures dont la
luminance moyenne est < 55 (gamma jusqu'à luminance cible 68, contraste ×1.08, saturation ×1.10)
avant agrandissement : les salles-puzzles CORE (`core_entrance`, `core_sages_path`), Hotland
shooting (`hotland_shoot1_left`, `hotland_shoot2_north`) et `newhome_the_end` sont maintenant
lisibles sans changer de style.

**Bloqueurs par room** : `tools/build_world_rooms.py` analyse chaque décor 1280×960 sur une grille
de 20 px (32×24) : les cellules noires (vide hors décor) deviennent des bloqueurs réels. Rooms
extérieures = 4 murs + vide ; rooms intérieures = cadre du décor + vide, avec une bande de
marche dégagée entre les sorties gauche/droite (spawn et sorties recalés dessus). Le mobilier
(`EXTRA_BLOCKERS` : comptoirs, tables, lits, bureau du labo, statue, etc.) bloque aussi, sauf s'il
empiète sur la bande de passage. Aucun décor n'est dessiné à la main.

Parcours complet (79 rooms, `data/world_rooms.gd` généré par `tools/build_world_rooms.py`,
fusionné avec les 7 rooms historiques de `data/rooms.gd`) :

- **Ruines (10)** : `ruins_entry` (historique) → `ruins_entrance` → `ruins_leaf_pile` →
  `ruins_middle_road` → `ruins_candy` → `ruins_rock_1` → `ruins_rock_2` → `ruins_switch` →
  `ruins_mousehole` → `ruins_toriel_home` (maison de Toriel, salon ; PNJ Toriel)
- **Snowdin (16)** : `snowdin` (historique) → `snowdin_forest_doghouse` → `snowdin_sculptures` →
  `snowdin_sentry` → `snowdin_xoxo_1` → `snowdin_xoxo_2` → `snowdin_xoxo_3` → `snowdin_wordsearch` →
  `snowdin_snow_puzzle` → `snowdin_spaghetti` → `snowdin_ruins_door` → `snowdin_forest` →
  `snowdin_ice_field` → `snowdin_north_river` → `snowdin_library_ext` → `snowdin_library_int`
- **Waterfall (19)** : `waterfall_rain_room` → `waterfall_box_puzzle` → `waterfall_echo_path` →
  `waterfall_echo_save` → `waterfall_bridge` → `waterfall_bridge_seed` → `waterfall_telescope` →
  `waterfall_quiet_area` → `waterfall_box_1` → `waterfall_box_2` → `waterfall_undyne` →
  `waterfall_hallway` → `waterfall_shyren` → `waterfall_raft` → `waterfall_music_box` →
  `waterfall_checkpoint` → `waterfall_gerson` → `waterfall` (historique)
- **Hotland + CORE (12)** : `hotland` (historique) → `hotland_spider` → `hotland_bad_opinion` →
  `hotland_magma` → `hotland_shoot1_left` → `hotland_shoot1_right` → `hotland_shoot2_north` →
  `hotland_shoot2_south` → `hotland_core_view` → `core` (historique) → `core_lobby` →
  `core_entrance` → `core_sages_path` → `core_branch`
- **New Home, Trône, Dernier Couloir (9)** : `newhome_gate` → `newhome_elevator` →
  `newhome_living` (salon d'Asgore) → `newhome_the_end` → `newhome_throne_entrance` → `throne` (historique) → `corridor_box` →
  `corridor` (historique)

Table `raw` → fichier final : voir `WORLD` dans `tools/process_backgrounds.py` (ex.
`Ruins_location_Rock_Puzzle_1.png` → `ruins_rock_1.png` recadré (0,0), `…_2` recadré (480,0),
`Ruins_location_Switch_Room.png` recadré (840,0), `CORE_location_entrance.png` recadré (0,300),
`New_Home_location_Throne_Room.png` → `newhome_throne_entrance.png`).

## Sprites d'origine Undertale (passe 4) — plus aucun sprite Pixellab actif

Tous les monstres, PNJ et le joueur utilisent les vrais sprites Undertale des assets
(`Assets/` et `assets/battle/enemies/spr_*`, `assets/overworld/chars/*`). Pixellab n'a pas été
utilisé pendant la passe 4. Les sprites de combat d'origine sont déjà sur la grille 2× (art ×2) :
ils sont dessinés **1:1** en combat et à leur taille native en overworld (nearest).

| Monstre / PNJ | Sprite d'origine (assets) | Variante survivant (recoloration + cicatrices) | Où |
| --- | --- | --- | --- |
| Froggit Survivor | `assets/battle/enemies/spr_froggit_{0,1}.png` (112×112) | `assets/battle/enemies/survivors/surv_froggit_{0,1}.png` | combat `froggit_survivor`, PNJ `ruins_entry` (112×112) |
| Migosp Survivor | `assets/battle/enemies/spr_migosp_0.png` (104×104) | `survivors/surv_migosp_0.png` | combat `migosp_survivor`, PNJ `snowdin` (104×104) |
| Loox Survivor | `assets/battle/enemies/spr_loox_{0,1}.png` (104×120) | `survivors/surv_loox_{0,1}.png` | combat `loox_survivor`, PNJ `waterfall` (104×120) |
| Vegetoid Survivor | `assets/battle/enemies/spr_vegetoid_{0,1}.png` (104×120) | `survivors/surv_vegetoid_{0,1}.png` | combat `vegetoid_survivor`, PNJ `hotland` (104×120) |
| Moldsmal Survivor | `assets/battle/enemies/spr_moldsmal_{0,1}.png` (102×84) | `survivors/surv_moldsmal_{0,1}.png` | combat `moldsmal_survivor`, PNJ `core` (102×84) |
| Whimsun Survivor | `assets/battle/enemies/spr_whimsun_{0,1}.png` (104×104) | `survivors/surv_whimsun_{0,1}.png` | combat `whimsun_survivor`, PNJ `throne` (104×104) |
| Flowey (PNJ) | `assets/overworld/chars/flowey.png` (25×25, affiché 50×50) | — | `ruins_entrance` (`flowey_first`), `core` (`flowey_core`) |
| Toriel (PNJ) | `assets/overworld/chars/toriel.png` (32×58, affiché 64×116) | — | `ruins_toriel_home` (`toriel_home`), `throne` (`toriel_throne`) |
| Sans (PNJ) | `assets/overworld/chars/sans.png` (25×32, affiché 50×64) | — | `snowdin_sculptures`, `waterfall_telescope`, `corridor_box` |
| Sans sombre (PNJ) | `assets/overworld/chars/sans_dark.png` | — | `hotland` |
| Papyrus (PNJ) | `assets/overworld/chars/papyrus.png` (27×44, affiché 54×88) | — | `snowdin_sentry` (`papyrus_sentry`), écharpe `snowdin` |
| Monster Kid (PNJ) | `assets/overworld/chars/monster_kid.png` (22×29, affiché 44×58) | — | `snowdin` (`mk_flee`) |
| Training Dummy (PNJ) | `assets/overworld/chars/dummy.png` (20×30) | — | `throne` |
| Frisk (overworld) | `assets/overworld/frisk/spr_mainchara{d,u,l,r}_*.png` à 2× | — | couloir, échos, `frisk_will` |

Les variantes survivants sont générées par `tools/make_survivors.py` : uniquement une
recoloration (teinte désaturée) et deux bandes de cicatrice diagonales sur les pixels opaques du
sprite d'origine — aucun nouveau dessin. Les anciens `mob_froggit/migosp/loox/vegetoid.png`
(Pixellab) sont supprimés ; `mob_moldsmal.png` et `mob_whimsun.png` aussi.

## Grille de pixels 2× (passe 4)

Tout le jeu est sur une grille où **1 pixel d'art Undertale = un bloc de 2×2 pixels écran**
(640×480 affiché en 1280×960, nearest) : Frisk 20×30 → 40×60, Flowey 25×25 → 50×50, Toriel
32×58 → 64×116, monstres 104..112 px de large, boutons 110×42 dessinés 1:1.

| Élément | Avant (Pixellab, grille trop fine) | Après (grille 2×) | Outil |
| --- | --- | --- | --- |
| Nova (joueur) | 64×64 affiché 1:1 (pixels de 1 px) | 64×64 = 32×32 art ×2, blocs 2×2, nearest | `tools/regrid_sprites.py` (sous-échantillonnage majorité 2×2 puis ré-agrandissement ×2) |
| Âme en combat | `soul_heart.png` 32×32 dessiné à 22 px (flou) | `soul_heart.png` 32×32 = 16×16 art ×2, dessiné 1:1 à 32×32 centré | idem + `scripts/battle.gd` |
| Icônes d'items | `icon_pie.png`, `icon_noodles.png` 32×32 fins | 32×32 = 16×16 art ×2 | `tools/regrid_sprites.py` |
| Bouton fissuré | `cracked_button.png` 96×32 fin, étiré à 30 px | 96×32 = 48×16 art ×2, dessiné à hauteur 32 sur largeur multiple de 32 | idem + `scripts/overworld_hud.gd` |

Capture de comparaison (Nova à côté de Flowey, Toriel et Papyrus, zoom ×3 nearest) :
`screenshots/41_pixel_grid_compare.png`, découpée de `38_compare_nova_flowey.png`,
`39_compare_nova_toriel.png`, `40_compare_nova_papyrus.png`.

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
  | `title` | piano lead + glock contre-chant, nappe chœur + cordes, piano arpège, basse sf2, accents tubulaires | 46,71 s | −4,38 / −23,97 dB | 1 / 0 ms |
  | `ruins` | piano lead + piano arpège, cordes + chœur, basse ronde sf2, glock contre-chant, accents cuivres | 39,06 s | −3,67 / −21,83 dB | 1 / 0 ms |
  | `snowdin` | glock lead + xylo contre-chant, piano arpège, cordes, chœur, basse sf2, batterie légère | 30,97 s | −6,80 / −21,13 dB | 0 / 0 ms |
  | `waterfall` | glock lead + cloches tubulaires, chœur + cordes, arpège glock, basse sf2, piano doux | 41,62 s | −4,06 / −22,78 dB | 1 / 0 ms |
  | `hotland` | scie lead + carré contre-chant, arpège carré, basse LB302 drive, stab cuivres, nappe chœur, batterie | 28,97 s | −4,11 / −20,65 dB | 0 / 0 ms |
  | `corridor` | cloche tubulaire lead + glock réponses, chœur + cordes, basse sf2, nappes cuivres, kick cardiaque/rim | 39,85 s | −4,20 / −21,97 dB | 0 / 0 ms |
  | `boss_mirror` (phase 1, 150 bpm) | scie lead + carré contre-chant, arpège carré, basse acid LB302, nappe cordes, coups cuivres, batterie drive | 25,48 s | −0,57 / −16,87 dB | 0 / 0 ms |
  | `boss_interface` (phase 2, 164 bpm) | idem + arpège glock, chœur + cordes, stabs cuivres toutes les 2 mesures, charley/shaker plus denses | 23,29 s | −0,94 / −15,97 dB | 0 / 0 ms |
  | `boss_save` (phase 3, 178 bpm) | scie + contre-chant + cloches glock + accents tubulaires, cordes + chœur + cuivres, basse 16es, batterie complète | 21,45 s | −0,73 / −14,02 dB | 0 / 0 ms |
  | `ending` | piano lead + halo glock/chœur, harpe (piano), cordes, basse sf2 | 42,64 s | −4,31 / −22,98 dB | 1 / 0 ms |
  | `gameover` | chœur + cordes sombres, cloche tubulaire lead, écho glock, basse lente | 29,00 s | −1,24 / −23,93 dB | 0 / 0 ms |

  Montée en tension du boss : trois thèmes distincts joués phase par phase ; le BPM monte
  150 → 164 → 178 et chaque phase ajoute des couches (phase 1 : 6 pistes, phase 2 : 9, phase 3 : 11)
  et de la densité rythmique ; le RMS mesuré suit : −17,0 → −15,0 → −13,8 dB.

  Bouclage : la coupe tombe sur la frontière de mesure (8 ou 16 mesures), le dernier échantillon
  correspond au début de la boucle suivante ; `Audio.gd` force `loop = true` sur les
  `AudioStreamOggVorbis` et relance aussi le morceau sur `finished`.

  **Analyse sans oreille (passe 5, étendue passes 6 et 7)** : `tools/analyze_music.py` (ffmpeg + numpy) mesure crête et
  clipping sur les vrais échantillons stéréo, RMS global et par 6 sections, saut de boucle,
  écart fin−début, centroïde spectral, part > 8 / > 14 kHz et < 120 Hz, écart L−R et tempo
  (`docs/MUSIC_ANALYSIS.md`). `tools/fix_music.py` a corrigé ce qui était objectivement faux :
  gain vers crête −1,5 dBFS pour `hotland`, `boss_mirror`, `boss_interface`, `boss_save` (ils
  écrêtaient), lowpass 13 kHz sur `snowdin`, crossfade de boucle (0,12 s / 1,0 s) sur `corridor`,
  `ending`, `gameover`. Résultat final : 0 clipping, crêtes −0,57 à −4,4 dBFS, RMS −14,0 à
  −25,5 dBFS, sections à ±1,6 dB, L−R ≤ 2,3 dB. Passe 6 : analyse étendue au tempo par moitié,
  à la clé estimée (chroma/Krumhansl) et à la durée en mesures ; rééquilibrage des niveaux
  (snowdin −2,5 dB, hotland −2,5 dB + lowpass 13 kHz, gameover +2,0 dB) pour que les thèmes de
  zone tiennent dans −24..−19 dBFS pendant que le boss reste plus fort (−17..−14 dBFS). Les
  durées tombent sur 16,00 ou 8,00 mesures pour 8 morceaux sur 11 (corridor, ending, gameover :
  tempo estimé un peu bas, écart < 0,5 mesure). Passe 7 : `tools/fix_music.py --pass7` reconstruit
  `snowdin` depuis le rendu LMMS d'origine (commit `90ee194`) avec lowpass 13 kHz, −4 dB et crossfade
  de boucle 0,5 s (le précédent 0,12 s laissait un transitoire de batterie en tête : saut de boucle
  33×) → 30,97 s, saut 0,84×, RMS −21,13 dBFS ; lowpass 13 kHz sur `boss_interface` → 0,00 % > 14 kHz
  (contre 5,2 %). `tools/analyze_music.py` ne signale plus aucun problème ; restent 4,2 %
  (`boss_mirror`) et 5,0 % (`boss_save`) d'énergie > 14 kHz, sous les seuils, à écouter. Reste à
  écouter à l'oreille : justesse musicale, timbre, mix, rendu des boucles (voir `README.md`).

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

## Passe 6 : jouabilité, lisibilité, sprites et textes

- **XP / LV** : chaque monstre vaincu donne de l'EXP (froggit 10, migosp 12, loox 14, vegetoid 14,
  moldsmal 16, whimsun 14). Seuils : LV 2 à 10 EXP, LV 3 à 30, LV 4 à 60, LV 5 à 100… Chaque LV
  donne +4 PV max et soigne 4 PV. L'EXP est dans la sauvegarde, le HUD overworld affiche
  `LV / HP / EXP`, l'écran de sauvegarde et le résumé de fin aussi.
- **Lisibilité** : ombre au sol sous Nova (`scripts/player.gd`), lumière + anneau + chevron pulsants
  sur chaque sortie ouverte (`scripts/room_renderer.gd`), invite d'interaction avec le nom de la
  cible (`[Z] TALK · TORIEL`), temps de réaction 0,9 s avant la première balle, 1,15 s
  d'invincibilité après un dégât (le cœur clignote).
- **Sprites** : `tools/check_sprites.py` contrôle 115 textures (Nova 64×64 en blocs 2×2, âme,
  icônes, bouton fissuré, objets 32×32 en 2×2, sprites d'ennemis natifs 1:1 en combat et en
  overworld, personnages 2× natifs, monstres survivants = recolors déjà produits) : 0 problème.
  Aucun sprite Pixellab, aucune nouvelle génération.
- **Textes** : audit automatique dans les tests (163+ lignes : histoire, PNJ, objets, échos, énigmes,
  ennemis) : chaque ligne tient dans la boîte de dialogue (50 caractères / 41 avec portrait,
  5 lignes / 4 avec portrait). Ouverture réécrite pour nommer Nova et Frisk et expliquer le monde.
- **Options** : correction réelle — la touche qui ouvre le menu (Z sur le titre, X en overworld)
  était relue la même image par le menu et changeait un réglage ou refermait le menu ; le menu
  ignore maintenant l'image d'ouverture (vérifié par `--speedrun` avec de vrais appuis).


## Passe 8 : lumière des décors, sons et planches-contact

- **Lumière par chapitre** (`tools/touchup_backgrounds_p8.py`, appliqué aux PNG 1280×960, aucune
  nouvelle image) : les pièces sombres de Snowdin sont remontées à une luminance moyenne d'environ
  78/255 (froid et lisible) : `snowdin_brothers_int`, `snowdin_brothers_kitchen`,
  `snowdin_north_river`, `snowdin_papyrus_room`, `snowdin_ruins_door`, `snowdin_sans_room`,
  `snowdin_sculptures`, `snowdin_workshop`. Idem pour Hotland et le CORE (clairs) :
  `hotland_bad_opinion`, `hotland_core_view`, `hotland_magma`, `hotland_shoot1_left`,
  `hotland_shoot1_right`, `hotland_shoot2_north`, `hotland_shoot2_south`, `hotland_spider`,
  `core`, `core_entrance`, `core_sages_path`, `core_lobby`, `core_branch`. Waterfall reste sombre
  mais praticable : seules `waterfall_echo_path`, `waterfall_echo_save` et `waterfall_raft` sont
  remontées à ~60/255. Les deux mares cyan éblouissantes (`waterfall_box_2`, `waterfall_quiet_area`,
  ~5 % de pixels > 225) sont atténuées à 55 % (elles restent lumineuses, sous 2 % de pixels > 225).
  Les Ruines (chaudes) et New Home (blanc vide et froid) sont inchangées.
- **Nouveau bruitage** : `assets/audio/step.wav` (0,07 s, 22050 Hz mono, crête −15,9 dBFS), généré
  par `tools/make_step_sfx.py`, joué tous les 34 px de marche à −14 dB (au-dessus du −4 dB de base
  des SFX). Les 20 SFX utilisés existent tous en `.wav` (testé) ; niveaux mesurés : crêtes de
  −18,4 dB (`blip`) à −4,2 dB (`crack`), RMS −22,3 à −12,8 dB ; les musiques passent par
  `music_player.volume_db = −9 dB` et un fondu d'entrée/sortie de 0,12 s (passe 8).
- **Planches-contact** (`tools/contact_sheet.py`) : `docs/contact_sheet_rooms_before.png` et
  `docs/contact_sheet_rooms.png` (79 rooms, 10 colonnes, nom sous chaque vignette + une planche par
  chapitre), `docs/contact_sheet_all_before.png` / `_all.png` (134 captures). Toutes les captures
  ont été relues en planches de 12 (`--reviews`).

## Passe 9 — icône et build 1.0.0

- `assets/icon.icns` (10 tailles, 16 px à 1024 px) et `assets/icon_256.png` : cœur rouge pixelisé
  sur tuile noire aux coins arrondis, bandes de glitch discrètes ; dérivé du motif `icon.svg`.
- `export_presets.cfg` : macOS (universel, `com.octave.undertaleoverwrite`, 1.0.0, icône icns,
  signature ad hoc), Linux x86_64 et Windows x64 (PCK embarqué). Exclus de l'export : `tests/`,
  `tools/`, `docs/`, `screenshots/`, `build/`, `*.md`, `*.py`.
- `build/README.md` : lancement, plein écran, sauvegardes, dépannage Gatekeeper/SmartScreen,
  reconstruction. `docs/build/` : captures de la fenêtre du build exporté.
- Poids : app macOS 220 Mo (PCK 45,6 Mo), binaire Linux 117 Mo, Windows 150 Mo.

## Passe 10 — build 1.0.1

- Aucun nouvel asset : réglage TEXT SPEED, ligne d'objectif du bandeau, crédits complétés.
- `export_presets.cfg`, `Info.plist` et `build/README.md` passent en 1.0.1 ; release GitHub v1.0.1.


## Passe 11 — build 1.0.2

- Aucun fichier d'asset ajouté : Monster Kid, Flowey, Alphys (portrait), menus objets et textes.
- Version 1.0.2 dans `project.godot`, les presets, `Info.plist`, le titre et les crédits.


## Passe 12 — build 1.0.3

- Aucun nouvel asset graphique. Trois musiques ré-encodées depuis LMMS (`title.ogg`,
  `snowdin.ogg`, `hotland.ogg`) avec voix square et percussion du SoundFont local.
- Version 1.0.3 partout (projet, presets, `Info.plist`, titre, crédits, docs).
