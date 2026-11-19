#!/usr/bin/env python3
"""Synthesizes every sound of the game (original, no downloads): sound
effects in audio/sfx/*.wav and chiptune music loops in audio/music/*.wav.
Re-run after editing. Needs numpy."""
import os, wave
import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..")
SR = 22050
rng = np.random.default_rng(1234)


def save(path, x, gain=0.9):
    x = np.asarray(x, dtype=np.float64)
    peak = np.max(np.abs(x)) or 1.0
    x = np.clip(x / peak * gain, -1, 1)
    full = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with wave.open(full, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def t_(dur):
    return np.arange(int(SR * dur)) / SR


def sweep_phase(f0, f1, dur, curve=1.0):
    t = t_(dur)
    f = f0 + (f1 - f0) * (t / dur) ** curve
    return 2 * np.pi * np.cumsum(f) / SR


def square(ph, duty=0.5):
    return np.where((ph / (2 * np.pi)) % 1.0 < duty, 1.0, -1.0)


def tri(ph):
    return 2 * np.abs(2 * ((ph / (2 * np.pi)) % 1.0) - 1) - 1


def saw(ph):
    return 2 * ((ph / (2 * np.pi)) % 1.0) - 1


def env(dur, a=0.005, d=None, curve=4.0):
    t = t_(dur)
    e = np.minimum(1.0, t / max(a, 1e-4))
    return e * np.exp(-curve * t / dur) if d is None else e * np.clip(1 - (t - a) / d, 0, 1)


def noise(dur):
    return rng.uniform(-1, 1, int(SR * dur))


def lowpass(x, alpha):
    """One-pole low-pass; alpha 0..1 (smaller = darker). alpha may be an array."""
    y = np.zeros_like(x)
    a = np.broadcast_to(alpha, x.shape)
    acc = 0.0
    for i in range(len(x)):
        acc += a[i] * (x[i] - acc)
        y[i] = acc
    return y


def cat(*parts):
    return np.concatenate(parts)


def note(freq, dur, wave_fn=square, duty=0.5, curve=4.0, a=0.004):
    ph = 2 * np.pi * freq * t_(dur)
    w = wave_fn(ph, duty) if wave_fn is square else wave_fn(ph)
    return w * env(dur, a=a, curve=curve)


def mtof(m):
    return 440.0 * 2 ** ((m - 69) / 12)


# ------------------------------------------------------------------- SFX
SFX = {}
SFX["jump"] = square(sweep_phase(280, 620, 0.12), 0.25) * env(0.12, curve=3)
SFX["double_jump"] = square(sweep_phase(420, 900, 0.12), 0.25) * env(0.12, curve=3)
SFX["dash"] = lowpass(noise(0.2), np.linspace(0.6, 0.05, int(SR * 0.2))) * env(0.2, a=0.01, curve=3)
SFX["swing"] = lowpass(noise(0.14), np.concatenate([np.linspace(0.05, 0.5, int(SR * 0.07)), np.linspace(0.5, 0.05, int(SR * 0.14) - int(SR * 0.07))])) * env(0.14, a=0.03, curve=2)
SFX["hit"] = (np.sin(sweep_phase(160, 60, 0.12)) * 0.9 + lowpass(noise(0.12), 0.5) * 0.6) * env(0.12, curve=5)
SFX["crit"] = np.concatenate([SFX["hit"], note(1760, 0.15, tri) * 0.4])
SFX["hurt"] = square(sweep_phase(260, 110, 0.22) + 3 * np.sin(2 * np.pi * 30 * t_(0.22)), 0.5) * env(0.22, curve=3)
tt = t_(0.45)
SFX["parry"] = (np.sin(2 * np.pi * 1850 * tt) + 0.6 * np.sin(2 * np.pi * 2770 * tt) + 0.4 * np.sin(2 * np.pi * 4150 * tt)) * np.exp(-9 * tt) + lowpass(noise(0.45), 0.7) * np.exp(-60 * tt) * 0.8
SFX["block"] = (np.sin(sweep_phase(110, 70, 0.14)) + lowpass(noise(0.14), 0.25) * 0.8) * env(0.14, curve=6)
SFX["whiff"] = tri(sweep_phase(420, 200, 0.12)) * env(0.12, curve=3) * 0.6
SFX["enemy_die"] = square(sweep_phase(320, 50, 0.45), 0.5) * env(0.45, curve=3) * 0.6 + lowpass(noise(0.45), 0.3) * env(0.45, curve=6) * 0.6
SFX["player_die"] = cat(*[note(mtof(m), 0.18, square, 0.5, 3) for m in (67, 63, 60, 55)], note(mtof(48), 0.5, tri, curve=2))
SFX["coin"] = cat(note(988, 0.06, square, 0.25, 1), note(1319, 0.16, square, 0.25, 4))
SFX["chest"] = cat(lowpass(noise(0.18), 0.12) * env(0.18, a=0.04, curve=2), *[note(mtof(m), 0.08, square, 0.25, 2) for m in (72, 76, 79)], note(mtof(84), 0.3, square, 0.25, 4))
pt = t_(0.35)
SFX["potion"] = np.sin(2 * np.pi * (500 + 250 * np.sin(2 * np.pi * 18 * pt)) * pt) * env(0.35, a=0.02, curve=3)
SFX["ui_click"] = note(1200, 0.035, square, 0.25, 8) * 0.6
SFX["ui_confirm"] = cat(note(660, 0.06, square, 0.25, 2), note(880, 0.12, square, 0.25, 4)) * 0.7
SFX["buff"] = cat(*[note(mtof(m), 0.09, tri, curve=2) for m in (60, 64, 67, 72, 76)], note(mtof(79), 0.5, tri, curve=3))
SFX["warn"] = note(880, 0.07, np.sin, curve=6) * 0.5
SFX["slam"] = np.sin(sweep_phase(90, 35, 0.55)) * env(0.55, a=0.002, curve=4) + lowpass(noise(0.55), 0.15) * env(0.55, curve=5) * 0.9
SFX["shoot"] = (lowpass(noise(0.09), 0.6) * 0.5 + tri(sweep_phase(900, 500, 0.09)) * 0.5) * env(0.09, curve=4)
mt = t_(0.32)
SFX["magic"] = np.sin(sweep_phase(400, 1200, 0.32)) * (0.6 + 0.4 * np.sin(2 * np.pi * 25 * mt)) * env(0.32, a=0.03, curve=3)
rt = t_(1.0)
SFX["roar"] = (saw(sweep_phase(70, 50, 1.0)) * 0.6 + lowpass(noise(1.0), 0.15 + 0.1 * np.sin(2 * np.pi * 6 * rt))) * env(1.0, a=0.08, curve=2.5)
SFX["floor_clear"] = cat(*[note(mtof(m), d, square, 0.25, 2) for m, d in ((67, 0.12), (72, 0.12), (76, 0.12), (79, 0.24), (76, 0.12), (79, 0.6))])
SFX["heal"] = cat(*[note(mtof(m), 0.07, tri, curve=2) for m in (72, 76, 79, 84)]) * 0.7
for name, x in SFX.items():
    save(f"audio/sfx/{name}.wav", x, 0.8)


# ------------------------------------------------------------------- music
def kick(dur=0.18):
    return np.sin(sweep_phase(150, 40, dur)) * env(dur, curve=5)


def snare(dur=0.14):
    return (lowpass(noise(dur), 0.6) * 0.8 + np.sin(sweep_phase(220, 160, dur)) * 0.3) * env(dur, curve=6)


def hat(dur=0.05):
    x = noise(dur)
    return (x - lowpass(x, 0.3)) * env(dur, curve=8)


def song(name, bpm, bars, prog, scale_root, scale, drums, lead_seed, lead_wave=0.25, lead_vol=0.22, bass_oct=36, arp=True, pad=False):
    beat = 60.0 / bpm
    total = int(SR * beat * 4 * bars) + SR
    mix = np.zeros(total)

    def place(x, at, vol=1.0):
        i = int(at * SR)
        n = min(len(x), total - i)
        if n > 0:
            mix[i:i + n] += x[:n] * vol

    r = np.random.default_rng(lead_seed)
    # motif reused across bars (makes it sound like a tune)
    motif = [r.choice([0, 1, 2, 2, 3, 4, 4, 5, 7]) for _ in range(8)]
    rhythm = r.choice([[1, 0, 1, 1, 0, 1, 1, 0], [1, 1, 0, 1, 1, 0, 1, 1], [1, 0, 0, 1, 1, 0, 1, 0]])
    for b in range(bars):
        chord = prog[b % len(prog)]  # semitones from root: [root, third, fifth]
        t0 = b * 4 * beat
        # bass: root on beats, octave jumps
        for k in range(4 if drums != "none" else 2):
            step = 4 // (4 if drums != "none" else 2)
            m = scale_root + bass_oct - 36 + chord[0] + (12 if (k % 2 and drums == "heavy") else 0)
            place(note(mtof(m), beat * step * 0.95, tri, curve=2.5), t0 + k * beat * step, 0.45)
        if arp:
            for k in range(8):
                m = scale_root + 12 + chord[k % len(chord)] + (12 if k >= 4 else 0)
                place(note(mtof(m), beat * 0.45, square, 0.125, 6), t0 + k * beat * 0.5, 0.08)
        if pad:
            for c in chord:
                place(note(mtof(scale_root + 12 + c), beat * 4, tri, curve=1.2, a=0.3), t0, 0.07)
        # lead: motif transposed onto the chord, rests on odd bars' second half
        for k in range(8):
            if not rhythm[k] or (b % 4 == 3 and k >= 4):
                continue
            deg = (motif[k] + (b % len(prog))) % len(scale)
            m = scale_root + 24 + scale[deg]
            place(note(mtof(m), beat * 0.48, square, lead_wave, 3), t0 + k * beat * 0.5, lead_vol)
        # drums
        if drums != "none":
            for k in range(4):
                place(kick(), t0 + k * beat if drums == "heavy" or k % 2 == 0 else t0 + k * beat, 0.7 if (drums == "heavy" or k % 2 == 0) else 0.0)
                if k % 2 == 1:
                    place(snare(), t0 + k * beat, 0.45)
            for k in range(8):
                place(hat(), t0 + k * beat * 0.5, 0.18)
    mix = mix[: int(SR * beat * 4 * bars)]
    save(f"audio/music/{name}.wav", mix, 0.7)


MINOR = [0, 2, 3, 5, 7, 8, 10]
MAJOR = [0, 2, 4, 5, 7, 9, 11]
PHRYG = [0, 1, 3, 5, 7, 8, 10]
song("menu", 84, 8, [[0, 3, 7], [8, 12, 15], [3, 7, 10], [10, 14, 17]], 57, MINOR, "none", 5, pad=True)
song("campfire", 72, 8, [[0, 4, 7], [5, 9, 12], [9, 12, 16], [7, 11, 14]], 53, MAJOR, "none", 9, lead_vol=0.12, pad=True)
song("battle", 132, 16, [[0, 3, 7], [0, 3, 7], [10, 14, 17], [8, 12, 15]], 50, MINOR, "normal", 21)
song("boss", 148, 16, [[0, 3, 7], [1, 5, 8], [0, 3, 7], [10, 13, 17]], 52, PHRYG, "heavy", 33, lead_wave=0.5, lead_vol=0.2)
print("sfx", len(SFX), "music 4")
