# UNDERTALE: OVERWRITE

*Titre alternatif : CONFLICT — fangame Undertale sous Godot 4.6 (GDScript).*

> Projet fan, non commercial, sous licence fan game : Undertale © Toby Fox (personnages, sprites,
> portraits, captures de décors tirés du jeu et du wiki Undertale, dossier `Assets/` fourni par
> Octave — voir `docs/ASSETS.md`). Le code, les compositions LMMS, les variantes de sprites et les
> éléments de glitch sont originaux. Soundfont `UNDERTALE Soundfont 2.sf2` : fichier local non
> redistribué dans ce dépôt.

**L'Après-Neutre.** Frisk a tué Toriel, Papyrus, Undyne, Mettaton et Asgore — par indifférence,
pas par génocide méthodique — puis a absorbé les âmes et franchi la Barrière. Le Souterrain est
un cimetière silencieux sans chef. Un nouvel humain tombe dans les Ruines, sans soif de sang,
et possède lui aussi la Détermination. Mais Frisk n'a pas vraiment quitté la timeline : sa
sauvegarde est écrite par-dessus celle du joueur. Deux sauvegardes, un seul monde.

---

## Télécharger (build 1.0.8, aucune installation de Godot requise)

> Version courante du dépôt : **1.1.0** (refonte P1/P2/P3 : monde refait, rencontres et combat,
> collisions et sorties fidèles). Nouveautés détaillées : [`docs/CHANGELOG_1.1.0.md`](docs/CHANGELOG_1.1.0.md).
> Le build macOS 1.1.0 est dans `build/UNDERTALE_OVERWRITE_macOS_1.1.0.zip` ; la release GitHub
> ci-dessous (et les builds Linux/Windows de `build/`) est encore la 1.0.8.

Release GitHub : <https://github.com/petipotam17/undertale-overwrite/releases/tag/v1.0.8>

| Système | Fichier de la release | À faire |
| --- | --- | --- |
| macOS 11+ (Apple Silicon + Intel) | `UNDERTALE_OVERWRITE_macOS_1.0.8.zip` | dézipper, double-cliquer **UNDERTALE OVERWRITE.app** (si Gatekeeper bloque : clic droit → Ouvrir) |
| Linux x86_64 | `UNDERTALE_OVERWRITE_Linux_1.0.8.tar.gz` | décompresser, `chmod +x UNDERTALE_OVERWRITE.x86_64` |
| Windows x64 | `UNDERTALE_OVERWRITE_Windows_1.0.8.zip` | dézipper, double-cliquer **UNDERTALE_OVERWRITE.exe** |

Le dossier local `build/` contient le build macOS 1.1.0 (`build/macos/UNDERTALE OVERWRITE.app`,
zippé en `build/UNDERTALE_OVERWRITE_macOS_1.1.0.zip`) et les binaires Linux/Windows 1.0.8
(`build/linux/`, `build/windows/`). Guide détaillé (premier lancement, plein écran, où sont les
sauvegardes, dépannage, reconstruction) : [`build/README.md`](build/README.md). Captures de la
fenêtre du build exporté : `docs/build/`. Version `1.0.2` affichée sur l'écran-titre et dans les crédits de fin. Nouveautés 1.0.2 :
Waterfall, Hotland/CORE et New Home repeuplés (Monster Kid, Flowey, Alphys sur son écran,
affiche et écran Mettaton, stand des araignées, enseigne de Gerson, coin de Shyren, souvenirs
de New Home), 3 nouvelles fleurs-écho, 3 événements de zone scriptés avec drapeau sauvegardé.
Nouveautés 1.0.1 : réglage TEXT SPEED, ligne d'objectif par chapitre, crédits complets.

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

Le jeu s'ouvre dans une fenêtre 1280×960 (viewport 640×480, étirement ×2, filtre nearest). Pour le
build autonome, voir la section « Télécharger » ci-dessus.

### Options de ligne de commande (après `--`)

| Option | Effet |
| --- | --- |
| `--tour` | Tournée automatique de captures d'écran dans `screenshots/` (134 PNG : écrans clés + une capture par room du monde + 3 captures de comparaison de grille), puis fermeture. |
| `--varianttest` | Variantes de jeu en headless avec vraies entrées (~5,5 min, 59 contrôles) : mort → GAME OVER → LOAD (PV restaurés), mort pendant le combat de boss → GAME OVER → LOAD (boss phase 1, PV sauvegardés), RESET, **tuer puis épargner chacun des 6 survivants** (EXP, LV, PV max, ligne de LOVE, monstre disparu, drapeaux dans le fichier de sauvegarde), rater puis réussir les 4 énigmes, pickups, SAVE, Sans (Snowdin et Hotland), quitter/recharger une sauvegarde en pleine partie. Journal `[var]`, code 0 si les 59 contrôles passent. |
| `--speedrun` | Boucle de jeu complète en headless avec vraies entrées : titre → nouvelle partie → sauvegarde → options → Toriel → combat tué (EXP/LV) → 4 énigmes → 79 rooms à pied → boss 3 phases → fin → résumé → titre. Journal `[speed]`, code 0 si tout passe (~8 min). |
| `--walktest` | Traversée à pied des 79 rooms avec les touches de déplacement (sans téléportation) : journal `[walk]`, code de sortie 0 si le parcours complet aboutit au Dernier Couloir. `--walktest-from <id>` teste un tronçon à partir d'une room. |
| `--playtest` | Partie automatique en fenêtre avec **vraies entrées clavier simulées et attaques actives** (titre → Ruines → 6 combats → boss 3 phases → écran de fin), journal `[play]` sur la sortie standard. |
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

