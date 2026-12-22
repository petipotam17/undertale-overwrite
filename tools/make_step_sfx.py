#!/usr/bin/env python3
"""Create assets/audio/step.wav: a very soft snow/stone footstep (pass 8).
Deterministic: 22050 Hz mono 16-bit, 0.07 s, band-limited noise + low thump.
Run from the project root: python3 tools/make_step_sfx.py
"""
import os, wave, numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SR = 22050

def main():
    rng = np.random.default_rng(808)
    n = int(0.07 * SR)
    t = np.arange(n) / SR
    # Short low thump (85 Hz falling to 55 Hz) plus filtered noise, both decay fast.
    f = 85.0 - 40.0 * (t / 0.07)
    thump = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.35
    noise = rng.standard_normal(n)
    # crude low-pass: moving average over 6 samples (dark, soft step)
    k = 6
    noise = np.convolve(noise, np.ones(k) / k, mode="same") * 0.55
    env = np.exp(-t * 55.0) * np.minimum(1.0, t / 0.004)
    x = (thump + noise * 0.6) * env
    x = x / max(np.max(np.abs(x)), 1e-6) * 0.16  # peak about -16 dBFS
    pcm = np.clip(x * 32767.0, -32768, 32767).astype(np.int16)
    out = os.path.join(ROOT, "assets", "audio", "step.wav")
    w = wave.open(out, "wb")
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes(pcm.tobytes()); w.close()
    print("wrote", out, "%.3fs peak %.1f dBFS" % (n / SR, 20 * np.log10(np.max(np.abs(x)))))

if __name__ == "__main__":
    main()
