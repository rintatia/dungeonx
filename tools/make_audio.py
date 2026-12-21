#!/usr/bin/env python3
"""Synthesises DungeonX's music and sound effects (no samples, all code).
Writes audio/sfx/*.wav and audio/bgm/*.ogg. Run: python3 tools/make_audio.py"""
import os
import subprocess
import wave

import numpy as np

SR = 22050
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
rng = np.random.default_rng(7)


def t_(d):
    return np.arange(int(SR * d)) / SR


def hz(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def env(n, a=0.005, d=0.1, s=0.0, r=0.05, dur=None):
    """ADSR over n samples (dur = time before release, seconds)."""
    out = np.zeros(n)
    A, D, R = int(a * SR), int(d * SR), int(r * SR)
    hold = n - R if dur is None else min(n, int(dur * SR))
    i = np.arange(n)
    out = np.where(i < A, i / max(1, A), 1.0)
    dec = np.clip((i - A) / max(1, D), 0, 1)
    out = np.where(i >= A, 1 - (1 - s) * dec, out)
    rel = np.clip((i - hold) / max(1, R), 0, 1)
    return out * (1 - rel)


def osc(kind, f, d, duty=0.5):
    t = t_(d)
    ph = np.cumsum(np.broadcast_to(f, t.shape) / SR) if np.ndim(f) else f * t
    ph = ph % 1.0
    if kind == "sq":
        return np.where(ph < duty, 1.0, -1.0)
    if kind == "tri":
        return 4 * np.abs(ph - 0.5) - 1
    if kind == "saw":
        return 2 * ph - 1
    if kind == "sin":
        return np.sin(2 * np.pi * ph)
    return rng.uniform(-1, 1, t.shape)


def lowpass(x, k):
    """One-pole low-pass, k in (0, 1]: smaller is darker."""
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += k * (x[i] - acc)
        y[i] = acc
    return y


def lp(x, k):
    # fast version via scipy if present
    try:
        from scipy.signal import lfilter
        return lfilter([k], [1, k - 1], x)
    except ImportError:
        return lowpass(x, k)


def reverb(x, wet=0.3, size=1.0):
    out = x.copy()
    for dl, g in ((0.0297, 0.5), (0.0371, 0.45), (0.0411, 0.42), (0.0437, 0.4)):
        d = int(dl * size * SR * 3)
        y = np.zeros(len(x) + d * 8)
        y[:len(x)] += x
        for k in range(1, 8):
            y[d * k:d * k + len(x)] += x * (g ** k)
        out = out + wet * 0.25 * y[:len(x)]
    return out


def save_wav(path, x, peak=0.85):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())


# ------------------------------------------------------------------ effects

def sweep(f0, f1, d, kind="sq", duty=0.5, curve=1.0):
    k = np.linspace(0, 1, int(SR * d)) ** curve
    return osc(kind, f0 + (f1 - f0) * k, d, duty)