Le badge `[Z] …` affiché en bas de l'overworld indique l'interaction disponible. Quand rien
n'est à portée, **X** (ou Échap) ouvre le menu **OPTIONS** (volume musique, volume SFX, plein
écran, retour) ; le titre a aussi une entrée OPTIONS.

---

## Ce que contient le jeu

### Overworld en 5 chapitres

| # | Chapitre | Room | Contenu |
| --- | --- | --- | --- |
| I | The Ruins — The Silence | `ruins_entry` | Herbe morte, maison de Toriel vide, tarte calcinée à prendre, Froggit survivant (combat), 1er SAVE instable, écho de timeline avec fantôme de Frisk et arc de couteau |
| II | Snowdin — The Paranoia | `snowdin` | Ville déserte, Monster Kid qui fuit, écharpe rouge de Papyrus qui murmure « NYEH », Migosp survivant (combat), fissures de timeline, écho de Snowdin (fantôme de Papyrus), SAVE |
| III | Waterfall — The Truth | `waterfall` | Fleurs d'Écho qui rejouent les derniers instants (2 échos), Loox survivant (combat), présence résiduelle de Frisk (`frisk_will`), SAVE |
| IV | Hotland & the CORE — The Last Witness | `hotland`, `core` | Hotland : Sans épuisé qui parle (portraits + texte glitché) et donne les règles du boss ; nouilles instantanées ; Vegetoid survivant (combat) ; keypad 3-1-5 ; SAVE. CORE : plateforme bleue et machine, Flowey (portrait, rumeurs sur la sauvegarde sous le trône), Moldsmal survivant (combat, cicatrice), écho `[LOG] CORE`, Sea Tea à prendre, étincelles bleues, SAVE |
| V | New Home & The Last Corridor — The Clash | `throne`, `corridor` | Salle du trône : décor propre (arche, fleurs dorées, trône), Toriel (portrait, culpabilité et espoir), mannequin d'entraînement, Whimsun survivant (combat), étoile SAVE, pétales dorés. Couloir doré : Frisk au bout, sa pression corrompt le décor ; dialogue puis boss |

- **Décors réels** : chaque room utilise une vraie capture d'Undertale (undertale.wiki, originaux dans
  `assets/backgrounds/raw/`) retravaillée en version vieille/cassée/glitchée (1280×960) ; un shader
  (`shaders/room_bg.gdshader`) intensifie déchirures, grain, décalage RVB et tuiles manquantes quand
  la stabilité baisse et quand on approche de Frisk. Les collisions (`blockers`) sont alignées sur
  les décors.
- **Énigmes** (une par chapitre, la sortie reste scellée tant qu'elle n'est pas résolue) :
  - Ruines — **runes** : marcher sur les 3 plaques au sol pour les allumer toutes.
  - Snowdin — **lanternes** : 3 lanternes `[0,1,0]` à amener à `[1,1,1]` ; allumer une lanterne
    bascule aussi ses voisines (solution : lanterne 1 puis lanterne 3).
  - Waterfall — **chimes** : rejouer l'ordre indiqué par l'indice (pâle, cyan, rose).
  - Hotland — **keypad** : composer 3-1-5 sur le pavé numérique ; il reste verrouillé tant que
    Vegetoid n'a pas été aidé ; il ouvre la sortie vers le CORE.
- **Personnages et grille 2×** : le joueur est « Nova », un humain sur la même grille que le reste
  (64×64 = 32×32 art ×2, blocs de 2×2 pixels, nearest ; marche 4 directions × 8 frames, idle 4
  directions × 5 frames) ; tous les monstres et PNJ utilisent les sprites d'origine Undertale
  (`spr_*` en combat à 1:1, `overworld/chars/*` à 2×) ; les variantes survivants sont des copies
  recolorées/cicatrisées des `spr_*` ; Frisk overworld utilise ses sprites
  d'origine en 2× animés dans 4 directions (couloir, échos, apparitions) ; Frisk du boss est
  assemblé depuis `frisk_parts/` et animé (respiration, tête, bras, jambes, attaque, dégâts, soin,
  phases 2 et 3).
