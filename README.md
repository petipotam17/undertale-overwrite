# UNDERTALE: OVERWRITE

*Titre alternatif : CONFLICT — fangame Undertale sous Godot 4.6 (GDScript).*

> Projet fan, non commercial. Undertale © Toby Fox. Les assets de ce dépôt sont des copies
> de travail du dossier `Assets/` fourni par Octave (voir `docs/ASSETS.md`).

**L'Après-Neutre.** Frisk a tué Toriel, Papyrus, Undyne, Mettaton et Asgore — par indifférence,
pas par génocide méthodique — puis a absorbé les âmes et franchi la Barrière. Le Souterrain est
un cimetière silencieux sans chef. Un nouvel humain tombe dans les Ruines, sans soif de sang,
et possède lui aussi la Détermination. Mais Frisk n'a pas vraiment quitté la timeline : sa
sauvegarde est écrite par-dessus celle du joueur. Deux sauvegardes, un seul monde.

---

## Lancer le jeu

Prérequis : Godot **4.6** (testé avec `4.6.stable.official.89cea1439`, rendu *GL Compatibility*).

```bash
cd UndertaleAfter
# macOS (remplacer par le chemin de votre Godot)
/Volumes/DISQUE/DISQUE/Apps/Godot.app/Contents/MacOS/Godot --path .

# ou dans l'éditeur
/Volumes/DISQUE/DISQUE/Apps/Godot.app/Contents/MacOS/Godot --editor --path .
```

Le jeu s'ouvre dans une fenêtre 1280×960 (viewport 640×480, étirement ×2, filtre nearest).

### Options de ligne de commande (après `--`)

| Option | Effet |
| --- | --- |
| `--tour` | Tournée automatique de captures d'écran dans `screenshots/` (34 PNG), puis fermeture. |
| `--start-at battle` | Démarre directement sur le combat contre Froggit (Ruines). |
| `--start-at boss` | Démarre directement sur le boss Frisk, phase 1. |
| `--start-at ending` | Démarre directement sur l'écran de choix final. |
| `--start-at room_id` | Démarre dans une room (`snowdin`, `waterfall`, `hotland`, `corridor`…). |

Exemple : `Godot --path . -- --start-at boss`.

> **Captures** : sur macOS, une fenêtre Godot non active peut voir son rendu gelé (App Nap /
> occlusion). Pour régénérer les captures de façon fiable, lancer la tournée en mode *movie*
> de Godot, qui force le rendu :
> `open -n -a /Volumes/DISQUE/DISQUE/Apps/Godot.app --args --path "$PWD" --write-movie /tmp/tour.avi --fixed-fps 30 -- --tour`
> (la tournée fonctionne aussi sans `--write-movie` si la fenêtre reste au premier plan).

---

## Contrôles

| Action | Touches |
| --- | --- |
| Se déplacer (overworld, âme, menus) | Flèches, **ZQSD** (AZERTY) / **WASD** (QWERTY) via codes physiques, croix du pad |
| Interagir / valider / avancer le dialogue / frapper | **Z**, **W** (physique, = Z en AZERTY), **Espace**, **Entrée**, **X**, bouton A du pad |
| Retour / annuler | **Échap**, **X** (dans les sous-menus), bouton B du pad |
| Phase 3 du boss | Flèches/ZQSD pour déplacer l'âme, **Z** pour écrire sur le bouton SAVE, **X** pour le burst OVERWRITE (jauge DETERMINATION pleine) |

Le badge `[Z] …` affiché en bas de l'overworld indique l'interaction disponible.

---

## Ce que contient le jeu

### Overworld en 5 chapitres

| # | Chapitre | Room | Contenu |
| --- | --- | --- | --- |
| I | The Ruins — The Silence | `ruins_entry` | Herbe morte, maison de Toriel vide, tarte calcinée à prendre, Froggit survivant (combat), 1er SAVE instable, écho de timeline avec fantôme de Frisk et arc de couteau |
| II | Snowdin — The Paranoia | `snowdin` | Ville déserte, Monster Kid qui fuit, écharpe rouge de Papyrus qui murmure « NYEH », Migosp survivant (combat), fissures de timeline, écho de Snowdin (fantôme de Papyrus), SAVE |
| III | Waterfall — The Truth | `waterfall` | Fleurs d'Écho qui rejouent les derniers instants (2 échos), Loox survivant (combat), présence résiduelle de Frisk (`frisk_will`), SAVE |
| IV | Hotland & the CORE — The Last Witness | `hotland` | Sans, épuisé, qui parle (portraits + texte glitché) et donne les règles du boss ; nouilles instantanées à prendre ; Vegetoid survivant (combat) ; SAVE |
| V | The Last Corridor — The Clash | `corridor` | Couloir doré, Frisk au bout, sa pression corrompt le décor quand on approche ; dialogue puis boss |