def sfx():
    S = {}
    n = osc("noise", 0, 0.16)
    S["swing"] = lp(n, 0.25) * env(len(n), 0.01, 0.14) + 0.3 * sweep(900, 300, 0.16, "tri") * env(len(n), 0.002, 0.1)
    d = 0.14
    S["hit"] = sweep(220, 60, d, "sq", 0.3) * env(int(SR * d), 0.001, 0.12) + lp(osc("noise", 0, d), 0.5) * env(int(SR * d), 0.001, 0.05)
    d = 0.18
    S["mob_hurt"] = sweep(520, 180, d, "sq", 0.25) * env(int(SR * d), 0.001, 0.16)
    d = 0.5
    S["mob_die"] = (sweep(400, 40, d, "sq", 0.5, 0.6) * 0.6 + lp(osc("noise", 0, d), 0.2)) * env(int(SR * d), 0.001, 0.45)
    d = 0.3
    S["hurt"] = (sweep(300, 90, d, "saw") * 0.7 + lp(osc("noise", 0, d), 0.4) * 0.5) * env(int(SR * d), 0.001, 0.25)
    x = np.concatenate([osc("sq", hz(n_), 0.05, 0.25) * env(int(SR * 0.05), 0.001, 0.05) for n_ in (84, 91)])
    S["pickup"] = x
    x = np.concatenate([osc("sq", hz(n_), 0.06, 0.5) * env(int(SR * 0.06), 0.001, 0.06) for n_ in (88, 93)])
    S["coin"] = x
    d = 0.6
    S["chest"] = np.concatenate([lp(osc("noise", 0, 0.12), 0.15) * env(int(SR * 0.12), 0.001, 0.1)] +
                                [osc("tri", hz(n_), 0.09) * env(int(SR * 0.09), 0.002, 0.09) for n_ in (72, 76, 79, 84)])
    d = 0.35
    S["potion"] = sweep(300, 900, d, "sin") * env(int(SR * d), 0.01, 0.3) * (0.6 + 0.4 * osc("sin", 18, d))
    d = 0.22
    S["eat"] = lp(osc("noise", 0, d), 0.3) * (0.5 + 0.5 * np.sign(osc("sin", 22, d))) * env(int(SR * d), 0.005, 0.2)
    S["level_up"] = np.concatenate([osc("sq", hz(n_), 0.09, 0.25) * env(int(SR * 0.09), 0.002, 0.09, 0.4) for n_ in (72, 76, 79, 84, 88, 91)] +
                                   [osc("sq", hz(96), 0.35, 0.25) * env(int(SR * 0.35), 0.002, 0.35)])
    d = 1.0
    S["portal"] = reverb(sweep(200, 1200, d, "sin", 0.5, 2.0) * env(int(SR * d), 0.2, 0.8) * (0.5 + 0.5 * osc("sin", 9, d)), 0.6)
    d = 0.04
    S["ui_click"] = osc("sq", hz(96), d, 0.5) * env(int(SR * d), 0.001, 0.035)
    S["ui_open"] = np.concatenate([osc("tri", hz(n_), 0.05) * env(int(SR * 0.05), 0.001, 0.05) for n_ in (79, 86)])
    S["ui_close"] = np.concatenate([osc("tri", hz(n_), 0.05) * env(int(SR * 0.05), 0.001, 0.05) for n_ in (86, 79)])
    S["denied"] = np.concatenate([osc("sq", hz(n_), 0.08, 0.5) * env(int(SR * 0.08), 0.001, 0.08) for n_ in (52, 49)])
    d = 0.3
    S["fish_cast"] = lp(osc("noise", 0, d), 0.6) * env(int(SR * d), 0.2, 0.1) + 0.3 * sweep(1200, 500, d, "sin") * env(int(SR * d), 0.01, 0.3)
    d = 0.25
    S["fish_bite"] = lp(osc("noise", 0, d), 0.35) * env(int(SR * d), 0.001, 0.2) + 0.5 * osc("sq", hz(88), d, 0.25) * env(int(SR * d), 0.001, 0.08)
    S["fish_catch"] = np.concatenate([lp(osc("noise", 0, 0.15), 0.4) * env(int(SR * 0.15), 0.001, 0.15)] +
                                     [osc("sq", hz(n_), 0.08, 0.25) * env(int(SR * 0.08), 0.002, 0.08) for n_ in (79, 84, 91)])
    d = 1.6
    S["death"] = reverb(np.concatenate([osc("tri", hz(n_), 0.4) * env(int(SR * 0.4), 0.005, 0.4, 0.3) for n_ in (64, 60, 57, 52)]), 0.5)
    d = 1.0
    S["boss_roar"] = (lp(osc("noise", 0, d), 0.12) * 1.2 + sweep(90, 50, d, "saw") * 0.8) * env(int(SR * d), 0.08, 0.9) * (0.7 + 0.3 * osc("sin", 30, d))
    S["key"] = reverb(np.concatenate([osc("sin", hz(n_), 0.12) * env(int(SR * 0.12), 0.002, 0.12) for n_ in (88, 95, 100)]), 0.4)
    d = 0.25
    S["break"] = lp(osc("noise", 0, d), 0.5) * env(int(SR * d), 0.001, 0.2) + 0.4 * sweep(200, 70, d, "sq", 0.3) * env(int(SR * d), 0.001, 0.1)
    d = 0.2
    S["trap"] = (sweep(1500, 400, d, "saw") * 0.5 + lp(osc("noise", 0, d), 0.6)) * env(int(SR * d), 0.001, 0.15)
    d = 0.3
    S["mine"] = (osc("sq", hz(90), d, 0.12) * 0.5 + osc("sq", hz(97), d, 0.1) * 0.3 + lp(osc("noise", 0, d), 0.6) * 0.5) * env(int(SR * d), 0.001, 0.25)
    d = 0.7
    S["gas"] = lp(osc("noise", 0, d), 0.35) * env(int(SR * d), 0.08, 0.6) * (0.7 + 0.3 * osc("sin", 14, d))
    d = 0.18
    S["arrow"] = sweep(1400, 600, d, "tri") * env(int(SR * d), 0.001, 0.15) * 0.6 + lp(osc("noise", 0, d), 0.7) * env(int(SR * d), 0.001, 0.05)
    d = 1.1
    S["boulder"] = lp(osc("noise", 0, d), 0.06) * env(int(SR * d), 0.05, 1.0) * (0.6 + 0.4 * osc("sin", 11, d)) + sweep(60, 40, d, "tri") * 0.6 * env(int(SR * d), 0.05, 1.0)
    d = 0.6
    S["fire"] = lp(osc("noise", 0, d), 0.3) * env(int(SR * d), 0.04, 0.55) + sweep(120, 60, d, "saw") * 0.3 * env(int(SR * d), 0.02, 0.5)
    d = 0.2
    S["poison"] = sweep(500, 260, d, "sin") * env(int(SR * d), 0.005, 0.18) * (0.6 + 0.4 * osc("sq", 30, d))
    d = 0.45
    S["skill_fire"] = (lp(osc("noise", 0, d), 0.35) + sweep(200, 500, d, "saw") * 0.3) * env(int(SR * d), 0.02, 0.4)
    d = 0.5
    S["skill_boom"] = (lp(osc("noise", 0, d), 0.2) * 1.2 + sweep(120, 40, d, "sin")) * env(int(SR * d), 0.001, 0.45)
    S["skill_frost"] = reverb(np.concatenate([osc("sin", hz(n_), 0.09) * env(int(SR * 0.09), 0.001, 0.09) for n_ in (96, 91, 100, 103)]), 0.5)
    S["skill_heal"] = reverb(np.concatenate([osc("tri", hz(n_), 0.14) * env(int(SR * 0.14), 0.01, 0.14, 0.5) for n_ in (72, 76, 79, 84)]), 0.6)
    d = 0.35
    S["skill_rock"] = (lp(osc("noise", 0, d), 0.5) + sweep(150, 60, d, "sq", 0.3) * 0.5) * env(int(SR * d), 0.001, 0.3)
    d = 0.6
    S["skill_shield"] = (osc("tri", hz(48), d) + osc("tri", hz(55), d) * 0.6) * env(int(SR * d), 0.05, 0.55) * (0.7 + 0.3 * osc("sin", 8, d))
    d = 0.35
    S["skill_wind"] = lp(osc("noise", 0, d), 0.7) * env(int(SR * d), 0.05, 0.3) * (0.4 + 0.6 * np.sin(np.linspace(0, np.pi, int(SR * d))))
    S["skill_holy"] = reverb(np.concatenate([osc("sin", hz(n_), 0.25) * env(int(SR * 0.25), 0.005, 0.25, 0.4) for n_ in (84, 88, 91)]), 0.7)
    d = 0.6
    S["skill_dark"] = (sweep(220, 90, d, "saw") * 0.6 + lp(osc("noise", 0, d), 0.25) * 0.5) * env(int(SR * d), 0.05, 0.55) * (0.6 + 0.4 * osc("sin", 18, d))
    # home base crafting
    clang = []
    for n_ in (88, 95):
        d = 0.35
        clang.append((osc("sq", hz(n_), d, 0.3) * 0.5 + osc("sin", hz(n_ + 7), d) * 0.5 + lp(osc("noise", 0, d), 0.8) * 0.3) * env(int(SR * d), 0.001, 0.3))
    S["anvil"] = reverb(np.concatenate(clang), 0.4)
    d = 0.6
    bub = np.zeros(int(SR * d))
    for k in range(6):
        b = osc("sin", hz(70 + 3 * k), 0.07) * env(int(SR * 0.07), 0.002, 0.07)
        i0 = int(SR * 0.08 * k)
        bub[i0:i0 + len(b)] += b
    S["brew"] = reverb(bub + lp(osc("noise", 0, d), 0.15) * 0.2 * env(int(SR * d), 0.05, 0.5), 0.4)
    d = 0.55
    S["cook"] = (lp(osc("noise", 0, d), 0.6) * 0.6 * (0.6 + 0.4 * osc("sin", 23, d))) * env(int(SR * d), 0.02, 0.5)
    S["craft_ok"] = reverb(np.concatenate([osc("tri", hz(n_), 0.1) * env(int(SR * 0.1), 0.005, 0.1) for n_ in (76, 81, 88)]), 0.5)
    S["craft_fail"] = np.concatenate([osc("sq", hz(n_), 0.12, 0.3) * env(int(SR * 0.12), 0.005, 0.12) * 0.6 for n_ in (64, 58)])
    S["sleep"] = reverb(np.concatenate([osc("sin", hz(n_), 0.3) * env(int(SR * 0.3), 0.02, 0.3, 0.5) for n_ in (79, 76, 72, 67)]), 0.8)
    for k, x in S.items():
        save_wav(os.path.join(ROOT, "sfx", k + ".wav"), x)
    return list(S)