- **Musiques LMMS v2** : 11 thèmes `.ogg` réorchestrés avec le soundfont UNDERTALE (`sf2player`) :
  nappes cordes/chœur, piano et glockenspiel, vraie basse, deux leads, accents cuivres/tubulaires,
  percussion légère, vélocités nuancées ; le boss empile les couches de phase en phase
  (150 → 164 → 178 bpm, RMS mesuré −17,0 → −15,0 → −13,8 dB). Détail par thème dans `docs/ASSETS.md`.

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
- **Double timeline** : 6 ennemis secondaires traumatisés (`froggit_survivor`, `migosp_survivor`,
  `loox_survivor`, `vegetoid_survivor`, `moldsmal_survivor`, `whimsun_survivor` — ce dernier avec
  l'attaque `flutter`), chacun avec ses lignes de souvenir, ses attaques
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

Dernier résultat : **1911 passed, 0 failed** (suite headless, ~3 min). Elle couvre : `SaveConflict`
(dual-save, stabilité, corruption, suppression, interférence, conflit, effacement, reset),
`GameState` (stats, items, flags, sauvegarde/rechargement), `Dialog`, intégrité des données
(rooms, ennemis, chapters, assets référencés), `Main`/`Title`, `Overworld` (déplacement, collisions,
dialogues, SAVE, écho, NPC, fuite, pression, sortie de room, checkpoint), `Battle` (menu, FIGHT,
ACT > OVERWRITE, MERCY > SPARE, tour ennemi), helpers du boss (dégâts, heal, LOAD grab, dialogues),
phase 3 du boss (déplacement de l'âme vers le bouton SAVE, écriture, burst OVERWRITE, victoire),
`Ending` (choix, épilogue, résumé), et depuis ce tour : fichiers `.ogg` LMMS et `Audio.MUSIC_NAMES`,
décors réels par room et `raw/` conservé, 44 PNG Nova + 4 monstres + extras Pixellab, `Settings`
(clamp, persistance), menu OPTIONS (volumes, plein écran, fermeture), `AnimatedSprite2D` Nova
(8 animations, 64 px), `FriskActor` (2×, 4 directions), les 4 énigmes (verrou -> résolution, y
compris keypad bloqué sans Vegetoid et runes/lanternes/chimes), pose animée de Frisk au boss
(respiration, tête, jambes), fenêtre de mort (conflit de timeline + « But it refused. » + thème
`gameover`), et passe 3 : 7 rooms et parcours complet sans trou (`hotland → core → throne →
corridor`), rooms CORE et salle du trône (PNJ, objets, SAVE, bloqueurs), 2 nouveaux monstres
(sprites, stats, attaques, ACT/OVERWRITE, spare/kill), `flutter`, Sea Tea, stabilité des PNJ,
dialogues Flowey/Toriel, fonds `core`/`throne` et fragments `glitch_tile`/`save_fragment` ; et
passe 4 : 66 rooms dans `ROOM_ORDER` (chaque room existe, a un fond réel, des bloqueurs, un spawn
dans le sol, un chapitre, sort vers la suivante et revient vers la précédente ; 59 nouvelles rooms
et 7 historiques), tous les PNJ overworld sur un sprite d'origine (`spr_*`, variante survivant
recolorée, ou `overworld/chars/*`), 6 ennemis survivants pointés sur leur variante ; et passe 5 :
79 rooms (13 nouvelles, noms et ordre d'origine dans `docs/WORLD.md`), bloqueurs par room
(vide noir + mobilier), spawns dans une bande de marche, sorties cohérentes, décos sombres
éclaircis, non-chevauchement des dialogues (`Dialog.say` à tickets + `_FakeDialogBox`), 11 `.ogg`
retraités ; et passe 6 : XP/LV (LV 2 à 10 EXP, +4 PV max par LV, EXP sauvegardé et affiché), HUD
LV/HP/EXP en overworld, ombre du joueur, lumières + chevrons aux sorties, noms des PNJ dans
l'invite, 0,9 s de temps de réaction et 1,15 s d'invincibilité en combat, texte d'ouverture qui
nomme Nova et Frisk, audit de tous les dialogues (aucun débordement), `--speedrun`, musiques
rééquilibrées (snowdin/hotland −2,5 dB + lowpass hotland, gameover +2 dB), analyse de clé/tempo/mesures ;
et passe 7 : sauvegarde disque écrite/relue/écrasée/supprimée, chargement qui restaure room/PV/EXP/LV/
drapeaux/aidés/objets, CONTINUE et LOAD après mort sans soin gratuit, titre avec la vraie sauvegarde
(`your save: …`) et `frisk_save (story, corrupted)`, second discours pour 26 PNJ (dont Sans Hotland et
Flowey du CORE), aucun PNJ muet, aucun texte hors boîte, aucun couple d'interactables à moins de
34 px dans les 79 rooms, 6 pickups uniques (tarte de Toriel, nouilles de Snowdin, nouilles de
Hotland déplacées), audit d'équilibrage (6 survivants : PV 30-70, ATK 2-4, coup ≤ 20 % des PV de
départ, 6-10 s ; 80 EXP → LV 4 / 32 PV ; boss 240 PV, paliers 160/80, critique max 29 → 3 bons coups
par phase ; objets de soin 7 à pleine santé), libellés SEALED/sortie bornés à l'écran, musiques sans
problème mesuré ; et passe 8 : les 6 survivants ont chacun leur paire d'attaques implémentée et des
durées/répliques distinctes (aucun doublon), les balles ondulantes gardent leur vitesse verticale,
un survivant tué ne laisse ni sprite ni invite, les 20 bruitages existent (dont `step.wav`), fondu
musical d'entrée/sortie de 0,12 s, ouverture avec ligne de touches + rappel discret dans la
première room, pronoms de Frisk cohérents et hints capitalisés, décors éclaircis par chapitre
(luminance mesurée) et mares cyan adoucies, outils et planches-contact présents ; et passe 9
(partie réelle en fenêtre + build) : X retiré de l'action `interact` (X ouvre OPTIONS et annule,
ne parle plus aux PNJ), OPTIONS à 5 lignes avec QUIT GAME (retour au titre en jeu, fermeture
depuis le titre) et panneau agrandi sans chevauchement, collision des grands PNJ (corps de
Froggit Survivor bloquant, rayon TALK adapté, test physique réel), couche de glitch sans
avertissement d'ancrage, arrêt propre de l'audio à la sortie (`Audio.shutdown`), volumes arrondis
au centième, version `1.0.1` sur le titre et les crédits, presets d'export macOS/Linux/Windows,
icône `.icns`, `build/README.md` et captures du build dans `docs/build/`.

La suite réinitialise les sauvegardes `user://` et utilise `Input.parse_input_event` pour simuler
les appuis.

---

## Captures d'écran

