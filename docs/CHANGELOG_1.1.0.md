# Changements depuis 1.0.8 — version 1.1.0 (refonte P1 + P2 + P3)

La version **1.1.0** regroupe la refonte du monde en trois passes (22/12).

## P1 — le monde refait

- **Ordre réel des salles** : les 79 salles suivent le parcours d'Undertale
  (Ruines → Snowdin → Waterfall → Hotland → CORE → New Home → Last Corridor →
  Trône). `WALK_ROUTE` traverse aussi les culs-de-sac (sculptures, bibliothèque,
  maison des frères, rivière du nord) en entrant puis en ressortant.
  Généré par `tools/rebuild_world_p1.py` → `data/world_rooms.gd`, `docs/WORLD.md`.
- **Caméra** : les 6 salles plus grandes qu'un écran dans Undertale
  (`ruins_rock_1`, `ruins_rock_2`, `ruins_switch`, `core_entrance`,
  `newhome_hallway`, `throne`) gardent leur taille réelle et défilent ; la caméra
  suit le joueur et reste bornée aux bords de la salle.
- **Décors nettoyés** : les captures d'origine sont nettoyées des personnages et
  des étoiles peintes (`tools/clean_backgrounds_p1.py`) ; les sprites viennent
  des originaux Undertale et de recolors (aucun sprite Pixellab).
- **SAVE réels** : chaque étoile peinte dans une capture devient un vrai point de
  SAVE (étoile animée qui ouvre le panneau SAVE/STATS) ; les SAVE de l'histoire
  sont conservés.
- **Glitch localisé** : le glitch VHS (grain, aberration, tremblement, corruption)
  n'existe qu'à proximité d'un fragment violet (écho « rift ») et s'estompe avec
  la distance.

## P2 — rencontres et combat

- **Roster par zone** : 25 monstres « effrayés » (noms d'Undertale, sprites
  originaux recolorés par `tools/build_roster_p2.py`), répartis par zone
  (Ruines, Snowdin, Waterfall, Hotland).
- **Spawn par kills** : le taux de rencontre baisse avec le compteur de kills de
  la zone (100, 80, 60, 40, 20, 0 %) ; quota atteint = zone vidée. Le compteur
  est persisté dans la sauvegarde, remis à zéro par une nouvelle partie, et un
  monstre rencontré ne revient pas avant 3 autres rencontres.
- **Combat** : écran de combat complet FIGHT / ACT / ITEM / MERCY (calmer puis
  épargner ou tuer), esquive dans la boîte, fuite, retour à l'overworld sans
  casser la salle ni la caméra. `--no-encounters` coupe les rencontres.
- Détail : `docs/ENCOUNTERS.md`.

## P3 — collisions et sorties fidèles

- **Collisions par salle** : `data/collisions.gd` contient les rectangles bloqués
  des 79 salles, analysés sur le décor par `tools/build_collisions_p3.py`
  (masque de sol par couleur depuis le spawn / les sorties / les SAVE, nettoyage
  morphologique, corrections manuelles pour les salles en briques, les
  intérieurs et le jardin du Trône — on y marche sur tout le parterre de fleurs,
  comme dans Undertale, du chemin de pierre jusqu'à l'alcôve et la sortie du
  haut ; couloirs de liaison réparés par `repair`). Bordures, murs, arbres,
  rochers, meubles, eau, falaises, trous, piliers et bâtiments bloquent ; le sol
  praticable reste libre. `Rooms.get_room` sert ces collisions comme `blockers`.
  Vérification : `python3 tools/build_collisions_p3.py --check` (sondes sol/mur,
  spawn et sorties libres, atteignabilité spawn → chaque sortie).
- **Sorties fidèles au chemin** : les sorties sont posées là où le vrai chemin
  quitte la salle — ouverture au bord de l'écran, ou porte dessinée dans la
  façade (bibliothèque, maison des frères, chambre de Papyrus, chambre de Sans),
  ou bord du décor pour les salles plus petites que l'écran (le bord noir n'est
  plus une sortie). Corrections notables : radeau (sortie sur le pont, plus dans
  le champ de fleurs), CORE (entrée par le bas), salles de tir (sorties sur la
  plateforme), CORE des sages, fin de New Home (tige), caméra de la salle de
  bain de Hotland. Toutes les transitions restent bidirectionnelles ; à l'arrivée le joueur
  est posé sur le sol : 74 px à l'intérieur depuis une ouverture au bord de
  l'écran (80 px en haut, H−78 en bas), 30 px sur les côtés ou 24 px en haut/bas
  depuis une ouverture sur le bord du décor, juste devant une porte dessinée.
- **Walktest** : `--walktest` marche avec les vraies touches (pas de
  téléportation), suit un chemin calculé sur les collisions de la salle jusqu'à
  l'endroit exact de la sortie, et évite les autres sorties. `tools/realwalk.py
  --headless --no-encounters` lance ce parcours en mode sans fenêtre.
- **Rencontres en headless** : `-- --encountertest` marche dans les Ruines,
  déclenche trois rencontres réelles et joue FIGHT, ACT (OVERWRITE) + MERCY
  (Spare), ITEM + MERCY (Flee), avec retour à l'overworld à chaque fois.
- Tests : `tests/test_runner.gd` (`_test_pass19_p3`) couvre les collisions, le
  balayage sol/mur, l'atteignabilité des sorties (grille 2 px et boîte du
  joueur 18×12, donc jamais plus permissive que le jeu), la bidirectionnalité
  et les sorties fidèles.
- **Captures** : pas de capture d'écran en mode sans fenêtre (Godot `--headless`
  n'a pas de rendu). Les planches de contrôle des collisions se régénèrent hors
  écran avec `python3 tools/build_collisions_p3.py --check --sheets docs/p3_collisions`
  (vert = sol libre, rouge = bloqué).

## Ce qui reste pour plus tard

- La route génocide (non construite dans cette version).
- Refonte fine des sorties des pièces intérieures de la maison des Toriel et
  des frères squelettes (les portes dessinées y sont déjà corrigées, mais
  certaines chambres gardent des ouvertures simplifiées).
