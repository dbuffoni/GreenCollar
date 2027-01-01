#!/usr/bin/env python3
"""Sounds made from nothing: breaking glass (a sharp crack, then shards ringing as they land) and office equipment. Usage: make_sounds.py OUT_DIR"""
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


def blank(secs): return np.zeros(int(secs * RATE)), np.arange(int(secs * RATE)) / RATE


def noise(rng, n, lo, hi):                                    # band of noise
    f = np.fft.rfft(rng.normal(size=n)); k = np.fft.rfftfreq(n, 1 / RATE)
    f[(k < lo) | (k > hi)] = 0
    x = np.fft.irfft(f, n); return x / np.abs(x).max()


def phone(rng):                                               # an old desk phone: two gongs, struck 22 times a second
    out, t = blank(1.0)
    for k in range(18):
        for f, a in ((1180, .5), (1490, .4), (2960, .2), (4100, .12)):
            i = int(k * .046 * RATE); s = t[:len(t) - i]
            out[i:] += a * np.sin(2 * np.pi * f * (1 + .06 * (k % 2)) * s) * np.exp(-s / .09)
    return out


def soda(rng):                                                # the tab, then the fizz
    out, t = blank(.9)
    out += noise(rng, len(t), 2500, 14000) * (np.exp(-t / .02) + .5 * np.clip((t - .05) / .03, 0, 1) * np.exp(-np.clip(t - .05, 0, 9) / .25))
    out += .8 * np.sin(2 * np.pi * 900 * t * (1 - .8 * t)) * np.exp(-t / .015)
    return out


def sticky(rng):                                              # a pad printing: motor and paper
    out, t = blank(.16)
    return noise(rng, len(t), 1500, 9000) * np.sin(np.pi * t / .16) * (.4 + .6 * (np.sin(2 * np.pi * 70 * t) > 0)) + .2 * np.sin(2 * np.pi * 420 * t) * np.exp(-t / .05)


def beam(rng):                                                # laser printer that never lifts its head
    out, t = blank(1.0); env = np.clip(t / .02, 0, 1) * np.exp(-t / .55)
    return env * (.5 * np.sign(np.sin(2 * np.pi * 110 * t)) * (.6 + .4 * np.sin(2 * np.pi * 31 * t)) + .5 * np.sin(2 * np.pi * (1900 - 900 * t) * t) + .15 * noise(rng, len(t), 3000, 9000))


def stamp(rng):                                               # REJECTED
    out, t = blank(.35)
    return np.sin(2 * np.pi * (95 - 90 * t) * t) * np.exp(-t / .06) + .5 * noise(rng, len(t), 200, 3000) * np.exp(-t / .012) + .25 * noise(rng, len(t), 1500, 6000) * (t > .12) * np.exp(-np.clip(t - .12, 0, 9) / .02)


def suck(rng):                                                # everyone into the meeting room
    out, t = blank(.6); u = t / .6
    return u ** 2 * np.clip((1 - u) / .06, 0, 1) * (noise(rng, len(t), 150, 1800) + .7 * np.sin(2 * np.pi * (60 + 160 * u) * t))


def groan(rng):                                               # a colleague back from holiday
    out, t = blank(.9); f = 85 + 40 * np.sin(np.pi * t / .9); p = 2 * np.pi * np.cumsum(f) / RATE
    return np.sin(np.pi * t / .9) * sum(np.sin(p * k) / k * (1.6 if k in (4, 5, 9) else .6) for k in range(1, 14)) * (.8 + .2 * noise(rng, len(t), 5, 40))


def kick(rng):                                                # a trouser leg and a boot through the air
    out, t = blank(.24); u = t / .24
    return np.sin(np.pi * u) ** 2 * (noise(rng, len(t), 250, 1500) + .35 * noise(rng, len(t), 2500, 7000) * np.clip(1 - 3 * np.abs(u - .55), 0, 1))


def kick_body(rng):                                           # a sole on a cardigan: dull, no bones
    out, t = blank(.26)
    return np.sin(2 * np.pi * (105 - 150 * t) * t) * np.exp(-t / .045) + .5 * noise(rng, len(t), 120, 900) * np.exp(-t / .03) + .12 * noise(rng, len(t), 1500, 5000) * np.exp(-t / .05)