# ------------------------------------------------------------------ music

def note(kind, n, d, vol, a=0.01, dec=0.2, sus=0.5, rel=0.1, duty=0.5, vib=0.0):
    t = t_(d + rel)
    f = hz(n) * (1 + vib * np.sin(2 * np.pi * 5.5 * t))
    return osc(kind, f, d + rel, duty) * env(len(t), a, dec, sus, rel, d) * vol


CHORDS = {"m": [0, 3, 7], "M": [0, 4, 7], "d": [0, 3, 6], "7": [0, 4, 7, 10], "s4": [0, 5, 7]}


def song(name, bpm, root, prog, style, bars=16):
    beat = 60 / bpm
    total = int(SR * beat * 4 * bars) + SR * 2
    mix = np.zeros(total)

    def add(x, at):
        i = int(at * SR)
        e = min(total, i + len(x))
        mix[i:e] += x[:e - i]

    for bar in range(bars):
        deg, q = prog[bar % len(prog)]
        base = root + deg
        chord = [base + c for c in CHORDS[q]]
        t0 = bar * 4 * beat
        late = bar >= bars // 2
        # pad
        if style.get("pad"):
            for c in chord:
                x = note("saw", c + 12, 4 * beat, 0.05, a=0.6, dec=1.0, sus=0.8, rel=0.6)
                x += note("saw", c + 12.07, 4 * beat, 0.04, a=0.6, dec=1.0, sus=0.8, rel=0.6)
                add(lp(x, 0.08), t0)
        # bass
        bp = style.get("bass", "whole")
        if bp == "whole":
            add(note("tri", base - 12, 4 * beat * 0.95, 0.32, a=0.02, dec=0.5, sus=0.7), t0)
        elif bp == "eighth":
            for k in range(8):
                add(note("tri", base - 12 + (7 if k % 4 == 3 else 0), beat * 0.45, 0.32, a=0.003, dec=0.1, sus=0.6, rel=0.03), t0 + k * beat / 2)
        elif bp == "pulse":
            for k in range(4):
                add(note("tri", base - 12, beat * 0.6, 0.34, a=0.005, dec=0.3, sus=0.3), t0 + k * beat)
        # arpeggio
        ap = style.get("arp")
        if ap:
            step, kind, vol, oct_ = ap
            n_steps = int(4 / step)
            seq = chord + [chord[1] + 12, chord[2], chord[0] + 12] if len(chord) < 4 else chord + chord[::-1]
            for k in range(n_steps):
                nn = seq[k % len(seq)] + oct_
                add(note(kind, nn, beat * step * 0.8, vol, a=0.002, dec=beat * step, sus=0.15, rel=0.05, duty=0.25), t0 + k * beat * step)
        # lead melody (scale walk on the chord tones, two-bar phrases)
        if style.get("lead") and (late or style.get("lead_early")):
            kind, vol = style["lead"]
            rhythm = style.get("rhythm", [1, 0.5, 0.5, 1, 1])
            t = t0
            for i, r in enumerate(rhythm):
                tone = chord[(bar + i * 2) % len(chord)] + 12 + (12 if i % 3 == 2 else 0)
                add(note(kind, tone, beat * r * 0.9, vol, a=0.01, dec=0.2, sus=0.6, rel=0.12, duty=0.5, vib=0.004), t)
                t += beat * r
        # drums
        dr = style.get("drums")
        if dr:
            for k in range(16):
                tt = t0 + k * beat / 4
                if dr == "heavy" and k % 4 == 0 or dr == "soft" and k in (0, 10):
                    kick = osc("sin", 50 + 90 * np.exp(-t_(0.18) * 30), 0.18) * env(int(SR * 0.18), 0.001, 0.17) * 0.5
                    add(kick, tt)
                if dr == "heavy" and k in (4, 12) or dr == "soft" and k == 8 and late:
                    sn = lp(osc("noise", 0, 0.16), 0.5) * env(int(SR * 0.16), 0.001, 0.14) * 0.25
                    add(sn, tt)
                if dr == "heavy" and k % 2 == 1:
                    add(osc("noise", 0, 0.03) * env(int(SR * 0.03), 0.001, 0.03) * 0.06, tt)
        # sparkles: random high blips (drips, ice, embers)
        sp = style.get("sparkle")
        if sp:
            kind, vol, count = sp
            for _ in range(count):
                tt = t0 + rng.uniform(0, 4 * beat)
                nn = chord[rng.integers(0, len(chord))] + 24 + 12 * rng.integers(0, 2)
                add(note(kind, nn, 0.05, vol, a=0.001, dec=0.1, sus=0.0, rel=0.2), tt)
    mix = reverb(mix, style.get("wet", 0.35), style.get("room", 1.0))
    loop = int(SR * beat * 4 * bars)
    tail = mix[loop:]
    mix = mix[:loop].copy()
    mix[:len(tail)] += tail       # fold the reverb tail into the start so it loops cleanly
    path = os.path.join(ROOT, "bgm", name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    save_wav(path + ".wav", mix, 0.7)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path + ".wav", "-c:a", "libvorbis", "-q:a", "3", path + ".ogg"], check=True)
    os.remove(path + ".wav")


