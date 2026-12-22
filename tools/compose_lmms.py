#!/usr/bin/env python3
"""Compose the UNDERTALE: OVERWRITE soundtrack with LMMS through its MCP server
(lmms_create_project + lmms_render), then copy the .ogg files into the Godot project.

Usage: python3 /tmp/compose_lmms.py [song ...]   (no args = all songs)
"""
import json
import os
import re
import shutil
import subprocess
import sys
import numpy as np

FFMPEG = "/opt/homebrew/bin/ffmpeg"

sys.path.insert(0, "/tmp")
from lmms_client import Client

ROOT = "/Volumes/DISQUE/Undertale After/UndertaleAfter"
OUT_DIR = "/tmp/lmms_render"
DEST = os.path.join(ROOT, "assets", "audio")

NOTE_IDX = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(name):
    """'C4' -> 60, 'F#3' -> 54, 'Bb4' -> 70."""
    if isinstance(name, int):
        return name
    m = re.match(r"^([A-G])([#b]?)(-?\d)$", name)
    if not m:
        raise ValueError(name)
    v = NOTE_IDX[m.group(1)] + (1 if m.group(2) == "#" else -1 if m.group(2) == "b" else 0)
    return 12 * (int(m.group(3)) + 1) + v


def nt(bar, step, note, length=1, vol=100):
    return {"bar": bar, "step": step, "length": length, "note": midi(note), "volume": vol}


def mel(notes):
    """[(bar, step, 'A4', len), ...] -> note dicts."""
    return [nt(b, s, n, l) for (b, s, n, l) in notes]


def prog_interp(root, quality):
    tones = {"m": [0, 3, 7], "M": [0, 4, 7], "7": [0, 4, 7, 10], "m7": [0, 3, 7, 10], "sus": [0, 5, 7]}[quality]
    r = midi(root)
    return [r + t for t in tones]


def t_pad(prog, instrument, preset, volume=55, octave=1, bars=None, name="Pad"):
    tones = prog_interp(*prog[0])
    _ = tones
    notes = []
    for bar, (root, q) in enumerate(prog):
        for t in prog_interp(root, q):
            notes.append(nt(bar, 0, t + 12 * octave, 16, 70))
    return {"name": name, "instrument": instrument, "preset": preset, "volume": volume, "notes": notes}


def t_arp(prog, instrument, preset, volume=70, octave=1, pattern=(0, 1, 2, 1, 0, 1, 2, 1), step_len=2, name="Arp", vol=82):
    notes = []
    for bar, (root, q) in enumerate(prog):
        tones = prog_interp(root, q)
        for i, idx in enumerate(pattern):
            if idx >= len(tones):
                idx = idx % len(tones)
            notes.append(nt(bar, i * step_len, tones[idx] + 12 * octave, step_len, vol))
    return {"name": name, "instrument": instrument, "preset": preset, "volume": volume, "notes": notes}


LB_BASE = "/Applications/LMMS.app/Contents/share/lmms/presets/LB302/"


def t_bass(prog, style="long", instrument="lb302", preset="GoodOldTimes", volume=80, octave=2, name="Bass"):
    if instrument == "lb302" and not str(preset).startswith("/"):
        preset = LB_BASE + preset + ".xpf"
    notes = []
    for bar, (root, q) in enumerate(prog):
        r = midi(root) + 12 * (octave - 2)
        fifth = r + 7
        if style == "long":
            notes += [nt(bar, 0, r, 6, 100), nt(bar, 8, r, 4, 90), nt(bar, 12, r + 12 if q == "m" else r + 7, 3, 80)]
        elif style == "half":
            notes += [nt(bar, 0, r, 8, 95), nt(bar, 8, r, 8, 90)]
        elif style == "drive":
            for i in range(8):
                notes.append(nt(bar, i * 2, r if i % 4 != 3 else fifth, 2, 100 if i % 2 == 0 else 85))
        elif style == "drive16":
            for i in range(16):
                notes.append(nt(bar, i, r if i % 4 != 3 else fifth, 1, 100 if i % 4 == 0 else 82))
        elif style == "pulse":
            for i in range(4):
                notes.append(nt(bar, i * 4, r, 3, 95))
                notes.append(nt(bar, i * 4 + 3, r, 1, 75))
        elif style == "waltz":
            notes += [nt(bar, 0, r, 4, 95), nt(bar, 4, fifth, 4, 80), nt(bar, 8, r, 4, 90), nt(bar, 12, fifth, 4, 80)]
    return {"name": name, "instrument": instrument, "preset": preset, "volume": volume, "notes": notes}


def t_drums(bars, kick=(), hat=(), snare=(), shaker=(), rim=(), kick_vol=105, hat_vol=52, snare_vol=70, shaker_vol=40, name="Drums"):
    notes = []
    for bar in range(bars):
        for s in kick:
            notes.append({"bar": bar, "step": s, "length": 1, "note": 60, "volume": kick_vol})
    tracks = []
    if kick:
        tracks.append({"name": "Kick", "instrument": "kicker", "preset": "KickPower", "volume": 100, "notes": notes})
    for nm, preset, steps, vol in (("Hat", "HihatClosed", hat, hat_vol), ("Snare", "SnareLong", snare, snare_vol),
                                   ("Shaker", "Shaker", shaker, shaker_vol), ("Rim", "TR909-RimShot", rim, 55)):
        if not steps:
            continue
        ns = []
        for bar in range(bars):
            for s in steps:
                ns.append({"bar": bar, "step": s, "length": 1, "note": 60, "volume": vol + (8 if s in (0, 8) else 0)})
        tracks.append({"name": nm, "instrument": "kicker", "preset": preset, "volume": 100, "notes": ns})
    return tracks