134 captures réelles 1280×960 dans `screenshots/`, générées par `--tour` (titre -> épilogue ->
fenêtre de mort) ; `4_room_<id>` couvre les 72 rooms du monde (passe 5 : 13 de plus, dont Snowdin
Town, la maison des frères, le labo, `Waterfall - The Marsh/Statue/Crystals`, les pièces de la
maison de Toriel et de New Home), avec `38_compare_nova_flowey`, `39_compare_nova_toriel`,
`40_compare_nova_papyrus` et la planche zoomée `41_pixel_grid_compare.png` :

`01_title` · `01b_options_menu` · `02_ruins_opening_dialog` · `03_ruins_room` ·
`03a_ruins_corruption_low_stability` · `03b_ruins_high_stability` · `03b_ruins_runes_two_lit` · `03c_ruins_runes_solved` · `04_ruins_echo_ghost` ·
`05_save_panel_frisk_flicker` · `06_save_panel_saved` · `07_froggit_dialog_before_battle` ·
`08_battle_froggit_menu` · `09_battle_fight_hit` · `10_battle_act_menu` · `11_battle_overwrite` ·
`12_battle_mercy_spare` · `13_battle_spared` · `14_snowdin` · `15_snowdin_echo` ·
`15b_snowdin_lanterns_solved` · `16_waterfall` · `17_waterfall_echo_flower` ·
`17b_waterfall_chimes_two` · `17c_waterfall_chimes_solved` · `18_hotland` · `19_sans_dialog` ·
`19a_hotland_vegetoid_aside` · `19b_hotland_keypad` · `19c_hotland_keypad_code` ·
`19d_hotland_keypad_unlocked` · `19e_core_room` · `19f_core_flowey_dialog` ·
`19g_battle_moldsmal_menu` · `19h_battle_moldsmal_overwrite` · `19i_battle_moldsmal_spared` ·
`19j_throne_room` · `19k_throne_toriel_dialog` · `19l_battle_whimsun_menu` ·
`19m_battle_whimsun_spared` · `20_corridor_start` · `21_corridor_frisk_glitch` · `22_frisk_dialog` ·
`23_boss_intro` · `24_boss_phase1_menu` · `24a_boss_idle_a` · `24b_boss_idle_b` · `25_boss_phase1_slash` · `26_boss_phase2_text` ·
`27_boss_phase2_menu` · `28_boss_phase2_load_grab` · `29_boss_phase2_attack` · `30_boss_phase3_text` ·
`31_boss_phase3_save_war` · `32_ending_choice` · `33_ending_epilogue` · `34_ending_summary` ·
`35_death_timeline_conflict` · `36_death_but_it_refused`

---

## Documentation

- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — arborescence exacte, rôles, branchement des
  signaux et des scènes, décisions de conception.
- [`docs/ASSETS.md`](docs/ASSETS.md) — origine des assets, dimensions, découpe de la spritesheet de
  Frisk, placeholders, audio synthétisé.
- `docs/contact_sheet_rooms.png` / `_before.png` — planches-contact des 79 rooms, après et avant
  les corrections de lumière de la passe 8 (aussi `contact_sheet_all.png` et par chapitre).
- [`docs/STORY.md`](docs/STORY.md) — scénario complet : actes I à V, ce que Nova apprend, sort des
  survivants, PNJ présents/absents, les deux fins (ERASE et RESET), incohérences corrigées.
- [`docs/WORLD.md`](docs/WORLD.md) — plan du parcours : les 79 rooms dans l'ordre du jeu d'origine
  (nom, id, chapitre, fichier de décor, capture source), généré par `tools/build_world_rooms.py`.
- [`docs/MUSIC_ANALYSIS.md`](docs/MUSIC_ANALYSIS.md) — mesures objectives des 11 musiques
  (crête, clipping, RMS global et par section, boucle, spectre, tempo), avant/après corrections.
