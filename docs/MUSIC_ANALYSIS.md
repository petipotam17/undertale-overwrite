# Analyse objective des musiques (passe 5, étendue passes 6 et 7)

Généré par `tools/analyze_music.py` (décodage ffmpeg, mesures numpy). Aucune écoute réelle :
ces chiffres ne remplacent pas une écoute à l'oreille.

| Morceau | Durée | Crête dBFS | Clipping | RMS dBFS | 6 sections (dBFS) | Écart sections | Siq. boucle x | Fin−début 1 s (dB) | Fin/début silencieux | Centroïde Hz | >8 kHz | >14 kHz | <120 Hz | L−R dB | Tempo est. |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `title` | 46.71 s | -4.38 | 0 | -23.97 | -23.9 -24.2 -24.1 -23.8 -23.9 -24.0 | 0.5 | 1.09 | -2.0 | -25 / -29 | 973 | 0.4% | 0.02% | 2.8% | -0.6 | 82 bpm | 82 / 82 | Dmin (0.81) | 16.00 |
| `ruins` | 39.06 s | -3.67 | 0 | -21.83 | -21.8 -21.9 -22.0 -21.6 -21.1 -22.7 | 1.6 | 0.16 | -0.5 | -23 / -26 | 787 | 0.1% | 0.01% | 2.4% | -2.3 | 98 bpm | 98 / 98 | Amin (0.94) | 16.01 |
| `snowdin` | 30.97 s | -6.80 | 0 | -21.13 | -21.1 -21.2 -21.1 -21.2 -21.0 -21.2 | 0.2 | 0.84 | +0.5 | -21 / -20 | 1606 | 7.4% | 0.00% | 12.6% | -0.2 | 61 bpm | 122 / 61 | Cmaj (0.70) | 7.90 |
| `waterfall` | 41.62 s | -4.06 | 0 | -22.78 | -22.9 -23.0 -22.9 -22.6 -22.8 -22.6 | 0.4 | 0.26 | +0.0 | -22 / -24 | 1472 | 0.8% | 0.08% | 0.2% | -0.1 | 92 bpm | 92 / 92 | Emin (0.96) | 16.01 |
| `hotland` | 28.97 s | -4.11 | 0 | -20.65 | -20.7 -20.6 -20.8 -20.6 -20.6 -20.7 | 0.2 | 2.12 | -0.1 | -21 / -22 | 1525 | 5.5% | 0.00% | 23.3% | -0.1 | 66 bpm | 66 / 66 | Cmin (0.83) | 7.96 |
| `corridor` | 39.85 s | -4.20 | 0 | -21.97 | -22.0 -22.1 -21.9 -22.1 -21.9 -21.8 | 0.3 | 0.45 | +2.7 | -32 / -35 | 549 | 0.6% | 0.06% | 69.4% | +0.1 | 94 bpm | 94 / 94 | Dmaj (0.41) | 15.57 |
| `boss_mirror` | 25.48 s | -0.57 | 0 | -16.87 | -16.9 -16.7 -17.0 -16.9 -16.8 -17.0 | 0.3 | 0.26 | -0.2 | -18 / -19 | 1941 | 9.3% | 4.22% | 18.9% | -0.0 | 75 bpm | 75 / 75 | Dmin (0.84) | 7.96 |
| `boss_interface` | 23.29 s | -0.94 | 0 | -15.97 | -16.0 -16.0 -16.0 -15.9 -16.0 -15.9 | 0.1 | 0.05 | +0.3 | -17 / -20 | 1358 | 5.6% | 0.00% | 12.9% | -0.0 | 82 bpm | 82 / 82 | Cmaj (0.78) | 7.98 |
| `boss_save` | 21.45 s | -0.73 | 0 | -14.02 | -14.0 -14.0 -14.0 -14.1 -14.1 -14.0 | 0.1 | 0.73 | +0.4 | -16 / -14 | 2103 | 10.8% | 4.99% | 23.4% | -0.0 | 90 bpm | 90 / 90 | Cmin (0.74) | 8.00 |
| `ending` | 42.64 s | -4.31 | 0 | -22.98 | -23.1 -22.6 -23.5 -22.8 -22.3 -23.7 | 1.3 | 2.08 | -1.7 | -25 / -23 | 953 | 0.1% | 0.01% | 2.2% | -0.3 | 88 bpm | 88 / 88 | Fmaj (0.92) | 15.68 |
| `gameover` | 29.00 s | -1.24 | 0 | -23.93 | -24.5 -24.0 -24.1 -23.2 -24.5 -23.4 | 1.4 | 0.28 | +0.1 | -28 / -28 | 1551 | 0.0% | 0.00% | 0.2% | +0.1 | 64 bpm | 64 / 200 | Dmin (0.87) | 7.71 |