def t_mel(notes, instrument, preset, volume=85, effects=None, name="Lead", pan=0):
    out = notes if (len(notes) > 0 and isinstance(notes[0], dict)) else mel(notes)
    d = {"name": name, "instrument": instrument, "preset": preset, "volume": volume, "notes": out, "pan": pan}
    if effects:
        d["effects"] = effects
    return d


REV = [{"type": "reverbsc", "wet": 0.28}]
ECHO = [{"type": "delay", "wet": 0.22, "params": {"feedback": 0.35, "delayTime": 0.32}}]

# ------------------------------------------------------------------ songs

def song_title():
    prog = [("D3", "m"), ("Bb2", "M"), ("F3", "M"), ("C3", "M"), ("D3", "m"), ("G2", "m"), ("Bb2", "M"), ("A2", "M")] * 2
    melody = mel([
        (0, 0, "D5", 4), (0, 4, "F5", 4), (0, 8, "E5", 2), (0, 10, "D5", 2), (0, 12, "A4", 4),
        (1, 0, "Bb4", 4), (1, 4, "D5", 4), (1, 8, "F5", 4), (1, 12, "E5", 4),
        (2, 0, "C5", 4), (2, 4, "E5", 4), (2, 8, "G5", 4), (2, 12, "F5", 4),
        (3, 0, "E5", 8), (3, 8, "C5", 4), (3, 12, "D5", 4),
        (4, 0, "D5", 6), (4, 6, "A4", 2), (4, 8, "D5", 4), (4, 12, "F5", 4),
        (5, 0, "G5", 4), (5, 4, "F5", 4), (5, 8, "D5", 4), (5, 12, "Bb4", 4),
        (6, 0, "D5", 4), (6, 4, "F5", 4), (6, 8, "Bb5", 4), (6, 12, "A5", 4),
        (7, 0, "A5", 4), (7, 4, "G5", 4), (7, 8, "E5", 4), (7, 12, "C#5", 4),
        (8, 0, "D5", 4), (8, 4, "F5", 4), (8, 8, "E5", 2), (8, 10, "D5", 2), (8, 12, "A4", 4),
        (9, 0, "Bb4", 4), (9, 4, "D5", 4), (9, 8, "F5", 4), (9, 12, "E5", 4),
        (10, 0, "C5", 4), (10, 4, "E5", 4), (10, 8, "G5", 4), (10, 12, "F5", 4),
        (11, 0, "E5", 8), (11, 8, "C5", 4), (11, 12, "D5", 4),
        (12, 0, "F5", 4), (12, 4, "E5", 4), (12, 8, "D5", 4), (12, 12, "A4", 4),
        (13, 0, "Bb4", 8), (13, 8, "D5", 4), (13, 12, "G5", 4),
        (14, 0, "F5", 4), (14, 4, "D5", 4), (14, 8, "Bb4", 4), (14, 12, "D5", 4),
        (15, 0, "E5", 8), (15, 8, "C#5", 4), (15, 12, "A4", 4),
    ])
    return {
        "name": "title", "bpm": 82, "bars": 16, "master": 95,
        "description": "Title screen: slow electric piano over a cold pad, D minor, 16 bars loop.",
        "tracks": [
            t_pad(prog, "BitInvader", "soft_pad", 48, 1, name="Pad"),
            t_arp(prog, "OpulenZ", "Harp", 46, 1, (0, 1, 2, 3, 2, 1, 2, 1), 2, "Harp"),
            t_bass(prog, "half", "LB302", "GoodOldTimes", 62, 2, "Bass"),
            t_mel(melody, "OpulenZ", "Epiano", 92, REV, "Piano"),
        ],
    }


