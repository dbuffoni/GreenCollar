#!/usr/bin/env python3
"""Breaking glass, synthesised: a sharp crack, then shards ringing as they land. Usage: make_glass.py OUT_DIR"""
import os, sys, wave
import numpy as np

RATE = 48000


def ring(out, at, freq, amp, decay, rng):
    n = int(decay * 7 * RATE); i = int(at * RATE)
    n = min(n, len(out) - i)
    if n <= 0: return
    t = np.arange(n) / RATE
    for k, a in ((1.0, 1.0), (2.76, .55), (5.4, .25)):      # modes of a small plate: never harmonic
        f = freq * k * rng.uniform(.98, 1.02)
        if f < 19000: out[i:i + n] += amp * a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / (decay / k ** .5))


def sound(seed, shards, secs, fall):
    rng = np.random.default_rng(seed)
    out = np.zeros(int(secs * RATE)); t = np.arange(len(out)) / RATE
    hiss = np.diff(rng.normal(size=len(out) + 1))             # differentiated noise: only the bright part
    out += .30 * hiss * np.exp(-t / .012) + .07 * hiss * np.exp(-t / .07)
    for _ in range(shards // 2): ring(out, rng.uniform(0, .05), rng.uniform(1900, 5200), rng.uniform(.05, .16), rng.uniform(.012, .05), rng)
    for _ in range(shards if fall else 0):                    # they land on the floor half a second later
        ring(out, .30 + rng.gamma(2.0, .09), rng.uniform(2600, 7800), rng.uniform(.02, .09), rng.uniform(.015, .06), rng)
    fade = int(.05 * RATE); out[-fade:] *= np.linspace(1, 0, fade)
    return out / np.abs(out).max() * .85


def save(name, n, *how):
    out = sys.argv[1]; os.makedirs(out, exist_ok=True); files = []
    for i in range(n):
        f = "%s_%d.wav" % (name, i + 1); files.append(f)
        with wave.open(os.path.join(out, f), "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
            w.writeframes((sound(hash_of(name) + i, *how) * 32767).astype("<i2").tobytes())
    with open(os.path.join(out, name + ".tres"), "w") as w:
        w.write('[gd_resource type="AudioStreamRandomizer" format=3]\n\n')
        for i, f in enumerate(files): w.write('[ext_resource type="AudioStream" path="%s" id="%d"]\n' % (f, i + 1))
        w.write('\n[resource]\nrandom_pitch = 1.06\nrandom_volume_offset_db = 1.0\nstreams_count = %d\n' % n)
        for i in range(n): w.write('stream_%d/stream = ExtResource("%d")\n' % (i, i + 1))


def hash_of(name): return sum(map(ord, name)) * 100


save("glass_crack", 3, 8, .35, False)
save("glass_break", 4, 34, 1.3, True)
