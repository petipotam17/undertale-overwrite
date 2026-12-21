# Analyse objective des musiques (passe 5)

Généré par `tools/analyze_music.py` (décodage ffmpeg, mesures numpy). Aucune écoute réelle :
ces chiffres ne remplacent pas une écoute à l'oreille.

| Morceau | Durée | Crête dBFS | Clipping | RMS dBFS | 6 sections (dBFS) | Écart sections | Siq. boucle x | Fin−début 1 s (dB) | Fin/début silencieux | Centroïde Hz | >8 kHz | >14 kHz | <120 Hz | L−R dB | Tempo est. |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `title` | 46.71 s | -4.38 | 0 | -23.97 | -23.9 -24.2 -24.1 -23.8 -23.9 -24.0 | 0.5 | 1.09 | -2.0 | -25 / -29 | 973 | 0.4% | 0.02% | 2.8% | -0.6 | 82 bpm |
| `ruins` | 39.06 s | -3.67 | 0 | -21.83 | -21.8 -21.9 -22.0 -21.6 -21.1 -22.7 | 1.6 | 0.16 | -0.5 | -23 / -26 | 787 | 0.1% | 0.01% | 2.4% | -2.3 | 98 bpm |
| `snowdin` | 31.35 s | -2.76 | 0 | -17.13 | -17.1 -17.1 -17.1 -17.1 -17.2 -17.2 | 0.1 | 33.27 | -0.1 | -15 / -28 | 1594 | 7.3% | 0.00% | 12.5% | -0.2 | 61 bpm |
| `waterfall` | 41.62 s | -4.06 | 0 | -22.78 | -22.9 -23.0 -22.9 -22.6 -22.8 -22.6 | 0.4 | 0.26 | +0.0 | -22 / -24 | 1472 | 0.8% | 0.08% | 0.2% | -0.1 | 92 bpm |
| `hotland` | 28.97 s | -1.34 | 0 | -17.96 | -18.0 -17.8 -18.1 -17.9 -17.9 -18.0 | 0.2 | 2.19 | +0.0 | -19 / -20 | 2138 | 9.2% | 4.20% | 22.2% | -0.0 | 66 bpm |
| `corridor` | 39.85 s | -4.20 | 0 | -21.97 | -22.0 -22.1 -21.9 -22.1 -21.9 -21.8 | 0.3 | 0.45 | +2.7 | -32 / -35 | 549 | 0.6% | 0.06% | 69.4% | +0.1 | 94 bpm |
| `boss_mirror` | 25.48 s | -0.57 | 0 | -16.87 | -16.9 -16.7 -17.0 -16.9 -16.8 -17.0 | 0.3 | 0.26 | -0.2 | -18 / -19 | 1941 | 9.3% | 4.22% | 18.9% | -0.0 | 75 bpm |
| `boss_interface` | 23.29 s | -0.84 | 0 | -15.31 | -15.4 -15.2 -15.4 -15.3 -15.3 -15.3 | 0.2 | 0.28 | +0.4 | -17 / -19 | 2265 | 11.3% | 5.17% | 12.3% | -0.0 | 82 bpm |
| `boss_save` | 21.45 s | -0.73 | 0 | -14.02 | -14.0 -14.0 -14.0 -14.1 -14.1 -14.0 | 0.1 | 0.73 | +0.4 | -16 / -14 | 2103 | 10.8% | 4.99% | 23.4% | -0.0 | 90 bpm |
| `ending` | 42.64 s | -4.31 | 0 | -22.98 | -23.1 -22.6 -23.5 -22.8 -22.3 -23.7 | 1.3 | 2.08 | -1.7 | -25 / -23 | 953 | 0.1% | 0.01% | 2.2% | -0.3 | 88 bpm |
| `gameover` | 29.00 s | -3.21 | 0 | -25.47 | -26.1 -25.6 -25.6 -24.7 -26.1 -24.9 | 1.4 | 0.31 | +0.0 | -30 / -29 | 1573 | 0.0% | 0.00% | 0.2% | +0.1 | 64 bpm |

## Points signalés automatiquement

- snowdin: saut de boucle 33.3x le pas typique
- boss_interface: 5.2% d'énergie au-dessus de 14 kHz (harsh/bruit)

## Ce qui reste à écouter à la main

- Justesse musicale (mélodies, harmonies, timbres du soundfont) : non vérifiable par mesure.
- Agrément du mix (équilibre perçu, côté « Undertale ») : non vérifiable par mesure.
- Les tempos estimés sont indicatifs (autocorrélation d'enveloppe, sans grille de mesures).