def song_ruins():
    prog = [("A2", "m"), ("F2", "M"), ("C3", "M"), ("G2", "M"), ("A2", "m"), ("F2", "M"), ("D3", "m"), ("E2", "M")] * 2
    melody = mel([
        (0, 0, "A4", 4), (0, 4, "C5", 4), (0, 8, "E5", 4), (0, 12, "D5", 2), (0, 14, "C5", 2),
        (1, 0, "B4", 6), (1, 6, "C5", 2), (1, 8, "A4", 8),
        (2, 0, "F4", 4), (2, 4, "A4", 4), (2, 8, "C5", 4), (2, 12, "B4", 2), (2, 14, "A4", 2),
        (3, 0, "G4", 6), (3, 6, "A4", 2), (3, 8, "B4", 4), (3, 12, "D5", 4),
        (4, 0, "E5", 4), (4, 4, "A5", 4), (4, 8, "G5", 2), (4, 10, "E5", 2), (4, 12, "C5", 4),
        (5, 0, "D5", 4), (5, 4, "C5", 4), (5, 8, "A4", 8),
        (6, 0, "F4", 4), (6, 4, "A4", 4), (6, 8, "D5", 4), (6, 12, "C5", 2), (6, 14, "A4", 2),
        (7, 0, "B4", 8), (7, 8, "G#4", 4), (7, 12, "B4", 4),
        (8, 0, "A4", 4), (8, 4, "C5", 4), (8, 8, "E5", 4), (8, 12, "D5", 2), (8, 14, "C5", 2),
        (9, 0, "B4", 6), (9, 6, "C5", 2), (9, 8, "A4", 8),
        (10, 0, "F4", 4), (10, 4, "A4", 4), (10, 8, "C5", 4), (10, 12, "B4", 2), (10, 14, "A4", 2),
        (11, 0, "G4", 6), (11, 6, "A4", 2), (11, 8, "B4", 4), (11, 12, "D5", 4),
        (12, 0, "E5", 4), (12, 4, "C5", 4), (12, 8, "A4", 4), (12, 12, "E4", 4),
        (13, 0, "F4", 4), (13, 4, "A4", 4), (13, 8, "C5", 8),
        (14, 0, "D5", 4), (14, 4, "F5", 4), (14, 8, "A5", 4), (14, 12, "F5", 4),
        (15, 0, "E5", 8), (15, 8, "B4", 4), (15, 12, "G#4", 4),
    ])
    return {
        "name": "ruins", "bpm": 98, "bars": 16, "master": 95,
        "description": "Ruins: gentle piano arpeggio, warm bass and a lonely melody, A minor, 16 bars loop.",
        "tracks": [
            t_pad(prog, "BitInvader", "soft_pad", 42, 1, name="Pad"),
            t_arp(prog, "OpulenZ", "Harp", 64, 1, (0, 1, 2, 1, 0, 1, 2, 1), 2, "Arp"),
            t_bass(prog, "long", "LB302", "GoodOldTimes", 66, 2, "Bass"),
            t_mel(melody, "OpulenZ", "Epiano", 90, REV, "Piano"),
        ],
    }


def song_snowdin():
    prog = [("F2", "M"), ("C3", "M"), ("D3", "m"), ("Bb2", "M")] * 4
    melody = mel([
        (0, 0, "A5", 2), (0, 2, "C6", 2), (0, 4, "A5", 2), (0, 6, "F5", 2), (0, 8, "G5", 2), (0, 10, "A5", 2), (0, 12, "C6", 4),
        (1, 0, "D6", 2), (1, 2, "C6", 2), (1, 4, "A5", 2), (1, 6, "G5", 2), (1, 8, "F5", 4), (1, 12, "C5", 4),
        (2, 0, "G5", 2), (2, 2, "B5", 2), (2, 4, "D6", 2), (2, 6, "B5", 2), (2, 8, "A5", 2), (2, 10, "G5", 2), (2, 12, "D5", 4),
        (3, 0, "F5", 2), (3, 2, "A5", 2), (3, 4, "C6", 2), (3, 6, "A5", 2), (3, 8, "G5", 4), (3, 12, "C5", 4),
        (4, 0, "A5", 2), (4, 2, "C6", 2), (4, 4, "A5", 2), (4, 6, "F5", 2), (4, 8, "G5", 2), (4, 10, "A5", 2), (4, 12, "C6", 4),
        (5, 0, "D6", 2), (5, 2, "C6", 2), (5, 4, "A5", 2), (5, 6, "G5", 2), (5, 8, "A5", 4), (5, 12, "F5", 4),
        (6, 0, "D6", 2), (6, 2, "B5", 2), (6, 4, "G5", 2), (6, 6, "A5", 2), (6, 8, "B5", 2), (6, 10, "D6", 2), (6, 12, "G6", 4),
        (7, 0, "C6", 2), (7, 2, "A5", 2), (7, 4, "G5", 4), (7, 8, "E5", 4), (7, 12, "C5", 4),
    ])
    full = melody + [dict(n, bar=n["bar"] + 8) for n in melody]
    tracks = [
        t_pad(prog, "BitInvader", "soft_pad", 34, 1, name="Pad"),
        t_arp(prog, "BitInvader", "toy_piano", 58, 1, (0, 2, 1, 2, 0, 2, 1, 2), 2, "Piano"),
        t_bass(prog, "waltz", "LB302", "GoodOldTimes", 76, 2, "Bass"),
        t_mel(full, "OpulenZ", "Bells", 86, ECHO, "Bells", 10),
    ]
    tracks += t_drums(16, kick=[0, 8], hat=[2, 6, 10, 14], snare=[4, 12], shaker=[1, 3, 5, 7, 9, 11, 13, 15])
    return {"name": "snowdin", "bpm": 122, "bars": 16, "master": 95,
            "description": "Snowdin: bouncing bells, toy-piano arps, light kick/snare/shaker, F major, 16 bars loop.",
            "tracks": tracks}