SONGS = {
    "title": (66, 50, [(0, "m"), (-4, "M"), (3, "M"), (-2, "M")],
              {"pad": True, "arp": (0.5, "tri", 0.10, 12), "lead": ("sin", 0.12), "lead_early": True, "rhythm": [2, 1, 1], "wet": 0.6, "room": 1.4}),
    "crypt": (84, 45, [(0, "m"), (-4, "M"), (-7, "m"), (-5, "M")],
              {"pad": True, "bass": "whole", "arp": (0.25, "sq", 0.05, 12), "lead": ("sq", 0.06), "drums": "soft", "wet": 0.45}),
    "sewer": (78, 40, [(0, "m"), (1, "M"), (0, "m"), (-2, "M")],
              {"pad": True, "bass": "pulse", "sparkle": ("sin", 0.12, 5), "lead": ("tri", 0.10), "rhythm": [1.5, 0.5, 2], "wet": 0.55}),
    "frost": (72, 47, [(0, "m"), (-4, "M"), (3, "M"), (-2, "M")],
              {"pad": True, "bass": "whole", "arp": (0.5, "sin", 0.10, 24), "sparkle": ("sin", 0.08, 3), "lead": ("sin", 0.10), "wet": 0.7, "room": 1.6}),
    "forge": (112, 36, [(0, "m"), (-4, "M"), (-2, "M"), (-5, "M")],
              {"bass": "eighth", "arp": (0.25, "sq", 0.05, 12), "lead": ("sq", 0.07), "drums": "heavy", "wet": 0.25}),
    "void": (60, 42, [(0, "m"), (-4, "M"), (-7, "m"), (1, "M")],
             {"pad": True, "bass": "whole", "sparkle": ("tri", 0.07, 2), "lead": ("sin", 0.10), "rhythm": [3, 1], "wet": 0.75, "room": 1.8}),
    "grove": (88, 43, [(0, "m"), (-2, "M"), (-4, "M"), (-5, "s4")],
              {"pad": True, "bass": "pulse", "arp": (0.5, "tri", 0.09, 12), "sparkle": ("sin", 0.07, 3), "lead": ("tri", 0.09), "rhythm": [1, 1, 2], "wet": 0.5}),
    "ruins": (76, 50, [(0, "m"), (3, "M"), (-2, "M"), (-4, "M")],
              {"pad": True, "bass": "whole", "arp": (0.25, "tri", 0.06, 12), "lead": ("sin", 0.11), "rhythm": [2, 1, 1], "drums": "soft", "wet": 0.55, "room": 1.3}),
    "abyss": (58, 38, [(0, "m"), (1, "M"), (-2, "M"), (0, "d")],
              {"pad": True, "bass": "whole", "sparkle": ("sin", 0.06, 2), "lead": ("tri", 0.08), "rhythm": [3, 1], "wet": 0.8, "room": 2.0}),
    "hive": (100, 39, [(0, "m"), (1, "M"), (0, "m"), (6, "d")],
             {"bass": "eighth", "pad": True, "sparkle": ("sq", 0.04, 4), "lead": ("saw", 0.04), "drums": "soft", "wet": 0.4}),
    "manor": (68, 46, [(0, "m"), (5, "m"), (-2, "M"), (-5, "7")],
              {"bass": "pulse", "arp": (0.333, "tri", 0.09, 12), "lead": ("sin", 0.12), "lead_early": True, "rhythm": [1, 1, 1, 1], "wet": 0.5, "room": 1.2}),
    "storm": (120, 41, [(0, "m"), (-4, "M"), (-2, "M"), (0, "m")],
              {"bass": "eighth", "arp": (0.25, "sq", 0.05, 12), "pad": True, "lead": ("sq", 0.07), "drums": "heavy", "wet": 0.35}),
    "home": (70, 53, [(0, "M"), (-3, "m"), (5, "M"), (7, "M")],
             {"pad": True, "bass": "whole", "arp": (0.5, "tri", 0.08, 12), "lead": ("sin", 0.11), "lead_early": True, "rhythm": [2, 1, 1], "wet": 0.5, "room": 1.2}),
    "town": (96, 55, [(0, "M"), (5, "M"), (7, "M"), (0, "M")],
             {"bass": "pulse", "arp": (0.5, "tri", 0.08, 12), "lead": ("sq", 0.06), "lead_early": True, "drums": "soft", "wet": 0.3}),
    "boss": (144, 38, [(0, "m"), (1, "M"), (0, "m"), (-2, "M")],
             {"bass": "eighth", "arp": (0.25, "saw", 0.04, 12), "lead": ("sq", 0.08), "lead_early": True, "drums": "heavy", "wet": 0.2}),
}


if __name__ == "__main__":
    import sys
    print("sfx:", ", ".join(sfx()))
    for k, (bpm, root, prog, style) in SONGS.items():
        if len(sys.argv) > 1 and k not in sys.argv[1:]:
            continue
        song(k, bpm, root, prog, style)
        print("bgm:", k)
