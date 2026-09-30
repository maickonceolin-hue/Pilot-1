#!/usr/bin/env python3
"""Gera godot/art/item_ferro.png: pedra de minério de ferro em pixel art (mesma paleta dos outros itens)."""
import os, random, struct, zlib
random.seed(11)
W, H = 48, 40
PAL = {'o': (24, 22, 52), 'd': (40, 48, 92), 'm': (70, 82, 124), 'l': (112, 124, 164), 'h': (176, 186, 220), 'c': (89, 214, 255),
       'p': (106, 78, 168), 'r': (201, 121, 58), 'R': (232, 168, 96)}
poly = [(6, 31), (3, 21), (8, 11), (17, 4), (30, 4), (41, 11), (45, 22), (41, 32), (29, 36), (14, 36)]
def inside(x, y):
    c = False; n = len(poly)
    for i in range(n):
        x1, y1 = poly[i]; x2, y2 = poly[(i + 1) % n]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1: c = not c
    return c
g = [[None] * W for _ in range(H)]
cx, cy = 24, 20
for y in range(H):
    for x in range(W):
        if not inside(x + .5, y + .5): continue
        # luz vinda do canto superior esquerdo: quanto mais para cima/esquerda, mais claro
        t = ((x - cx) * .6 + (y - cy) * .9) / 24.0 + random.uniform(-.12, .12)
        g[y][x] = 'h' if t < -.72 else 'l' if t < -.3 else 'm' if t < .22 else 'd'
# facetas: linhas escuras que cortam a pedra
for (x1, y1, x2, y2) in [(10, 14, 26, 22), (26, 22, 34, 12), (26, 22, 22, 35), (14, 27, 26, 22)]:
    for s in range(40):
        x = round(x1 + (x2 - x1) * s / 39); y = round(y1 + (y2 - y1) * s / 39)
        if 0 <= x < W and 0 <= y < H and g[y][x]: g[y][x] = 'd' if g[y][x] != 'd' else 'o'
# veios de ferro (ferrugem) e reflexos roxos/ciano
def blob(px, py, ch, n):
    for _ in range(n):
        x = px + random.randint(-2, 2); y = py + random.randint(-1, 1)
        if 0 <= x < W and 0 <= y < H and g[y][x] and g[y][x] != 'o': g[y][x] = ch
for px, py in [(31, 15), (16, 25), (36, 27), (22, 12)]: blob(px, py, 'r', 5); blob(px, py, 'R', 2)
for px, py in [(12, 17), (28, 30)]: blob(px, py, 'p', 6)
# brilho ciano nas bordas de cima/esquerda
for y in range(H):
    for x in range(W):
        if g[y][x] and (y == 0 or not g[y - 1][x] or x == 0 or not g[y][x - 1]) and (x + y) < 46 and random.random() < .55: g[y][x] = 'c'
# contorno escuro
out = [row[:] for row in g]
for y in range(H):
    for x in range(W):
        if g[y][x] is None:
            if any(0 <= y + dy < H and 0 <= x + dx < W and g[y + dy][x + dx] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))): out[y][x] = 'o'
S = 2
px = bytearray()
for y in range(H * S):
    px.append(0)
    for x in range(W * S):
        ch = out[y // S][x // S]
        px += bytes(PAL[ch] + (255,)) if ch else bytes((0, 0, 0, 0))
def chunk(t, d): return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
path = os.path.join(os.path.dirname(__file__), '..', 'godot', 'art', 'item_ferro.png')
open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', W * S, H * S, 8, 6, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(bytes(px), 9)) + chunk(b'IEND', b''))
print('ok', path)
