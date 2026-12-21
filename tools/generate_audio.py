#!/usr/bin/env python3
"""Synthesize all SFX and music loops for UNDERTALE: OVERWRITE (no external assets).

Output: assets/audio/*.wav  (mono, 16-bit PCM, 22050 Hz)
Deterministic (fixed seed). Pure stdlib.
"""
import math, os, random, struct, wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets/audio")
os.makedirs(OUT, exist_ok=True)
SR = 22050

def write_wav(name, samples):
    # soft clip
    data = bytearray()
    for s in samples:
        if s > 1.0: s = 1.0
        elif s < -1.0: s = -1.0
        data += struct.pack("<h", int(s * 32767))
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(bytes(data))
    print("wrote", name, len(samples) / SR, "s")

def env(i, n, a=0.01, d=0.05, s=0.7, r=0.06):
    t = i / SR; dur = n / SR
    if t < a: return t / a
    if t < a + d: return 1.0 - (1.0 - s) * (t - a) / d
    if t > dur - r: return max(0.0, (dur - t) / r) * s
    return s

def osc(kind, phase):
    p = phase % 1.0
    if kind == "square": return 1.0 if p < 0.5 else -1.0
    if kind == "tri": return 4.0 * abs(p - 0.5) - 1.0
    if kind == "saw": return 2.0 * p - 1.0
    return math.sin(2 * math.pi * p)

def tone(freq, dur, kind="square", vol=0.3, vib=0.0, slide=0.0):
    n = int(dur * SR); out = []
    phase = 0.0
    for i in range(n):
        f = freq + slide * (i / n) + (vib * math.sin(2 * math.pi * 6 * i / SR) if vib else 0)
        phase += f / SR
        out.append(osc(kind, phase) * vol * env(i, n, 0.008, 0.04, 0.75, 0.04))
    return out

def noise(dur, vol=0.3, decay=True):
    n = int(dur * SR); rnd = random.Random(1234); out = []
    for i in range(n):
        g = (1.0 - i / n) if decay else 1.0
        out.append((rnd.random() * 2 - 1) * vol * g)
    return out

def mix(parts, total_dur):
    n = int(total_dur * SR); buf = [0.0] * n
    for start, samples in parts:
        s0 = int(start * SR)
        for i, v in enumerate(samples):
            if 0 <= s0 + i < n: buf[s0 + i] += v
    return buf

def note_freq(semi, base=440.0):
    return base * (2 ** (semi / 12.0))

def seq(notes, beat, kind="square", vol=0.22, base=220.0, detune=0.0):
    """notes: list of (semi or None, beats). Returns (parts, total_dur)."""
    parts = []; t = 0.0
    for semi, nb in notes:
        if semi is not None:
            parts.append((t, tone(note_freq(semi + detune, base), nb * beat, kind, vol)))
        t += nb * beat
    return parts, t