- `tools/cut_frisk_sheet.py` — découpe reproductible de la spritesheet de Frisk.
- `tools/process_backgrounds.py` — retraitement des captures `raw/` en décors 1280×960 (dont `core`,
  `throne` recadré et `ending_hall` teinté pour l'épilogue).
- `tools/make_sprite_variants.py` — variantes de monstres (recoloration + cicatrice, sans Pixellab)
  et pièces de glitch (`assets/fx/glitch_tile.png`, `save_fragment.png`) composées depuis les décors.
- `tools/compose_lmms.py` (v1) et `tools/compose_lmms2.py` (v2, soundfont UNDERTALE) — partitions
  et rendu LMMS.
- `tools/extract_nova.py` — recadrage 84×84 -> 64×64 des frames Pixellab de Nova.
- `tools/generate_audio.py` — synthèse des WAV (SFX ; anciennes musiques de secours).
- `tools/make_step_sfx.py` — génère `assets/audio/step.wav` (pas feutrés, passe 8).
- `tools/contact_sheet.py` — planches-contact des captures : `--rooms` (les 79 rooms + une planche
  par chapitre), `--all` (toutes les captures), `--reviews` (planches de 12 captures pour relecture),
  `--tag before|after` (versions avant/après corrections dans `docs/`).
- `tools/touchup_backgrounds_p8.py` — éclaircit les décors trop sombres (Snowdin, Hotland/CORE,
  Waterfall les plus sombres) et adoucit les deux mares cyan trop claires de Waterfall (passe 8).
- `tools/analyze_music.py` / `tools/fix_music.py` — analyse objective (crête, RMS, boucle, spectre,
  tempo par moitié, clé estimée, durée en mesures) et corrections des `.ogg` (`--rebalance` passe 6, `--pass7` passe 7).
- `tools/check_sprites.py` — audit de la grille de pixels et des échelles de tous les sprites
  (115 textures contrôlées, 0 problème).
- `tools/build_world_rooms.py` — génère `data/world_rooms.gd` (décos, bloqueurs, sorties, spawns)
  et `docs/WORLD.md`.
- `tools/process_backgrounds.py` — captures `raw/` → décors 1280×960, dont `lift_dark()` pour
  les captures sombres.

## Décisions notables

- Tout le rendu du monde, de l'UI et des combats est fait en `_draw()` procédural (aucun `.tscn` lourd) ;
  les scènes `.tscn` sont minimales (un nœud racine + script). Les fonds de room sont un `ColorRect`
  avec shader (`z_index=-10`) placé derrière le renderer.
- Les assets d'origine (`/Volumes/DISQUE/Undertale After/Assets/`) n'ont pas été modifiés ; les copies
  de travail sont dans `assets/`, et les captures `raw/` des décors restent intactes.
- Pixel art net : agrandissements entiers uniquement (Nova 64 px en 1:1, Frisk/PNJ/monstres en 2×),
  viewport 640×480 étiré ×2, filtre nearest ; polices sans anticrénelage.
- Musiques : LMMS 1.2.2 via MCP ; `sf2player` fonctionne avec les soundfonts locaux (UNDERTALE
  Soundfont, gain 3) et porte la v2 ; les plugins restés muets (OpulenZ, BitInvader, watsyn,
  vibedstrings, Drumsynth, ZynAddSubFX `.xiz`) sont remplacés par sf2player / malletsstk / organic /
  tripleoscillator / Nescaline / LB302 / kicker.
- Le sous-titre CONFLICT clignote sur l'écran-titre et est rappelé dans le résumé de fin ; le titre
  principal reste UNDERTALE: OVERWRITE.
- La mort recharge le dernier checkpoint (sauvegarde auto à chaque changement de room, écho, objet,
  dialogue important, et à chaque phase du boss) ; la sauvegarde manuelle se fait aux SAVE points.
- Frisk a 240 PV : plancher 160 en phase 1, 160→80 en phase 2, puis jauge `rewrite` 0→100 % en phase 3.
- Passe 4 : plus aucun sprite Pixellab actif ; Nova, l'âme, les icônes et le bouton fissuré ont été
  remis sur la grille 2× par sous-échantillonnage majorité 2×2 puis ×2 nearest
  (`tools/regrid_sprites.py`). Les décors des 66 rooms viennent tous de captures réelles
  (`assets/backgrounds/raw/`, 69 PNG) ou des fonds de pièce 320×240 du dossier `Assets/`.

## Limites connues / ce qui reste

- Musiques : rendues et mesurées sans oreille en passe 5, 6 et 7 (`tools/analyze_music.py`,
  `docs/MUSIC_ANALYSIS.md` : crête/clipping sur vrais échantillons stéréo, RMS global et par
  section, boucle, spectre, tempo global et par moitié, clé estimée, durée en mesures) et
  corrigées (`tools/fix_music.py` : plus aucun clipping, boucles lissées ; passe 6 : snowdin
  −2,5 dB, hotland −2,5 dB + lowpass 13 kHz, gameover +2,0 dB → thèmes de zone entre −24 et
  −19 dBFS, boss −17 à −14 dBFS ; clés estimées cohérentes : Dmin/Amin/Cmaj/Emin/Cmin/Dmaj/Fmaj ;
  8 morceaux sur 11 tombent sur 16,00 ou 8,00 mesures ; passe 7 : `snowdin` reconstruit depuis le
  rendu LMMS d'origine avec crossfade 0,5 s et −4 dB → saut de boucle 0,84× (au lieu de 32×), RMS
  −21,1 dBFS ; `boss_interface` lowpass 13 kHz → 0,00 % > 14 kHz (au lieu de 5,2 %) ; plus aucun
  problème signalé par `tools/analyze_music.py`). **Toujours pas écoutées à l'oreille** : restent à
  valider par Octave la justesse musicale, le timbre, l'équilibre perçu du mix, le rendu réel des
  boucles (snowdin 0,5 s, corridor/ending/gameover 1,0 s) et les 4,2 % / 5,0 % d'énergie > 14 kHz
  qui subsistent dans `boss_mirror` et `boss_save` (non signalés par les seuils, non écoutés) ; la
  clé estimée et les tempos restent indicatifs.
- Passe de jeu (`--playtest`) : faite en fenêtre réelle avec entrées simulées (`InputEventAction`)
  et attaques actives — titre → Ruines (marche réelle jusqu'à Froggit) → 6 combats (CHECK pour
  provoquer une vraie attaque, OVERWRITE, SPARE) → boss 3 phases → écran de fin, 250 s au total
  (les déplacements entre rooms sont raccourcis par téléportation ; le CORE, la salle du trône et
  le couloir ne sont donc pas traversés à pied intégralement). Le bot d'esquive n'a pris aucun
  dégât dans les 6 combats et 15 PV sur 20 dans la phase 3 du boss (5 coups à 3).
- Les énigmes ne sont pas rejouées à la main dans `--playtest` (couvertes par les tests et la
  tournée) ; le plein écran réel et le rendu sonore ne sont pas vérifiables en headless. Le menu
  OPTIONS (4 lignes, volumes musique/SFX bornés 0..1, bascule plein écran, fermeture par BACK) est
  vérifié par les tests et capturé (`01b_options_menu.png`) ; le mode plein écran réel n'est pas
  testé visuellement. Depuis la passe 5, `Dialog.say()` attend la fin du dialogue en cours avant
  d'afficher le suivant (`while active: await process_frame`), ce qui empêche tout chevauchement
  de dialogues (test unitaire dédié avec `_FakeDialogBox`).
- Rooms : 79 rooms dans l'ordre et avec les noms d'origine (`docs/WORLD.md`), dont en passe 5 la
  maison des frères (extérieur + 5 pièces), le labo d'Alphys, les pièces de la maison de Toriel et
  de New Home, et les lieux de Waterfall. Limites documentées : pas de capture wiki séparée pour
  l'intérieur de la boutique / de l'auberge de Snowdin (elles restent dans le décor de Snowdin
  Town), ni pour l'extérieur du labo (dans `Lab_location.png`), ni pour un « marsh » distinct (la
  room `waterfall_hallway` renommée « Waterfall - The Marsh » montre roseaux et eau sombre) ; la
  cuisine de Toriel est composée depuis le fond de pièce `bg_kitchen.png` du dossier `Assets/`
  (agrandi ×2 sur canevas noir, aucun dessin à la main). Les rencontres viennent des PNJ/combats
  des rooms historiques. Les bloqueurs sont désormais générés par room depuis le décor (vide noir
  + mobilier), avec une bande de marche dégagée entre les sorties ; les captures sombres (CORE,
  Hotland shooting, `newhome_the_end`) sont éclaircies par `lift_dark()`.
