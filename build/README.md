# UNDERTALE: OVERWRITE — lancer le jeu (version 1.1.0)

Ce dossier contient le jeu exporté : aucune installation de Godot n'est nécessaire.

| Système | Fichier | Lancement |
| --- | --- | --- |
| macOS 11+ (Apple Silicon et Intel) | `UNDERTALE_OVERWRITE_macOS_1.1.0.zip` | dézipper, puis double-cliquer **UNDERTALE OVERWRITE.app** |
| Linux x86_64 | `UNDERTALE_OVERWRITE_Linux_1.0.8.tar.gz` | décompresser, `chmod +x UNDERTALE_OVERWRITE.x86_64`, puis lancer le fichier |
| Windows 10/11 x64 | `UNDERTALE_OVERWRITE_Windows_1.0.8.zip` | dézipper, puis double-cliquer **UNDERTALE_OVERWRITE.exe** |

La version 1.1.0 est exportée pour macOS (`UNDERTALE_OVERWRITE_macOS_1.1.0.zip`) ; les builds
Linux et Windows de ce dossier sont encore ceux de la version 1.0.8 (release GitHub :
<https://github.com/petipotam17/undertale-overwrite/releases/tag/v1.0.8>).

## macOS : premier lancement

L'application est signée localement (signature ad hoc), pas notariée par Apple. Au tout premier
lancement, macOS peut afficher « impossible d'ouvrir l'application car elle provient d'un
développeur non identifié » :

- clic droit (ou Ctrl + clic) sur **UNDERTALE OVERWRITE.app** → **Ouvrir** → **Ouvrir** ; ou
- dans le Terminal : `xattr -dr com.apple.quarantine "/chemin/UNDERTALE OVERWRITE.app"`.

L'icône est un cœur rouge pixelisé sur fond noir (même motif que `icon.svg` du projet).

## Windows : premier lancement

Au premier lancement, SmartScreen peut demander une confirmation : **Informations
complémentaires** → **Exécuter quand même**.

## Contrôles

| Action | Touches |
| --- | --- |
| Se déplacer, choisir un menu | Flèches ou ZQSD (AZERTY) / WASD |
| Parler, confirmer, avancer le texte, SAVE | Z ou Entrée (ou Espace) |
| Annuler, revenir, ouvrir OPTIONS en exploration | X ou Échap |

Pendant un combat : **FIGHT** (Z puis Z pour frapper), **ACT** (parler, calmer, OVERWRITE),
**ITEM** (soigner), **MERCY** (épargner ou fuir).

**TEXT SPEED** (OPTIONS) règle la vitesse d'affichage du texte : **SLOW**, **NORMAL** (défaut)
ou **FAST**, avec les flèches gauche/droite ; le choix est conservé dans `settings.cfg`.
Un bandeau de chapitre (4,6 s) annonce le titre et une ligne d'objectif (« Walk right, into the
Ruins… »).

## Plein écran

Écran-titre → **OPTIONS** → **FULLSCREEN** → **Z** (bascule ON / OFF). En exploration :
**X** ou **Échap** → **OPTIONS** → **FULLSCREEN**. Le réglage est conservé dans `settings.cfg`.
La fenêtre par défaut est 1280×960 (image 640×480 ×2, filtre nearest) ; le plein écran garde le
ratio 4:3 avec des bandes noires sur les écrans 16:9.

## Quitter proprement

- Écran-titre : **QUIT** (ou OPTIONS → QUIT GAME).
- En jeu : **X** → **QUIT GAME** revient à l'écran-titre (la sauvegarde de room est déjà écrite).
  L'écran-titre se ferme par **QUIT**. Fermer la fenêtre par le bouton rouge quitte aussi
  proprement.

## Où sont les sauvegardes