# ---------------- SFX ----------------
write_wav("blip", tone(660, 0.035, "square", 0.12))
write_wav("select", tone(880, 0.05, "square", 0.14))
write_wav("confirm", mix([(0, tone(660, 0.06, "square", 0.16)), (0.06, tone(990, 0.09, "square", 0.16))], 0.16))
write_wav("cancel", mix([(0, tone(440, 0.06, "square", 0.16)), (0.06, tone(294, 0.09, "square", 0.16))], 0.16))
write_wav("blip_low", tone(220, 0.05, "square", 0.14))
write_wav("hit", mix([(0, noise(0.16, 0.35)), (0, tone(140, 0.2, "saw", 0.3, slide=-90))], 0.22))
write_wav("hurt", mix([(0, tone(420, 0.2, "square", 0.25, slide=-260)), (0, noise(0.1, 0.2))], 0.24))
write_wav("slash", mix([(0, noise(0.14, 0.4)), (0, tone(1200, 0.16, "saw", 0.18, slide=-900))], 0.2))
write_wav("heal", mix([(i * 0.055, tone(note_freq(s, 523.25), 0.12, "tri", 0.25)) for i, s in enumerate([0, 4, 7, 12])], 0.4))
write_wav("save", mix([(i * 0.07, tone(note_freq(s, 523.25), 0.16, "tri", 0.22)) for i, s in enumerate([0, 4, 7, 12, 16])], 0.5))
write_wav("spare", mix([(0, tone(note_freq(s, 392), 0.55, "tri", 0.13)) for s in [0, 4, 7]], 0.62))
write_wav("overwrite", mix([(0, tone(880, 0.3, "saw", 0.2, slide=-600)), (0.05, noise(0.2, 0.18)), (0.18, tone(1320, 0.22, "tri", 0.2, slide=-700))], 0.45))
write_wav("glitch", mix([(i * 0.03, noise(0.035, 0.3, False)) for i in range(7)], 0.26))
write_wav("gameover", mix([(i * 0.13, tone(note_freq(s, 220), 0.3, "square", 0.25)) for i, s in enumerate([12, 10, 8, 5])], 0.75))
write_wav("refuse", mix([(0, tone(110, 0.35, "saw", 0.3)), (0.12, tone(880, 0.25, "tri", 0.25))], 0.42))
write_wav("encounter", mix([(0, tone(880, 0.09, "square", 0.25)), (0.1, tone(660, 0.09, "square", 0.25)), (0.2, tone(880, 0.09, "square", 0.25)), (0.3, tone(1320, 0.22, "square", 0.25))], 0.55))
write_wav("dust", noise(0.35, 0.25))
write_wav("choir", mix([(0, tone(note_freq(s, 330), 0.9, "tri", 0.12, vib=3)) for s in [0, 3, 7, 12]], 1.0))
write_wav("frisk_item", mix([(0, tone(520, 0.08, "tri", 0.2)), (0.08, tone(700, 0.12, "tri", 0.2))], 0.22))
write_wav("crack", mix([(0, noise(0.08, 0.4, False)), (0.05, noise(0.1, 0.3))], 0.16))

# ---------------- Music loops ----------------
def build_music(name, melody, bass, beat, kind_mel="square", kind_bass="tri", vol_m=0.16, vol_b=0.13, pad=None, length_beats=32):
    parts = []
    mparts, _ = seq(melody, beat, kind_mel, vol_m, 220.0)
    parts += mparts
    bparts, _ = seq(bass, beat, kind_bass, vol_b, 110.0)
    parts += bparts
    if pad:
        pparts, _ = seq(pad, beat, "tri", 0.07, 440.0)
        parts = [(t, s) for t, s in parts] + pparts
    total = max(length_beats * beat, max(t + len(s) / SR for t, s in parts))
    write_wav(name, mix(parts, total))

def bars(pattern, repeat=1):
    return pattern * repeat

# Title: slow A minor pad arpeggio
build_music("title",
    bars([(0,1),(7,1),(12,1),(7,1),(3,1),(7,1),(12,1),(10,1),
          (-2,1),(5,1),(10,1),(5,1),(0,1),(7,1),(12,1),(12,1)], 2),
    bars([(0,4),(3,4),(-4,4),(-2,4)], 2),
    beat=0.34, kind_mel="tri", kind_bass="tri", vol_m=0.15, vol_b=0.11, length_beats=64)

# Ruins: sparse, dark, D minor
build_music("ruins",
    bars([(0,1),(None,1),(3,1),(None,1),(7,1),(None,1),(3,1),(-2,1),
          (0,1),(None,1),(3,1),(None,1),(8,1),(7,1),(3,1),(None,1)], 2),
    bars([(-12,4),(-9,4),(-12,4),(-14,4)], 2),
    beat=0.3, kind_mel="square", kind_bass="tri", vol_m=0.10, vol_b=0.12, length_beats=64)

# Snowdin: eerie music box (A minor-ish, high tri)
build_music("snowdin",
    bars([(12,1),(7,1),(3,1),(7,1),(12,1),(15,1),(12,1),(7,1),
          (10,1),(7,1),(3,1),(7,1),(10,1),(12,1),(7,1),(3,1)], 2),
    bars([(-12,2),(-9,2),(-12,2),(-9,2)], 4),
    beat=0.24, kind_mel="tri", kind_bass="square", vol_m=0.15, vol_b=0.07, length_beats=64)

