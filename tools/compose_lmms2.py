#!/usr/bin/env python3
"""UNDERTALE: OVERWRITE soundtrack v2 — richer LMMS orchestration.

v1 songs (melodies, harmonies, progressions) are reused from compose_lmms.py.
Every theme is re-orchestrated with the UNDERTALE SoundFont (sf2player) plus the
instruments already measured as audible: strings pad, piano arpeggio, real bass,
two melodic leads, brass/tubular accents, choir and light percussion. The three
boss themes are layered phase by phase (bpm 150 -> 164 -> 178, more layers each).

Usage: python3 /tmp/compose_lmms2.py [song ...]
"""
import os
import shutil
import sys

sys.path.insert(0, "/tmp")
import numpy as np
import compose_lmms as v1
from lmms_client import Client

SF2 = "/Users/sauneufo/Documents/lmms/samples/soundfonts/UNDERTALE Soundfont 2.sf2"
REV = v1.REV
ECHO = v1.ECHO
nt = v1.nt

P_PIANO, P_BRASS, P_SAW, P_CHOIR, P_BASS1, P_XYLO, P_PIANO2 = 29, 3, 6, 10, 14, 25, 29
P_GLOCK, P_BASS, P_TUBULAR, P_STRINGS, P_SQUARE = 32, 35, 44, 48, 80


def sf(notes, patch, volume, name, pan=0, effects=None, gain="3"):
    """sf2player track using the local UNDERTALE SoundFont (bank 0)."""
    d = {"name": name, "instrument": "sf2player", "volume": volume, "pan": pan, "notes": notes,
         "settings": {"src": SF2, "bank": 0, "patch": patch, "gain": gain}}
    if effects:
        d["effects"] = effects
    return d


def vel(notes, base=88, spread=14):
    """Deterministic velocity phrasing: downbeats stronger, weak steps softer."""
    out = []
    for i, n in enumerate(notes):
        d = dict(n)
        v = base
        if int(d["step"]) == 0:
            v += 8
        if int(d["bar"]) % 4 == 0 and int(d["step"]) == 0:
            v += 6
        if int(d["step"]) % 4 != 0 and int(d["length"]) <= 2:
            v -= 6
        v += ((i * 7 + int(d["bar"]) * 3) % spread) - spread // 2
        d["volume"] = int(max(30, min(125, v)))
        out.append(d)
    return out


def chords_from_pad(notes, bars):
    ch = {b: [] for b in range(bars)}
    for n in notes:
        ch[int(n["bar"])].append(int(n["note"]))
    for b in ch:
        ch[b] = sorted(ch[b])
    return ch


def layer_pad(notes, bars, patch, volume, name, octave=0, pan=0, effects=None, bars_range=None):
    """Sustained chord layer from the pad tones, with slow crescendo inside each bar."""
    out = []
    for n in notes:
        b = int(n["bar"])
        if bars_range and not (bars_range[0] <= b < bars_range[1]):
            continue
        d = dict(n)
        d["note"] = int(d["note"]) + 12 * octave
        d["volume"] = int(min(120, volume + (4 if b % 4 == 0 else 0)))
        out.append(d)
    return sf(out, patch, volume, name, pan=pan, effects=effects)


def counter_arp(pad_notes, bars, patch, volume, name, pattern=(0, 2, 1, 2), octave=2, step=4, pan=0,
                effects=None, bars_range=None):
    """Counter-melody: slow broken chords on chord tones above the lead."""
    ch = chords_from_pad(pad_notes, bars)
    out = []
    for b in range(bars):
        tones = ch.get(b) or [48, 52, 55]
        for i, idx in enumerate(pattern):
            if bars_range and not (bars_range[0] <= b < bars_range[1]):
                continue
            t = tones[idx % len(tones)] + 12 * octave
            n = nt(b, i * step, t, step, volume + (6 if i == 0 else 0) - (4 if i % 2 else 0))
            out.append(n)
    return sf(out, patch, volume, name, pan=pan, effects=effects)


