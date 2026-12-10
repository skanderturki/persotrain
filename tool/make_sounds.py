"""Synthesize the boxing-timer sounds into assets/sounds/.

    python tool/make_sounds.py

bell_start.wav  one strike of a boxing ring bell (round starts)
bell_end.wav    three quick strikes (round over)
clapper.wav     two wooden clacks (10 seconds left in the round)
beep.wav        short countdown beep (last seconds of rest / get ready)
"""

import os
import wave

import numpy as np

RATE = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "sounds")


def t(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def strike(length=1.0, f0=1180.0, ring=0.35):
    """One hit on a brass ring bell: inharmonic partials. [ring] scales how
    long it rings; the end is faded out so it stops cleanly."""
    x = t(length)
    # (frequency ratio, amplitude, decay time in s)
    partials = [
        (0.50, 0.30, 1.6),
        (1.00, 1.00, 1.4),
        (1.19, 0.55, 1.0),
        (1.51, 0.45, 0.8),
        (2.00, 0.35, 0.6),
        (2.51, 0.25, 0.45),
        (2.66, 0.20, 0.4),
        (3.01, 0.15, 0.3),
        (4.10, 0.10, 0.18),
    ]
    rng = np.random.default_rng(7)
    y = np.zeros_like(x)
    for ratio, amp, decay in partials:
        f = f0 * ratio
        beat = 1 + 0.004 * np.sin(2 * np.pi * 3.1 * x)  # slight shimmer
        y += amp * np.exp(-x / (decay * ring)) * np.sin(2 * np.pi * f * x * beat
                                               + rng.uniform(0, 2 * np.pi))
    # metallic attack transient
    click = rng.normal(0, 1, len(x)) * np.exp(-x / 0.004) * 0.6
    y += click
    attack = np.minimum(1, x / 0.002)
    fade = np.minimum(1, (length - x) / 0.15)
    return y * attack * fade


def place(total, events):
    """Mix (start_time, signal) pairs into one buffer `total` seconds long."""
    out = np.zeros(int(RATE * total))
    for start, sig in events:
        i = int(RATE * start)
        n = min(len(sig), len(out) - i)
        out[i:i + n] += sig[:n]
    return out


def clack():
    x = t(0.09)
    rng = np.random.default_rng(3)
    body = (np.sin(2 * np.pi * 1650 * x) * 0.8
            + np.sin(2 * np.pi * 2900 * x) * 0.4) * np.exp(-x / 0.012)
    noise = rng.normal(0, 1, len(x)) * np.exp(-x / 0.003) * 0.7
    return body + noise


def beep(f=880.0, length=0.16):
    x = t(length)
    env = np.minimum(1, x / 0.005) * np.minimum(1, (length - x) / 0.03)
    return (np.sin(2 * np.pi * f * x) + 0.2 * np.sin(4 * np.pi * f * x)) * env


def save(name, y, peak=0.9):
    y = y / np.max(np.abs(y)) * peak
    data = (y * 32767).astype("<i2").tobytes()
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data)
    print("wrote", name, f"{len(y) / RATE:.2f}s")


def main():
    os.makedirs(OUT, exist_ok=True)
    save("bell_start.wav", strike(1.0))
    s = strike(0.9)
    save("bell_end.wav", place(1.5, [(0.0, s), (0.3, s), (0.6, s)]))
    save("clapper.wav", place(0.4, [(0.0, clack()), (0.18, clack())]))
    save("beep.wav", beep())


if __name__ == "__main__":
    main()
