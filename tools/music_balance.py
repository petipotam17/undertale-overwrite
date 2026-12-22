#!/usr/bin/env python3
"""Critical mix check without ears: per-theme and per-measure RMS and band split.

Reads the 11 OGG themes (soundfile/libsndfile), computes peak, clipping count,
global RMS, per-measure RMS (using the theme BPM), and the share of energy in
the low (<250 Hz), mid (250 Hz - 4 kHz) and high (>4 kHz, >14 kHz) bands from
an averaged FFT spectrum. Usage: python3 tools/music_balance.py [dir]
"""
import sys, os, json
import numpy as np
import soundfile as sf

BPM = {"title": 82, "ruins": 88, "snowdin": 122, "waterfall": 76, "hotland": 66,
       "corridor": 72, "boss_mirror": 120, "boss_interface": 128, "boss_save": 136,
       "ending": 70, "gameover": 60}


def analyze(path, bpm):
    d, sr = sf.read(path, dtype="float32", always_2d=True)
    mono = d.mean(axis=1)
    peak = float(np.abs(d).max())
    clip = int((np.abs(d) >= 0.999).sum())
    rms = float(np.sqrt(np.mean(mono ** 2)))
    spb = int(sr * 60.0 / bpm * 4)  # one 4/4 measure
    ms = []
    for i in range(0, len(mono) - spb // 2, spb):
        seg = mono[i:i + spb]
        ms.append(float(np.sqrt(np.mean(seg ** 2))))
    ms = np.array(ms) if ms else np.array([rms])
    win = 8192
    spec = np.zeros(win // 2 + 1)
    n = 0
    for i in range(0, len(mono) - win, win):
        spec += np.abs(np.fft.rfft(mono[i:i + win] * np.hanning(win))) ** 2
        n += 1
    spec /= max(1, n)
    f = np.fft.rfftfreq(win, 1.0 / sr)
    tot = float(spec.sum()) or 1.0
    def band(lo, hi):
        m = (f >= lo) & (f < hi)
        return 100.0 * float(spec[m].sum()) / tot
    db = lambda x: 20.0 * np.log10(max(1e-9, x))
    return {
        "peak_db": round(db(peak), 2), "clip": clip, "rms_db": round(db(rms), 2),
        "meas_rms_min_db": round(db(float(ms.min())), 1), "meas_rms_med_db": round(db(float(np.median(ms))), 1),
        "meas_rms_max_db": round(db(float(ms.max())), 1), "measures": int(len(ms)),
        "low_pct": round(band(0, 250), 1), "mid_pct": round(band(250, 4000), 1),
        "high_pct": round(band(4000, 20000), 1), "hi14_pct": round(band(14000, 22050), 2),
    }


def main():
    d = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
    out = {}
    for name, bpm in BPM.items():
        p = os.path.join(d, name + ".ogg")
        out[name] = analyze(p, bpm)
        r = out[name]
        print("%-14s peak %6.2f clip %d rms %6.2f  measure rms med %6.1f (min %6.1f max %6.1f, %d bars)  low %4.1f mid %4.1f high %4.1f hi14 %5.2f %%" % (
            name, r["peak_db"], r["clip"], r["rms_db"], r["meas_rms_med_db"], r["meas_rms_min_db"], r["meas_rms_max_db"], r["measures"], r["low_pct"], r["mid_pct"], r["high_pct"], r["hi14_pct"]))
    if len(sys.argv) > 2:
        json.dump(out, open(sys.argv[2], "w"), indent=1)


if __name__ == "__main__":
    main()