def accents(pad_notes, bars, patch, volume, name, every=4, octave=1, length=8, pan=0, effects=None, offset=0, bars_range=None):
    """Brass / tubular accents on section starts or half bars (root + fifth)."""
    ch = chords_from_pad(pad_notes, bars)
    out = []
    for b in range(bars):
        if (b + offset) % every != 0:
            continue
        if bars_range and not (bars_range[0] <= b < bars_range[1]):
            continue
        tones = ch.get(b) or [48, 52, 55]
        r = tones[0] + 12 * octave
        out.append(nt(b, 0, r, length, volume + 6))
        if len(tones) > 2:
            out.append(nt(b, 0, tones[2] + 12 * octave, length, volume - 8))
    return sf(out, patch, volume, name, pan=pan, effects=effects)


def sf_drums(bars, kick=(0, 8), hat=(4, 12), snare=(), name="Perc", kick_vol=92, hat_vol=52, snare_vol=70):
    """Light percussion through the SoundFont drum kit (bank 128 patch 0 = standard kit)."""
    out = []
    for b in range(bars):
        for s in kick:
            out.append({"bar": b, "step": s, "length": 1, "note": 36, "volume": kick_vol})
    tr = []
    if kick:
        tr.append({"name": name + " Kick", "instrument": "sf2player", "volume": 100,
                   "settings": {"src": SF2, "bank": 128, "patch": 0, "gain": "3"}, "notes": out})
    for nm, key, steps, vol in (("Hat", 42, hat, hat_vol), ("Snare", 38, snare, snare_vol)):
        if not steps:
            continue
        ns = []
        for b in range(bars):
            for s in steps:
                ns.append({"bar": b, "step": s, "length": 1, "note": key, "volume": vol + (6 if s in (0, 8) else 0)})
        tr.append({"name": name + " " + nm, "instrument": "sf2player", "volume": 100,
                   "settings": {"src": SF2, "bank": 128, "patch": 0, "gain": "3"}, "notes": ns})
    return tr


def pick(spec, *names):
    out = {}
    for t in spec["tracks"]:
        if t["name"] in names:
            out[t["name"]] = t
    return out


def kick_tracks(spec):
    return [t for t in spec["tracks"] if t.get("instrument") == "kicker"]


def lower(notes, semis=-12, only=None):
    out = []
    for i, n in enumerate(notes):
        if only is not None and int(n["bar"]) not in only:
            continue
        d = dict(n)
        d["note"] = int(d["note"]) + semis
        out.append(d)
    return out


def upper(notes, semis=12, only=None):
    return lower(notes, semis, only)


def first_half(notes, bars):
    return [dict(n) for n in notes if int(n["bar"]) < bars]


# ------------------------------------------------------------------ songs

def v2_title():
    s = v1.song_title()
    t = pick(s, "Pad", "Harp", "Bass", "Piano")
    pad = t["Pad"]["notes"]
    return {**s, "post_gain_db": 1.2, "description": "Title: piano lead + glock counter-line, choir/strings pad, soft bass, tubular bell accents, 8-bit square answer + light drums, D minor.",
            "tracks": [
                layer_pad(pad, 16, P_CHOIR, 46, "Choir pad"),
                layer_pad(pad, 16, P_STRINGS, 40, "Strings pad", pan=-12),
                sf(vel(upper(t["Harp"]["notes"], 12), 78, 10), P_PIANO, 58, "Piano arp", pan=10, effects=REV),
                sf(vel(lower(t["Bass"]["notes"], 12, range(0, 16)), 94, 8), P_BASS, 70, "Bass"),
                sf(vel(t["Piano"]["notes"], 92, 12), P_PIANO2, 92, "Piano lead", effects=REV),
                sf(vel(lower(t["Piano"]["notes"], -12, range(8, 16)), 70, 8), P_GLOCK, 46, "Glock counter", pan=-14, effects=ECHO),
                accents(pad, 16, P_TUBULAR, 62, "Tubular accents", every=4, octave=2, length=10, effects=REV),
                # Pass 12: 8-bit square second voice + soft percussion (title was pad + piano only).
                counter_arp(pad, 16, P_SQUARE, 42, "Square 8-bit answer", pattern=(0, 2, 1, 2), octave=2, step=4, pan=16, bars_range=(8, 16)),
            ] + sf_drums(16, kick=(0, 8), hat=(2, 6, 10, 14), snare=(4, 12), name="8-bit perc", kick_vol=70, hat_vol=40, snare_vol=52)}