def song_waterfall():
    prog = [("E2", "m"), ("C3", "M"), ("G2", "M"), ("D3", "M"), ("E2", "m"), ("C3", "M"), ("A2", "m"), ("B2", "M")] * 2
    melody = mel([
        (0, 0, "E5", 4), (0, 4, "G5", 4), (0, 8, "B5", 4), (0, 12, "A5", 4),
        (1, 0, "G5", 6), (1, 6, "F#5", 2), (1, 8, "E5", 8),
        (2, 0, "C5", 4), (2, 4, "E5", 4), (2, 8, "G5", 4), (2, 12, "F#5", 4),
        (3, 0, "D5", 6), (3, 6, "E5", 2), (3, 8, "F#5", 4), (3, 12, "B4", 4),
        (4, 0, "E5", 4), (4, 4, "G5", 4), (4, 8, "B5", 4), (4, 12, "C6", 4),
        (5, 0, "B5", 6), (5, 6, "G5", 2), (5, 8, "E5", 8),
        (6, 0, "A5", 4), (6, 4, "E5", 4), (6, 8, "C5", 4), (6, 12, "E5", 4),
        (7, 0, "D#5", 8), (7, 8, "F#5", 4), (7, 12, "B4", 4),
    ])
    full = melody + [dict(n, bar=n["bar"] + 8) for n in melody]
    return {
        "name": "waterfall", "bpm": 92, "bars": 16, "master": 95,
        "description": "Waterfall: shimmering bells and arpeggio over a deep pad, E minor, 16 bars loop.",
        "tracks": [
            t_pad(prog, "OpulenZ", "Halo_pad", 44, 1, name="Pad"),
            t_arp(prog, "BitInvader", "bell", 50, 2, (0, 1, 2, 1, 2, 1, 0, 1), 2, "Arp"),
            t_bass(prog, "half", "LB302", "GoodOldTimes", 70, 2, "Bass"),
            t_mel(full, "OpulenZ", "Bells", 84, ECHO, "Bells", -8),
        ],
    }


def song_hotland():
    prog = [("C3", "m"), ("Ab2", "M"), ("Eb3", "M"), ("Bb2", "M"), ("C3", "m"), ("Ab2", "M"), ("F2", "m"), ("G2", "M")] * 2
    melody = mel([
        (0, 0, "G4", 2), (0, 2, "G4", 2), (0, 4, "C5", 2), (0, 6, "G4", 2), (0, 8, "Eb5", 4), (0, 12, "D5", 4),
        (1, 0, "C5", 2), (1, 2, "C5", 2), (1, 4, "G4", 2), (1, 6, "Bb4", 2), (1, 8, "Ab4", 4), (1, 12, "G4", 4),
        (2, 0, "Bb4", 2), (2, 2, "Bb4", 2), (2, 4, "Eb5", 2), (2, 6, "Bb4", 2), (2, 8, "G5", 4), (2, 12, "F5", 4),
        (3, 0, "Eb5", 2), (3, 2, "D5", 2), (3, 4, "C5", 2), (3, 6, "Bb4", 2), (3, 8, "C5", 4), (3, 12, "G4", 4),
        (4, 0, "G4", 2), (4, 2, "C5", 2), (4, 4, "Eb5", 2), (4, 6, "G5", 2), (4, 8, "F5", 2), (4, 10, "Eb5", 2), (4, 12, "D5", 4),
        (5, 0, "C5", 2), (5, 2, "Ab4", 2), (5, 4, "C5", 2), (5, 6, "Eb5", 2), (5, 8, "C5", 4), (5, 12, "Ab4", 4),
        (6, 0, "F4", 2), (6, 2, "Ab4", 2), (6, 4, "C5", 2), (6, 6, "F5", 2), (6, 8, "Eb5", 2), (6, 10, "D5", 2), (6, 12, "C5", 4),
        (7, 0, "D5", 2), (7, 2, "B4", 2), (7, 4, "G4", 2), (7, 6, "B4", 2), (7, 8, "D5", 8),
    ])
    full = melody + [dict(n, bar=n["bar"] + 8) for n in melody]
    tracks = [
        t_arp(prog, "OpulenZ", "Square", 44, 1, (0, 1, 2, 1, 0, 1, 2, 1), 2, "Arp"),
        t_bass(prog, "drive", "LB302", "GoodOldTimes", 82, 2, "Bass"),
        t_mel(full, "OpulenZ", "Square", 80, ECHO, "Lead", 12),
        t_mel([dict(d, note=d["note"] - 12) for d in full], "Nescaline", "Detune_lead", 46, None, "Lead2", -12),
    ]
    tracks += t_drums(16, kick=[0, 4, 8, 12], hat=[2, 6, 10, 14], snare=[4, 12])
    return {"name": "hotland", "bpm": 132, "bars": 16, "master": 95,
            "description": "Hotland / CORE: square lead, driving synth bass and light drums, C minor, 16 bars loop.",
            "tracks": tracks}


