#!/usr/bin/env python3
"""Objective audio checks on the 11 music loops (pass 5, extended in pass 6), with no listening.

For each assets/audio/<name>.ogg (decoded with ffmpeg to mono float32 at 44.1 kHz):
- duration, peak, RMS and loudness spread across 6 sections
- clipping (samples at full scale), DC offset
- loop seam: sample/energy step between the last 50 ms and the first 50 ms vs the
  track's own average frame-to-frame step, and RMS of the last vs first second
- stereo balance (left vs right RMS) and high-frequency share (> 8 kHz, > 14 kHz)
- tempo estimate (onset envelope autocorrelation, 60..200 bpm) and tempo of each half
- key estimate (pitch-class chroma from the long-term spectrum, Krumhansl profiles)
- loop length in bars (duration x bpm / 240) to check the loop lands on a bar line
- silence at head/tail (RMS < -50 dBFS)
Writes docs/MUSIC_ANALYSIS.md and prints a summary.
"""
import json
import os
import subprocess
import sys
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUDIO = os.path.join(ROOT, "assets", "audio")
OUT = os.path.join(ROOT, "docs", "MUSIC_ANALYSIS.md")
NAMES = ["title", "ruins", "snowdin", "waterfall", "hotland", "corridor",
         "boss_mirror", "boss_interface", "boss_save", "ending", "gameover"]
SR = 44100


def decode(name, channels=1):
    cmd = ["ffmpeg", "-v", "error", "-i", os.path.join(AUDIO, name + ".ogg"),
           "-ac", str(channels), "-ar", str(SR), "-f", "f32le", "-"]
    raw = subprocess.run(cmd, capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).astype(np.float64)


def db(x):
    return 20.0 * np.log10(max(1e-9, x))


def rms(x):
    return float(np.sqrt(np.mean(x * x))) if len(x) else 0.0