def v2_ruins():
    s = v1.song_ruins()
    t = pick(s, "Pad", "Arp", "Bass", "Piano")
    pad = t["Pad"]["notes"]
    return {**s, "description": "Ruins: piano arpeggio + piano lead, strings/choir pad, round bass, glock counter, brass soft accents, A minor.",
            "tracks": [
                layer_pad(pad, 16, P_STRINGS, 46, "Strings pad", pan=-10),
                layer_pad(pad, 16, P_CHOIR, 34, "Choir pad", pan=10),
                sf(vel(upper(t["Arp"]["notes"], 0), 80, 10), P_PIANO, 62, "Piano arp", pan=8, effects=REV),
                sf(vel(lower(t["Bass"]["notes"], 12, range(0, 16)), 94, 8), P_BASS, 68, "Bass"),
                sf(vel(t["Piano"]["notes"], 94, 12), P_PIANO2, 92, "Piano lead", effects=REV),
                sf(vel(upper(t["Piano"]["notes"], 12, range(8, 16)), 72, 8), P_GLOCK, 44, "Glock counter", pan=-14, effects=ECHO),
                accents(pad, 16, P_BRASS, 48, "Brass accents", every=8, octave=1, length=12, offset=4),
            ]}


def v2_snowdin():
    s = v1.song_snowdin()
    t = pick(s, "Pad", "Piano", "Bass", "Bells")
    pad = t["Pad"]["notes"]
    return {**s, "post_gain_db": -4.5, "description": "Snowdin: glock lead + xylo counter-line, toy piano arpeggio, strings pad, bass, 8-bit square arp + soft snare/hat, F major.",
            "tracks": [
                layer_pad(pad, 16, P_STRINGS, 42, "Strings pad", pan=-10),
                sf(vel(t["Piano"]["notes"], 78, 10), P_PIANO, 56, "Piano arp", pan=10),
                sf(vel(lower(t["Bass"]["notes"], 0, range(0, 16)), 94, 8), P_BASS, 66, "Bass"),
                sf(vel(upper(t["Bells"]["notes"], 12), 92, 12), P_GLOCK, 84, "Glock lead", effects=REV),
                sf(vel(t["Bells"]["notes"], 76, 10), P_XYLO, 56, "Xylo counter", pan=-14),
                accents(pad, 16, P_CHOIR, 44, "Choir pad", every=1, octave=1, length=16),
                # Pass 12: 8-bit square second voice + snare/hat on top of the kick (was dark: 0% hi band).
                counter_arp(pad, 16, P_SQUARE, 46, "Square 8-bit arp", pattern=(0, 1, 2, 1), octave=2, step=4, pan=14),
            ] + sf_drums(16, kick=(), hat=(2, 6, 10, 14), snare=(4, 12), name="8-bit snare", kick_vol=0, hat_vol=22, snare_vol=28) + kick_tracks(s)}


def v2_waterfall():
    s = v1.song_waterfall()
    t = pick(s, "Pad", "Arp", "Bass", "Bells")
    pad = t["Pad"]["notes"]
    return {**s, "description": "Waterfall: glock bells lead, tubular counter-bells, harp arp, choir/strings pad, deep bass, E minor.",
            "tracks": [
                layer_pad(pad, 16, P_CHOIR, 66, "Choir pad", pan=-8),
                layer_pad(pad, 16, P_STRINGS, 58, "Strings pad", pan=10),
                sf(vel(upper(t["Arp"]["notes"], 12), 76, 10), P_GLOCK, 72, "Glock arp", pan=12, effects=ECHO),
                sf(vel(lower(t["Bass"]["notes"], 12, range(0, 16)), 94, 8), P_BASS1, 84, "Bass"),
                sf(vel(upper(t["Bells"]["notes"], 0), 90, 12), P_GLOCK, 100, "Glock lead", pan=-8, effects=ECHO),
                accents(pad, 16, P_TUBULAR, 78, "Tubular counter", every=4, octave=1, length=14, offset=2, effects=REV),
                sf(vel(upper(t["Bells"]["notes"], -12, range(8, 16)), 66, 8), P_PIANO, 66, "Piano soft", pan=14, effects=REV),
            ]}