def song_corridor():
    prog = [("D2", "m"), ("Bb2", "M"), ("G2", "m"), ("A2", "M"), ("D2", "m"), ("Bb2", "M"), ("G2", "m"), ("A2", "M")] * 2
    melody = mel([
        (0, 0, "D5", 8), (0, 8, "F5", 4), (0, 12, "E5", 4),
        (1, 0, "D5", 8), (1, 8, "C5", 4), (1, 12, "D5", 4),
        (2, 0, "Bb4", 8), (2, 8, "D5", 4), (2, 12, "E5", 4),
        (3, 0, "A4", 12), (3, 12, "C#5", 4),
        (4, 0, "D5", 8), (4, 8, "F5", 4), (4, 12, "G5", 4),
        (5, 0, "F5", 8), (5, 8, "D5", 4), (5, 12, "Bb4", 4),
        (6, 0, "G5", 8), (6, 8, "F5", 4), (6, 12, "D5", 4),
        (7, 0, "E5", 12), (7, 12, "C#5", 4),
    ])
    full = melody + [dict(n, bar=n["bar"] + 8) for n in melody]
    tracks = [
        t_pad(prog, "OpulenZ", "Organ_leslie", 58, 1, name="Organ"),
        t_pad(prog, "OpulenZ", "Pad", 46, 2, name="Strings"),
        t_bass(prog, "half", "LB302", "GoodOldTimes", 78, 2, "Bass"),
        t_mel(full, "OpulenZ", "Bells", 66, REV, "Bells", -10),
        t_mel(melody, "OpulenZ", "Vibraphone", 50, REV, "Vibe", 10),
    ]
    tracks += t_drums(16, kick=[0, 8], rim=[4, 12], kick_vol=80, hat=[])
    return {"name": "corridor", "bpm": 94, "bars": 16, "master": 95,
            "description": "Last Corridor: slow organ and strings over a heartbeat kick, sparse bells, D minor, 16 bars loop.",
            "tracks": tracks}


def _boss_lead():
    m = mel([
        (0, 0, "D5", 2), (0, 2, "D5", 2), (0, 4, "F5", 2), (0, 6, "E5", 2), (0, 8, "D5", 2), (0, 10, "A4", 2), (0, 12, "D5", 4),
        (1, 0, "D5", 2), (1, 2, "D5", 2), (1, 4, "F5", 2), (1, 6, "G5", 2), (1, 8, "A5", 4), (1, 12, "G5", 2), (1, 14, "F5", 2),
        (2, 0, "Bb4", 2), (2, 2, "Bb4", 2), (2, 4, "D5", 2), (2, 6, "C5", 2), (2, 8, "Bb4", 2), (2, 10, "F5", 2), (2, 12, "D5", 4),
        (3, 0, "C5", 2), (3, 2, "E5", 2), (3, 4, "G5", 2), (3, 6, "E5", 2), (3, 8, "A5", 2), (3, 10, "G5", 2), (3, 12, "E5", 4),
        (4, 0, "D5", 2), (4, 2, "D5", 2), (4, 4, "F5", 2), (4, 6, "E5", 2), (4, 8, "D5", 2), (4, 10, "A4", 2), (4, 12, "D5", 4),
        (5, 0, "F5", 2), (5, 2, "F5", 2), (5, 4, "A5", 2), (5, 6, "G5", 2), (5, 8, "F5", 4), (5, 12, "C5", 4),
        (6, 0, "G5", 2), (6, 2, "G5", 2), (6, 4, "Bb5", 2), (6, 6, "A5", 2), (6, 8, "G5", 2), (6, 10, "D5", 2), (6, 12, "Bb4", 4),
        (7, 0, "A4", 2), (7, 2, "C#5", 2), (7, 4, "E5", 2), (7, 6, "A5", 2), (7, 8, "G5", 2), (7, 10, "F5", 2), (7, 12, "E5", 2), (7, 14, "C#5", 2),
    ])
    return m + [dict(n, bar=n["bar"] + 8, note=n["note"] + 12) for n in m]


def song_boss_mirror():
    prog = [("D2", "m"), ("D2", "m"), ("Bb2", "M"), ("C3", "M"), ("D2", "m"), ("F2", "M"), ("G2", "m"), ("A2", "M")] * 2
    lead = _boss_lead()
    return {
        "name": "boss_mirror", "bpm": 150, "bars": 16, "master": 100,
        "description": "Boss phase 1 — The Mirror: driving bass, staccato square lead, urgent drums, D minor, 16 bars loop.",
        "tracks": [
            t_arp(prog, "OpulenZ", "Square", 40, 1, (0, 1, 2, 1, 0, 1, 2, 1), 2, "Arp"),
            t_bass(prog, "drive", "LB302", "AcidLead", 84, 2, "Bass"),
            t_mel(lead, "OpulenZ", "Square", 82, ECHO, "Lead", 8),
            t_mel([dict(d, note=d["note"] - 12) for d in lead[:32]], "Nescaline", "Detune_lead", 42, None, "Lead2", -14),
        ] + t_drums(16, kick=[0, 4, 8, 12], hat=[1, 3, 5, 7, 9, 11, 13, 15], snare=[4, 12]),
    }


