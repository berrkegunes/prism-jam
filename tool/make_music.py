"""PRISM JAM story - original 18s electronic bed, beat-locked to the edit.

Grid: drop at 2.20s, beat = 0.5125s (117.07 BPM), bar = 2.05s.
Bars: 0@2.20 1@4.25 2@6.30 3@8.35 4@10.40(WIN) 5@12.45 6@14.50(END) 7@16.55
Chords: Am Am F F C C Am Am
Usage: python make_music.py   -> store_assets/story/prism_jam_story_music.wav
"""
import wave
from pathlib import Path

import numpy as np

SR = 44100
DUR = 18.0
N = int(SR * DUR)

ROOT = Path(r"C:\Users\berrk\.gemini\antigravity\scratch\prism_jam")
OUT = ROOT / "store_assets" / "story" / "prism_jam_story_music.wav"

BEAT = 0.5125
BAR = 4 * BEAT
T0 = 2.20
rng = np.random.default_rng(2026)

buf = np.zeros(N, dtype=np.float64)


def add(sig, at, gain=1.0):
    i = int(at * SR)
    if i >= N:
        return
    j = min(N, i + len(sig))
    buf[i:j] += sig[: j - i] * gain


def lp(x, k):
    if k < 2:
        return x
    return np.convolve(x, np.ones(k) / k, mode="same")


def hp(x, k=2):
    y = np.diff(np.concatenate([[0.0], x]))
    for _ in range(k - 1):
        y = np.diff(np.concatenate([[0.0], y]))
    return y


# ── instruments ──────────────────────────────────────────────────────────
def kick(dur=0.30):
    n = int(SR * dur)
    tt = np.arange(n) / SR
    f = 46 + 115 * np.exp(-tt * 30)
    ph = 2 * np.pi * np.cumsum(f) / SR
    body = np.sin(ph) * np.exp(-tt * 9.5)
    click = hp(rng.normal(0, 1, n)) * np.exp(-tt * 320) * 0.45
    return (body + click) * 0.95


def clap(dur=0.24):
    n = int(SR * dur)
    tt = np.arange(n) / SR
    noise = hp(rng.normal(0, 1, n), 2)
    body = lp(noise, 6)
    env = np.exp(-tt * 20) * np.minimum(1, tt * 400)
    # 3-slap clap
    out = body * env
    for d in (0.010, 0.021):
        i = int(d * SR)
        out[i:] += body[: n - i] * env[: n - i] * 0.7
    return out * 0.55


def hat(accent=1.0, dur=0.055):
    n = int(SR * dur)
    tt = np.arange(n) / SR
    noise = hp(rng.normal(0, 1, n), 3)
    env = np.exp(-tt * 95)
    return noise * env * 0.30 * accent


def bass(f, dur, amp=1.0):
    n = int(SR * dur)
    tt = np.arange(n) / SR
    ph = 2 * np.pi * f * tt
    sig = np.sin(ph) + 0.38 * np.sin(2 * ph) + 0.14 * np.sin(3 * ph)
    env = np.minimum(1, tt * 90) * np.exp(-tt * 4.2)
    return lp(sig * env, 26) * amp


def pluck(f, dur=0.42, amp=1.0, dec=11.0):
    n = int(SR * dur)
    tt = np.arange(n) / SR
    ph = 2 * np.pi * f * tt
    sig = np.sin(ph) + 0.30 * np.sin(2 * ph) + 0.12 * np.sin(3 * ph)
    env = np.minimum(1, tt * 500) * np.exp(-tt * dec)
    return sig * env * amp


def pad(freqs, dur, amp=1.0, att=0.5, rel=1.0):
    n = int(SR * dur)
    tt = np.arange(n) / SR
    sig = np.zeros(n)
    for f in freqs:
        for det in (0.996, 1.0, 1.004):
            ff = f * det
            sig += 2 * (tt * ff % 1.0) - 1.0  # saw
    sig /= len(freqs) * 3
    env = np.minimum(1, tt / att) * np.minimum(1, np.maximum(0, (dur - tt) / rel))
    return lp(sig, 34) * env * amp


def crash(dur=1.8):
    n = int(SR * dur)
    tt = np.arange(n) / SR
    noise = hp(rng.normal(0, 1, n), 2)
    env = np.exp(-tt * 2.6) * np.minimum(1, tt * 600)
    return noise * env * 0.34


def riser(dur):
    n = int(SR * dur)
    tt = np.arange(n) / SR
    u = tt / dur
    noise = hp(rng.normal(0, 1, n), 2) * (u ** 2)
    f = 320 + 2600 * u ** 2
    ph = 2 * np.pi * np.cumsum(f) / SR
    return (noise * 0.55 + np.sin(ph) * 0.30) * (u ** 1.5) * 0.7


# ── harmony ─────────────────────────────────────────────────────────────
NOTE = dict(A1=55.00, F1=43.65, C2=65.41,
            A3=220.00, C4=261.63, E4=329.63, F3=174.61,
            G4=392.00, E5=659.25, G5=783.99, A5=880.00,
            C5=523.25, D5=587.33, C6=1046.50, E6=1318.51)