def v2_hotland():
    s = v1.song_hotland()
    t = pick(s, "Arp", "Bass", "Lead", "Lead2")
    return {**s, "post_gain_db": -3.3, "description": "Hotland / CORE: saw lead + square counter-lead, square arp, driving bass, brass stabs, choir pad, 8-bit square arp + soft snare/hat, C minor.",
            "tracks": [
                sf(vel(upper(t["Arp"]["notes"], 12), 72, 10), P_SQUARE, 46, "Square arp", pan=-10),
                accents([{"bar": b, "step": 0, "note": 48, "length": 16} for b in range(16)] if False else
                        [{"bar": b, "step": 0, "note": 48 + 12 * (b % 4), "length": 16} for b in range(16)],
                        16, P_CHOIR, 40, "Choir pad", every=1, octave=0, length=16, pan=10),
                t["Bass"],
                sf(vel(t["Lead"]["notes"], 96, 10), P_SAW, 78, "Saw lead", pan=6, effects=ECHO),
                sf(vel(t["Lead2"]["notes"], 78, 10), P_SQUARE, 52, "Square counter", pan=-12),
                accents([{"bar": b, "step": 0, "note": 48 + 12 * (b % 4), "length": 8} for b in range(16)],
                        16, P_BRASS, 54, "Brass stabs", every=2, octave=0, length=4, pan=0),
                # Pass 12: 8-bit square arp + snare/hat on top of the kick (hi band was 0%).
                counter_arp([{"bar": b, "step": 0, "note": 48 + 12 * (b % 4), "length": 16} for b in range(16)],
                            16, P_SQUARE, 44, "Square 8-bit arp", pattern=(0, 2, 1, 2), octave=1, step=2, pan=16),
            ] + sf_drums(16, kick=(), hat=(2, 6, 10, 14), snare=(4, 12), name="8-bit snare", kick_vol=0, hat_vol=22, snare_vol=28) + kick_tracks(s)}


def v2_corridor():
    s = v1.song_corridor()
    t = pick(s, "Organ", "Strings", "Bass", "Bells", "Vibe")
    pad = t["Strings"]["notes"]
    return {**s, "description": "Last Corridor: tubular bell lead + glock answers, choir and strings, low bass, brass swells, heartbeat kick, D minor.",
            "tracks": [
                layer_pad(pad, 16, P_CHOIR, 54, "Choir organ"),
                layer_pad(pad, 16, P_STRINGS, 48, "Strings pad", octave=1, pan=-12),
                sf(vel(lower(t["Bass"]["notes"], 12, range(0, 16)), 94, 8), P_BASS1, 72, "Bass"),
                sf(vel(upper(t["Bells"]["notes"], 0), 90, 12), P_TUBULAR, 84, "Tubular lead", pan=-6, effects=REV),
                sf(vel(upper(t["Vibe"]["notes"], 12), 76, 10), P_GLOCK, 56, "Glock answers", pan=12, effects=ECHO),
                accents(pad, 16, P_BRASS, 54, "Brass swells", every=4, octave=1, length=12, offset=2),
            ] + kick_tracks(s)}


def v2_boss_mirror():
    # Phase 1 (150 bpm): drums, acid bass, saw lead, square counter, strings bed, brass hits.
    s = v1.song_boss_mirror()
    t = pick(s, "Arp", "Bass", "Lead", "Lead2")
    bed = [{"bar": b, "step": 0, "note": 50 + 12 * (b % 4), "length": 16} for b in range(16)]
    return {**s, "description": "Boss phase 1 — The Mirror (150 bpm): saw lead + square counter, acid bass, strings bed, brass hits, driving drums, D minor.",
            "tracks": [
                sf(vel(upper(t["Arp"]["notes"], 12), 74, 10), P_SQUARE, 46, "Square arp", pan=-10),
                t["Bass"],
                sf(vel(t["Lead"]["notes"], 98, 10), P_SAW, 82, "Saw lead", pan=6, effects=ECHO),
                sf(vel(t["Lead2"]["notes"], 80, 10), P_SQUARE, 54, "Square counter", pan=-12),
                accents(bed, 16, P_STRINGS, 44, "Strings bed", every=1, octave=0, length=16, pan=12),
                accents(bed, 16, P_BRASS, 58, "Brass hits", every=4, octave=0, length=4),
            ] + kick_tracks(s)}


