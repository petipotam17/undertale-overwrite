#!/usr/bin/env python3
"""Short, clean listening excerpts of the 11 UNDERTALE: OVERWRITE themes.

For each theme writes a 24 s MP3 (256 kbit/s, 44.1 kHz stereo) into
docs/audio_extraits/<name>_24s.mp3 with 1.2 s cosine fades, peak <= -1 dBFS
(no clipping), plus a JSON report of duration / peak / RMS / clipping samples.
The excerpt starts after the intro when the track is longer than 30 s.

Usage: python3 tools/music_extracts.py [out_dir]
"""
import json, os, sys
import numpy as np
import soundfile as sf

THEMES = ["title", "ruins", "snowdin", "waterfall", "hotland", "corridor",
          "boss_mirror", "boss_interface", "boss_save", "ending", "gameover"]
LEN = 24.0
FADE = 1.2
START_AFTER = 8.0  # skip the intro of long tracks


def main(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    report = {}
    for name in THEMES:
        src = os.path.join("assets", "audio", name + ".ogg")
        x, sr = sf.read(src, dtype="float32", always_2d=True)
        dur = len(x) / sr
        start = START_AFTER if dur > 30.0 else 0.0
        n = int(LEN * sr)
        a = int(start * sr)
        seg = x[a:a + n]
        if len(seg) < n:
            reps = int(np.ceil(n / len(seg)))
            seg = np.concatenate([seg] * reps, axis=0)[:n]
        seg = seg.copy()
        f = int(FADE * sr)
        ramp = 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, f, dtype=np.float32))
        seg[:f] *= ramp[:, None]
        seg[-f:] *= ramp[::-1, None]
        peak = float(np.max(np.abs(seg))) if len(seg) else 0.0
        limit = 10 ** (-1.0 / 20.0)  # -1 dBFS
        gain_db = 0.0
        if peak > limit:
            gain_db = 20.0 * np.log10(limit / peak)
            seg *= limit / peak
            peak = limit
        clipped = int(np.sum(np.abs(seg) >= 0.999))
        rms = float(np.sqrt(np.mean(seg ** 2)))
        dst = os.path.join(out_dir, name + "_24s.mp3")
        tmpw = "/tmp/_extract14.wav"
        sf.write(tmpw, seg, sr, subtype="PCM_16")
        import subprocess
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmpw, "-codec:a", "libmp3lame", "-b:a", "256k", dst], check=True)
        os.remove(tmpw)
        y, _ = sf.read(dst, dtype="float32", always_2d=True)
        dclip = int(np.sum(np.abs(y) >= 0.999))
        dpk = float(np.max(np.abs(y)))
        report[name] = {"file": dst, "src": src, "start": start, "seconds": round(len(seg) / sr, 2),
                        "mp3_peak_dbfs": round(20 * np.log10(max(dpk, 1e-9)), 2), "mp3_clipped_samples": dclip,
                        "peak_dbfs": round(20 * np.log10(max(peak, 1e-9)), 2), "rms_dbfs": round(20 * np.log10(max(rms, 1e-9)), 2),
                        "gain_db": round(gain_db, 2), "clipped_samples": clipped, "sample_rate": sr}
        print("%-14s %5.1fs start=%4.1f peak=%6.2f dBFS rms=%6.2f dBFS clip=%d mp3_peak=%.2f mp3_clip=%d" % (
            name, report[name]["seconds"], start, report[name]["peak_dbfs"], report[name]["rms_dbfs"], clipped,
            report[name]["mp3_peak_dbfs"], dclip))
    with open("/tmp/extracts14.json", "w") as f:
        json.dump(report, f, indent=1)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "docs/audio_extraits")