def analyze(name):
    st = decode(name, 2).reshape(-1, 2)
    x = st.mean(axis=1)  # mono mix for spectrum/tempo only; peaks and clipping use the true stereo samples
    n = len(x)
    dur = n / SR
    peak = float(np.max(np.abs(st)))
    clip = int(np.sum(np.abs(st) >= 0.999))
    dc = float(np.mean(st))
    r = rms(x)
    secs = np.array_split(x, 6)
    sec_rms = [db(rms(s)) for s in secs]
    # loop seam: compare the jump across the loop point with typical 10 ms jumps
    win = int(0.010 * SR)
    frames = x[: (n // win) * win].reshape(-1, win)
    frms = np.sqrt(np.mean(frames * frames, axis=1))
    d = np.abs(np.diff(frms))
    typical = float(np.median(d)) if len(d) else 0.0
    seam = abs(float(frms[0] - frms[-1]))
    seam_ratio = seam / max(typical, 1e-6)
    head_sil = rms(x[: int(0.05 * SR)])
    tail_sil = rms(x[-int(0.05 * SR):])
    head1, tail1 = db(rms(x[: SR])), db(rms(x[-SR:]))
    # spectral shares
    mono = x
    nfft = 1 << 15
    step = nfft // 2
    if n < nfft:
        mono = np.pad(mono, (0, nfft - n))
    w = np.hanning(nfft)
    freqs = np.fft.rfftfreq(nfft, 1.0 / SR)
    acc = np.zeros(len(freqs))
    cnt = 0
    for i in range(0, max(1, len(mono) - nfft + 1), step):
        seg = mono[i:i + nfft]
        if len(seg) < nfft:
            break
        sp = np.abs(np.fft.rfft(seg * w)) ** 2
        acc += sp
        cnt += 1
    acc /= max(1, cnt)
    tot = float(acc.sum()) + 1e-12
    centroid = float((freqs * acc).sum() / tot)
    hi8 = float(acc[freqs > 8000].sum() / tot)
    hi14 = float(acc[freqs > 14000].sum() / tot)
    low = float(acc[freqs < 120].sum() / tot)
    # stereo balance
    lr = db(rms(st[:, 0])) - db(rms(st[:, 1]))
    # tempo (onset envelope on 10 ms frames, 60..200 bpm)
    env = frms - frms.mean()
    ac = np.correlate(env, env, mode="full")[len(env) - 1:]
    lo = int(60.0 / 200.0 / 0.010)
    hi = min(len(ac) - 1, int(60.0 / 60.0 / 0.010))
    lag = lo + int(np.argmax(ac[lo:hi])) if hi > lo else 0
    bpm = 60.0 / (lag * 0.010) if lag else 0.0

    def tempo_of(seg):
        e = np.array([rms(seg[i:i + win]) for i in range(0, max(1, len(seg) - win + 1), win)])
        if len(e) < 20:
            return bpm
        e = e - e.mean()
        a = np.correlate(e, e, mode="full")[len(e) - 1:]
        l0 = int(60.0 / 200.0 / 0.010)
        h0 = min(len(a) - 1, int(60.0 / 60.0 / 0.010))
        if h0 <= l0:
            return bpm
        lg = l0 + int(np.argmax(a[l0:h0]))
        return 60.0 / (lg * 0.010) if lg else bpm
    half = len(x) // 2
    bpm_a, bpm_b = tempo_of(x[:half]), tempo_of(x[half:])
    # Key estimate: chroma energy 55..2000 Hz folded to 12 pitch classes.
    chroma = np.zeros(12)
    sel = (freqs >= 55.0) & (freqs <= 2000.0)
    midi = 69.0 + 12.0 * np.log2(np.maximum(freqs[sel], 1e-9) / 440.0)
    pc = np.round(midi).astype(int) % 12
    for k in range(12):
        chroma[k] = float(acc[sel][pc == k].sum())
    chroma /= (chroma.sum() + 1e-12)
    maj = np.array([6.35, 2.23, 3.48, 2.33, 4.38, 4.09, 2.52, 5.19, 2.39, 3.66, 2.29, 2.88])
    mino = np.array([6.33, 2.68, 3.52, 5.38, 2.60, 3.53, 2.54, 4.75, 3.98, 2.69, 3.34, 3.17])
    names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
    best_key, best_corr = "?", -2.0
    for tonic in range(12):
        for mode, prof in (("maj", maj), ("min", mino)):
            c = float(np.corrcoef(chroma, np.roll(prof, tonic))[0, 1])
            if c > best_corr:
                best_corr, best_key = c, names[tonic] + mode
    bars = dur * bpm / 240.0
    return {
        "key": best_key, "key_corr": best_corr, "bars": bars,
        "bpm_a": bpm_a, "bpm_b": bpm_b, "bpm_delta": abs(bpm_a - bpm_b),
        "name": name, "dur": dur, "peak_db": db(peak), "peak": peak, "clip": clip,
        "rms_db": db(r), "dc": dc, "sec": sec_rms, "spread": max(sec_rms) - min(sec_rms),
        "seam_ratio": seam_ratio, "head1": head1, "tail1": tail1,
        "tail_head_delta": tail1 - head1, "head_sil_db": db(head_sil), "tail_sil_db": db(tail_sil),
        "centroid": centroid, "hi8": hi8, "hi14": hi14, "low": low, "lr_db": lr, "bpm": bpm,
        "seam": seam, "typical": typical,
    }


def main():
    res = [analyze(n) for n in NAMES]
    lines = ["# Analyse objective des musiques (passe 5, étendue passes 6 et 7)", "",
             "Généré par `tools/analyze_music.py` (décodage ffmpeg, mesures numpy). Aucune écoute réelle :",
             "ces chiffres ne remplacent pas une écoute à l'oreille.", "",
             "| Morceau | Durée | Crête dBFS | Clipping | RMS dBFS | 6 sections (dBFS) | Écart sections | Siq. boucle x | Fin−début 1 s (dB) | Fin/début silencieux | Centroïde Hz | >8 kHz | >14 kHz | <120 Hz | L−R dB | Tempo est. |",
             "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
    issues = []
    for r in res:
        sec = " ".join("%.1f" % s for s in r["sec"])
        lines.append("| `%s` | %.2f s | %.2f | %d | %.2f | %s | %.1f | %.2f | %+.1f | %.0f / %.0f | %.0f | %.1f%% | %.2f%% | %.1f%% | %+.1f | %.0f bpm | %.0f / %.0f | %s (%.2f) | %.2f |" % (
            r["name"], r["dur"], r["peak_db"], r["clip"], r["rms_db"], sec, r["spread"],
            r["seam_ratio"], r["tail_head_delta"], r["head_sil_db"], r["tail_sil_db"],
            r["centroid"], r["hi8"] * 100, r["hi14"] * 100, r["low"] * 100, r["lr_db"], r["bpm"],
            r["bpm_a"], r["bpm_b"], r["key"], r["key_corr"], r["bars"]))
        if r["clip"] > 0:
            issues.append("%s: %d échantillons au plafond (clipping)" % (r["name"], r["clip"]))
        if r["peak_db"] > -0.2:
            issues.append("%s: crête %.2f dBFS trop proche de 0" % (r["name"], r["peak_db"]))
        if r["seam_ratio"] > 8.0:
            issues.append("%s: saut de boucle %.1fx le pas typique" % (r["name"], r["seam_ratio"]))
        if abs(r["tail_head_delta"]) > 6.0:
            issues.append("%s: dernière seconde à %+.1f dB de la première (boucle audible)" % (r["name"], r["tail_head_delta"]))
        if r["spread"] > 14.0:
            issues.append("%s: écart entre sections %.1f dB (section trop faible/forte)" % (r["name"], r["spread"]))
        if r["rms_db"] > -10.0:
            issues.append("%s: RMS %.1f dBFS très fort" % (r["name"], r["rms_db"]))
        if r["rms_db"] < -28.0:
            issues.append("%s: RMS %.1f dBFS très faible" % (r["name"], r["rms_db"]))
        if abs(r["lr_db"]) > 3.0:
            issues.append("%s: déséquilibre stéréo %.1f dB" % (r["name"], r["lr_db"]))
        if r["hi14"] > 0.05:
            issues.append("%s: %.1f%% d'énergie au-dessus de 14 kHz (harsh/bruit)" % (r["name"], r["hi14"] * 100))
        if r["head_sil_db"] < -50 and r["tail_sil_db"] < -50:
            issues.append("%s: début et fin silencieux (boucle avec blanc)" % r["name"])
        ratio = max(r["bpm_a"], r["bpm_b"]) / max(1.0, min(r["bpm_a"], r["bpm_b"]))
        if 1.25 < ratio < 3.0 and not (1.8 <= ratio <= 2.2) and r["bpm_delta"] > 8.0:
            issues.append("%s: tempo instable entre les deux moitiés (%.0f vs %.0f bpm)" % (r["name"], r["bpm_a"], r["bpm_b"]))
    lines += ["", "## Points signalés automatiquement", ""]
    if issues:
        lines += ["- " + i for i in issues]
    else:
        lines.append("- Aucun problème détecté par les seuils.")
    lines += ["", "## Cohérence entre morceaux (passe 6)", "",
              "- Thèmes de zone (`title`, `ruins`, `snowdin`, `waterfall`, `hotland`, `corridor`, `ending`, `gameover`) : RMS visés entre −24 et −19 dBFS (passe 6 : `snowdin` et `hotland` baissés de 2,5 dB, `gameover` remonté de 2 dB).",
              "- Boss (`boss_mirror`, `boss_interface`, `boss_save`) : volontairement plus forts (RMS −17 à −14 dBFS) et de plus en plus forts de la phase 1 à la phase 3.",
              "- La clé estimée est indicative (chroma sur spectre global, corrélation de Krumhansl) : elle sert à repérer un morceau manifestement à côté, pas à juger l'harmonie.",
              "- La durée en mesures suppose le tempo estimé constant ; un écart à l'entier n'est pas forcément un défaut (tempo estimé).",
              "", "## Ce qui reste à écouter à la main", "",
              "- Justesse musicale (mélodies, harmonies, timbres du soundfont) : non vérifiable par mesure.",
              "- Agrément du mix (équilibre perçu, côté « Undertale ») : non vérifiable par mesure.",
              "- Les tempos estimés sont indicatifs (autocorrélation d'enveloppe, sans grille de mesures)."]
    open(OUT, "w").write("\n".join(lines) + "\n")
    print("\n".join("%s peak %.2f dB clip %d rms %.2f spread %.1f seam %.2f tail-head %+.1f rmsLR %+.1f hi14 %.2f%% bpm %.0f" % (
        r["name"], r["peak_db"], r["clip"], r["rms_db"], r["spread"], r["seam_ratio"], r["tail_head_delta"], r["lr_db"], r["hi14"] * 100, r["bpm"]) for r in res))
    print("ISSUES:")
    for i in issues:
        print(" -", i)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