- `--walktest` et `--playtest` démarrent avec les 4 énigmes déjà résolues (flags posés) pour se
  concentrer sur la traversée et les combats ; les énigmes restent couvertes par les tests et la
  tournée.
- Avertissement de sortie restant : « ObjectDB instances leaked at exit ». Identifié avec
  `--verbose` : 5 `GDScriptFunctionState` (coroutines en attente d'un timer/tween au moment de la
  fermeture) ; bénin, les « resources still in use » ont été supprimés par `UiKit.clear_cache()`
  + arrêt de la musique. Non supprimé en passe 5 : ces coroutines appartiennent aux `await` de
  `_run_tour` / de la fenêtre de mort / des tweens d'UI au moment où l'arbre de scène quitte ;
  les annuler proprement demanderait de traquer chaque `await` et chaque `create_tween()` au
  `NOTIFICATION_WM_CLOSE_REQUEST`, sans gain de jeu et avec un risque de régression à la
  fermeture — laissé tel quel et expliqué.
- La fenêtre de mort (35/36) est capturée dans la tournée (via `debug_hurt(99)`).
- Le rendu de la fenêtre peut geler sous macOS si elle est masquée (App Nap) ; utiliser
  `--write-movie` pour la tournée de captures.
- Passe 6 : la boucle complète est jouée par `--speedrun` en headless (vraies entrées, marche
  réelle, combats et boss joués par le bot d'esquive, énigmes résolues à la main) ; elle n'est pas
  rejouée en fenêtre réelle cette passe (le `--playtest` fenêtré de la passe 4 reste disponible).
  Les raccords approximatifs des décors sont listés dans `docs/WORLD.md` (intérieurs à marges
  noires, cuisine composée, labo, coupures nettes entre chapitres).
- Pas de traduction (jeu en anglais, docs en français).
- Passe 9 — **partie réelle en fenêtre** (macOS, clavier réel via outil externe + captures de la
  fenêtre) : écran-titre (`v1.0.0`), nouvelle partie, ouverture, rappel des touches en haut à
  droite de `ruins_entry`, marche dans les 4 directions sans glissement, dialogue avec Froggit
  Survivor, combat complet (FIGHT → jauge → dégâts ; ACT → Check ; ACT → OVERWRITE ; MERCY →
  Spare ; retour en room, monstre calmé et décalé), OPTIONS (ouverture par X près d'un PNJ ou
  non), plein écran réel (fenêtre 1920×1080 puis retour 1280×960), QUIT GAME en jeu → écran-titre,
  QUIT depuis le titre → sortie, fermeture par le bouton rouge → sortie. Corrigés à cette
  occasion : X ne déclenche plus `interact` (il ouvrait le dialogue d'écho au lieu d'OPTIONS),
  collision des grands PNJ, panneau OPTIONS (5 lignes + aide), volumes arrondis, et
  l'avertissement de sortie « ObjectDB instances leaked / 3 resources still in use » (flux audio
  encore en lecture) : supprimé par `Audio.shutdown()` avant `quit()` — stderr vide à la
  fermeture, vérifié avec `--verbose`. L'avertissement d'ancrage au lancement
  (`glitch_layer.gd`) est aussi supprimé.
- Passe 9 — **build 1.0.0** : app macOS universelle exportée, signée ad hoc, lancée par
  double-clic et jouée en fenêtre (titre, options, room, dialogue, combat ; captures dans
  `docs/build/`) ; la sauvegarde du build est bien écrite dans
  `~/Library/Application Support/Godot/app_userdata/UNDERTALE- OVERWRITE/player_save.json`.
  Limites : les binaires Linux et Windows sont exportés sans erreur mais **n'ont pas été lancés**
  (pas de machine Linux/Windows ici) ; l'app macOS n'est pas notariée (clic droit → Ouvrir au
  premier lancement) ; le plein écran réel n'a été vu que sur cet écran 1920×1080.