## Points signalés automatiquement

- Aucun problème détecté par les seuils.

## Cohérence entre morceaux (passe 6)

- Thèmes de zone (`title`, `ruins`, `snowdin`, `waterfall`, `hotland`, `corridor`, `ending`, `gameover`) : RMS visés entre −24 et −19 dBFS (passe 6 : `snowdin` et `hotland` baissés de 2,5 dB, `gameover` remonté de 2 dB).
- Boss (`boss_mirror`, `boss_interface`, `boss_save`) : volontairement plus forts (RMS −17 à −14 dBFS) et de plus en plus forts de la phase 1 à la phase 3.
- La clé estimée est indicative (chroma sur spectre global, corrélation de Krumhansl) : elle sert à repérer un morceau manifestement à côté, pas à juger l'harmonie.
- La durée en mesures suppose le tempo estimé constant ; un écart à l'entier n'est pas forcément un défaut (tempo estimé).

## Ce qui reste à écouter à la main

- Justesse musicale (mélodies, harmonies, timbres du soundfont) : non vérifiable par mesure.
- Agrément du mix (équilibre perçu, côté « Undertale ») : non vérifiable par mesure.
- Les tempos estimés sont indicatifs (autocorrélation d'enveloppe, sans grille de mesures).

## Passe 9 — arrêt propre et réglages

- `Audio.shutdown()` (appelé par `Main._quit_cleanly()` sur QUIT, QUIT GAME, fermeture de fenêtre
  et `_exit_tree`) arrête musique et SFX, vide les flux (`stream = null`) et le cache : plus
  aucun « ObjectDB instances leaked / resources still in use » à la fermeture (vérifié avec
  `--verbose`).
- Les volumes sont arrondis au centième dans `settings.cfg` (0.7 et non 0.7000000000000001) ;
  plein écran mémorisé et appliqué au lancement (vérifié en fenêtre : 1920×1080 → 1280×960).
- Toujours pas d'oreille humaine : à écouter à la main, écran-titre → fin, la boucle de chaque
  thème, les fondus de 0,12 s et le niveau des pas (`step.wav`, −14 dB) par rapport aux thèmes.

## Passe 10 — vérification sans oreille

- Thèmes inchangés (mêmes associations room/chapitre/boss/fin) ; `tools/analyze_music.py` :
  aucun écrêtage, boucles propres, niveaux homogènes (voir tableau passe 7) ; l'arrêt passe par
  le fondu de 0,12 s puis `Audio.shutdown()` (silence propre entre les scènes et à la sortie).
- Toujours à écouter à la main : justesse perçue des 11 thèmes, niveau relatif musique/SFX
  après réglage utilisateur, pas (`step.wav`) et blip de texte.


## Passe 11 — nouveaux événements

- Aucun thème importé ni modifié. Les événements de zone se jouent sous la musique du chapitre
  (Waterfall, Hotland, New Home) ; les fins gardent ERASE → `ending`, RESET → `title`, et les
  écho-fleurs gardent le silence de scène habituel (`Audio.stop_music()` seulement aux fins).
- À écouter à la main : équilibre musique/SFX sous les nouveaux dialogues, et boucle des thèmes
  de Waterfall, Hotland et New Home (inchangés depuis la passe 7).

## Passe 12 — reconstruction de trois thèmes (sans oreille)

Méthode : `tools/compose_lmms2.py` (projet LMMS + SoundFont UNDERTALE local, aucun import
nouveau) ; chaque thème reçoit une seconde voix 8-bit (square, SoundFont patch 80) et une
percussion synthétique (kit Standard, banque 128) en plus des pistes existantes, puis est
ré-rendu, nivelé et ré-encodé en OGG par le même pipeline (fondu de tête 4 ms, soft-clip tanh).

| Thème | Avant (pic / RMS / spread / hi14) | Après (pic / RMS / spread / hi14) | Ajouts |
| --- | --- | --- | --- |
| title | -4.4 dB / -24.0 dB / 0.5 / 0.02 % | -4.3 dB / -23.5 dB / 0.5 / 0.05 % | « Square 8-bit answer » (2e moitié) + kick/hat/snare |
| snowdin | -6.8 dB / -21.1 dB / 0.2 / 0.00 % | -3.3 dB / -16.9 dB / 0.1 / 6.47 % | « Square 8-bit arp » + hat/snare sur le kick |
| hotland | -4.1 dB / -20.7 dB / 0.2 / 0.00 % | -2.0 dB / -18.0 dB / 0.3 / 3.14 % | « Square 8-bit arp » + hat/snare sur le kick |

Sortie de `tools/compose_lmms2.py` : `RENDERED: ['title', 'snowdin', 'hotland']`, `ok` pour les
trois (durées 46,8 s / 31,5 s / 29,1 s). `tools/analyze_music.py` reste à 0 écrêtage sur les
11 thèmes ; boucles sans silence de tête/queue.
À écouter à la main : équilibre de la nouvelle voix square et du snare sur title, snowdin et
hotland, et l'ensemble des 11 thèmes.

## Passe 13 — équilibre des trois thèmes reconstruits (mesure par mesure)

Outil : `tools/music_balance.py` (RMS global, RMS par mesure au BPM du thème, part d'énergie
basse < 250 Hz / médium 250 Hz–4 kHz / haute > 4 kHz, dont > 14 kHz, crêtes et écrêtage).
Avant = passe 11 (sources Git `0aada4e`), après 12 = premier rendu enrichi, après 13 = ré-équilibré.

| Thème | Étape | Crête dB | RMS dB | RMS mesure méd. (min–max) | low / mid / high % | hi14 % | Écrêtage |
| --- | --- | --- | --- | --- | --- | --- | --- |
| title | avant | -4.38 | -23.97 | -23.7 (-25.5–-23.2) | 4.7 / 94.0 / 1.4 | 0.02 | 0 |
| title | passe 12 | -4.29 | -23.52 | -23.2 (-25.0–-22.7) | 4.7 / 93.8 / 1.6 | 0.04 | 0 |
| title | **passe 13** | -3.00 | -22.31 | -22.0 (-23.7–-21.5) | 4.6 / 93.5 / 2.0 | 0.10 | 0 |
| snowdin | avant | -6.80 | -21.13 | -21.1 (-21.3–-21.0) | 15.4 / 71.4 / 13.2 | 0.00 | 0 |
| snowdin | passe 12 | -3.31 | -16.86 | -16.9 (-16.9–-16.8) | 14.4 / 67.0 / 18.6 | 6.41 | 0 |
| snowdin | **passe 13** | -6.73 | -21.40 | -21.4 (-21.5–-21.4) | 14.4 / 66.9 / 18.7 | 6.42 | 0 |
| hotland | avant | -4.11 | -20.65 | -20.6 (-20.8–-20.6) | 31.1 / 57.8 / 11.1 | 0.00 | 0 |
| hotland | passe 12 | -2.05 | -18.04 | -18.0 (-18.1–-18.0) | 30.2 / 57.9 / 11.9 | 3.26 | 0 |
| hotland | **passe 13** | -5.60 | -21.33 | -21.3 (-21.4–-21.3) | 30.0 / 57.9 / 12.1 | 3.31 | 0 |

Références des 8 autres thèmes (inchangés, passe 13) : ruins -21.83 dB, waterfall -22.78,
corridor -21.97, ending -22.98, gameover -23.93 ; boss_mirror -16.87, boss_interface -15.97,
boss_save -14.02 (thèmes de boss volontairement plus forts). Les trois thèmes reconstruits
tombent maintenant dans la plage des thèmes d'ambiance (-21,3 à -22,3 dB), crête -3,0 à -6,7 dB.

Réglages de la passe 13 : gain final par morceau après nivellement de crête (`post_gain_db` :
title +1,2 dB, snowdin -4,5 dB, hotland -3,3 dB, crête plafonnée à 0,9) ; voix square 8-bit
remontée (42 / 46 / 44), snare et charleston baissés (28/22 au lieu de 52/40 et 48/38).

Ce qui reste à écouter à l'oreille humaine : le hi14 de snowdin (6,4 %) et hotland (3,3 %) reste
plus haut que les autres thèmes ; c'est en partie voulu (voix square 8-bit aiguë), mais il faut
vérifier que le snare ne domine pas la ligne de glock ; la voix square de title (2e moitié) et
la percussion douce ajoutée ; l'ensemble des 11 thèmes.