Tout est écrit dans le dossier utilisateur de Godot pour ce jeu (pas dans un dossier temporaire,
pas dans le bundle de l'application) :

| Système | Dossier |
| --- | --- |
| macOS | `~/Library/Application Support/Godot/app_userdata/UNDERTALE- OVERWRITE/` |
| Linux | `~/.local/share/godot/app_userdata/UNDERTALE- OVERWRITE/` |
| Windows | `%APPDATA%\Godot\app_userdata\UNDERTALE- OVERWRITE\` |

Fichiers : `player_save.json` (votre sauvegarde : room, PV, LV, EXP, drapeaux), `frisk_save.json`
(la sauvegarde corrompue de Frisk, décor narratif), `settings.cfg` (volumes, plein écran).
Supprimer `player_save.json` remet la partie à zéro (CONTINUE disparaît de l'écran-titre).

## Version et crédits

- Version affichée en bas à droite de l'écran-titre (`v1.1.0`) et sur l'écran de fin
  (« THE TIMELINE IS FREE » / « THE RISKY RESET »), dont les crédits complets remercient le
  joueur (« Thank you for playing. Stay determined. ») et affichent `Build 1.1.0 (2026)`.
- Fangame Undertale non commercial. UNDERTALE © Toby Fox. Sprites, portraits et décors :
  Undertale et le wiki Undertale (dossier `Assets/` d'Octave). Musiques : compositions LMMS 1.2.2
  originales. Moteur : Godot 4.6.

## Reconstruire depuis les sources

Avec Godot 4.6 et les modèles d'export officiels installés :

```bash
Godot --headless --path . --export-release "macOS"  "build/macos/UNDERTALE OVERWRITE.app"
codesign --deep --force --sign - "build/macos/UNDERTALE OVERWRITE.app"
Godot --headless --path . --export-release "Linux"  "build/linux/UNDERTALE_OVERWRITE.x86_64"
Godot --headless --path . --export-release "Windows" "build/windows/UNDERTALE_OVERWRITE.exe"
```

Les presets sont dans `export_presets.cfg` (tests, outils, docs, captures et `build/` sont
exclus du paquet).

## Historique des passes

Les numéros de version de ces entrées sont ceux affichés au moment de chaque passe ;
la version **1.1.0** actuelle est la refonte P1/P2/P3 décrite dans
[`docs/CHANGELOG_1.1.0.md`](../docs/CHANGELOG_1.1.0.md).

## Passe 11 (1.0.4)

- Waterfall, Hotland/CORE et New Home : 15 PNJ et objets parlants ajoutés avec les sprites et
  portraits d'origine (Monster Kid, Flowey, Alphys sur le moniteur du labo, affiche et écran
  Mettaton, stand des araignées, enseigne de Gerson, coin de Shyren, photo de famille, bureau
  d'Asgore, ascenseur, miroir). Les objets sans sprite (enseignes, écrans, miroirs) s'ouvrent
  avec Z et affichent READ / LISTEN / TALK.
- 3 nouvelles fleurs-écho (Napstablook, sages du CORE, couloir de New Home).
- 3 événements de zone joués une seule fois par sauvegarde : pont de Waterfall, magma de
  Hotland, apparition de Frisk dans le couloir de New Home (drapeaux `ev_*` dans la sauvegarde).
- Version 1.0.5 sur le titre, les crédits et `Info.plist`.

## Passe 12 (1.0.4)

- Combat : chaque monstre propose une action ACT propre (Compliment, Hum, Don't Look, Feed,
  Flirt, Reassure) en plus de Check, Talk et OVERWRITE ; Talk et ces actions remplissent le
  calme ; MERCY > Spare demande 2 actes (3 pour Vegetoid) et indique combien il en reste ;
  OVERWRITE calme immédiatement. FIGHT : fenêtre PERFECT de 22 px, dégâts jamais nuls, retour
  écrit PERFECT / GOOD / MISS.
- Sons : OPTIONS joue un son à l'ouverture et à chaque réglage modifié.
- Musiques : `title`, `snowdin`, `hotland` re-rendus avec voix square 8-bit et percussion.
- Version 1.0.5 au titre, dans les crédits, `Info.plist` et les presets ; 1926 tests verts.

## Passe 13 (1.0.4)

- Outillage de marche au clavier réel : `tools/realwalk.py` (retour de position par trace
  `-- --trace-rooms`, chemin BFS autour des bloqueurs et des corps de PNJ, chien de garde 3 s :
  reculer, tourner, Z, réessayer, journaliser), `--dump-rooms` (géométrie des 79 rooms),
  `--start-at <id de room>`.
- Musiques `title`, `snowdin`, `hotland` ré-équilibrées : gains finaux, voix square remontée,
  snare/charleston baissés ; RMS -22,3 / -21,4 / -21,3 dB, 0 écrêtage, mesure par mesure dans
  `docs/MUSIC_ANALYSIS.md`.
- Boss Frisk joué en fenêtre avec touches réelles (tracé `boss_trace.log`) : phase 1, attaques
  reçues, Game Over puis reprise avec HP restauré. Phases 2 et 3 non terminées à la main.
- Version 1.0.5 partout.

## Passe 14 (1.0.5)

- Marche au clavier réel sur le build macOS de `ruins_entry` à `corridor` : 79 rooms, 78 transitions,
  0 échec (trace d'état `S` : room, position, dalles, sorties, dialogue, combat). Captures et journal :
  `docs/build/p14_*.jpg` et `docs/build/p14_walk.log`.
- Boss Frisk en fenêtre jusqu'à la victoire (phases 1, 2, 3) et les deux fins (ERASE, RESET) ;
  journaux `docs/build/p14_bossplay.log` et `p14_ending_reset.log`.
- Boss ajusté pour rester jouable à la main : reprise de phase avec PV pleins et 3 objets de base ;
  phase 2 moins dense (attaque 7,5 s, mots corrompus toutes 0,55 s, dégâts 2, slashs 0,58 s).
- Extraits d'écoute 24 s : `docs/MUSIC_ECOUTE.md` et `docs/audio_extraits/`.
- Version 1.0.5 au titre, dans les crédits, `Info.plist` et les presets ; 1926 tests verts.

## Passe 15 (1.0.6)

- Finitions : au premier lancement le titre n'offre plus CONTINUE et n'affiche plus de fausse
  sauvegarde ; le texte de combat se replie sur la largeur réelle ; le nom et la barre de vie de
  l'ennemi sont au-dessus de la boîte (visibles, et plus coupés en mode FIGHT) ; l'aide du
  premier écran mentionne ZQSD.
- `docs/JOUER.md` : fiche du joueur (histoire, lancement des 3 builds, touches, 5 chapitres,
  jauge de stabilité, ACT OVERWRITE, état CALM, Save, deux fins, 11 extraits musicaux).
- Version 1.0.6 au titre, dans les crédits, `Info.plist` et les presets.

## Passe 16 (1.0.7)

- Ligne de sauvegarde du titre : chapitre, LV, EXP et temps (`Ch. I  LV 1  EXP 0  0:20`).
- Crédits : bloc CREDITS légèrement remonté pour ne plus coller à la ligne « Time ».
- Vérification des 79 rooms sur le build 1.0.6 : les 19 rooms qui apparaissaient en grille noire
  dans les captures de la passe 14 (maisons de Snowdin, Waterfall) affichent bien leur décor.
- Version 1.0.7 au titre, dans les crédits, `Info.plist` et les presets.

## Passe 17 (1.1.0)

- Reprise après mort comme dans le vrai Undertale : on revient au dernier point de SAVE (ou à
  l'entrée du chapitre s'il n'y a pas eu de SAVE). Les actions du monde (objet, écho, énigme,
  PNJ, événement de zone) sauvegardent la progression sans déplacer ce point ; le combat contre
  un monstre ne le déplace plus non plus.
- Version 1.1.0 au titre, dans les crédits, `Info.plist` et les presets.
