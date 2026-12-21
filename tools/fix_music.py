#!/usr/bin/env python3
"""Objective music fixes (pass 5), driven by tools/analyze_music.py findings.

For each assets/audio/<name>.ogg (stereo 44.1 kHz, decoded with ffmpeg):
- clipping / overshoot tracks (hotland, boss_mirror, boss_interface, boss_save):
  scale down so the true peak sits at -1.5 dBFS (no clipping, no limiter colour).
- snowdin: gentle low-pass at 13 kHz to remove the harsh >14 kHz energy.
- every track: seamless loop made by an overlap crossfade at the file level
  (short 0.12 s; 1.0 s for the three tracks whose tail is much quieter than the
  head: corridor, ending, gameover). The new file is L-N samples long; its end
  flows into its start because the first N samples morph from the old tail into
  the old head.
Re-encodes with libvorbis -q:a 6 (about 128 kbps, same as before).
No listening involved; see docs/MUSIC_ANALYSIS.md after a new analysis run.
"""
import os
import subprocess
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUDIO = os.path.join(ROOT, "assets", "audio")
TMP = "/tmp/ut_music_fix"
SR = 44100
TRACKS = ["title", "ruins", "snowdin", "waterfall", "hotland", "corridor",
          "boss_mirror", "boss_interface", "boss_save", "ending", "gameover"]
PEAK_FIX = {"hotland", "boss_mirror", "boss_interface", "boss_save"}
LOWPASS = {"snowdin": 13000}
LONG_XFADE = {"corridor", "ending", "gameover"}
# Pass 6 loudness balance between zone themes (no other processing).
GAIN_DB = {"snowdin": -2.5, "hotland": -2.5, "gameover": 2.0}
LOWPASS_P6 = {"hotland": 13000}


def decode(name):
    cmd = ["ffmpeg", "-v", "error", "-i", os.path.join(AUDIO, name + ".ogg"),
           "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"]
    raw = subprocess.run(cmd, capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).astype(np.float64).reshape(-1, 2)


def encode(x, name):
    import soundfile as sf
    os.makedirs(TMP, exist_ok=True)
    out = os.path.join(TMP, name + ".ogg")
    sf.write(out, np.clip(x, -1.0, 1.0).astype(np.float32), SR, format="OGG", subtype="VORBIS")
    return out


def lowpass(x, freq):
    # simple zero-phase FFT brick-ish low-pass with cosine roll-off (12.5..13.5 kHz)
    n = len(x)
    spec = np.fft.rfft(x, axis=0)
    f = np.fft.rfftfreq(n, 1.0 / SR)
    lo, hi = freq * 0.96, freq * 1.04
    g = np.ones_like(f)
    g[f >= hi] = 0.0
    mid = (f >= lo) & (f < hi)
    g[mid] = 0.5 * (1 + np.cos(np.pi * (f[mid] - lo) / (hi - lo)))
    return np.fft.irfft(spec * g[:, None], n=n, axis=0)


