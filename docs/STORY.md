# UNDERTALE: OVERWRITE — scénario complet (passe 7)

Ce document est la référence de l'histoire du jeu : ce que le joueur voit, ce que
Nova apprend, ce qui reste des survivants et comment la fin s'articule avec la
route génocide de Frisk. Les textes cités sont ceux du jeu (`data/story.gd`,
`data/rooms.gd`, `data/world_rooms.gd`, `data/enemies.gd`).

## Prémisse

L'histoire commence **après** la route génocide de Frisk et après la reprise
neutre : Frisk a traversé le Château du jugement, a tué Toriel, Papyrus, Undyne,
Mettaton et Asgore, puis a écrasé son propre fichier de sauvegarde corrompu
(`frisk_save.json`, LV 15, « 0:42:18 », liste `kills`). Son fichier est resté
posé sur le monde comme une tache : il s'écrit tout seul et refuse d'être effacé.

**Nova** est le joueur de cette passe. Nova se réveille après que l'histoire a
été écrite, avec la même âme rouge que Frisk. Nova n'est pas venu tuer : il veut
comprendre ce qui est arrivé et rendre une seconde chance à ceux qui restent.
C'est ce que dit l'ouverture (`Story.OPENING_LINES`, 4 lignes, écran des Ruines).

Le conflit central est un **conflit de sauvegardes** : `player_save.json` (Nova)
contre `frisk_save.json` (Frisk). La jauge REALITY STABILITY mesure la santé du
monde ; la corruption (glitchs, couleurs qui sautent) monte quand Nova approche
de Frisk, écoute un écho ou refait une erreur, et redescend quand il aide.

## Les cinq chapitres (ordre des rooms : `Rooms.ROOM_ORDER`, 79 rooms)

| Chapitre | Rooms | Sous-titre | Musique |
|---|---|---|---|
| I — THE RUINS | `ruins_entry` → `ruins_toriel_room` | THE SILENCE | `ruins` |
| II — SNOWDIN | `snowdin` → `snowdin_workshop` | THE PARANOIA | `snowdin` |
| III — WATERFALL | `waterfall_rain_room` → `waterfall_raft` | THE TRUTH | `waterfall` |
| IV — HOTLAND & THE CORE | `waterfall_undyne` → `core_sages_path` | THE LAST WITNESS | `hotland` |
| V — NEW HOME & THE LAST CORRIDOR | `newhome_gate` → `corridor` | THE CLASH | `corridor` |

### Acte I — Les Ruines : le silence