- Passe 9 — **toujours pas d'oreille** : les sons et musiques n'ont pas été écoutés ; restent à
  écouter à la main les 11 thèmes, les fondus de 0,12 s, le nouveau bruitage de pas et le niveau
  relatif musique/SFX. La fin complète (boss → écran de fin → crédits → retour au titre) n'a pas
  été rejouée à la main en fenêtre cette passe : elle est couverte par `--speedrun` (headless,
  23 contrôles) et par les captures de la tournée.

- Passe 10 — **partie complète en fenêtre (1.0.1)** : le build macOS 1.0.1 a été lancé en vraie
  fenêtre et joué du titre à la fin (`-- --playtest` : entrées réelles dans la fenêtre, attaques
  actives ; journal et planches de captures dans `docs/full_run/`, 35 captures toutes les 7 s) :
  titre → ouverture → 6 combats (Froggit Ruins, Migosp Snowdin, Loox Waterfall, Vegetoid
  Hotland, Moldsmal CORE, Whimsun Throne ; ACT/FIGHT/MERCY, 20 PV puis 12 PV après 2 coups
  encaissés) → boss Frisk en 3 phases (101 s, victoire à 6 PV) → écran de choix ERASE HIS SAVE /
  RESET EVERYTHING → sortie propre, total 256,7 s. S'y ajoutent des **sessions clavier réelles**
  sur le build 1.0.1 : OPTIONS à 6 lignes avec **TEXT SPEED** passé à FAST (capture
  `docs/build/p10_text_speed_fast.png`, `settings.cfg` mis à jour), sauvegarde au point de
  `ruins_entry` (panneau « File saved. The reality steadies a little. »), retour au titre par
  QUIT GAME, CONTINUE qui recharge la sauvegarde au point sauvegardé avec le bandeau de chapitre
  et sa ligne d'objectif, écran de fin (`p10_ending_choice.png`) puis épilogue ERASE joué à la
  main. Correctifs de la passe : test des crédits aligné sur `Build <version>`, docs à jour.
  Limites : la traversée des 79 rooms n'est pas refaite à la main room par room cette passe (le
  playtest couvre le trajet scénarisé jusqu'à la fin ; la tournée de captures et `--speedrun`
  couvrent le reste) ; la fin RESET n'a pas été rejouée en fenêtre cette passe (couverte par
  `--varianttest`/`--speedrun`).
- Passe 10 — **densité** : 79 rooms (72 dans `world_rooms.gd`, 7 de base), 6 survivants combattus
  (un par zone), 4 énigmes de rooms de base (lanternes, chimes, code, runes) + 4 portes/gates,
  15 PNJ, points de sauvegarde dans chaque room, objets dans les zones ; aucun passage creux
  identifié qui justifie d'inventer du contenu hors Undertale.
- Passe 10 — **musiques** : associations thème/room inchangées ; `tools/analyze_music.py` reste
  sans écrêtage ; il reste impossible d'écouter à l'oreille (11 thèmes, niveau relatif, pas).

