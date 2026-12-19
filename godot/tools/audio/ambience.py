#!/usr/bin/env python3
"""Ambience loops for the newer worlds (assets/sfx/amb_<theme>.wav): 4 s, 44.1 kHz mono, seamless.
   python3 tools/audio/ambience.py
The first three worlds' loops came from the prototype's synth; these follow the same recipe (filtered noise bed,
a few details) with numpy only. Seeded, so every run writes the same files."""
import math, os, wave
import numpy as np

SR, LEN, TAIL = 44100, 4.0, 0.5
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/sfx")


def lowpass(x, hz):
    a = 1 - math.exp(-2 * math.pi * hz / SR)
    y = np.empty_like(x)
    v = 0.0
    for i, s in enumerate(x):
        v += a * (s - v)
        y[i] = v
    return y


def bandpass(x, lo, hi):
    return lowpass(x, hi) - lowpass(x, lo)


def brown(n, rng):
    w = rng.standard_normal(n)
    y = np.cumsum(w) * 0.02
    return y - lowpass(y, 8)  # drop the drift so it stays centred


def plink(n, at, hz, decay, amp):
    out = np.zeros(n)
    t = np.arange(int(SR * 0.4)) / SR
    s = np.sin(2 * math.pi * hz * t * (1 + 0.3 * np.exp(-t * 40))) * np.exp(-t * decay) * amp
    e = min(n, at + len(s))
    out[at:e] += s[: e - at]
    return out


def loop(x):
    """Crossfade the extra tail into the head so the end runs into the start."""
    n, k = int(SR * LEN), int(SR * TAIL)
    y = x[:n].copy()
    f = np.linspace(0, 1, k)
    y[:k] = y[:k] * f + x[n:n + k] * (1 - f)
    return y


def mercado(rng):
    n = int(SR * (LEN + TAIL))
    t = np.arange(n) / SR
    bed = lowpass(brown(n, rng), 700) * 0.9
    hum = (np.sin(2 * math.pi * 60 * t) * 0.05 + np.sin(2 * math.pi * 120 * t) * 0.03) * (0.8 + 0.2 * np.sin(2 * math.pi * t / LEN))
    buzz = lowpass(np.sign(np.sin(2 * math.pi * 117 * t)) * 0.02, 900) * (t % LEN > 1.5)  # a fridge kicks in
    creak = sum(plink(n, int(SR * c), 180 + rng.random() * 60, 9, 0.05) for c in (0.7, 2.9))
    return bed + hum + buzz + creak


def alcantarillas(rng):
    n = int(SR * (LEN + TAIL))
    t = np.arange(n) / SR
    flow = lowpass(brown(n, rng), 300) * 1.2
    gurgle = bandpass(rng.standard_normal(n), 250, 700) * 0.12 * (0.5 + 0.5 * np.sin(2 * math.pi * t * 0.75) ** 2)
    drips = np.zeros(n)
    for c in (0.35, 1.1, 1.55, 2.4, 3.05, 3.6):
        hz = 1200 + rng.random() * 1200
        d = plink(n, int(SR * c), hz, 30, 0.16)
        drips += d + np.roll(d, int(SR * 0.19)) * 0.35  # tunnel echo
    return flow + gurgle + drips


def azotea(rng):
    n = int(SR * (LEN + TAIL))
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    gust = 0.55 + 0.45 * np.sin(2 * math.pi * t / LEN) ** 2  # one gust per loop, so it repeats cleanly
    wind = (bandpass(noise, 300, 900) * 0.5 + bandpass(noise, 900, 2200) * 0.25 * gust) * gust
    city = lowpass(brown(n, rng), 160) * 0.8
    return wind + city


def write(name, x):
    x = loop(x)
    x = x / max(1e-6, np.sqrt(np.mean(x * x))) * 10 ** (-38 / 20)  # as quiet as the first worlds' loops (about -38 dB RMS)
    with wave.open(os.path.join(OUT, f"amb_{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print(name, f"{len(x) / SR:.1f}s")


if __name__ == "__main__":
    for i, f in enumerate((mercado, alcantarillas, azotea)):
        write(f.__name__, f(np.random.default_rng(100 + i)))
