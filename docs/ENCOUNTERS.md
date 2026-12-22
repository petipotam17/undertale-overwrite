# Rencontres aléatoires (passe P2)

Ce document décrit le système de rencontres aléatoires ajouté à la passe P2 :
le roster « effrayé » par zone, le compteur de pas, le compteur de kills
persisté, et comment la future route génocide l'utilisera.

## 1. Principe

Aucun monstre de rencontre n'est posé à l'avance dans les salles. Les seuls
monstres visibles sont les PNJ de l'histoire (Toriel, Sans, Papyrus, Flowey,
Monster Kid, Alphys, Frisk… et les six survivants nommés qui gardent leurs
dialogues, leurs combats et leurs portes). Les rencontres se déclenchent en
marchant, comme dans Undertale :

- chaque salle démarre avec un compteur de distance aléatoire (`Encounters.WALK_MIN`
  à `WALK_MAX`, soit 150 à 300 px, ~1,5 à 3 s de marche), puis 0,6 s de calme ;
- quand le joueur a parcouru cette distance, un tirage a lieu avec le **taux
  d'apparition de la zone** ; chaque tirage relance un nouveau seuil ;
- si le tirage réussit, un monstre du roster de la zone apparaît et le combat
  commence ; après le combat (ou la fuite), le joueur revient exactement où il
  marchait (flag `enc_pos`, lu par `main._on_battle_finished`).

Aucune rencontre :

- dans les salles d'histoire, maisons, boutique et couloirs (`Encounters.NO_ENCOUNTER` :
  `ruins_entrance`, `ruins_entry`, maison de Toriel, porte des Ruines, sentier de
  Papyrus, spaghetti, bibliothèque, maison des frères, chambre de Papyrus, chambre
  de Sans, atelier, checkpoint et zone de Shyren/Gerson/Undyne/boîte à musique,
  Hotland et labo, première salle du CORE et hall du CORE) ;
- dans New Home, le Last Corridor, la salle du trône et la fin (`newhome_*`,
  `corridor*`, `throne`) ;
- sur une dalle de puzzle non résolue (`puzzle` présent et `_puzzle_solved()`
  faux : plaques de pierre, lanternes, carillons, boîte dimensionnelle, pavé
  numérique du CORE) ;
- pendant un dialogue, un menu, une sauvegarde ou une transition (le compteur
  ne tourne que quand le joueur peut bouger).

Le jeu n'a pas de hautes herbes : le tirage ne dépend donc pas du décor.

Un même monstre ne revient pas tout de suite : `GameState.enc_recent` garde les
3 dernières rencontres et chaque monstre rencontré reste bloqué 2 salles
(`GameState.note_encounter` / `tick_encounter_rooms`). Le tirage
(`Encounters.pick`) exclut ces monstres tant que la liste n'est pas vide.

## 2. Roster « effrayé » par zone (25 monstres)

Sprites : les sprites de combat d'Undertale d'origine (`Assets/Battle/Enemies/`),
recolorés en version effrayée (teinte froide, désaturée) par
`tools/build_roster_p2.py` vers `assets/battle/enemies/roster/<id>_0.png` et
`<id>_1.png`. Deux images d'invocation/idle par monstre : deux images d'origine différentes
quand le jeu en a deux visibles (Whimsun, Vegetoid, Icecap, Lesser Dog, Moldbygg
et les 9 monstres à deux images d'origine : Moldsmal, Napstablook, Whimsalot,
etc.), sinon l'image d'origine unique + la même image décalée d'un pixel d'art
(tremblement) : Madjick, Vulkin, Tsunderplane, Pyrope, Muffet, Final Froggit,
Whimsalot, Astigmatism, Knight Knight, et les monstres dont le set d'origine a
une première image **vide** (Froggit, Snowdrake, Doggo, Dogamy & Dogaressa,
Greater Dog, Gyftrot, Aaron, Woshua, Temmie) : cette image vide est écartée pour
que le monstre ne clignote pas hors de l'écran. Aucun Pixellab, aucun nouveau
dessin.

Les données (noms, PV, ACT, lignes) sont dans `data/roster.gd` (`Roster.SCARED`),
lues par `Enemies.get_enemy(id)` comme les autres monstres.

| Zone | Monstres | Quota |
|---|---|---|
| Ruines (`ruins`) | Froggit, Whimsun, Moldsmal, Vegetoid, Napstablook | 5 |
| Snowdin (`snowdin`) | Snowdrake, Icecap, Lesser Dog, Doggo, Dogamy & Dogaressa, Greater Dog, Gyftrot | 7 |
| Waterfall (`waterfall`) | Aaron, Woshua, Moldbygg, Temmie, Madjick | 5 |
| Hotland (`hotland`) | Vulkin, Tsunderplane, Pyrope, Muffet | 4 |
| CORE (`core`) | Final Froggit, Whimsalot, Astigmatism, Knight Knight | 4 |

