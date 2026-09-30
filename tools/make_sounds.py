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

# ---- novos sons: missões, alertas, trovão, música e ambiente ----
save("quest", mix([tone(0, 784, 784, .12, .45), tone(.1, 988, 988, .12, .45), tone(.2, 1319, 1319, .35, .45), tone(.2, 1976, 1976, .35, .15)], .6))
save("alert", mix([tone(0, 880, 880, .16, .5, wave="sq"), tone(.2, 660, 660, .16, .5, wave="sq"), tone(.4, 880, 880, .16, .5, wave="sq"), tone(.6, 660, 660, .2, .5, wave="sq")], .85))
save("thunder", mix([noise(0, 2.2, 260, 1.0, sweep=-0.6, decay=1.2), noise(0.05, .3, 2500, .5, decay=3), tone(0, 55, 35, 2.0, .6, decay=1.0)], 2.3))

def loopbuf(dur): return [0.0] * int(SR * dur)

def add_note(buf, at, dur, f, vol, attack=.5, shape="sin", harm=(1.0,)):
    n = int(dur * SR); s0 = int(at * SR)
    for i in range(n):
        k = i / n
        env = math.sin(math.pi * k) ** attack if attack else (1 - k) ** 2
        t = i / SR
        v = 0.0
        for h, a in enumerate(harm, 1):
            v += a * math.sin(2 * math.pi * f * h * t)
        buf[(s0 + i) % len(buf)] += v * env * vol

# música: pad + arpejo suave em Lá menor (Am - F - C - G), 32 s, em loop
mus_len = 32.0
mb = loopbuf(mus_len)
chords = [(220.0, [261.63, 329.63, 440.0]), (174.61, [261.63, 349.23, 440.0]), (130.81, [261.63, 329.63, 392.0]), (196.0, [246.94, 293.66, 392.0])]
for ci, (root, notes) in enumerate(chords):
    at = ci * 8.0
    add_note(mb, at, 8.4, root / 2, .22, .6, harm=(1.0, .3))
    for nf in notes:
        add_note(mb, at, 8.4, nf, .07, .5, harm=(1.0, .25, .1))
    for k in range(16):  # arpejo a cada 0.5 s
        nf = notes[k % 3] * (2 if k % 4 < 2 else 1) * (1 if (k // 3) % 2 == 0 else 2)
        add_note(mb, at + k * .5, 1.4, nf, .05, 0, harm=(1.0, .3))
peak = max(abs(v) for v in mb)
save("music", [v / peak * .8 for v in mb])

def lowpass(buf, a):
    out = []; y = 0.0
    for v in buf:
        y += a * (v - y); out.append(y)
    return out

def loopfade(buf, fade):  # emenda suave do fim com o começo
    n = len(buf); f = int(fade * SR)
    for i in range(f):
        k = i / f
        buf[i] = buf[i] * k + buf[n - f + i] * (1 - k)
    return buf[:n - f]

# vento: ruído filtrado com ondulação lenta
wl = 10.0
wind = [random.uniform(-1, 1) for _ in range(int(SR * (wl + 1)))]
wind = lowpass(wind, .04)
wind = [v * (0.6 + 0.4 * math.sin(2 * math.pi * i / SR / 5.0)) for i, v in enumerate(wind)]
wind = loopfade(wind, 1.0)
pk = max(abs(v) for v in wind); save("amb_wind", [v / pk * .8 for v in wind])

# noite: grilos (pulsos agudos)
nl = 8.0
night = loopbuf(nl + 1)
for c in range(6):
    base = 4200 + c * 230; off = random.uniform(0, nl)
    for burst in range(int(nl * 2.2)):
        t0 = off + burst * 0.45
        for p in range(3):
            tt = t0 + p * .045
            n = int(.03 * SR); s0 = int(tt * SR)
            for i in range(n):
                if s0 + i < len(night):
                    night[s0 + i] += math.sin(2 * math.pi * base * i / SR) * math.sin(math.pi * i / n) * .12
night = loopfade(night, 1.0)
pk = max(abs(v) for v in night); save("amb_night", [v / pk * .8 for v in night])

# chuva: ruído claro constante
rl = 6.0
rain = [random.uniform(-1, 1) for _ in range(int(SR * (rl + .5)))]
rain = [v - 0.6 * p for v, p in zip(rain, [0.0] + rain[:-1])]  # realça agudos
rain = loopfade(rain, .5)
pk = max(abs(v) for v in rain); save("amb_rain", [v / pk * .7 for v in rain])
print("ok2")