def v2_boss_interface():
    # Phase 2 (164 bpm): adds choir/strings layers, glock arpeggio, brass stabs, shaker.
    s = v1.song_boss_interface()
    t = pick(s, "Arp", "Bass", "Lead", "Lead2", "Vibe")
    bed = [{"bar": b, "step": 0, "note": 53 + 12 * (b % 4), "length": 16} for b in range(16)]
    return {**s, "description": "Boss phase 2 — The Interface (164 bpm): saw lead + square + glock arp, choir/strings, brass stabs, acid bass, full drums.",
            "tracks": [
                sf(vel(upper(t["Arp"]["notes"], 12), 76, 10), P_SQUARE, 48, "Square arp", pan=-10),
                sf(vel(upper(t["Vibe"]["notes"], 12), 80, 10), P_GLOCK, 54, "Glock arp", pan=12, effects=ECHO),
                t["Bass"],
                sf(vel(t["Lead"]["notes"], 100, 10), P_SAW, 84, "Saw lead", pan=6, effects=ECHO),
                sf(vel(t["Lead2"]["notes"], 84, 10), P_SQUARE, 58, "Square counter", pan=-12),
                accents(bed, 16, P_STRINGS, 50, "Strings pad", every=1, octave=0, length=16),
                accents(bed, 16, P_CHOIR, 44, "Choir pad", every=1, octave=1, length=16, pan=-8),
                accents(bed, 16, P_BRASS, 62, "Brass stabs", every=2, octave=0, length=4),
            ] + kick_tracks(s)}


def v2_boss_save():
    # Phase 3 (178 bpm): everything at once + tubular bells, densest drums.
    s = v1.song_boss_save()
    t = pick(s, "Pad", "Bass", "Lead", "Lead2", "Bells")
    pad = t["Pad"]["notes"]
    return {**s, "description": "Boss phase 3 — The Save (178 bpm): saw lead + mega counter + glock bells + tubular accents, choir/strings/brass, 16th acid bass, full drums.",
            "tracks": [
                layer_pad(pad, 16, P_STRINGS, 52, "Strings pad", pan=-10),
                layer_pad(pad, 16, P_CHOIR, 48, "Choir pad", pan=10),
                t["Bass"],
                sf(vel(t["Lead"]["notes"], 102, 10), P_SAW, 86, "Saw lead", pan=6, effects=ECHO),
                sf(vel(lower(t["Lead2"]["notes"], 0), 86, 10), P_SQUARE, 58, "Square counter", pan=-12),
                sf(vel(upper(t["Bells"]["notes"], 12), 84, 10), P_GLOCK, 56, "Glock bells", pan=14, effects=ECHO),
                accents(pad, 16, P_TUBULAR, 64, "Tubular accents", every=4, octave=2, length=8, effects=REV),
                accents(pad, 16, P_BRASS, 66, "Brass stabs", every=2, octave=0, length=4),
            ] + kick_tracks(s)}


def v2_ending():
    s = v1.song_ending()
    t = pick(s, "Strings", "Harp", "Bass", "Piano", "Bells")
    pad = t["Strings"]["notes"]
    return {**s, "description": "Ending: warm piano lead + glock/choir halo, harp arp, strings pad, round bass, F major.",
            "tracks": [
                layer_pad(pad, 16, P_STRINGS, 52, "Strings pad", pan=-10),
                sf(vel(upper(t["Harp"]["notes"], 12), 78, 10), P_PIANO, 58, "Harp arp", pan=10, effects=REV),
                sf(vel(lower(t["Bass"]["notes"], 12, range(0, 16)), 94, 8), P_BASS, 68, "Bass"),
                sf(vel(t["Piano"]["notes"], 94, 12), P_PIANO2, 92, "Piano lead", effects=REV),
                sf(vel(t["Bells"]["notes"], 80, 10), P_GLOCK, 54, "Glock halo", pan=14, effects=ECHO),
                accents(pad, 16, P_CHOIR, 46, "Choir pad", every=1, octave=1, length=16),
            ]}


def v2_gameover():
    s = v1.song_gameover()
    t = pick(s, "Pad", "Bass", "Vibes", "Bells")
    pad = t["Pad"]["notes"]
    return {**s, "description": "Game Over: low choir + strings, hollow tubular bell melody, glock echo, slow bass, D minor.",
            "tracks": [
                layer_pad(pad, 8, P_CHOIR, 54, "Choir pad", pan=-8),
                layer_pad(pad, 8, P_STRINGS, 44, "Strings pad", pan=10),
                sf(vel(lower(t["Bass"]["notes"], 12, range(0, 8)), 92, 8), P_BASS1, 70, "Bass"),
                sf(vel(upper(t["Vibes"]["notes"], 0), 88, 10), P_TUBULAR, 82, "Tubular lead", effects=REV),
                sf(vel(upper(t["Vibes"]["notes"], 12), 70, 8), P_GLOCK, 48, "Glock echo", pan=14, effects=ECHO),
            ]}