- `ruins_entry` : Nova tombe dans les Ruines désertes. La narration pose Nova,
  Frisk, la route déjà écrite et la seconde chance. **Froggit survivant** bloque
  le chemin en tremblant : on peut le tuer (EXP, le monde refroidit) ou l'écraser
  par ACT > OVERWRITE puis le MÉNAGER (stabilité +15). Un bouton fissuré, une
  sauvegarde instable, un écho de Frisk (le fantôme d'un enfant qui tranche).
- **Énigme des runes** (3 dalles à fouler) : elle ouvre la sortie. Le portail
  scellé peut être examiné pour lire l'indice.
- `ruins_entrance` : **Flowey** explique que tout le monde se souvient du
  couteau, même ceux qui se sont cachés.
- `ruins_toriel_home`, `ruins_toriel_kitchen`, `ruins_toriel_room` : **Toriel**
  veille sur une maison vide. Elle a gardé le feu allumé, la tarte au
  beurre-scotch et le lit fait pour « un invité qui ne descend jamais ». La
  cuisine contient la **tarte** (Butterscotch Pie) et la porte du fond mène au
  miroir brisé de la chambre.
- Ce que Nova apprend : le monde n'est pas mort, il est **en veille**. Les
  monstres se souviennent d'avoir été tués ; les aider fait remonter la couleur.

### Acte II — Snowdin : la paranoïa

- `snowdin` : **Monster Kid** fuit à la vue de Nova (« pas lui, pas lui »), un
  **foulard rouge** encore chaud est posé dans la neige (souvenir de Papyrus),
  **Migosp** se cache derrière un arbre. Le thème de zone est `snowdin`.
- **Énigme des lanternes** (3 lanternes gelées, chacune bascule ses voisines ;
  départ 0-1-0, cible 1-1-1) : se tromper ne casse rien, mais ne scelle pas la
  sortie ; la bonne combinaison libère le chemin.
- `snowdin_sculptures` : **Sans** (échange court, puis un second discours
  différent) laisse entendre que Papyrus croit encore qu'un humain peut être un
  ami.
- **Papyrus** apparaît trois fois : sentinelle (`snowdin_sentry`), porte de la
  maison (`snowdin_brothers_ext`), intérieur (`snowdin_brothers_int`). Il ne
  combat pas : il nettoie, il fait des pâtes (pickup de nouilles dans
  `snowdin_spaghetti`) et il propose de cuisiner « quand ce sera fini ».
- `snowdin_brothers_kitchen`, `snowdin_sans_room`, `waterfall_telescope` :
  Sans chez lui, ses chaussettes par terre, ses étoiles et sa phrase clé :
  « le dernier enfant n'a jamais arrêté de regarder ». La maison des frères
  garde des sauvegardes saines.
- Ce que Nova apprend : Papyrus est **mort selon le fichier de Frisk**
  (`kills`), mais il est vivant ici — la réalité est déjà en train de se
  contredire. Aider les survivants stabilise le monde.

### Acte III — Waterfall : la vérité

- `waterfall` : **Loox** ne veut plus voir personne (« j'ai vu ce qui est arrivé
  à tout le monde »), et la **volonté de Frisk** (une forme rouge qui clignote)
  garde le temps fermé pour que personne ne puisse RESET ce qu'il a fait.
- Fleurs d'écho : l'écho de **Papyrus** (« même maintenant, même après que le
  son s'est arrêté ») et l'écho d'**Undyne** (« je ne perdrai pas… pas comme
  ça… »). Undyne est morte selon le fichier de Frisk ; il ne reste qu'une voix
  et une trace de tranchant. Aucun PNJ Undyne n'est présent, c'est cohérent.
- **Énigme des carillons** : l'ordre est écrit dans l'indice du portail
  (pâle, cyan, rose). Un mauvais premier carillon réinitialise la séquence.
- `waterfall_music_box` : la statue de Shyren joue seule. `waterfall_telescope` :
  Sans regarde les étoiles.
- Ce que Nova apprend : la vérité n'est pas « Frisk est méchant », c'est que
  **Frisk a refusé de perdre** et que sa détermination tient encore le monde en
  otage.

### Acte IV — Hotland et le CORE : le dernier témoin

- `hotland` : **Sans** (dialogue long de 13 lignes) explique le combat final :
  Frisk se bat avec les mêmes menus et la même sauvegarde ; il mange quand ses
  PV baissent, il tente LOAD quand il est frappé fort ; OVERWRITE est la seule
  chose qu'il ne peut pas lire. **Vegetoid** a poussé autour de la porte du
  CORE. Il faut l'épargner pour débloquer le clavier ; les nouilles instantanées
  sont à côté, déplacées pour ne plus se confondre avec Vegetoid.
- **Énigme du clavier** : code 3-1-5 ; un mauvais code affiche ACCESS DENIED,
  remet les chiffres à zéro et laisse réessayer. Portail scellé examinable.
- `hotland_lab` : le laboratoire d'**Alphys** est vide ; cinq noms sont barrés
  sur les écrans, avec un mot : « Si un second humain vient, dites-lui que je
  suis désolée. » Alphys n'est pas dans la liste des tués de Frisk (elle
  évacue dans le canon) : elle est absente, pas tuée.
- `core` : **Flowey** revient (5 lignes) et **Moldsmal** survit dans les
  conduites chaudes. Une tasse de Sea Tea attend la relève qui n'est jamais
  venue. `core_lobby` et les salles du CORE mènent à New Home.
- Mettaton n'est pas présent : il est mort dans le fichier de Frisk (liste
  `kills`) ; son nom est cité par Sans dans son discours. Aucun PNJ muet.
- Ce que Nova apprend : Frisk n'est pas un monstre, c'est un enfant qui a
  « gagné » et qui a peur de perdre ce gain. La seule arme qui reste est
  OVERWRITE : réécrire la douleur.

### Acte V — New Home et le Dernier Couloir : le choc

