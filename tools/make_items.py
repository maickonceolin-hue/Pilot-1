#!/usr/bin/env python3
"""Gera os ícones em pixel art dos itens novos: cobre, petróleo, combustível, painel, bateria, trem de pouso, ferramenta.
Saída: godot/art/item_<id>.png (96px, mesma paleta azul/roxo/ciano dos demais itens)."""
import math, os, random, struct, zlib
W = H = 48
PAL = {'o': (24, 22, 52), 'd': (40, 48, 92), 'm': (70, 82, 124), 'l': (112, 124, 164), 'h': (176, 186, 220), 'c': (89, 214, 255),
       'p': (106, 78, 168), 'r': (201, 121, 58), 'R': (232, 168, 96), 'k': (22, 20, 40), 'K': (48, 44, 84), 'g': (90, 255, 138),
       'y': (255, 216, 107), 'w': (230, 236, 248), 'b': (60, 120, 220), 'B': (34, 70, 150), 't': (80, 200, 190), 'C': (150, 88, 52), 'D': (98, 56, 40),
       'E': (214, 140, 84), 'F': (246, 196, 140), 'f': (255, 140, 40)}

class Grid:
    def __init__(s): s.g = [[None] * W for _ in range(H)]
    def set(s, x, y, ch):
        if 0 <= x < W and 0 <= y < H: s.g[y][x] = ch
    def rect(s, x0, y0, x1, y1, ch):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1): s.set(x, y, ch)
    def circle(s, cx, cy, r, ch):
        for y in range(H):
            for x in range(W):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r * r: s.set(x, y, ch)
    def poly(s, pts, ch):
        n = len(pts)
        for y in range(H):
            for x in range(W):
                c = False
                for i in range(n):
                    x1, y1 = pts[i]; x2, y2 = pts[(i + 1) % n]
                    if (y1 > y + .5) != (y2 > y + .5) and x + .5 < (x2 - x1) * (y + .5 - y1) / (y2 - y1) + x1: c = not c
                if c: s.set(x, y, ch)
    def line(s, x1, y1, x2, y2, ch, w=1):
        n = int(max(abs(x2 - x1), abs(y2 - y1))) * 2 + 1
        for i in range(n + 1):
            x = x1 + (x2 - x1) * i / n; y = y1 + (y2 - y1) * i / n
            for dx in range(-(w // 2), w - w // 2):
                for dy in range(-(w // 2), w - w // 2): s.set(round(x) + dx, round(y) + dy, ch)
    def outline(s):
        o = [r[:] for r in s.g]
        for y in range(H):
            for x in range(W):
                if s.g[y][x] is None and any(0 <= y + dy < H and 0 <= x + dx < W and s.g[y + dy][x + dx] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))): o[y][x] = 'o'
        s.g = o
    def save(s, name):
        S = 2; px = bytearray()
        for y in range(H * S):
            px.append(0)
            for x in range(W * S):
                ch = s.g[y // S][x // S]
                px += bytes(PAL[ch] + (255,)) if ch else bytes((0, 0, 0, 0))
        def chunk(t, d): return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
        p = os.path.join(os.path.dirname(__file__), '..', 'godot', 'art', 'item_%s.png' % name)
        open(p, 'wb').write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', W * S, H * S, 8, 6, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(bytes(px), 9)) + chunk(b'IEND', b''))
        print('ok', name)

def rock(name, shades, veins, seed):
    random.seed(seed); g = Grid()
    poly = [(6, 31), (3, 21), (8, 11), (17, 4), (30, 4), (41, 11), (45, 22), (41, 32), (29, 36), (14, 36)]
    g.poly(poly, 'm')
    for y in range(H):
        for x in range(W):
            if g.g[y][x]:
                t = ((x - 24) * .6 + (y - 20) * .9) / 24.0 + random.uniform(-.12, .12)
                g.g[y][x] = shades[0] if t < -.72 else shades[1] if t < -.3 else shades[2] if t < .22 else shades[3]
    for (x1, y1, x2, y2) in [(10, 14, 26, 22), (26, 22, 34, 12), (26, 22, 22, 35)]:
        g.line(x1, y1, x2, y2, shades[3], 1)
    for px, py in [(31, 15), (16, 25), (36, 27), (22, 12)]:
        for _ in range(5): g.set(px + random.randint(-2, 2), py + random.randint(-1, 1), veins[0]) if g.g[min(H-1, max(0, py))][min(W-1, max(0, px))] else None
        for _ in range(2): g.set(px + random.randint(-1, 1), py + random.randint(-1, 1), veins[1]) if g.g[min(H-1, max(0, py))][min(W-1, max(0, px))] else None
    g.outline(); g.save(name)

def petroleo():
    g = Grid()
    g.circle(24, 29, 13, 'K'); g.poly([(24, 4), (13, 25), (35, 25)], 'K')
    g.circle(21, 26, 7, 'd'); g.poly([(24, 9), (17, 24), (25, 24)], 'd')
    g.rect(14, 38, 34, 40, 'd'); g.rect(17, 40, 31, 41, 'k')        # poça
    g.circle(19, 27, 3, 'l'); g.circle(18, 26, 1, 'h')              # brilho
    g.line(28, 34, 33, 29, 'p', 2); g.set(30, 18, 'c'); g.set(31, 19, 'c')
    g.outline(); g.save('petroleo')

def combustivel():
    g = Grid()
    g.rect(9, 14, 37, 41, 'm'); g.rect(9, 14, 37, 17, 'l'); g.rect(9, 38, 37, 41, 'd')
    g.rect(31, 10, 37, 14, 'l'); g.rect(32, 6, 36, 10, 'h')            # bocal
    g.rect(12, 8, 26, 14, 'd'); g.rect(14, 10, 24, 14, None)            # alça
    g.rect(12, 8, 26, 9, 'l')
    g.rect(13, 22, 33, 34, 'B')                                          # etiqueta
    g.poly([(23, 24), (19, 32), (27, 32)], 'f'); g.poly([(23, 27), (21, 32), (25, 32)], 'y')
    g.line(9, 14, 9, 41, 'c', 1)
    g.outline(); g.save('combustivel')

def painel():
    g = Grid()
    g.poly([(10, 14), (42, 8), (44, 30), (8, 36)], 'B')
    g.poly([(11, 15), (41, 10), (42, 29), (10, 34)], 'b')
    for i in range(1, 4):
        t = i / 4
        g.line(round(10 + 31 * t), round(14 - 6 * t) + 0, round(8 + 36 * t), round(36 - 6 * t), 'c', 1)
    for j in range(1, 3):
        t = j / 3
        g.line(round(10 - 2 * t), round(14 + 22 * t), round(42 + 2 * t), round(8 + 22 * t), 'c', 1)
    g.line(10, 14, 42, 8, 'h', 1)
    g.rect(21, 37, 27, 44, 'm'); g.rect(15, 44, 33, 46, 'd')
    g.outline(); g.save('painel')

def bateria():
    g = Grid()
    g.rect(10, 12, 38, 42, 'm'); g.rect(10, 12, 38, 15, 'l'); g.rect(35, 15, 38, 42, 'd')
    g.rect(19, 7, 29, 12, 'h'); g.rect(21, 5, 27, 7, 'l')
    for i, ch in enumerate(['g', 'g', 'g', 'y']):
        g.rect(14, 37 - i * 6, 30, 40 - i * 6, ch)
    g.poly([(27, 18), (20, 28), (25, 28), (22, 36), (31, 24), (26, 24)], 'y')
    g.outline(); g.save('bateria')

def trem():
    g = Grid()
    g.line(24, 6, 24, 34, 'l', 4); g.line(24, 6, 24, 34, 'h', 1)
    g.line(24, 14, 10, 38, 'm', 3); g.line(24, 14, 38, 38, 'm', 3)
    g.rect(21, 4, 27, 8, 'd'); g.rect(22, 22, 26, 30, 'c')
    g.poly([(4, 40), (18, 40), (16, 36), (6, 36)], 'l'); g.poly([(30, 40), (44, 40), (42, 36), (32, 36)], 'l')
    g.rect(4, 40, 18, 42, 'd'); g.rect(30, 40, 44, 42, 'd')
    g.outline(); g.save('trem')

def ferramenta():
    g = Grid()
    g.line(11, 38, 30, 19, 'l', 7); g.line(11, 38, 30, 19, 'h', 2)
    g.circle(33, 15, 10, 'l'); g.circle(33, 15, 5, None); g.poly([(33, 15), (42, 6), (46, 12)], None)
    g.circle(11, 38, 4, 'm'); g.circle(11, 38, 2, 'd')
    g.line(14, 36, 30, 20, 'p', 1)
    g.outline(); g.save('ferramenta')

rock('cobre', ['F', 'E', 'r', 'C'], ['t', 'c'], 5)
petroleo(); combustivel(); painel(); bateria(); trem(); ferramenta()
