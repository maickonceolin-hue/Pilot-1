#!/usr/bin/env python3
"""Gera os efeitos sonoros (WAV) do jogo Godot de forma procedural. Uso: python3 tools/make_sounds.py"""
import math, random, struct, wave, os
SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "sounds")
random.seed(7)

def mix(events, dur):
    buf = [0.0] * int(SR * dur)
    for e in events:
        start = int(e["at"] * SR); n = int(e["dur"] * SR)
        lp = 0.0; ph = 0.0
        for i in range(n):
            if start + i >= len(buf): break
            k = i / n
            env = min(1.0, i / (SR * 0.004)) * (1 - k) ** e.get("decay", 2)
            if e["kind"] == "tone":
                f = e["f0"] + (e["f1"] - e["f0"]) * k
                ph += 2 * math.pi * f / SR
                s = math.sin(ph) if e["wave"] == "sine" else (1.0 if math.sin(ph) > 0 else -1.0) * 0.5
            else:
                a = e["fc"] * (1 + e.get("sweep", 0) * k)
                lp += min(1.0, 2 * math.pi * a / SR) * (random.uniform(-1, 1) - lp)
                s = lp * 3
            buf[start + i] += s * e["vol"] * env
    peak = max(1e-9, max(abs(v) for v in buf))
    return [v / max(1.0, peak) * 0.9 for v in buf]

def tone(at, f0, f1, dur, vol=0.5, wave="sine", decay=2): return dict(kind="tone", at=at, f0=f0, f1=f1, dur=dur, vol=vol, wave=wave, decay=decay)
def noise(at, dur, fc, vol=0.5, sweep=0, decay=2): return dict(kind="noise", at=at, dur=dur, fc=fc, vol=vol, sweep=sweep, decay=decay)

def save(name, samples):
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v)) * 32767)) for v in samples))

save("click", mix([tone(0, 190, 90, .12, .7, decay=3), noise(0, .05, 3500, .6, decay=3), tone(0, 1250, 1100, .09, .25, decay=3)], .14))
save("buy", mix([tone(0, 660, 660, .10, .5), tone(.07, 990, 990, .22, .5), tone(.07, 1980, 1980, .2, .15)], .3))
save("sell", mix([tone(0, 1200, 1500, .08, .5), tone(.06, 1800, 1800, .18, .4)], .3))
notes = [523, 659, 784, 1047]
save("stage", mix([tone(0, 80, 50, .3, .8, decay=3)] + [tone(.09 * i, f, f, .3, .45) for i, f in enumerate(notes)] + [tone(.36, 1568, 1568, .5, .3)], .9))
save("launch", mix([noise(0, 3.0, 500, 1.0, sweep=4, decay=.6), tone(0, 45, 90, 3.0, .6, decay=.8), noise(0, .4, 4000, .3, decay=3)], 3.0))
save("win", mix([tone(.15 * i, f, f, .5, .4) for i, f in enumerate([523, 659, 784, 1047, 784, 1047, 1319])] + [tone(1.05, 1047, 1047, 1.0, .35), tone(1.05, 1319, 1319, 1.0, .35), tone(1.05, 1568, 1568, 1.0, .35)], 2.2))
print("ok")