- `throne` (salle du trône) : **Toriel** veille sur les fleurs d'or et sur un
  mannequin d'entraînement inachevé ; **Whimsun** s'est caché derrière le trône
  et demande pardon de ne pas avoir aidé. **Asgore** est mort (fichier de
  Frisk) : la salle est tenue par Toriel, ce qui explique son absence sans la
  contredire.
- `corridor_box` : **Sans** veille une dernière fois : « vas-y. il est au bout
  du couloir. je laisse les lumières allumées. » (box fermée, puis réplique
  différente au second dialogue).
- `corridor` (Last Corridor) : la narration de Frisk, puis **Frisk** lui-même.
  Le combat de boss a trois phases :
  1. **THE MIRROR** (150 bpm, `boss_mirror`) : Frisk se bat comme Nova, mêmes
     menus ; il mange quand ses PV baissent (tarte à 205, nouilles à 115).
  2. **THE INTERFACE** (164 bpm, `boss_interface`) : Frisk attaque les boutons,
     tente d'attraper LOAD quand il est frappé fort ; il faut lui arracher le
     curseur.
  3. **THE SAVE WAR** (178 bpm, `boss_save`) : la boîte se fissure, un bouton
     SAVE brûle au centre ; deux âmes se ruent dessus. Nova écrit sur le bouton
     (Z), esquive les lames, et déclenche OVERWRITE BURST (X) quand
     DETERMINATION est pleine (jauge 0→100).
- Après la victoire (`Story.BOSS_VICTORY_LINES`), Frisk dit : « pourquoi tu ne
  me laisses pas gagner… » puis « j'ai tout fait. j'étais déterminé. » Son âme se
  pose. Le monde retient son souffle (`Story.ENDING_FIGHT_LINES`).

## Les deux fins

### ERASE — THE TIMELINE IS FREE (fin principale)

Nova appuie sur `frisk_save.json` : Frisk est effacé, pas tué. La couleur
revient ; le foulard de Snowdin est encore chaud ; les fleurs d'écho de
Waterfall se taisent ; Frisk reste assis dans la salle d'or, vide, sans plus
pouvoir charger quoi que ce soit. Le résumé affiche : chapitres 5/5, LOVE (LV et
EXP réels de Nova), monstres aidés, échos écoutés, stabilité, morts, temps.
`frisk_save (story) : ERASED` apparaît sur le titre ; le fichier de Frisk est
marqué `erased: true`.

### RESET — THE RISKY RESET (fin secondaire)

Nova laisse le temps se replier : « tout recommence, avec vous deux dedans ».
Le fichier de Frisk n'est **pas** effacé (il reste `corrupted: true`,
détermination 99) : quelque part, un couteau est toujours dans le noir. Le
résumé le dit, et le titre continue d'afficher le fichier corrompu de Frisk.

## Les survivants

| Monstre | Room | Rôle dans l'histoire | Si épargné | Si tué |
|---|---|---|---|---|
| Froggit | `ruins_entry` | premier survivant, tremble devant la porte | `froggit_ruins` aidé, +15 stabilité | 10 EXP, −10 stabilité |
| Migosp | `snowdin` | se cache, entend des pas | `migosp_snowdin` | 12 EXP |
| Loox | `waterfall` | a tout vu, ne regarde plus personne | `loox_waterfall` | 14 EXP |
| Vegetoid | `hotland` | racines autour du clavier du CORE | `vegetoid_hotland` (débloque le clavier) | 14 EXP |
| Moldsmal | `core` | survit dans les conduites chaudes | `moldsmal_core` | 16 EXP |
| Whimsun | `throne` | s'est caché derrière le trône | `whimsun_throne` | 14 EXP |

Tuer les six donne 80 EXP, soit LV 4 (32 PV max) ; épargner les six laisse
Nova LV 1 mais monte la stabilité et les comptes « monstres aidés » du résumé.
Les deux voies mènent au même combat final : le jeu ne récompense pas la
cruauté, il la rend possible et la raconte.

## PNJ présents et PNJ absents

