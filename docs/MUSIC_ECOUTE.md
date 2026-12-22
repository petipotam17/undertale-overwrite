# Écoute des 11 thèmes — extraits courts (passe 14)

Extraits de 24 s, MP3 256 kbit/s, 44,1 kHz stéréo, dans `docs/audio_extraits/`.
Générés par `python3 tools/music_extracts.py docs/audio_extraits` :

- début après l'intro (8,0 s) pour les morceaux de plus de 30 s, sinon 0,0 s ;
- fondu d'entrée et de sortie de 1,2 s (cosinus) pour éviter les clics ;
- crête plafonnée à -1 dBFS, **0 échantillon écrêté** avant et après encodage MP3.

## Tableau des extraits

| Thème | Fichier | Début | Durée | Crête (WAV) | Crête (MP3 décodé) | RMS | Écrêtage |
| --- | --- | --- | --- | --- | --- | --- | --- |
| title | `title_24s.mp3` | 8,0 s | 24,0 s | -3,19 dBFS | -3,19 dBFS | -21,83 dBFS | 0 |
| ruins | `ruins_24s.mp3` | 8,0 s | 24,0 s | -4,70 dBFS | -4,69 dBFS | -20,68 dBFS | 0 |
| snowdin | `snowdin_24s.mp3` | 8,0 s | 24,0 s | -6,73 dBFS | -6,37 dBFS | -21,65 dBFS | 0 |
| waterfall | `waterfall_24s.mp3` | 8,0 s | 24,0 s | -4,06 dBFS | -4,06 dBFS | -21,44 dBFS | 0 |
| hotland | `hotland_24s.mp3` | 0,0 s | 24,0 s | -5,60 dBFS | -5,81 dBFS | -21,61 dBFS | 0 |
| corridor | `corridor_24s.mp3` | 8,0 s | 24,0 s | -4,20 dBFS | -4,18 dBFS | -22,04 dBFS | 0 |
| boss_mirror | `boss_mirror_24s.mp3` | 0,0 s | 24,0 s | -1,00 dBFS | -0,91 dBFS | -17,56 dBFS | 0 |
| boss_interface | `boss_interface_24s.mp3` | 0,0 s | 24,0 s | -1,00 dBFS | -0,89 dBFS | -16,28 dBFS | 0 |
| boss_save | `boss_save_24s.mp3` | 0,0 s | 24,0 s | -1,00 dBFS | -0,84 dBFS | -14,55 dBFS | 0 |
| ending | `ending_24s.mp3` | 8,0 s | 24,0 s | -4,31 dBFS | -4,30 dBFS | -22,67 dBFS | 0 |
| gameover | `gameover_24s.mp3` | 0,0 s | 24,0 s | -1,55 dBFS | -1,48 dBFS | -22,79 dBFS | 0 |

## Les trois points à écouter en priorité

### 1. `title` — la voix square de la 2e moitié

- Écouter `title_24s.mp3` : l'extrait démarre à 8 s, donc juste avant l'entrée du thème
  principal. La **voix square 8-bit** (« Square 8-bit answer », SoundFont 80, forme
  d'onde carrée) répond à la mélodie dans la **2e moitié** de l'extrait.
- Question : la square est-elle assez présente (elle doit s'entendre comme une réponse
  8-bit, pas comme un doublon qui masque la mélodie) et pas trop stridente ?
- Repère mesuré (passe 13) : titre à +1,2 dB par rapport à la passe 12 ; hi14 = 0,10 %
  (très bas, la square est dans le médium) ; crête -3,19 dBFS. Si la square est trop
  discrète, monter son canal ; si elle « scotche », baisser la résonance ou le vibrato.

### 2. `snowdin` — snare contre glock

- Écouter `snowdin_24s.mp3` : fond de **glockenspiel** (cloches de neige) + kick, puis
  la caisse claire et le charley ajoutés à la passe 12, et l'arpège square 8-bit.
- Question : la **snare ne doit pas dominer ni masquer la ligne de glock**. On doit
  entendre les cloches en premier plan, la snare en soutien du kick, l'arpège square
  au-dessus sans couvrir le glock.
- Repère mesuré (passe 13) : snowdin ramené à -4,5 dB ; RMS -21,40 dBFS, crête -6,73 dBFS,
  hi14 = **6,42 %** (le plus haut des thèmes non-boss, lié à l'arpège et au glock).
  Si le hi14 « pique » ou si la snare claque trop, baisser la snare (canal snare/hat)
  de 1 à 2 dB, pas le glock.

### 3. `hotland` — le hi14 (5–8 kHz)

- Écouter `hotland_24s.mp3` (commence au début, 0 s) : arpège square 8-bit aigu, hat et
  snare sur le kick, nappe chaude en dessous.
- Question : le **hi14** (bande 5–8 kHz, charley + aigus de la square) est mesuré à
  **3,31 %** de l'énergie. Il doit donner de l'air et du « tic » sans fatiguer sur 24 s ;
  la nappe médium doit rester le corps du morceau.
- Repère mesuré (passe 13) : hotland à -3,3 dB ; RMS -21,33 dBFS, crête -5,60 dBFS,
  hi14 3,31 % (c'était 0 % avant la passe 12, 3,26 % en passe 12). Si le hat est trop
  présent, baisser le hat/charley ; si le morceau paraît étouffé, remonter le hat plutôt
  que la square.

## Les huit autres thèmes — quoi écouter

| Thème | Ce qu'il faut écouter | Repère mesuré (passe 5/6/13) | À corriger si… |
| --- | --- | --- | --- |
| `ruins` | motif calme, boucle sans coupure | RMS -20,68 dBFS, écart de section 1,6 dB, boucle ×0,16 | fin trop brutale (fondu 1,2 s déjà présent dans l'extrait) |
| `waterfall` | nappe + écho, pas de fatigue | RMS -21,44 dBFS, écart 0,4 dB, centroïde 1472 Hz | aigus trop brillants |
| `corridor` | tension sourde, last corridor | RMS -22,04 dBFS, 69,4 % de silence, centroïde 549 Hz | trop vide ou trop sombre |
| `boss_mirror` | phase 1 : rythme, carrure | RMS -17,56 dBFS (extrait), crête -1 dBFS | batterie qui écrase la mélodie |
| `boss_interface` | phase 2 : glitch, décalage d'interface | RMS -16,28 dBFS, plus fort que les thèmes d'exploration | trop agressif sur 24 s |
| `boss_save` | phase 3 : montée, chœur/overwrite | RMS -14,55 dBFS, le plus fort du jeu | écrêtage perceptible (mesuré : 0) |
| `ending` | apaisement, retour des couleurs | RMS -22,67 dBFS, écart 1,3 dB | fin trop longue ou fade |
| `gameover` | chute, boucle courte | RMS -22,79 dBFS, pic -1,55 dBFS | note d'ouverture trop brutale |

## Ce que ces extraits ne remplacent pas

L'écoute humaine reste indispensable : aucune mesure ne dit si le *snare* « sonne juste »
ou si la *square* de title est agréable. Les extraits sont courts, sans écrêtage et
normalisés à crête comparable (-1 dBFS au plus) pour que la comparaison A/B entre thèmes
soit fiable. Fichiers sources : `assets/audio/<nom>.ogg` ; réglages : `tools/compose_lmms2.py`
(`post_gain_db`, voix square, snare/hat) ; mesures : `tools/music_balance.py`,
`docs/MUSIC_ANALYSIS.md`.