def loop_xfade(x, n_x):
    n_x = min(n_x, len(x) // 4)
    tail = x[-n_x:]
    head = x[:n_x]
    w = np.linspace(0.0, 1.0, n_x)[:, None]
    # equal-power crossfade
    a = np.cos(w * np.pi / 2)
    b = np.sin(w * np.pi / 2)
    xf = tail * a + head * b
    body = x[:-n_x]
    y = body.copy()
    y[:n_x] = xf
    return y


def main():
    for name in TRACKS:
        x = decode(name)
        info = []
        if name in PEAK_FIX:
            peak = float(np.max(np.abs(x)))
            if peak > 0.85:
                gain = (10 ** (-1.5 / 20.0)) / peak
                x = x * gain
                info.append("gain x%.3f" % gain)
        if name in LOWPASS:
            x = lowpass(x, LOWPASS[name])
            info.append("lowpass %d Hz" % LOWPASS[name])
        n_x = int((1.0 if name in LONG_XFADE else 0.12) * SR)
        before = len(x)
        x = loop_xfade(x, n_x)
        peak = float(np.max(np.abs(x)))
        if peak > 0.86:  # safety after crossfade
            x = x * ((10 ** (-1.5 / 20.0)) / peak)
            info.append("post gain")
        out = encode(x, name)
        dst = os.path.join(AUDIO, name + ".ogg")
        import shutil
        shutil.copyfile(out, dst)
        print("%-14s %d -> %d samples (xfade %.2fs) %s peak %.2f dBFS" % (
            name, before, len(x), n_x / SR, ", ".join(info), 20 * np.log10(np.max(np.abs(x)))))


def rebalance():
    # Pass 6: only apply GAIN_DB to the already-fixed files (no new crossfade).
    import shutil
    import soundfile as sf
    for name, g in GAIN_DB.items():
        x = decode(name) * (10 ** (g / 20.0))
        if name in LOWPASS_P6:
            x = lowpass(x, LOWPASS_P6[name])
        peak = float(np.max(np.abs(x)))
        if peak > 0.86:
            x = x * ((10 ** (-1.5 / 20.0)) / peak)
        os.makedirs(TMP, exist_ok=True)
        out = os.path.join(TMP, name + "_gain.ogg")
        sf.write(out, np.clip(x, -1.0, 1.0).astype(np.float32), SR, format="OGG", subtype="VORBIS")
        shutil.copyfile(out, os.path.join(AUDIO, name + ".ogg"))
        print("%-10s %+.1f dB -> peak %.2f dBFS" % (name, g, 20 * np.log10(np.max(np.abs(x)))))


def pass7():
    # Pass 7: two targeted fixes, without touching the other nine tracks.
    # - snowdin: rebuilt from the pre-pass5 LMMS render (commit 90ee194) with a
    #   0.12 s loop crossfade instead of the 1 s one; the first 10 ms used to
    #   contain a drum transient from 1 s before the end (seam 32x). Also -4 dB.
    # - boss_interface: 13 kHz low-pass to remove the 5.2% energy above 14 kHz.
    #   The FFT low-pass is circular on the whole file, so the loop stays continuous.
    import shutil
    import subprocess
    import soundfile as sf
    os.makedirs(TMP, exist_ok=True)
    try:
        raw = subprocess.check_output(["git", "show", "90ee194:assets/audio/snowdin.ogg"], cwd=ROOT)
        src_path = os.path.join(TMP, "snowdin_src.ogg")
        with open(src_path, "wb") as f:
            f.write(raw)
        x, sr0 = sf.read(src_path, always_2d=True)
        assert sr0 == SR
    except Exception as e:
        print("snowdin: git source unavailable (%s), using current file" % e)
        x = decode("snowdin")
    x = lowpass(x, 13000)
    x = x * (10 ** (-4.0 / 20.0))
    n_x = int(0.5 * SR)
    x = loop_xfade(x, n_x)
    peak = float(np.max(np.abs(x)))
    if peak > 0.86:
        x = x * ((10 ** (-1.5 / 20.0)) / peak)
    out = os.path.join(TMP, "snowdin_p7.ogg")
    sf.write(out, np.clip(x, -1.0, 1.0).astype(np.float32), SR, format="OGG", subtype="VORBIS")
    shutil.copyfile(out, os.path.join(AUDIO, "snowdin.ogg"))
    print("snowdin rebuilt: %.2fs peak %.2f dBFS rms %.2f dBFS" % (len(x) / SR, 20 * np.log10(np.max(np.abs(x))), 20 * np.log10(np.sqrt(np.mean(x * x)))))
    x = decode("boss_interface")
    x = lowpass(x, 13000)
    peak = float(np.max(np.abs(x)))
    if peak > 0.86:
        x = x * ((10 ** (-1.5 / 20.0)) / peak)
    out = os.path.join(TMP, "boss_interface_p7.ogg")
    sf.write(out, np.clip(x, -1.0, 1.0).astype(np.float32), SR, format="OGG", subtype="VORBIS")
    shutil.copyfile(out, os.path.join(AUDIO, "boss_interface.ogg"))
    print("boss_interface lowpass: peak %.2f dBFS" % (20 * np.log10(np.max(np.abs(x)))))


if __name__ == "__main__":
    import sys
    if "--rebalance" in sys.argv:
        rebalance()
    elif "--pass7" in sys.argv:
        pass7()
    else:
        main()