- **Présents et parlants** : Flowey (2 rooms : 3 lignes aux Ruines, 5 au CORE,
  puis le même second discours), Toriel (4 rooms, 3 à 5 lignes, second
  discours), Sans (6 rooms : Snowdin (sculptures, cuisine, chambre), Waterfall
  (télescope), Hotland (discours de 13 lignes), Dernier Couloir ; répliques de
  2 à 3 lignes, second discours), Papyrus (3 rooms, 3 lignes + second
  discours), Monster Kid (fuite + 2 lignes),
  le foulard de Papyrus, la statue de Shyren, le mannequin, la volonté de Frisk,
  le laboratoire d'Alphys (texte d'ambiance).
- **Absents, cohérents avec OVERWRITE** : Undyne et Mettaton (tués par Frisk :
  écho de voix pour Undyne, nom cité par Sans pour Mettaton) ; Asgore (tué,
  remplacé par Toriel dans la salle du trône) ; Alphys (partie, un mot sur son
  bureau). Aucun d'eux n'est un PNJ muet dans une room.

## Objets et interaction

- Pickups : tarte brûlée (`ruins_entry`), bonbon (`ruins_candy`), tarte au
  beurre-scotch (`ruins_toriel_kitchen`), nouilles (`snowdin_spaghetti` et
  `hotland`), Sea Tea (`core`). Tous uniques, tous dans `ITEM_DEFS`.
- Saves : 20 points stables répartis dans les cinq chapitres.
- Énigmes : runes (Ruines), lanternes (Snowdin), carillons (Waterfall),
  clavier (Hotland). Chaque portail scellé s'examine et donne l'indice.
- Chaque PNJ offre un **second discours** différent (`Story.NPC_AGAIN`), les
  monstres épargnés aussi.

## Incohérences vérifiées et corrigées en passe 7

- La reprise d'une sauvegarde (`CONTINUE`) et le LOAD après mort rendaient tous
  les PV : elles restaurent maintenant les PV sauvegardés.
- Le titre affichait seulement « frisk_save: LV 15 » sans dire que c'était un
  décor : il montre désormais la vraie sauvegarde (`your save: …`) et étiquette
  le fichier de Frisk `frisk_save (story, corrupted)`.
- Tous les PNJ répétaient leur premier discours au second dialogue : corrigé
  par `Story.NPC_AGAIN`.
- Les nouilles de Hotland se superposaient à Vegetoid ; la volonté de Frisk se
  superposait au carillon rose de Waterfall : les deux positions sont déplacées.
- Les libellés SEALED et de sortie pouvaient être rognés au bord bas de l'écran :
  ils sont maintenant bornés à l'écran.
- Le titre de la fin RESET promettait « le monde recommence » sans dire que le
  fichier de Frisk restait corrompu : le résumé et l'épilogue le disent.


## Passe 8 : début de partie et variantes de combat

- L'ouverture des Ruines compte une 5e ligne qui nomme les touches et la direction :
  « Move with the ARROWS or WASD. Press Z / ENTER to talk, confirm and SAVE. Press X for OPTIONS.
  Walk right, into the Ruins. » Un rappel discret des touches s'affiche en haut à droite dans
  `ruins_entry` pendant les 40 premières secondes (`overworld_hud.gd`, `hint_text`).
- Frisk garde le même pronom partout (he/him) : les lignes de fin ERASE et le texte de Monster Kid
  ont été alignés sur le reste du scénario (Sans, Flowey, Toriel, Papyrus disent « he »).