def song_boss_interface():
    prog = [("D2", "m"), ("D2", "m"), ("Bb2", "M"), ("C3", "M"), ("D2", "m"), ("F2", "M"), ("G2", "m"), ("A2", "M")] * 2
    lead = _boss_lead()
    arp = []
    for bar, (root, q) in enumerate(prog):
        tones = prog_interp(root, q)
        for i in range(16):
            step_note = tones[i % 3] + 24 + (12 if (bar >= 8 and i % 8 >= 4) else 0)
            arp.append(nt(bar, i, step_note, 1, 76 if i % 4 == 0 else 60))
    return {
        "name": "boss_interface", "bpm": 164, "bars": 16, "master": 100,
        "description": "Boss phase 2 — Interface Theft: faster, 16th-note arpeggio, doubled lead, dense drums, D minor, 16 bars loop.",
        "tracks": [
            {"name": "Arp", "instrument": "OpulenZ", "preset": "Square", "volume": 46, "notes": arp},
            t_bass(prog, "drive16", "LB302", "AcidLead", 86, 2, "Bass"),
            t_mel(lead, "OpulenZ", "Square", 84, ECHO, "Lead", 8),
            t_mel(lead, "Nescaline", "Detune_lead", 54, None, "Lead2", -16),
            t_mel([dict(d, note=d["note"] + 12) for d in lead[32:]], "OpulenZ", "Vibraphone", 44, REV, "Vibe", 16),
        ] + t_drums(16, kick=[0, 4, 8, 12], hat=[0, 2, 4, 6, 8, 10, 12, 14], snare=[4, 12], shaker=[1, 3, 5, 7, 9, 11, 13, 15]),
    }