CHORDS = [
    ("A1", [NOTE["A3"], NOTE["C4"], NOTE["E4"]]),   # Am
    ("A1", [NOTE["A3"], NOTE["C4"], NOTE["E4"]]),
    ("F1", [NOTE["F3"], NOTE["A3"], NOTE["C4"]]),   # F
    ("F1", [NOTE["F3"], NOTE["A3"], NOTE["C4"]]),
    ("C2", [NOTE["C4"], NOTE["E4"], NOTE["G4"]]),   # C  (WIN bar)
    ("C2", [NOTE["C4"], NOTE["E4"], NOTE["G4"]]),
    ("A1", [NOTE["A3"], NOTE["C4"], NOTE["E4"]]),   # Am (END)
    ("A1", [NOTE["A3"], NOTE["C4"], NOTE["E4"]]),
]

# ── intro (free time, 0 -> drop) ────────────────────────────────────────
add(pad([NOTE["A3"], NOTE["C4"], NOTE["E4"]], 2.7, amp=0.34, att=1.5, rel=0.9), 0.0)
add(riser(0.9), 1.30, 0.9)
add(crash(1.2), T0, 0.85)

# ── main groove ─────────────────────────────────────────────────────────
ARP_PAT = [0, 1, 2, 1, 2, 0, 1, 2]

for bar, (root, chord) in enumerate(CHORDS):
    b0 = T0 + bar * BAR
    if b0 >= DUR:
        break
    win_bar = bar in (4, 5)
    end_bar = bar >= 6

    # kick: four-on-floor (drums drop for last bar -> handled by fade)
    for k in range(4):
        add(kick(), b0 + k * BEAT, 0.95 if not end_bar else 0.8)
    # clap on 2 & 4
    if not end_bar:
        for k in (1, 3):
            add(clap(), b0 + k * BEAT, 0.9)
    # hats: 8ths, accented offbeats
    for k in range(8):
        acc = 1.25 if k % 2 else 0.8
        add(hat(acc), b0 + k * BEAT / 2, 0.8 if not end_bar else 0.55)
    # bass: eighths on root
    rf = NOTE[root]
    for k in range(8):
        amp = 0.85 if k % 2 == 0 else 0.55
        add(bass(rf, BEAT / 2 + 0.06, amp), b0 + k * BEAT / 2, 0.9)
    # pad chord (whole bar)
    add(pad(chord, BAR + 0.4, amp=0.16 if not win_bar else 0.22,
            att=0.25, rel=0.7), b0, 1.0)
    # arp plucks
    for k in range(8):
        f = chord[ARP_PAT[k]] * 2
        amp = 0.26 if k % 2 == 0 else 0.17
        if win_bar:
            amp *= 1.35
        add(pluck(f, 0.40, amp), b0 + k * BEAT / 2, 1.0)

# fills before WIN (bar3 end) and END (bar5 end)
for base in (T0 + 3 * BAR + 3 * BEAT, T0 + 5 * BAR + 3 * BEAT):
    for k in range(4):
        add(clap(0.13), base + k * BEAT / 4, 0.45 + 0.18 * k)

# crashes on structural hits
add(crash(1.9), T0 + 4 * BAR, 1.0)          # WIN @10.40
add(crash(2.2), T0 + 6 * BAR, 1.0)          # END @14.50

# win sparkle: ascending 16ths 10.40 -> 11.02
sp = [NOTE["C5"], NOTE["E5"], NOTE["G5"], NOTE["C6"],
      NOTE["E5"], NOTE["G5"], NOTE["C6"], NOTE["E6"]]
for k, f in enumerate(sp):
    add(pluck(f, 0.35, 0.30, dec=9.0), T0 + 4 * BAR + k * BEAT / 4, 1.0)

# feature-switch blips (exact edit points)
for tb in (11.10, 12.2333, 13.3667):
    add(pluck(NOTE["E6"], 0.30, 0.26, dec=13.0), tb, 1.0)
    add(pluck(NOTE["A5"], 0.30, 0.18, dec=13.0), tb + 0.03, 1.0)

# big resolving chord on end card
add(pad([NOTE["A3"], NOTE["C4"], NOTE["E4"], NOTE["A5"]], 3.4,
        amp=0.30, att=0.03, rel=1.8), T0 + 6 * BAR, 1.0)
add(bass(NOTE["A1"], 2.2, 1.0), T0 + 6 * BAR, 1.0)

# ── master ──────────────────────────────────────────────────────────────
# gentle stereo width: 8ms haas on a copy, blended
delay = int(0.008 * SR)
side = np.zeros(N)
side[delay:] = buf[:-delay] * 0.22
left = buf + side
right = buf - side * 0.5

# soft-knee limiter + fades
def finish(x):
    x = np.tanh(x * 1.25) / np.tanh(1.25)
    fi = np.minimum(1.0, np.arange(N) / (0.05 * SR))
    fo = np.clip((DUR - 0.05 - np.arange(N) / SR) / 1.05, 0, 1)  # fade last ~1.05s
    return x * fi * fo

left, right = finish(left), finish(right)
peak = max(np.abs(left).max(), np.abs(right).max())
scale = 0.89 / peak
left, right = left * scale, right * scale

inter = np.empty(N * 2, dtype=np.int16)
inter[0::2] = np.clip(left * 32767, -32767, 32767).astype(np.int16)
inter[1::2] = np.clip(right * 32767, -32767, 32767).astype(np.int16)

OUT.parent.mkdir(parents=True, exist_ok=True)
with wave.open(str(OUT), "wb") as w:
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes(inter.tobytes())
print(f"done -> {OUT} ({OUT.stat().st_size / 1e6:.1f} MB)")