Chaque monstre a 1 à 2 ACT propres (en plus de Check, Talk, OVERWRITE), des
phrases de peur / souvenirs / méfiance, et reste calmable par ACT puis
MERCY > Spare. Les six survivants nommés (`*_survivor`) restent hors roster :
ce sont des PNJ de l'histoire.

## 3. Taux d'apparition et compteur de kills

`GameState` porte le compteur persistant :

- `GameState.kills_total` : nombre total de monstres tués (toutes zones) ;
- `GameState.kills_zones` : dictionnaire `zone -> nombre de kills` ;
- `GameState.enc_recent` : dernières rencontres (voir plus haut).

Les trois sont écrits dans `player_save.json` (`kills_total`, `kills_zones`,
`enc_recent`) par `GameState.to_save_dict()` et relus par `apply_save_dict()` ;
`new_run()` les remet à zéro.

Le taux d'une zone (`Encounters.rate(zone)`) a 5 paliers lisibles :

| Kills dans la zone (quota q) | Palier | Taux |
|---|---|---|
| 0 | 0 | 100 % |
| de `ceil(q/5)` à ... | 1 | 80 % |
| ... | 2 | 60 % |
| ... | 3 | 40 % |
| ... | 4 | 20 % |
| `q` (quota atteint) | 5 | 0 % (plus aucune rencontre) |

Soit pour les Ruines (q = 5) : 0 kill 100 %, 1 kill 80 %, 2 kills 60 %,
3 kills 40 %, 4 kills 20 %, 5 kills 0 %. Pour Snowdin (q = 7) : 100 % à 0-1
kill, 80 % à 2, 60 % à 3-4, 40 % à 5, 20 % à 6, 0 % à 7 (le palier vaut
`floor(5 × kills / quota)`, plafonné à 5).

Seul un **kill** fait baisser le taux : `main._on_battle_finished` appelle
`GameState.add_kill(zone)` uniquement dans la branche `outcome == "kill"`.
Épargner (`spare`) et fuir (`flee`) n'y touchent pas.

Le compteur de pas et le tirage vivent dans `scripts/overworld.gd`
(`_update_encounters`, `_enc_advance`, `_start_encounter`). Le test
`_test_pass18_p2` simule 30 salles de marche avec 0 kill (des rencontres
arrivent) puis avec tous les kills (plus aucune rencontre).

## 4. Pour la future route génocide

Le terrain est prêt, sans code génocide :

- `GameState.kills_total` est le compteur global à lire pour l'état de la route
  (nombre de monstres tués dans la partie) ;
- `GameState.kills_in(zone)` et `GameState.kills_zones` donnent le détail par
  zone ; `Encounters.quota(zone)` donne le nombre de monstres uniques du roster
  d'une zone et `Encounters.is_cleared(zone)` dit si la zone est vidée ;
- `Encounters.step_of(zone, kills)` donne le palier courant (0 à 5), utile pour
  assombrir l'ambiance ou changer un dialogue selon l'avancement ;
- une route génocide pourra :
  1. compter les kills par zone et déclencher ses événements quand
     `kills_total` atteint le total du roster (25) ou quand toutes les zones
     sont `is_cleared` ;
  2. vider les PNJ survivants (déjà prévu : `killed_<npc>` masque le sprite et
     la porte) quand `kills_total` dépasse le seuil de la zone ;
  3. garder `enc_recent` pour éviter qu'un monstre déjà tué réapparaisse dans
     la même salle ;
  4. remplacer les lignes « effrayées » par des lignes hostiles : le roster est
     dans `data/roster.gd`, une variante `Roster.GENOCIDE` peut être ajoutée et
     lue par `Enemies.get_enemy` selon un flag ;
  5. noter que le taux tombe à 0 % quand le quota d'une zone est atteint : une
     route génocide devra offrir le quota de la zone (tuer q monstres), puis la
     zone devient silencieuse (comme Undertale) ;
  6. utiliser `--no-encounters` (ou `GameState.encounters_enabled = false`) pour
     les scripts de test et le pilote `tools/realwalk.py` (le walktest et le
     playtest le font déjà).

## 5. Vérifications

- `tests/test_runner.gd` → `_test_pass18_p2` : roster complet (25 ids, sprites
  présents, 2 images, ACT + lignes, valeurs dans les bornes), zones et quotas,
  paliers du taux, épargner ne baisse pas le taux, persistance du compteur dans
  la sauvegarde, simulation 30 salles à 0 kill puis avec tous les kills, pas de
  rencontre dans les salles exclues ni sur un puzzle non résolu, pas de retour
  immédiat du même monstre, fond de combat statique, texte de boîte qui ne
  déborde pas, animation d'un monstre (deux images + invocation).
- Captures : `screenshots/p2_*.png`.