def kick_thud(rng):                                           # a sole on a cabinet: the panel answers
    out, t = blank(.55)
    return 1.1 * np.sin(2 * np.pi * (80 - 50 * t) * t) * np.exp(-t / .07) + .6 * noise(rng, len(t), 200, 2200) * np.exp(-t / .018) + sum(.22 * np.sin(2 * np.pi * f * rng.uniform(.97, 1.03) * t + k) * np.exp(-t / .13) for k, f in enumerate((168, 241, 397, 522)))


def bandage(rng):                                             # a zip, then cloth being unrolled three times
    out, t = blank(1.7); z = np.clip(1 - np.abs(t - .14) / .14, 0, 1)
    out += .7 * z * noise(rng, len(t), 2500, 9000) * (.5 + .5 * np.sign(np.sin(2 * np.pi * (90 + 300 * t) * t)))
    for a in (.50, .90, 1.30): out += .55 * np.exp(-((t - a) / .09) ** 2) * noise(rng, len(t), 700, 5200) * (.6 + .4 * noise(rng, len(t), 8, 60))
    return out


def treated(rng):                                             # a clasp, and two quiet notes
    out, t = blank(.8)
    out += .5 * noise(rng, len(t), 1500, 6000) * np.exp(-t / .008)
    for a, f in ((.05, 587), (.20, 880)): s = np.clip(t - a, 0, 9); out += .6 * (t > a) * (np.sin(2 * np.pi * f * s) + .25 * np.sin(4 * np.pi * f * s)) * np.exp(-s / .18) * np.clip(s / .006, 0, 1)
    return out


def dispense(rng):                                            # a relay, rollers, and a heavy box that arrives
    out, t = blank(1.1)
    out += .5 * noise(rng, len(t), 800, 5000) * np.exp(-t / .01) + .22 * np.clip(t / .05, 0, 1) * (t < .62) * noise(rng, len(t), 200, 1800) * (.55 + .45 * np.sin(2 * np.pi * 24 * t))
    s = np.clip(t - .62, 0, 9); return out + (t > .62) * (np.sin(2 * np.pi * (90 - 40 * s) * s) * np.exp(-s / .08) + .6 * noise(rng, len(t), 300, 3500) * np.exp(-s / .03))


def ping(rng):                                                # a polite notification
    out, t = blank(.35)
    return sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, a, d in ((1318, .6, .09), (1976, .4, .07), (3951, .08, .04))) * np.clip(t / .003, 0, 1)


def level(x):
    fade = int(.01 * RATE); x = x.copy(); x[-fade:] *= np.linspace(1, 0, fade)
    return x / np.abs(x).max() * .85


OFFICE = {"ring": phone, "soda": soda, "sticky": sticky, "beam": beam, "stamp": stamp, "suck": suck, "rise": groan, "kick": kick, "kick_body": kick_body, "kick_thud": kick_thud, "bandage": bandage, "treated": treated, "dispense": dispense, "ping": ping}


def save(name, n, *how):
    out = sys.argv[1]; os.makedirs(out, exist_ok=True); files = []
    for i in range(n):
        f = "%s_%d.wav" % (name, i + 1); files.append(f)
        with wave.open(os.path.join(out, f), "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
            w.writeframes(((level(OFFICE[name](np.random.default_rng(hash_of(name) + i))) if name in OFFICE else sound(hash_of(name) + i, *how)) * 32767).astype("<i2").tobytes())
    with open(os.path.join(out, name + ".tres"), "w") as w:
        w.write('[gd_resource type="AudioStreamRandomizer" format=3]\n\n')
        for i, f in enumerate(files): w.write('[ext_resource type="AudioStream" path="%s" id="%d"]\n' % (f, i + 1))
        w.write('\n[resource]\nrandom_pitch = 1.06\nrandom_volume_offset_db = 1.0\nstreams_count = %d\n' % n)
        for i in range(n): w.write('stream_%d/stream = ExtResource("%d")\n' % (i, i + 1))


def hash_of(name): return sum(map(ord, name)) * 100


save("glass_crack", 3, 8, .35, False)
save("glass_break", 4, 34, 1.3, True)
for k in OFFICE: save(k, 1 if k in ("ring", "beam", "treated", "dispense", "ping") else 3)
