# Jouer à UNDERTALE: OVERWRITE

Petit guide pour quelqu'un qui lance le jeu sans rien savoir.

## C'est quoi

UNDERTALE: OVERWRITE est un fangame (un jeu de fans) gratuit, fait avec Godot.
Il se passe **après** la fin neutre d'UNDERTALE, dans un Monde Souterrain qui se
souvient encore de la route génocide de Frisk.
Les sprites viennent du jeu d'origine ou sont des recolors de sprites existants.
Aucun sprite n'a été dessiné ailleurs.

L'histoire en 5 lignes :

1. Frisk a traversé le Monde Souterrain, tout tué, puis effacé sa sauvegarde.
2. Son fichier (`frisk_save`) est resté comme une tache : il s'écrit tout seul.
3. Vous êtes **Nova**, réveillé après que l'histoire a été écrite.
4. Vous avez la même âme rouge que Frisk, mais vous ne venez pas tuer.
5. Vous descendez les cinq chapitres pour comprendre et rendre une seconde
   chance à ceux qui restent.

## Comment lancer

Téléchargez la release : <https://github.com/petipotam17/undertale-overwrite/releases/tag/v1.0.8>

| Système | Fichier | Lancement |
| --- | --- | --- |
| macOS 11+ (Intel et Apple Silicon) | `UNDERTALE_OVERWRITE_macOS_1.0.8.zip` | dézipper, puis **clic droit > Ouvrir** sur `UNDERTALE OVERWRITE.app` (l'app n'est pas notariée par Apple ; le clic droit > Ouvrir passe le blocage la première fois) |
| Linux x86_64 | `UNDERTALE_OVERWRITE_Linux_1.0.8.tar.gz` | décompresser, `chmod +x UNDERTALE_OVERWRITE.x86_64`, lancer le fichier |
| Windows 10/11 x64 | `UNDERTALE_OVERWRITE_Windows_1.0.8.zip` | dézipper, double-cliquer `UNDERTALE_OVERWRITE.exe` |

Aucune installation de Godot n'est nécessaire.

## Les touches

| Touche | Rôle |
| --- | --- |
| Flèches ou WASD (ZQSD marche aussi sur AZERTY) | se déplacer, choisir un menu |
| Z ou Entrée | parler, confirmer, avancer un dialogue, **SAUVE** sur un point de sauvegarde, frapper en combat |
| X ou Échap | retour, et **OPTIONS** dans le monde (quand personne n'est à côté) |
| OPTIONS au titre ou X dans le monde | MUSIC VOLUME, SFX VOLUME, TEXT SPEED, FULLSCREEN, QUIT GAME, BACK (gauche/droite change la valeur, Z confirme, X revient) |

Dans le monde, une aide discrète en haut à droite rappelle ces touches pendant
les premières secondes. Un prompt `[Z] TALK` / `[Z] SAVE` s'affiche quand un
personnage, un objet ou un point de sauvegarde est à portée.

## Le jeu en bref

- **5 chapitres** : I. The Ruins (le silence) → II. Snowdin (la paranoïa) →
  III. Waterfall (la vérité) → IV. Hotland et le CORE (le dernier témoin) →
  V. New Home et le dernier couloir (le choc).
- Les énigmes simples se résolvent au clavier (dalles des runes, lanternes,
  carillons, clavier du CORE). Une porte scellée peut souvent s'examiner pour
  lire un indice.
- On avance par le **SAVE** : les points de sauvegarde sont des étoiles au sol.
  Le jeu enregistre aussi un point de reprise tout seul à l'entrée de chaque
  salle et de chaque chapitre. Un SAVE à une étoile remplace ce point de reprise
  jusqu'au SAVE suivant. Prendre un objet, écouter un écho, résoudre une énigme
  ou parler à un personnage sauvegarde la progression mais ne déplace pas le
  point de reprise.
- Le jeu se souvient de vos choix : aider un monstre remonte la couleur du monde,
  le tuer donne de l'expérience mais refroidit le monde.

## Ce qui est propre à OVERWRITE

- **Jauge de stabilité (REALITY STABILITY)** : la santé du monde, de 0 à 100 %.
  Elle baisse près de Frisk, dans les échos et les erreurs ; elle monte quand
  vous aidez et quand vous sauvegardez.
- **ACT > OVERWRITE** : la commande exclusive de Nova en combat. Elle calme le
  monstre (il devient bleu pâle, marqué **CALM** à côté de sa vie). Un monstre
  CALM peut ensuite être épargné par **MERCY > SPARE**.
- **Combat classique** : FIGHT (frapper au bon moment sur la cible),
  ACT (Check, Talk, OVERWRITE, Compliment…), ITEM (soigner), MERCY (Spare ou
  Flee). Pas de fuite gagnante contre le boss.
- **Save instable** : l'écran de sauvegarde affiche parfois les statistiques de
  Frisk à la place des vôtres pendant un instant. C'est voulu.
- **Deux fins**, après le boss Frisk dans le dernier couloir (trois phases) :
  **ERASE** (effacer pour de bon le fichier de Frisk : le monde se libère) et
  **RESET** (tout recommencer sans effacer son fichier : le risque reste).
- **Mort** : écran GAME OVER, « But it refused. », puis retour au dernier point
  de reprise : la dernière étoile où vous avez fait SAVE, ou, sans SAVE depuis,
  l'entrée de la salle (ou du chapitre) où vous êtes arrivé. Le combat lui-même
  ne déplace jamais ce point. Au boss, la reprise relance la phase avec les PV
  pleins et trois objets.

## Où écouter la musique

Les 11 thèmes existent en extraits de 24 secondes dans `docs/audio_extraits/`
(fichiers `*_24s.mp3`). La fiche d'écoute détaillée est dans
`docs/MUSIC_ECOUTE.md`.

Trois écoutes à faire en premier :

1. `title_24s.mp3` : la voix « square » 8-bit qui répond à la mélodie dans la
   deuxième moitié. Elle doit s'entendre comme une réponse, sans crier.
2. `snowdin_24s.mp3` : la caisse claire (snare) contre le glockenspiel. Les deux
   doivent rester distincts.
3. `hotland_24s.mp3` : vérifier que la zone aiguë (hi-hat, « hi14 ») ne pique pas
   l'oreille.

Les autres extraits : `ruins`, `waterfall`, `corridor`, `boss_mirror`,
`boss_interface`, `boss_save`, `ending`, `gameover`. Aucun échantillon n'est
écrêté (0 écrêtage vérifié sur les 11 fichiers).

## Limites connues

- L'application macOS est signée localement (ad hoc), pas notariée par Apple :
  utiliser clic droit > Ouvrir au premier lancement.
- Les builds Linux et Windows sont fournis mais n'ont pas été lancés sur ces
  systèmes par l'auteur de cette passe ; ils sont exportés par Godot depuis le
  même projet que le build macOS testé.
- L'écoute des extraits est à faire à l'oreille humaine : aucune écoute
  automatique ne remplace une oreille.