- **Jauge de stabilité de la réalité** (`determination_stability`, 0–100) : discrète en haut à gauche.
  Aider/épargner des monstres (+15), regarder un écho (+4/+6), sauvegarder (+2), parler à Sans (+12)
  et OVERWRITE (+4/+8) la font monter ; se faire intercepter par Frisk (−2) ou tuer (−10) la font baisser.
  Plus elle monte, plus les couleurs reviennent et moins le glitch est fort.
- **Pression de Frisk** (`frisk_pressure`) : monte quand on approche Frisk (couloir), d'une fleur d'écho
  ou d'une fissure ; elle ajoute grain VHS, aberration chromatique, barres de déchirure et sauts d'image.
- **Échos de timeline** : zones « déchirées » (fissure magenta ou fleur d'écho) interactives ; elles
  affichent un fantôme translucide de Frisk/Papyrus et des lignes de dialogue corrompues (texte qui
  tremble, lettres secouées) qui donnent des indices sur le style de combat de Frisk.
- **SAVE points instables** : ouvrir un SAVE affiche brièvement `FRISK  LV 15 — 0:42:18` à la place de
  vos statistiques ; écrire peut déclencher une interférence de Frisk (message corrompu, glitch, −2 stabilité).
- **PNJ fuyards / échos ambulants** : Monster Kid fuit à l'approche ; près de l'écharpe, le texte
  « …don't hurt me. don't hurt me. » se répète tout seul.
- **Sans** : répliques en minuscules sans ponctuation, dont
  « two people who refuse to die in the same room… it always ends badly. »
  Il ne se bat pas ; il explique le Miroir, le vol d'interface et la guerre du SAVE.

### Combat classique (monstres secondaires)

- Boîte de combat Undertale (bordure blanche, redimensionnement par `lerp`), âme rouge 16×16
  (sprite `heart_red_0/1`), i-frames après dégât, HP 20/20.
- Menus **FIGHT / ACT / ITEM / MERCY** avec les boutons d'origine (textures `spr_fightbt`, `spr_actbt`,
  `spr_itembt`, `spr_sparebt` et curseur `heart_red_0`).
