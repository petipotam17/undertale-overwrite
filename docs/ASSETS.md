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

## Audio (`assets/audio/`, 29 WAV, synthétisés)

Aucun son dans les assets d'origine. `tools/generate_audio.py` synthétise (Python stdlib, `wave`)
tous les WAV :

- Musiques en boucle : `title.wav` (21,8 s), `ruins.wav` (19,2 s), `snowdin.wav` (15,4 s),
  `waterfall.wav` (19,2 s), `hotland.wav` (17,9 s), `boss_mirror.wav` (12,2 s),
  `boss_interface.wav` (12,8 s), `boss_save.wav` (10,2 s), `ending.wav` (20,5 s).
- SFX : `blip`, `blip_low`, `select`, `confirm`, `cancel`, `hit`, `hurt`, `slash`, `spare`, `heal`,
  `save`, `overwrite`, `glitch`, `crack`, `dust`, `encounter`, `frisk_item`, `gameover`, `refuse`,
  `choir`.
- `autoloads/Audio.gd` : 1 `AudioStreamPlayer` musique (relancé à `finished`, volume −9 dB) + 6
  `AudioStreamPlayer` SFX en round-robin (volume par défaut −4 dB, réglable par `play_sfx(name, db)`),
  cache de streams, sourdine `muted`, `play_music(name)` / `play_sfx(name, db)` / `stop_music()`.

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