# Waterfall: watery bell arpeggio
build_music("waterfall",
    bars([(0,1),(7,1),(12,1),(16,1),(19,1),(16,1),(12,1),(7,1),
          (-2,1),(5,1),(10,1),(14,1),(17,1),(14,1),(10,1),(5,1)], 2),
    bars([(-12,4),(-14,4),(-16,4),(-14,4)], 2),
    beat=0.3, kind_mel="tri", kind_bass="sine", vol_m=0.14, vol_b=0.10, length_beats=64)

# Hotland: tense pulse
build_music("hotland",
    bars([(0,0.5),(0,0.5),(3,0.5),(0,0.5),(5,0.5),(3,0.5),(0,0.5),(-2,0.5),
          (0,0.5),(0,0.5),(3,0.5),(0,0.5),(7,0.5),(5,0.5),(3,0.5),(-2,0.5)], 2),
    bars([(-12,1),(-12,1),(-9,1),(-12,1)], 8),
    beat=0.28, kind_mel="saw", kind_bass="square", vol_m=0.10, vol_b=0.11, length_beats=64)

# Boss phase 1 "Mirror": fast driving arpeggio (D minor)
build_music("boss_mirror",
    bars([(0,0.5),(7,0.5),(12,0.5),(7,0.5),(3,0.5),(7,0.5),(12,0.5),(7,0.5),
          (-2,0.5),(5,0.5),(10,0.5),(5,0.5),(1,0.5),(5,0.5),(10,0.5),(5,0.5),
          (0,0.5),(7,0.5),(12,0.5),(7,0.5),(3,0.5),(7,0.5),(15,0.5),(12,0.5),
          (-2,0.5),(5,0.5),(10,0.5),(5,0.5),(0,0.5),(7,0.5),(12,0.5),(14,0.5)], 1),
    bars([(-12,2),(-12,1),(-12,1),(-14,2),(-14,1),(-14,1),(-9,2),(-9,1),(-9,1),(-14,2),(-14,1),(-14,1)], 2),
    beat=0.19, kind_mel="square", kind_bass="tri", vol_m=0.13, vol_b=0.13, length_beats=64)

# Boss phase 2 "Interface Theft": glitchy staccato
build_music("boss_interface",
    bars([(12,0.25),(None,0.25),(12,0.25),(10,0.25),(8,0.5),(None,0.25),(3,0.25),(12,0.25),
          (12,0.25),(14,0.25),(None,0.25),(12,0.25),(10,0.5),(7,0.5),(None,0.25)], 4),
    bars([(-12,0.5),(-12,0.5),(-12,0.5),(-15,0.5),(-12,0.5),(-12,0.5),(-10,0.5),(-12,0.5)], 8),
    beat=0.2, kind_mel="saw", kind_bass="square", vol_m=0.12, vol_b=0.12, length_beats=64)

# Boss phase 3 "SAVE War": epic fast
build_music("boss_save",
    bars([(0,0.5),(12,0.5),(7,0.5),(12,0.5),(15,0.5),(12,0.5),(7,0.5),(10,0.5),
          (-2,0.5),(10,0.5),(5,0.5),(10,0.5),(14,0.5),(10,0.5),(5,0.5),(7,0.5),
          (0,0.5),(12,0.5),(7,0.5),(12,0.5),(17,0.5),(15,0.5),(12,0.5),(10,0.5),
          (-2,0.5),(10,0.5),(5,0.5),(10,0.5),(12,0.5),(14,0.5),(15,0.5),(17,0.5)], 1),
    bars([(-12,1),(-12,1),(-12,1),(-12,1),(-14,1),(-14,1),(-14,1),(-14,1)], 4),
    beat=0.16, kind_mel="square", kind_bass="saw", vol_m=0.13, vol_b=0.11, length_beats=64)

# Ending: warm major resolution
build_music("ending",
    bars([(0,1),(4,1),(7,1),(12,1),(7,1),(4,1),(7,1),(12,1),
          (-3,1),(4,1),(7,1),(11,1),(7,1),(4,1),(0,1),(7,1)], 2),
    bars([(-12,4),(-12,4),(-15,4),(-12,4)], 2),
    beat=0.32, kind_mel="tri", kind_bass="tri", vol_m=0.15, vol_b=0.11, length_beats=64)

print("done")