def song_boss_save():
    prog = [("C2", "m"), ("C2", "m"), ("Ab2", "M"), ("Bb2", "M")] * 4
    riff = mel([
        (0, 0, "C5", 1), (0, 1, "Eb5", 1), (0, 2, "G5", 1), (0, 3, "C6", 1), (0, 4, "G5", 1), (0, 5, "Eb5", 1), (0, 6, "C5", 2),
        (0, 8, "C5", 1), (0, 9, "Eb5", 1), (0, 10, "G5", 1), (0, 11, "Bb5", 1), (0, 12, "G5", 1), (0, 13, "Eb5", 1), (0, 14, "D5", 2),
        (1, 0, "C5", 1), (1, 1, "Eb5", 1), (1, 2, "G5", 1), (1, 3, "C6", 1), (1, 4, "Eb6", 2), (1, 6, "D6", 2),
        (1, 8, "C6", 1), (1, 9, "Bb5", 1), (1, 10, "G5", 1), (1, 11, "F5", 1), (1, 12, "Eb5", 2), (1, 14, "D5", 2),
        (2, 0, "Ab4", 1), (2, 1, "C5", 1), (2, 2, "Eb5", 1), (2, 3, "Ab5", 1), (2, 4, "G5", 1), (2, 5, "Eb5", 1), (2, 6, "C5", 2),
        (2, 8, "Ab4", 1), (2, 9, "C5", 1), (2, 10, "Eb5", 1), (2, 11, "G5", 1), (2, 12, "F5", 2), (2, 14, "Eb5", 2),
        (3, 0, "Bb4", 1), (3, 1, "D5", 1), (3, 2, "F5", 1), (3, 3, "Bb5", 1), (3, 4, "A5", 1), (3, 5, "F5", 1), (3, 6, "D5", 2),
        (3, 8, "Bb4", 1), (3, 9, "D5", 1), (3, 10, "F5", 1), (3, 11, "A5", 1), (3, 12, "G5", 2), (3, 14, "F5", 2),
    ])
    full = []
    for k in range(4):
        for d in riff:
            full.append(nt(d["bar"] + k * 4, d["step"], d["note"] + (12 if k == 3 else 0), d["length"]))
    return {
        "name": "boss_save", "bpm": 178, "bars": 16, "master": 102,
        "description": "Boss phase 3 — SAVE/RESET war: fastest tempo, 16th riff, heavy kick and a bell layer gone wild, C minor, 16 bars loop.",
        "tracks": [
            t_pad(prog, "OpulenZ", "Pad", 42, 2, name="Pad"),
            t_bass(prog, "drive16", "LB302", "AcidLead", 88, 2, "Bass"),
            t_mel(full, "OpulenZ", "Square", 82, ECHO, "Lead", 6),
            t_mel(full, "Nescaline", "Mega_weapon", 46, None, "Lead2", -16),
            t_mel([dict(d, note=d["note"] + 12) for d in full[16:]], "OpulenZ", "Bells", 50, REV, "Bells", 16),
        ] + t_drums(16, kick=[0, 2, 4, 6, 8, 10, 12, 14], hat=[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
                    snare=[4, 12], shaker=[1, 3, 5, 7, 9, 11, 13, 15], kick_vol=110, snare_vol=78),
    }


def song_ending():
    prog = [("F2", "M"), ("D3", "m"), ("Bb2", "M"), ("C3", "M"), ("F2", "M"), ("D3", "m"), ("G2", "m"), ("C3", "M")] * 2
    melody = mel([
        (0, 0, "A4", 4), (0, 4, "C5", 4), (0, 8, "F5", 6), (0, 14, "E5", 2),
        (1, 0, "D5", 4), (1, 4, "F5", 4), (1, 8, "A5", 6), (1, 14, "G5", 2),
        (2, 0, "F5", 4), (2, 4, "D5", 4), (2, 8, "Bb4", 6), (2, 14, "C5", 2),
        (3, 0, "D5", 4), (3, 4, "Bb4", 4), (3, 8, "C5", 8),
        (4, 0, "C5", 4), (4, 4, "F5", 4), (4, 8, "A5", 6), (4, 14, "G5", 2),
        (5, 0, "F5", 4), (5, 4, "D5", 4), (5, 8, "D5", 6), (5, 14, "E5", 2),
        (6, 0, "D5", 4), (6, 4, "G5", 4), (6, 8, "B5", 6), (6, 14, "A5", 2),
        (7, 0, "G5", 4), (7, 4, "E5", 4), (7, 8, "C5", 8),
        (8, 0, "A4", 4), (8, 4, "C5", 4), (8, 8, "F5", 6), (8, 14, "E5", 2),
        (9, 0, "D5", 4), (9, 4, "F5", 4), (9, 8, "A5", 6), (9, 14, "G5", 2),
        (10, 0, "F5", 4), (10, 4, "D5", 4), (10, 8, "Bb4", 6), (10, 14, "C5", 2),
        (11, 0, "D5", 4), (11, 4, "Bb4", 4), (11, 8, "C5", 8),
        (12, 0, "A5", 4), (12, 4, "F5", 4), (12, 8, "C6", 6), (12, 14, "A5", 2),
        (13, 0, "F5", 4), (13, 4, "D5", 4), (13, 8, "A5", 8),
        (14, 0, "G5", 4), (14, 4, "D5", 4), (14, 8, "B4", 4), (14, 12, "D5", 4),
        (15, 0, "C5", 12), (15, 12, "E5", 4),
    ])
    return {
        "name": "ending", "bpm": 88, "bars": 16, "master": 95,
        "description": "Ending / epilogue: warm piano, strings pad and soft bells, F major, 16 bars loop.",
        "tracks": [
            t_pad(prog, "OpulenZ", "Pad", 52, 1, name="Strings"),
            t_arp(prog, "OpulenZ", "Harp", 56, 1, (0, 1, 2, 1, 0, 1, 2, 1), 2, "Harp"),
            t_bass(prog, "long", "LB302", "GoodOldTimes", 68, 2, "Bass"),
            t_mel(melody, "OpulenZ", "Epiano", 90, REV, "Piano"),
            t_mel([dict(d, note=d["note"] + 12) for d in melody[32:]], "OpulenZ", "Bells", 46, ECHO, "Bells", 14),
        ],
    }


def song_gameover():
    prog = [("D2", "m"), ("Bb2", "M"), ("G2", "m"), ("A2", "M"), ("D2", "m"), ("Bb2", "M"), ("G2", "m"), ("A2", "M")]
    melody = mel([
        (0, 0, "D4", 12), (0, 12, "F4", 4),
        (1, 0, "E4", 12), (1, 12, "D4", 4),
        (2, 0, "Bb3", 12), (2, 12, "D4", 4),
        (3, 0, "C#4", 12), (3, 12, "E4", 4),
        (4, 0, "D4", 8), (4, 8, "A4", 8),
        (5, 0, "F4", 8), (5, 8, "D4", 8),
        (6, 0, "G4", 8), (6, 8, "Bb3", 8),
        (7, 0, "A3", 16),
    ])
    return {
        "name": "gameover", "bpm": 64, "bars": 8, "master": 92,
        "description": "Game Over: slow, hollow bells and a dark pad, D minor, 8 bars loop.",
        "tracks": [
            t_pad(prog, "OpulenZ", "Pad", 56, 1, name="Pad"),
            t_bass(prog, "half", "LB302", "GoodOldTimes", 70, 2, "Bass"),
            t_mel(melody, "OpulenZ", "Vibraphone", 84, REV, "Vibes"),
            t_mel([dict(d, note=d["note"] + 12) for d in melody[:16]], "OpulenZ", "Bells", 44, ECHO, "Bells", 12),
        ],
    }


SONGS = {
    "title": song_title, "ruins": song_ruins, "snowdin": song_snowdin, "waterfall": song_waterfall,
    "hotland": song_hotland, "corridor": song_corridor, "boss_mirror": song_boss_mirror,
    "boss_interface": song_boss_interface, "boss_save": song_boss_save, "ending": song_ending,
    "gameover": song_gameover,
}


def render_song(c, name, spec):
    project = "ut_" + name
    tracks = spec["tracks"]
    p_res = {"BitInvader": "BitInvader", "OpulenZ": "OpulenZ", "kicker": "Kicker", "LB302": "LB302", "Nescaline": "Nescaline"}
    base = "/Applications/LMMS.app/Contents/share/lmms/presets/"
    # OpulenZ (OPL2) and several other plugins render silence in this headless LMMS
    # build, so every part is mapped onto plugins measured to be audible:
    # malletsstk (mallets/vibes/piano), organic (pads/organ/strings), tripleoscillator
    # (square lead), Nescaline (chip leads), LB302 (bass), kicker (drums).
    inst_map = {
        ("OpulenZ", "Epiano"): ("malletsstk", None, None),
        ("OpulenZ", "Harp"): ("malletsstk", None, None),
        ("OpulenZ", "Vibraphone"): ("malletsstk", None, None),
        ("OpulenZ", "Bells"): ("malletsstk", None, None),
        ("OpulenZ", "Square"): ("tripleoscillator", None, {"wavetype0": 3, "vol0": 55, "wavetype1": 3, "vol1": 0, "wavetype2": 0, "vol2": 0}),
        ("OpulenZ", "Pad"): ("organic", None, None),
        ("OpulenZ", "Halo_pad"): ("organic", None, None),
        ("OpulenZ", "Organ_leslie"): ("organic", None, None),
        ("BitInvader", "soft_pad"): ("organic", None, None),
        ("BitInvader", "toy_piano"): ("malletsstk", None, None),
        ("BitInvader", "bell"): ("malletsstk", None, None),
        ("BitInvader", "subbass"): ("lb302", base + "LB302/GoodOldTimes.xpf", None),
    }
    for t in tracks:
        key = (t.get("instrument"), t.get("preset"))
        if key in inst_map:
            inst, preset, settings = inst_map[key]
            t["instrument"] = inst
            if preset is None:
                t.pop("preset", None)
            else:
                t["preset"] = preset
            if settings:
                t["settings"] = settings
    trim = {"malletsstk": 0.62, "organic": 0.32, "tripleoscillator": 0.5, "lb302": 0.45, "nes": 0.62, "kicker": 0.85}
    for t in tracks:
        t["volume"] = max(1, int(round(float(t.get("volume", 100)) * trim.get(t.get("instrument"), 0.7))))
    for t in tracks:
        pr = t.get("preset")
        if pr and t.get("instrument") in p_res and not str(pr).startswith("/"):
            cand = base + p_res[t["instrument"]] + "/" + str(pr) + ".xpf"
            if os.path.exists(cand):
                t["preset"] = cand
    for t in tracks:
        t.setdefault("pattern_bars", spec["bars"])
        for n in t["notes"]:
            n["bar"] = int(n["bar"])
            n["step"] = int(n["step"])
            n["length"] = int(n["length"])
            n["volume"] = int(n["volume"])
            n["note"] = int(n["note"])
    args = {"name": project, "bpm": spec["bpm"], "master_volume": int(round(spec["master"] * 0.9)), "notes": spec["description"],
            "tracks": tracks, "overwrite": True}
    r = c.call("lmms_create_project", args)
    if r["isError"]:
        print(name, "CREATE FAILED:", r["text"][:400])
        return False
    os.makedirs(OUT_DIR, exist_ok=True)
    raw = os.path.join(OUT_DIR, name + "_raw.wav")
    out = os.path.join(OUT_DIR, name + ".ogg")
    for f in (raw, out):
        if os.path.exists(f):
            os.remove(f)
    rr = c.call("lmms_render", {"project": project, "output": raw, "format": "wav", "loop": True})
    if rr["isError"]:
        print(name, "RENDER FAILED:", rr["text"][:400])
        return False
    if not os.path.exists(raw):
        print(name, "no output file", rr["text"][:300])
        return False
    # Master cleanup while converting to .ogg (libsndfile OGG/Vorbis): 4 ms fade-in
    # kills the LMMS render start click, peak is trimmed to -1 dBFS; hard cut at the
    # bar boundary (last sample = first sample of the next loop) for a clean loop.
    import soundfile as sf
    data, sr = sf.read(raw, dtype="float32", always_2d=True)
    peak0 = float(abs(data).max())
    if peak0 > 0.65:
        data *= 0.65 / peak0
    # Pass 13: per-song post gain (dB) to keep the 11 themes at a homogeneous loudness.
    pg = float(spec.get("post_gain_db", 0.0))
    if abs(pg) > 0.01:
        data *= 10.0 ** (pg / 20.0)
        pk = float(abs(data).max())
        if pk > 0.65:
            data *= 0.65 / pk
    n = int(sr * 0.004)
    data[:n] *= np.linspace(0.0, 1.0, n, dtype="float32")[:, None]
    sf.write(out, data, sr, format="OGG", subtype="VORBIS", compression_level=0.6)
    stats = analyze(out)
    print("== %s == %s  (%s)" % (name, stats, spec["description"][:70]))
    shutil.copy(out, os.path.join(DEST, name + ".ogg"))
    return True


def analyze(path):
    import numpy as np
    raw = subprocess.run([FFMPEG, "-v", "error", "-i", path, "-f", "f32le", "-ac", "2", "-ar", "44100", "-"],
                         capture_output=True).stdout
    a = np.frombuffer(raw, dtype=np.float32).reshape(-1, 2)
    mono = np.abs(a).max(axis=1)
    dur = len(a) / 44100.0
    peak = float(mono.max())
    rms = float(np.sqrt((a.astype(np.float64) ** 2).mean()))
    loud = np.where(mono > 0.004)[0]
    lead = float(loud[0] / 44100.0) if len(loud) else dur
    tail = float((len(a) - loud[-1]) / 44100.0) if len(loud) else dur
    db = lambda x: 20 * np.log10(max(x, 1e-9))
    return "dur %.2fs peak %.1fdB rms %.1fdB lead_silence %.3fs tail_silence %.3fs %s" % (
        dur, db(peak), db(rms), lead, tail, "CLIP" if peak >= 0.999 else "ok")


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