- Chaque survivant a maintenant sa propre paire d'attaques : Froggit `flies` + `hop` (petites
  mouches et sauts verts au sol), Migosp `steps` + `slash_memory` (mur de pas avec une voie libre),
  Loox `tears` + `slash_memory`, Vegetoid `roots` + `wobble` (colonnes de racines montantes),
  Moldsmal `bubbles` + `tears` (bulles vertes lentes), Whimsun `flutter` + `flies`. Les balles
  ondulantes conservent leur vitesse verticale (avant, `flutter` restait collé au haut de la
  boîte). Un survivant tué disparaît de la room (plus de sprite ni d'invite).

## Passe 9 — partie réelle en fenêtre et build 1.0.0

- Joué en vraie fenêtre avec de vraies entrées clavier (outil externe de frappe + captures
  d'écran de la fenêtre) : écran-titre (version `v1.0.0`), ouverture, rappel des touches en haut
  à droite de `ruins_entry`, déplacement dans les 4 directions sans glissement, dialogue avec
  Froggit Survivor, combat complet (FIGHT, dégâts, ACT > Check, ACT > OVERWRITE, MERCY > Spare,
  retour en room avec le monstre calmé et décalé), OPTIONS, plein écran ON/OFF réel (fenêtre
  1920×1080 puis retour 1280×960), QUIT GAME vers le titre, QUIT depuis le titre, fermeture par
  le bouton de la fenêtre.
- Textes/UI : options enrichies d'une ligne **QUIT GAME** (quitter vers le titre en jeu,
  quitter le jeu depuis le titre) ; panneau agrandi pour que l'aide « ARROWS: change… » ne
  chevauche plus BACK ; version `1.0.0` sur le titre et dans les crédits de fin.
- Build macOS/Linux/Windows 1.0.0 dans `build/` et en release GitHub, avec icône, README de
  lancement (`build/README.md`) et captures de la fenêtre exportée (`docs/build/`).

## Passe 10 — confort, lisibilité, build 1.0.1

- **TEXT SPEED** dans OPTIONS (SLOW 0,65× / NORMAL 1,0× / FAST 1,6×, flèches gauche/droite,
  persisté dans `settings.cfg`) : la vitesse de frappe du dialogue (`dialog_box.gd`) est
  multipliée par ce réglage. OPTIONS passe à 6 lignes (panneau 330 px, lignes 78 + 34·i) pour
  que l'aide reste séparée de BACK.
- **Bandeau de chapitre avec objectif** : chaque chapitre affiche sous son sous-titre une ligne
  qui dit où aller (Ruines : « Walk right, into the Ruins… » ; Snowdin : « Cross Snowdin… » ;
  Waterfall : « Follow the echo flowers… » ; Hotland/CORE : « Reach the CORE… » ; New Home :
  « Go to the Last Corridor. Frisk is waiting for you. »), durée 4,6 s.
- **Crédits de fin complets** : scénario/code/tests, remerciement (« Thank you for playing.
  Stay determined. »), `Build 1.0.1 (2026)`.
- Build 1.0.1 : titre et crédits affichent `v1.0.1`, release GitHub v1.0.1 (macOS, Linux, Windows).


## Passe 11 — chapitres 3–5 et deux fins

- **Waterfall** : Monster Kid (peur d'abord, puis il tient son rôle de futur héros), Flowey qui
  renvoie aux fleurs-écho, l'enseigne de Gerson (« You're not him. Browsing is free. »), le coin
  de Shyren, l'écho de Napstablook (« i'm crying because you stopped »).
- **Hotland/CORE** : stand des araignées, Monster Kid, Alphys sur le moniteur du labo (elle a
  tout filmé et « gardé les données »), affiche Mettaton raturée CANCELLED, écran MTT News
  (« Be wonderful anyway. »), écho des sages qui rappelle la prophétie jamais lue par Frisk.
- **New Home** : Flowey (« a graveyard with good furniture »), photo de famille craquelée,
  bureau d'Asgore et sa note (« I will try to be better today. »), ascenseur bloqué sur THRONE
  ROOM, miroir de The End (« Frisk's reflection... is just tired. »), écho du couloir.
- **Événements de zone** : pont de Waterfall (une présence écoute, sans colère), magma de
  Hotland (un œil patient, puis la chaleur baisse d'un degré), couloir de New Home (Frisk
  apparaît un pas, puis le couloir est vide). Chacun pose son drapeau `ev_*` au checkpoint.
- **Fins** : ERASE (musique `ending`, hall doré, `frisk_save.json — ERASED`, « THE TIMELINE IS
  FREE ») et RESET (musique `title`, rouge, fichier « still corrupted, still there », « THE RISKY
  RESET ») ; les deux écrivent le résumé et la sauvegarde, puis Z revient au titre.


## Passe 12 — combat et boss

- Chaque survivant a une action ACT dédiée et une réplique écrite ; Talk et les ACT remplissent
  le calme (2 actes, 3 pour Vegetoid) avant que MERCY > Spare accepte ; OVERWRITE reste le
  raccourci. Le boss Frisk garde ses 3 phases (miroir → interface → SAVE), ses thèmes
  `boss_mirror` / `boss_interface` / `boss_save`, sa reprise par phase et sa défaite/reprise.