SONGS = {
    "title": v2_title, "ruins": v2_ruins, "snowdin": v2_snowdin, "waterfall": v2_waterfall,
    "hotland": v2_hotland, "corridor": v2_corridor, "boss_mirror": v2_boss_mirror,
    "boss_interface": v2_boss_interface, "boss_save": v2_boss_save, "ending": v2_ending,
    "gameover": v2_gameover,
}

TRIM = {"sf2player": 0.72, "malletsstk": 0.62, "organic": 0.32, "tripleoscillator": 0.5,
        "lb302": 0.45, "nes": 0.62, "kicker": 0.85}


def render_song(c, name, spec):
    project = "ut2_" + name
    tracks = spec["tracks"]
    base = "/Applications/LMMS.app/Contents/share/lmms/presets/"
    for t in tracks:
        pr = t.get("preset")
        inst = str(t.get("instrument", "")).lower()
        if pr and inst in ("lb302", "kicker") and not str(pr).startswith("/"):
            sub = "LB302" if inst == "lb302" else "Kicker"
            cand = base + sub + "/" + str(pr) + ".xpf"
            if os.path.exists(cand):
                t["preset"] = cand
        t["volume"] = max(1, int(round(float(t.get("volume", 100)) * TRIM.get(inst, 0.7))))
        t.setdefault("pattern_bars", spec["bars"])
        for n in t["notes"]:
            for k in ("bar", "step", "length", "volume", "note"):
                n[k] = int(n[k])
    args = {"name": project, "bpm": spec["bpm"], "master_volume": int(round(spec["master"] * 0.9)),
            "notes": spec["description"], "tracks": tracks, "overwrite": True}
    r = c.call("lmms_create_project", args)
    if r["isError"]:
        print(name, "CREATE FAILED:", r["text"][:500])
        return False
    os.makedirs(v1.OUT_DIR, exist_ok=True)
    raw = os.path.join(v1.OUT_DIR, name + "_raw.wav")
    out = os.path.join(v1.OUT_DIR, name + ".ogg")
    for f in (raw, out):
        if os.path.exists(f):
            os.remove(f)
    rr = c.call("lmms_render", {"project": project, "output": raw, "format": "wav", "loop": True})
    if rr["isError"]:
        print(name, "RENDER FAILED:", rr["text"][:500])
        return False
    if not os.path.exists(raw):
        print(name, "no output file", rr["text"][:300])
        return False
    import soundfile as sfio
    data, sr = sfio.read(raw, dtype="float32", always_2d=True)
    # Loudness levelling: quiet mixes (sparse pads, bells) get a gentle tanh soft-clip
    # drive so every theme sits near -19 dB RMS; loud themes stay untouched.
    rms0 = float(np.sqrt((data.astype(np.float64) ** 2).mean()))
    target = 0.112
    if 1e-5 < rms0 < target:
        k = min(3.2, target / rms0)
        data = (np.tanh(data * k) / np.tanh(k)).astype("float32")
    peak0 = float(abs(data).max())
    if peak0 > 0.0:
        data *= 0.62 / peak0
    # Pass 13: per-song post gain (dB) after peak levelling so the rebuilt themes
    # sit at the same loudness as the other story themes (peak kept below 0.9).
    pg = float(spec.get("post_gain_db", 0.0))
    if abs(pg) > 0.01:
        data *= 10.0 ** (pg / 20.0)
        pk = float(abs(data).max())
        if pk > 0.9:
            data *= 0.9 / pk
    n = int(sr * 0.004)
    data[:n] *= np.linspace(0.0, 1.0, n, dtype="float32")[:, None]
    sfio.write(out, data, sr, format="OGG", subtype="VORBIS", compression_level=0.6)
    stats = v1.analyze(out)
    print("== %s == %s  (%s)" % (name, stats, spec["description"][:80]))
    shutil.copy(out, os.path.join(v1.DEST, name + ".ogg"))
    return True


def main():
    names = sys.argv[1:] or list(SONGS.keys())
    c = Client()
    ok = []
    try:
        for name in names:
            if render_song(c, name, SONGS[name]()):
                ok.append(name)
    finally:
        c.close()
    print("RENDERED:", ok)


if __name__ == "__main__":
    main()