- Passe 11 — **chapitres 3–5 vivants** (assets existants uniquement, aucun sprite Pixellab) :
  - Waterfall : Monster Kid (Rain Room, arène d'Undyne), Flowey (Bridge Seed), enseigne du shop
    de Gerson, coin chantant de Shyren, fleur-écho de Napstablook (Raft Room).
  - Hotland/CORE : stand des araignées, Monster Kid (Bad Opinion Zone), Alphys sur le moniteur
    du labo (portrait `alphys_neutral`), affiche Mettaton (CORE View), écran MTT News (CORE
    Lobby), écho des sages (Sage's Path).
  - New Home : Flowey (Foyer), photo de famille, bureau d'Asgore, panneau d'ascenseur, miroir
    (The End), fleur-écho du couloir.
  - 3 événements de zone joués une fois à l'entrée : pont de Waterfall, magma de Hotland,
    apparition de Frisk dans le couloir de New Home (drapeaux `ev_water_bridge`, `ev_hot_magma`,
    `ev_newhome_hall` écrits au checkpoint). Les NPC « décor » (enseignes, écrans, miroirs)
    affichent READ / LISTEN dans l'invite.
- Passe 11 — **deux fins à la main** dans la fenêtre (build 1.0.2) : voir captures
  `docs/build/p11_*.png` (écran de choix, épilogues ERASE et RESET, résumés, retour au titre,
  CONTINUE après chaque fin).
- Passe 11 — **tournée complète** : les 79 rooms sont capturées par `--tour` (134 captures,
  `screenshots/`, planches `docs/contact_sheet_*.png`) ; le tour lit maintenant les événements
  de zone avant chaque capture. Limite : la traversée room par room n'est pas refaite à la main
  en clavier réel sur les 79 rooms ; elle est couverte par la tournée et `--speedrun` (78
  transitions marchées).
- Passe 11 — **build 1.0.2** : version dans `project.godot`, `export_presets.cfg`, le titre et
  les crédits ; release GitHub v1.0.2 (macOS, Linux, Windows).

- Passe 12 — **combat plus riche** : chaque survivant a une action ACT supplémentaire avec sa
  réaction écrite et son effet réel (Froggit « Compliment », Migosp « Hum », Loox « Don't Look »,
  Vegetoid « Feed », Moldsmal « Flirt », Whimsun « Reassure ») ; Talk et ces ACT remplissent une
  jauge de calme (`spares_needed` 2 ou 3) ; MERCY > Spare refuse tant qu'il manque des actes et
  dit combien il en reste ; OVERWRITE calme toujours en un coup. Jauge FIGHT : fenêtre PERFECT
  élargie de 12 à 22 px (~85 ms), multiplicateur plancher 0,6 (jamais 0 dégât), retour écrit
  « PERFECT! / GOOD. / MISS. ».
- Passe 12 — **sons d'interface** : OPTIONS joue un son à l'ouverture et à chaque changement de
  valeur ; titre, sauvegarde, dialogues et combats avaient déjà leurs sons (sélection, confirm,
  cancel, save, blip, pas).
- Passe 12 — **musiques reconstruites** (LMMS + SoundFont local, aucun import) : `title`,
  `snowdin`, `hotland` re-rendus avec une seconde voix square 8-bit et une percussion
  kick/hat/snare ; 0 écrêtage, hi14 de snowdin 0 % → 6,5 % et hotland 0 % → 3,1 % ; comparatif
  dans `docs/MUSIC_ANALYSIS.md`.
- Passe 12 — **build 1.0.3** : release GitHub v1.0.3 (macOS, Linux, Windows), version au titre
  et dans les crédits.

- Passe 13 — **outillage de marche réelle** : `tools/realwalk.py` pilote le build macOS au
  clavier réel (keytool, fenêtre réelle, captures) avec retour de position (`-- --trace-rooms`),
  chemins BFS (bloqueurs + PNJ), chien de garde 3 s (reculer, tourner, Z, réessayer, journaliser) ;
  `--dump-rooms` et `--start-at <room>` côté jeu. Limite : le pilote s'arrête dans `ruins_entry`
  (chambre des runes) ; la traversée complète des 79 rooms reste celle de la tournée et du speedrun.
- Passe 13 — **boss en fenêtre** : touches réelles avec tracé (`boss_trace.log`) ; phase 1,
  attaques et perte (20 → 0 PV), Game Over, reprise avec 20/20 PV confirmés ; le boss n'a pas été
  vaincu à la main (phases 2 et 3 non atteintes ; couvertes par les tests et le speedrun).
- Passe 13 — **musiques ré-équilibrées** : `title`, `snowdin`, `hotland` à -22,3 / -21,4 /
  -21,3 dB RMS avec 0 écrêtage ; analyse par mesure dans `docs/MUSIC_ANALYSIS.md`.
- Passe 13 — **build 1.0.4** : release GitHub v1.0.4 (macOS, Linux, Windows), 1911 tests.
- Passe 14 — **3e dalle et marche réelle des 79 rooms** : la dalle 3 s'active à (320,430) et le
  dialogue de résolution figeait l'ancien pilote (Z en trop) ; `tools/realwalk.py` lit maintenant
  l'état `S` de `walk_trace.log` (room, position, dalles, sorties, dialogue, combat, panneaux) et
  pilote le build macOS au clavier réel de `ruins_entry` à `corridor` : 79 rooms, 78 transitions,
  0 échec, 79 captures de room et 234 captures de transition (`/tmp/walk13`, copie dans
  `docs/build/p14_*`). Runes (3 dalles), carillons de Waterfall (pale-cyan-rose), combat de
  Vegetoid (ACT > OVERWRITE, MERCY > Spare) et clavier CORE 3-1-5 joués aux touches réelles.
- Passe 14 — **boss Frisk entier en fenêtre** : phases 1, 2 et 3 jouées aux touches réelles
  jusqu'à la victoire (phase 2 à 148 s, phase 3 à 314 s, victoire ~338 s, 1 perte puis reprise),
  fin ERASE puis fin RESET (`--start-at ending`) jouées jusqu'au résumé et retour au titre.
  Corrections : reprise de phase avec PV pleins et 3 objets de base ; phase 2 moins dense
  (attaque 9,0 → 7,5 s, mots corrompus 0,24 → 0,55 s, dégâts 3 → 2, fenêtre des slashs
  0,46 → 0,58 s). Le pilote `tools/bossplay.py` lit `boss_trace.log` (`B … bul=…`).
- Passe 14 — **écoute** : 11 extraits MP3 24 s sans écrêtage dans `docs/audio_extraits/`
  (`tools/music_extracts.py`) et la planche `docs/MUSIC_ECOUTE.md` (square de title, snare vs
  glock de snowdin, hi14 de hotland).
- Passe 14 — **build 1.0.5** : release GitHub v1.0.5 (macOS, Linux, Windows), 1926 tests.
- Passe 15 — **finitions** : plus de faux CONTINUE au premier lancement (aucun `player_save.json`
  n'est écrit avant la première partie), texte de combat replié sur la largeur réelle de la
  police, nom et barre de vie de l'ennemi placés au-dessus de la boîte (le mode FIGHT les
  coupait), aide du premier écran complétée (ZQSD). Fiche joueur `docs/JOUER.md`. Build 1.0.6.
- Passe 16 — **trois écrans et décor** : ligne de sauvegarde du titre avec le chapitre
  (`Ch. I  LV 1  EXP 0  0:20`), espacement des crédits sous les statistiques, 19 rooms
  (maisons de Snowdin, Waterfall) dont le fond était rendu en grille noire sur le build 1.0.5
  et qui s'affichent correctement sur 1.0.6/1.0.7 (vérifié room par room). Build 1.0.7.
- Passe 17 — **reprise après mort fidèle à Undertale** : mourir ramène au dernier point de SAVE
  (et non plus à l'endroit du combat) ; parler à un monstre, prendre un objet, écouter un écho,
  résoudre une énigme ou déclencher un événement écrit la sauvegarde sans déplacer le point de
  reprise. Vérifié en fenêtre : SAVE à l'étoile des Ruines, combat contre Froggit, mort, GAME OVER,
  « But it refused. », reprise sur l'étoile avec PV 20/20. Build 1.0.8.
