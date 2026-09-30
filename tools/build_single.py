#!/usr/bin/env python3
"""Gera celular/Fabrica-Clicker.html: o jogo inteiro (HTML, CSS, JS e imagens) em UM arquivo,
para mandar por WhatsApp/e-mail e abrir direto no celular. Uso: python3 tools/build_single.py"""
import base64, os, re
D = os.path.join(os.path.dirname(__file__), '..', 'celular')
rd = lambda p: open(os.path.join(D, p), encoding='utf-8').read()
b64 = lambda p: base64.b64encode(open(os.path.join(D, p), 'rb').read()).decode()

html = rd('index.html')
css = rd('style.css')
js = '\n'.join(rd(f) for f in ['game.js', 'scene.js', 'ui.js'])
art = {'fundo': 'art/webp/fundo.webp', 'b1': 'art/webp/broca1.webp', 'b2': 'art/webp/broca2.webp', 'b3': 'art/webp/broca3.webp', 'b4': 'art/webp/broca4.webp'}
art_js = 'window.ART={' + ','.join("%s:'data:image/webp;base64,%s'" % (k, b64(v)) for k, v in art.items()) + '};'
assert '</script' not in js
html = re.sub(r'<link rel="manifest"[^>]*>\n?', '', html)
html = re.sub(r'<link rel="(apple-touch-icon|icon)"[^>]*>\n?', '', html)
html = html.replace('<link rel="stylesheet" href="style.css">', '<style>\n' + css + '\n</style>')
html = re.sub(r'<script src="game.js"></script>\s*<script src="scene.js"></script>\s*<script src="ui.js"></script>',
              lambda m: '<script>\n' + art_js + '\n' + js + '\n</script>', html)
out = os.path.join(D, 'Fabrica-Clicker.html')
open(out, 'w', encoding='utf-8').write(html)
print('ok', out, round(os.path.getsize(out) / 1024), 'KB')