- **FIGHT** : barre de timing (curseur qui balaie la boîte, multiplicateur de dégâts) ; **ACT** :
  Check, Talk, **OVERWRITE** (et actions propres à l'ennemi) ; **ITEM** : Monster Candy, Sea Tea,
  Burnt Pie, Instant Noodles ; **MERCY** : Spare / Flee.
- **ACT > OVERWRITE** : stabilise la zone (suppression de la corruption), calme le monstre, fait
  monter la stabilité, permet de **SPARE** sans frapper. Tuer fait baisser la stabilité.
- **Double timeline** : 4 ennemis secondaires traumatisés (`froggit_survivor`, `migosp_survivor`,
  `loox_survivor`, `vegetoid_survivor`), chacun avec ses lignes de souvenir, ses attaques
  (projectiles, motifs en pluie, cercles, plongées…) mélangées à des souvenirs de la douleur infligée
  par Frisk (lignes « ghost », messages corrompus, glitch ponctuel).

### Boss final : Frisk en 3 phases

- **Phase 1 — The Mirror** : Frisk se bat comme un joueur. HP 240 → plancher 160. Il utilise la barre
  de critique (couteau, slashes et lignes d'avertissement blanc/rouge à esquiver) ; **quand ses PV
  baissent, il ouvre son propre menu ITEM** (`FRISK's ITEM`) et mange une part de tarte ou des nouilles.
- **Phase 2 — Interface Theft** : HP 160 → plancher 80. Les boutons FIGHT/ACT/ITEM/MERCY se déplacent
  et la boîte se fissure ; des morceaux de texte et lignes de code corrompues tombent dans la boîte.
  **Un gros coup (critique ou ≥ 15 dégâts) déclenche `LOAD`** : Frisk tente de cliquer sur LOAD,
  il faut marteler Z/Entrée pour lui arracher le curseur (sinon il recharge le début de la phase).
- **Phase 3 — SAVE War** : la boîte explose. Un **bouton SAVE géant** apparaît au centre, disputé par
  votre âme et celle de Frisk. Vue libre : on déplace l'âme aux flèches/ZQSD, on esquive les rafales
  (couteaux, éclats, textes), on bloque l'âme de Frisk avec la sienne, on atteint le bouton SAVE pour
  **écrire** (jauge `rewrite` 0→100 %) et on déclenche le **burst OVERWRITE** (X) quand la jauge
  DETERMINATION est pleine. Alternative : accumuler `ACT > OVERWRITE` ×3 puis `MERCY > Overwrite Save`.
- **Victoire sans tuer** : Frisk est vaincu, pas tué.
- **Défaite** : Game Over avec le conflit des deux sauvegardes (les deux voix s'entrechoquent, la
  timeline se bat) avant que la Détermination ne force le LOAD : **« But it refused. »**, puis
  rechargement au checkpoint (chapitre ou phase du boss). Les checkpoints sont écrits par phase.

### Fin à deux choix

1. **ERASE HIS SAVE** — écraser définitivement `frisk_save.json` : la timeline est libre, la couleur
   revient, épilogue « THE TIMELINE IS FREE ».
2. **RESET EVERYTHING** — reset risqué : le monde recommence, mais le fichier de Frisk reste corrompu
   et présent, épilogue « THE RISKY RESET ».

Puis un résumé (chapitres, monstres aidés, échos, stabilité, morts, temps).

---

## Tests automatisés

```bash
cd UndertaleAfter
/Volumes/DISQUE/DISQUE/Apps/Godot.app/Contents/MacOS/Godot --headless --path . res://tests/TestRunner.tscn
```

Dernier résultat : **262 passed, 0 failed** (suite headless, ~90 s). Elle couvre : `SaveConflict`
(dual-save, stabilité, corruption, suppression, interférence, conflit, effacement, reset),
`GameState` (stats, items, flags, sauvegarde/rechargement), `Dialog`, intégrité des données
(rooms, ennemis, chapters, assets référencés), `Main`/`Title`, `Overworld` (déplacement, collisions,
dialogues, SAVE, écho, NPC, fuite, pression, sortie de room, checkpoint), `Battle` (menu, FIGHT,
ACT > OVERWRITE, MERCY > SPARE, tour ennemi), helpers du boss (dégâts, heal, LOAD grab, dialogues),
phase 3 du boss (déplacement de l'âme vers le bouton SAVE, écriture, burst OVERWRITE, victoire),
`Ending` (choix, épilogue, résumé).

La suite réinitialise les sauvegardes `user://` et utilise `Input.parse_input_event` pour simuler
les appuis.

---

## Captures d'écran

34 captures réelles 1280×960 dans `screenshots/`, générées par `--tour` :

`01_title` · `02_ruins_opening_dialog` · `03_ruins_room` · `04_ruins_echo_ghost` ·
`05_save_panel_frisk_flicker` · `06_save_panel_saved` · `07_froggit_dialog_before_battle` ·
`08_battle_froggit_menu` · `09_battle_fight_hit` · `10_battle_act_menu` · `11_battle_overwrite` ·
`12_battle_mercy_spare` · `13_battle_spared` · `14_snowdin` · `15_snowdin_echo` · `16_waterfall` ·
`17_waterfall_echo_flower` · `18_hotland` · `19_sans_dialog` · `20_corridor_start` ·
`21_corridor_frisk_glitch` · `22_frisk_dialog` · `23_boss_intro` · `24_boss_phase1_menu` ·
`25_boss_phase1_slash` · `26_boss_phase2_text` · `27_boss_phase2_menu` · `28_boss_phase2_load_grab` ·
`29_boss_phase2_attack` · `30_boss_phase3_text` · `31_boss_phase3_save_war` · `32_ending_choice` ·
`33_ending_epilogue` · `34_ending_summary`

---

## Documentation

- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — arborescence exacte, rôles, branchement des
  signaux et des scènes, décisions de conception.
- [`docs/ASSETS.md`](docs/ASSETS.md) — origine des assets, dimensions, découpe de la spritesheet de
  Frisk, placeholders, audio synthétisé.
- `tools/cut_frisk_sheet.py` — découpe reproductible de la spritesheet de Frisk.
- `tools/generate_audio.py` — synthèse des 29 WAV (SFX + musiques en boucle).

## Décisions notables

- Tout le rendu du monde, de l'UI et des combats est fait en `_draw()` procédural (aucun `.tscn` lourd) ;
  les scènes `.tscn` sont minimales (un nœud racine + script).
- Les assets d'origine n'ont pas été modifiés ; les copies de travail sont dans `assets/`.
- Aucun son ni police dans les assets d'origine : les 29 WAV sont synthétisés (`tools/generate_audio.py`)
  et la police pixel est `VCR_OSD_MONO.ttf`.
- Le sous-titre CONFLICT clignote sur l'écran-titre et est rappelé dans le résumé de fin ; le titre
  principal reste UNDERTALE: OVERWRITE.
- La mort recharge le dernier checkpoint (sauvegarde auto à chaque changement de room, écho, objet,
  dialogue important, et à chaque phase du boss) ; la sauvegarde manuelle se fait aux SAVE points.
- Frisk a 240 PV : plancher 160 en phase 1, 160→80 en phase 2, puis jauge `rewrite` 0→100 % en phase 3.

## Limites connues / ce qui reste

- Les décors sont procéduraux (formes, maisons, arbres, lave, fissures) ; seuls les personnages, les
  boutons, l'âme, les portraits, le logo et les armes viennent des assets.
- L'audio est synthétisé (pas de vraies musiques d'Undertale) ; il n'a pas été écouté dans cette session.
- Pas d'énigmes à proprement parler : interactions, dialogues, combats, écho et boss.
- La mort du joueur et le Game Over « But it refused. » sont couverts par les tests et le code, mais
  n'ont pas été capturés en fenêtre (le tour utilise `debug_no_attacks` pour rester déterministe).
- Le rendu de la fenêtre peut geler sous macOS si elle est masquée (App Nap) ; utiliser `--write-movie`
  pour la tournée de captures.
- Pas de sauvegarde de paramètres (volume, plein écran), pas de traduction.
