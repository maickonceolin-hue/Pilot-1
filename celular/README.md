# Fábrica Clicker — versão para celular (web)

Versão do jogo para navegador, feita para rodar em celular (toque), mas que também funciona no computador.
É independente da pasta `godot/`: aqui não há engine nem instalação, só HTML + JavaScript.

## Como abrir

**No computador (teste rápido):** abra o arquivo `index.html` no navegador.

**No celular (mesma rede Wi‑Fi do computador):**

```bash
cd celular
python3 -m http.server 8000
```

Depois abra `http://IP-DO-SEU-COMPUTADOR:8000` no navegador do celular.

**Para jogar de qualquer lugar:** publique a pasta `celular/` em um site estático
(GitHub Pages, Netlify, Cloudflare Pages…). Quando aberto por `http(s)`, o jogo vira um app instalável (PWA):
no Chrome use *Adicionar à tela inicial*; no Safari (iPhone) use *Compartilhar → Adicionar à Tela de Início*.
Depois da primeira visita ele funciona **offline**.

## Como jogar no toque

- **Toque** na mina, em qualquer andar da torre ou na base do foguete para produzir.
- **Arraste** o cenário para os lados; os botões *Mina / Torre / Foguete* levam a câmera até lá.
- Abas de baixo: **Fábricas** (comprar/melhorar), **Estoque** (vender, controle da esteira e gargalos),
  **Melhorias** e **Foguete** (progresso das 7 peças).
- O jogo **salva sozinho** no navegador (e ao sair do app). Ao voltar, a fábrica trabalhou até 10 minutos por você.

## Arquivos

| Arquivo | O que faz |
|---|---|
| `index.html`, `style.css` | telas e layout (celular em pé, paisagem e desktop) |
| `game.js` | regras: produção, esteiras, estoque, custos, save (mesmas da versão Godot) |
| `scene.js` | desenho do cenário: dia/noite, mina, broca, recepção, torre, esteiras, base do foguete |
| `ui.js` | painéis, toque e arrastar, som (sintetizado), laço principal |
| `art/` | imagens: paisagem e as 4 brocas |
| `sw.js`, `manifest.webmanifest`, `icon-*.png` | instalação e modo offline (PWA) |

Para zerar o progresso: menu ☰ → *Reiniciar jogo*.
