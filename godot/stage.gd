extends Control
## Cena: mina (esquerda), torre com um andar por fábrica (centro) e montagem do foguete (direita).
## Desenhada em coordenadas lógicas 1300x540, escalada de forma uniforme e centralizada.

const W := 1300.0
const H := 540.0
const GY := 470.0
# posições horizontais: a mina fica no canto esquerdo, a torre no meio e a montagem no canto direito
# (recalculadas a cada quadro conforme a largura visível da janela)
var ox := 0.0      # x da mina (borda esquerda visível)
var TX := 600.0    # centro da torre
var AX := 870.0    # centro da montagem do foguete
var vx0 := 0.0     # limites visíveis em coordenadas lógicas
var vx1 := W
const FH := 38.0
const COL := ["", "8a4a30", "6a7480", "4a6a8a", "587a5a", "5a8a8f", "7a6a9a", "8a6a3a", "2f6a4a", "a04a4a", "7a5a3a", "4a5a8a"]
const TR := ["", "5a2a1a", "3a4450", "2a3a4a", "34503a", "2a4a4f", "4a3a6a", "4a3a1a", "1a3a2a", "6a2a2a", "4a3018", "2a3a5a"]

var game: Node
var t := 0.0
var shake := 0.0
var pops: Array = []    # {p, t, v}
var parts: Array = []   # {p, v, l, c}
var smoke: Array = []   # {p, r, l}
var anim: Array = []
var flash: Array = []
var last_st: Array = []
var launched := false
var hit := 0.0
var stars: Array = []
var base := Transform2D.IDENTITY
var sc := 1.0
var origin := Vector2.ZERO
var font: Font
var fundo_tex: Texture2D
var broca_tex: Array = []     # brocas viradas para a direita
var broca_tex_l: Array = []   # as mesmas viradas para a esquerda
var item_tex := {}            # sprites dos itens que andam nas esteiras (por id)
const ITEM_COL := {"ferro": "9a8f80", "barra": "8a94b0", "chapa": "aab4c0", "parafuso": "9aa0c0", "engrenagem": "8a90a8", "tanque": "7a90a8", "casco": "c8ccd6", "motor": "8a8ab0", "avionica": "5aff8a", "aleta": "d04a5a", "escudo": "ff9a3a", "cabine": "c78aff"}


func _ready() -> void:
	clip_contents = true
	font = ThemeDB.fallback_font
	fundo_tex = load("res://art/fundo.png")
	for i in 4:
		var tx: Texture2D = load("res://art/broca%d.png" % (i + 1))
		broca_tex.append(tx)
		var im := tx.get_image()
		im.flip_x()
		broca_tex_l.append(ImageTexture.create_from_image(im))
	for id in ITEM_COL:
		if ResourceLoader.exists("res://art/item_%s.png" % id): item_tex[id] = load("res://art/item_%s.png" % id)
	reset_fx()
	for i in 110:
		stars.append(Vector3(_h(i) * W, _h(i + 99) * (GY - 120), _h(i + 7) * 1.6 + 0.4))


func reset_fx() -> void:
	anim = []; flash = []; last_st = []
	for f in game.NF:
		anim.append(0.0); flash.append(0.0); last_st.append(game.stage_of(game.lv[f]) if game else -1)
	launched = false
	pops = []; parts = []; smoke = []


func _layout() -> void:
	sc = minf(size.x / W, size.y / H)
	origin = (size - Vector2(W, H) * sc) / 2.0
	vx0 = -origin.x / sc
	vx1 = (size.x - origin.x) / sc
	ox = vx0
	TX = maxf(ox + 960.0, (vx0 + vx1) / 2.0 + 30.0)
	AX = maxf(TX + 270.0, vx1 - 135.0)


func _h(n: float) -> float:
	var s := sin(n * 127.1) * 43758.5
	return s - floor(s)


func _fl(f: int) -> Dictionary:
	var j := f - 1
	var w := 300.0 - j * 4
	return {"w": w, "y": GY - (j + 1) * FH, "x0": TX - w / 2}


func _launch_rect() -> Rect2:
	return Rect2(AX - 66, GY - 350, 132, 32)


func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	_layout()
	var p: Vector2 = (e.position - origin) / sc
	if game.launch_ready() and _launch_rect().grow(6).has_point(p):
		game.start_launch()
		shake = 6.0
		return
	var f := -1
	if p.x < ox + 340 and p.y > 230: f = 0
	elif p.x > AX - 75: f = game.ASM
	else:
		for k in range(1, game.ASM):
			var g := _fl(k)
			if p.x >= g.x0 and p.x <= g.x0 + g.w and p.y >= g.y and p.y <= g.y + FH: f = k
	if f < 0: return
	var res: String = game.click_factory(f)
	if res == "": return
	game.sfx("click")
	shake = 1.5 if res == "sem material" else 3.0
	pops.append({"p": p, "t": 0.0, "v": res})
	if f == 0:
		hit = 0.25
		for i in 8:
			parts.append({"p": Vector2(ox + 200 + randf_range(-30, 30), GY + 40), "v": Vector2(randf_range(-3, 3), randf_range(-5, -1.5)), "l": 1.0, "c": Color("7a7a82") if i % 2 == 0 else Color("6b4a2e")})


func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	t += dt
	for f in game.NF:
		if game.run[f] > 0.0: anim[f] += dt
		var s: int = game.stage_of(game.lv[f])
		if s > last_st[f] and last_st[f] >= 0:
			flash[f] = 1.0; shake = 6.0
			game.sfx("stage")
		last_st[f] = s
	for s in smoke:
		s.p += Vector2(0.2, -0.4) * 60.0 * dt; s.r += 3.6 * dt; s.l -= 0.48 * dt
	smoke = smoke.filter(func(s): return s.l > 0.0)
	for p in parts:
		p.p += p.v * 60.0 * dt; p.v.y += 15.0 * dt; p.l -= 1.8 * dt
	parts = parts.filter(func(p): return p.l > 0.0)
	for p in pops: p.t += dt
	pops = pops.filter(func(p): return p.t < 1.0)
	hit = maxf(0.0, hit - dt)
	shake *= pow(0.8, dt * 60.0)
	if shake < 0.3: shake = 0.0
	queue_redraw()


# ---------- primitivas ----------
func R(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)


func _line(a: Vector2, b: Vector2, c: Color, w := 3.0) -> void:
	draw_line(a, b, c, w)


func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([a, b, c]), col)


func _txt(s: String, p: Vector2, size: int, col: Color) -> void:  # centralizado em p.x
	p.x -= font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2.0
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _dashed(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_dashed_line(Vector2(x, y), Vector2(x + w, y), c, 2.0, 6.0)
	draw_dashed_line(Vector2(x + w, y), Vector2(x + w, y + h), c, 2.0, 6.0)
	draw_dashed_line(Vector2(x + w, y + h), Vector2(x, y + h), c, 2.0, 6.0)
	draw_dashed_line(Vector2(x, y + h), Vector2(x, y), c, 2.0, 6.0)


func _gear(c: Vector2, r: float, a: float) -> void:
	for i in 4:
		draw_set_transform_matrix(base * Transform2D(a + i * PI / 4.0, c))
		R(-r - 3, -2, 2 * r + 6, 4, Color("b8c0cc"))
	draw_set_transform_matrix(base)
	draw_circle(c, r, Color("b8c0cc"))
	draw_circle(c, r / 3.0, Color("333333"))


func _hex(c: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for k in 6: pts.append(c + Vector2(cos(k * PI / 3), sin(k * PI / 3)) * r)
	draw_colored_polygon(pts, Color("ccccdd"))


func _puff(p: Vector2, chance: float) -> void:
	if randf() < chance: smoke.append({"p": p, "r": 5.0, "l": 1.0})


func _chimney(px: float, top: float) -> void:
	R(px, top - 30, 10, 30, Color("444444")); R(px - 2, top - 33, 14, 4, Color("333333"))
	_puff(Vector2(px + 5, top - 36), 0.04)


# ---------- cena ----------
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	_layout()
	base = Transform2D.IDENTITY.scaled(Vector2(sc, sc))
	base.origin = origin + Vector2(randf_range(-shake, shake), randf_range(-shake, shake)) * sc
	draw_set_transform_matrix(base)
	_background()
	_mine()
	_belts()
	for f in range(game.ASM - 1, 0, -1): _floor(f)
	var any_run := false
	for f in range(1, game.ASM):
		if game.run[f] > 0.0: any_run = true
	var rt: float = GY - (game.ASM - 1) * FH
	R(TX - 160, rt - 6, 320, 6, Color("2b3340")); R(TX - 160, rt - 7, 320, 1, Color(0.35, 0.85, 1.0, 0.6))
	for k in 2:  # antenas com luz de aviso
		var ax: float = TX - 130 + k * 36
		_line(Vector2(ax, rt - 6), Vector2(ax, rt - 38), Color("8a97ab"), 2.0)
		if sin(t * 3 + k * 2) > 0: R(ax - 2, rt - 42, 4, 4, Color("ff4a4a"))
	var dc := Vector2(TX - 20, rt - 14)  # radar girando
	_line(dc + Vector2(0, 8), dc, Color("8a97ab"), 3.0)
	_line(dc + Vector2(-12, 0).rotated(t * 1.5), dc + Vector2(12, 0).rotated(t * 1.5), Color("c8d4e4"), 3.0)
	if any_run: _puff(Vector2(TX - 60, rt - 8), 0.04)
	_assembly()
	for s in smoke:
		draw_circle(s.p, s.r, Color(0.8, 0.8, 0.8, maxf(0.0, s.l) * 0.5))
	for p in parts:
		var c: Color = p.c
		c.a = maxf(0.0, p.l)
		R(p.p.x, p.p.y, 3, 3, c)
	_night_overlay()
	for p in pops:
		var col := Color(1, 0.54, 0.54, 1.0 - p.t) if p.v == "sem material" else Color(1, 0.71, 0.28, 1.0 - p.t)
		_txt(p.v, p.p + Vector2(0, -p.t * 50.0), 18, col)


# ---------- cenário com ciclo de dia e noite ----------
const BG_Y0 := GY - 415.0   # a linha do chão da imagem de fundo (y=415) fica em GY
# [hora, cor do topo do céu, cor do horizonte, tom aplicado ao chão]
const SKY_KEYS := [
	[0.0, [6, 8, 28], [18, 22, 60], [0.30, 0.36, 0.60]],
	[5.0, [12, 14, 45], [40, 36, 80], [0.32, 0.38, 0.62]],
	[6.5, [74, 100, 170], [255, 170, 110], [1.0, 0.80, 0.68]],
	[8.0, [60, 140, 225], [150, 212, 252], [1.0, 1.0, 1.0]],
	[16.5, [60, 140, 225], [170, 212, 250], [1.0, 1.0, 1.0]],
	[18.0, [70, 90, 170], [255, 150, 90], [1.0, 0.78, 0.62]],
	[19.5, [25, 25, 70], [120, 60, 90], [0.50, 0.45, 0.65]],
	[21.0, [8, 10, 32], [20, 24, 62], [0.30, 0.36, 0.60]],
	[24.0, [6, 8, 28], [18, 22, 60], [0.30, 0.36, 0.60]],
]


func _tod() -> float:  # hora do dia (0..24): o jogo começa às 6h (nascer do sol)
	return fmod(6.0 + 24.0 * fmod(game.play, game.DAY_SECS) / game.DAY_SECS, 24.0)


func _sky_at(hour: float) -> Array:  # [topo, horizonte, tom do chão]
	for i in SKY_KEYS.size() - 1:
		var k0 = SKY_KEYS[i]
		var k1 = SKY_KEYS[i + 1]
		if hour >= k0[0] and hour <= k1[0]:
			var u: float = (hour - k0[0]) / (k1[0] - k0[0])
			var top := Color8(k0[1][0], k0[1][1], k0[1][2]).lerp(Color8(k1[1][0], k1[1][1], k1[1][2]), u)
			var bot := Color8(k0[2][0], k0[2][1], k0[2][2]).lerp(Color8(k1[2][0], k1[2][1], k1[2][2]), u)
			var tint := Color(k0[3][0], k0[3][1], k0[3][2]).lerp(Color(k1[3][0], k1[3][1], k1[3][2]), u)
			return [top, bot, tint]
	return [Color.BLACK, Color.BLACK, Color.WHITE]


func _light() -> float:  # 0 = noite, 1 = dia
	var h := _tod()
	if h < 6.0 or h > 18.0: return 0.0
	return clampf(sin((h - 6.0) / 12.0 * PI) * 2.4, 0.0, 1.0)


func _background() -> void:
	var hour := _tod()
	var cols := _sky_at(hour)
	var top: Color = cols[0]
	var bot: Color = cols[1]
	var n := 40
	var sky_h := GY + 10.0
	for i in n:
		R(vx0 - 4, -40 + (sky_h + 40) * i / n, vx1 - vx0 + 8, (sky_h + 40) / n + 1, top.lerp(bot, float(i) / n))
	var light := _light()
	# estrelas (só de noite)
	if light < 0.95:
		for st in stars:
			var tw := 0.6 + 0.4 * sin(t * 2.0 + st.x)
			R(st.x, st.y, st.z, st.z, Color(1, 1, 1, (1.0 - light) * tw))
	# sol e lua cruzando o céu
	if hour >= 5.5 and hour <= 18.5:
		var u := (hour - 6.0) / 12.0
		var sp := Vector2(lerpf(60, 900, u), 300.0 - sin(clampf(u, 0, 1) * PI) * 230.0)
		draw_circle(sp, 34, Color(1, 0.9, 0.4, 0.12)); draw_circle(sp, 27, Color(1, 0.9, 0.4, 0.22))
		draw_circle(sp, 20, Color("ffe066")); draw_circle(sp, 15, Color("fff3a8"))
	if hour >= 17.5 or hour <= 6.5:
		var mh := hour if hour >= 17.5 else hour + 24.0
		var um := (mh - 18.0) / 12.0
		var mp := Vector2(lerpf(60, 900, um), 300.0 - sin(clampf(um, 0, 1) * PI) * 230.0)
		draw_circle(mp, 22, Color(0.85, 0.9, 1.0, 0.12))
		draw_circle(mp, 16, Color("e8ecf5"))
		draw_circle(mp + Vector2(-5, -3), 3, Color("c2c8d8")); draw_circle(mp + Vector2(5, 4), 4, Color("c2c8d8")); draw_circle(mp + Vector2(2, -7), 2, Color("c2c8d8"))
	# planeta no céu quando a indústria chega ao espaço
	if game.era() >= 4 and light < 0.7:
		draw_circle(Vector2(820, 130), 30, Color(0.69, 0.35, 0.23, 1.0 - light)); draw_circle(Vector2(812, 122), 22, Color(0.91, 0.53, 0.35, 1.0 - light))
	# nuvens
	var cc: Color = cols[2]
	cc.a = 0.35 + 0.5 * light
	for i in 6:
		var cx := vx0 + fmod(i * 260.0 + t * 6.0, (vx1 - vx0) + 240.0) - 120.0
		var cy := 60.0 + (i % 3) * 34.0 + _h(i + 4) * 20.0
		R(cx, cy, 90, 12, cc); R(cx + 14, cy - 8, 50, 10, cc); R(cx + 34, cy - 14, 28, 8, cc)
	# paisagem (sem céu): terra, grama, colina com a entrada da mina e o túnel
	var tint: Color = cols[2]
	draw_texture_rect(fundo_tex, Rect2(ox, BG_Y0, 2000, 667), false, tint)
	if ox + 2000.0 < vx1:
		draw_texture_rect_region(fundo_tex, Rect2(ox + 2000.0, BG_Y0, vx1 - ox - 2000.0 + 4, 667), Rect2(1998, 0, 2, 667), tint)
	# chão abaixo da imagem (se a tela for mais alta que a paisagem)
	if BG_Y0 + 667.0 < H + 40.0:
		R(vx0 - 4, BG_Y0 + 666.0, vx1 - vx0 + 8, H, Color("4a2a18") * tint)


func _night_overlay() -> void:
	var dark := 1.0 - _light()
	if dark <= 0.01: return
	R(vx0 - 4, -40, vx1 - vx0 + 8, H + 80, Color(0.02, 0.04, 0.16, dark * 0.30))
	# lanternas brilham mais de noite (por cima do escurecimento)
	for lp in [Vector2(ox + 138, BG_Y0 + 372), Vector2(ox + 262, BG_Y0 + 382), Vector2(ox + 343, BG_Y0 + 450), Vector2(ox + 666, BG_Y0 + 452)]:
		_glow(lp, 14.0, Color("ffb347"), (0.10 + 0.22 * dark) * (1.0 + 0.3 * sin(t * 7.0 + lp.x)))


# ---------- mina: entrada no morro (imagem de fundo), broca que vai e volta, recepção/estoque ----------
const BROCA_S := 0.38
const PORTAL_X := 285.0     # a partir daqui a broca "entra" na mina (some atrás da parede)
const RECEP_X := 650.0      # porta da recepção (estoque)
const DRILL_V := 95.0       # velocidade da broca (px/s)


func _p(ix: float, iy: float) -> Vector2:  # coordenadas da imagem de fundo -> tela
	return Vector2(ox + ix, BG_Y0 + iy)


func _mine() -> void:
	var l: int = game.lv[0]
	# placa de madeira com o nível, no lintel da entrada
	var pc := _p(178, 338)
	R(pc.x - 27, pc.y - 9, 54, 18, Color("6b4a2b")); R(pc.x - 27, pc.y - 9, 54, 3, Color("8a6238"))
	draw_rect(Rect2(pc.x - 27, pc.y - 9, 54, 18), Color("3d2a16"), false, 1.0)
	R(pc.x - 24, pc.y - 6, 2, 2, Color("c8b48a")); R(pc.x + 22, pc.y - 6, 2, 2, Color("c8b48a"))
	_txt("Nv %d" % l, Vector2(pc.x, pc.y + 4), 11, Color("f2e3bf"))
	if l < 1:
		_plate("Clique na mina para minerar", _p(178, 300))
	else:
		_drill(l)
	_reception()


func _drill(l: int) -> void:
	var st: int = game.stage_of(l)
	var w: float = broca_tex[st].get_width() * BROCA_S
	var h: float = broca_tex[st].get_height() * BROCA_S
	var rail_y := BG_Y0 + 478.0
	var cl := ox + PORTAL_X            # esquerda: parede da mina
	var cr := ox + RECEP_X             # direita: porta da recepção
	var dist := (cr - (cl - w))        # percurso entre "escondida na recepção" e "escondida na mina"
	var tt := dist / DRILL_V
	var t_in := 3.0                    # tempo dentro da mina (minerando)
	var t_out := 2.0                   # tempo dentro da recepção (descarregando)
	var ph: float = fmod(anim[0], 2.0 * tt + t_in + t_out)
	var x := cr
	var left := true                   # virada para a esquerda (indo para a mina) ou direita (voltando)
	if ph < tt:                        # sai da recepção de frente e vai para a mina
		x = lerpf(cr, cl - w, ph / tt)
	elif ph < tt + t_in:               # dentro da mina
		x = cl - w
		if randf() < 0.25: parts.append({"p": Vector2(cl + 4, rail_y - 14), "v": Vector2(randf_range(0.5, 2.5), randf_range(-2, 0)), "l": 0.5, "c": Color("8a6a44")})
	elif ph < 2.0 * tt + t_in:         # sai da mina de frente e volta para a recepção
		left = false
		x = lerpf(cl - w, cr, (ph - tt - t_in) / tt)
	else:                              # dentro da recepção
		x = cr
		left = false
	var tex: Texture2D = broca_tex_l[st] if left else broca_tex[st]
	var vl := maxf(x, cl)
	var vr := minf(x + w, cr)
	if vr - vl > 0.5:
		var src := Rect2((vl - x) / BROCA_S, 0, (vr - vl) / BROCA_S, tex.get_height())
		draw_texture_rect_region(tex, Rect2(vl, rail_y - h, vr - vl, h), src)


# recepção: prédio onde a broca descarrega; o silo mostra o estoque de minério
func _reception() -> void:
	var st: float = game.st[0]
	var cap: float = game.cap_max()
	var fill := clampf(st / cap, 0.0, 1.0)
	var dark := 1.0 - _light()
	# salão de pedra ao nível do túnel, com a porta em arco por onde a broca entra
	var hall := Rect2(_p(644, 424), Vector2(104, 56))
	draw_rect(hall, Color("4a505c"))
	for r in 4:
		for c in 6:
			var bx := hall.position.x + c * 18 + (9 if r % 2 else 0)
			draw_rect(Rect2(bx, hall.position.y + r * 14, 17, 13), Color("555c69") if (r + c) % 2 else Color("4a505c"), false, 1.0)
	R(hall.position.x, hall.position.y - 3, 104, 4, Color("6b4a2b"))
	var door := _p(650, 446)
	R(door.x - 4, door.y, 38, 34, Color("0d1117")); draw_circle(door + Vector2(15, 0), 19, Color("0d1117"))
	draw_arc(door + Vector2(15, 0), 20, PI, TAU, 18, Color("3d2a16"), 3.0)
	# prédio de madeira acima do chão: telhado, placa e silo com o nível do minério
	var bp := _p(656, 384)
	R(bp.x, bp.y, 80, 40, Color("6a5a48"))
	for k in range(0, 80, 10): R(bp.x + k, bp.y, 1, 40, Color(0, 0, 0, 0.18))
	draw_colored_polygon(PackedVector2Array([_p(650, 384), _p(696, 360), _p(742, 384)]), Color("3a3f4a"))
	draw_polyline(PackedVector2Array([_p(650, 384), _p(696, 360), _p(742, 384)]), Color("6b4a2b"), 3.0)
	R(bp.x + 8, bp.y + 7, 64, 12, Color("2d2418"))
	_txt("FERRO", Vector2(bp.x + 40, bp.y + 17), 9, Color("ffd86b"))
	var win := Rect2(bp.x + 8, bp.y + 22, 64, 17)
	draw_rect(win, Color("0b1016"))
	# minério visível no silo: sobe conforme o estoque enche
	var fh := win.size.y * fill
	if fh > 0.5:
		draw_rect(Rect2(win.position.x, win.end.y - fh, win.size.x, fh), Color("6a5a4a"))
		for k in int(fill * 40.0):
			var cx := win.position.x + _h(k * 1.7) * (win.size.x - 4)
			var cy := win.end.y - 2 - _h(k * 3.1 + 5) * maxf(1.0, fh - 3)
			R(cx, cy, 3, 2, Color("b8c0cc") if k % 3 else Color("c9793a"))
	draw_rect(win, Color("8a97ab"), false, 1.0)
	_txt("%d / %s" % [int(st), game.fmt(cap)], Vector2(bp.x + 40, bp.y + 34), 9, Color.WHITE)
	# calha de saída para a esteira
	draw_colored_polygon(PackedVector2Array([_p(736, 408), _p(764, 408), _p(764, 419), _p(742, 419)]), Color("555a64"))
	_glow(_p(696, 372), 14.0, Color("ffb347"), 0.10 + 0.22 * dark)


func _plate(text: String, p: Vector2) -> void:
	var sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	R(p.x - sz.x / 2 - 8, p.y - 13, sz.x + 16, 20, Color(0.02, 0.05, 0.09, 0.75))
	_txt(text, p, 12, Color("e8eaf0"))


# ---------- andares futuristas (cortes laterais, como a referência, mas em aço + neon) ----------
const ACC := ["", "ff8a3a", "5ab0ff", "9aa8ff", "5affd1", "3adfff", "ffd86b", "7a9cff", "5aff8a", "ff5a7a", "ff9a3a", "c78aff"]


func _glow(p: Vector2, r: float, c: Color, a: float) -> void:
	draw_circle(p, r, Color(c.r, c.g, c.b, a * 0.5))
	draw_circle(p, r * 0.55, Color(c.r, c.g, c.b, a))


func _unit(f: int, px: float, b: float, a: float, j: int, on: bool) -> void:  # b = chão da sala
	var acc := Color(ACC[f])
	match f:
		1:  # forno de plasma
			R(px - 12, b - 20, 24, 20, Color("2f2a2e")); R(px - 12, b - 20, 24, 3, Color("555a66"))
			var fc := Color("ff8a2a") if (on and sin(a * 8 + j) > 0) else (Color("ff6a1a") if on else Color("553322"))
			R(px - 8, b - 16, 16, 11, fc)
			if on: _glow(Vector2(px, b - 10), 10, acc, 0.22)
			R(px - 3, b - 24, 6, 4, Color("555a66"))
		2:  # prensa hidráulica
			var d := absf(sin(a * 3 + j)) * 8 if on else 0.0
			R(px - 13, b - 22, 3, 22, Color("4a5568")); R(px + 10, b - 22, 3, 22, Color("4a5568"))
			R(px - 10, b - 22, 20, 4, Color("8fb8ff")); R(px - 2, b - 18, 4, 4 + d, Color("aab0bb"))
			R(px - 9, b - 10 + d * 0.0, 18, 3, Color("cfd8e2")); R(px - 12, b - 3, 24, 3, Color("2f3a4a"))
		3:  # braço robótico + parafusos
			R(px - 11, b - 4, 22, 4, Color("2f3a4a"))
			var pv := Vector2(px - 6, b - 6)
			var a1 := -1.1 + sin(a * 2 + j) * 0.5
			var el := pv + Vector2(cos(a1), sin(a1)) * 12
			var a2 := a1 + 1.3 + sin(a * 3) * 0.3
			var hd := el + Vector2(cos(a2), sin(a2)) * 10
			_line(pv, el, acc, 3.0); _line(el, hd, Color("c8ccff"), 3.0)
			draw_circle(pv, 3, Color("556"))
			draw_circle(el, 2.5, Color("556"))
			_hex(hd, 3)
			for m in 2: _hex(Vector2(px + 4 + m * 6, b - 6), 2.5)
		4:  # engrenagens com brilho ciano
			if on: _glow(Vector2(px, b - 12), 13, acc, 0.12)
			_gear(Vector2(px - 7, b - 12), 7, a * 2)
			_gear(Vector2(px + 8, b - 12), 6, -a * 2 + 0.4)
		5:  # tanque criogênico
			R(px - 7, b - 22, 14, 22, Color("16313c"))
			var lv: float = 12.0 + 4.0 * sin(a * 2 + j) if on else 12.0
			R(px - 6, b - 1 - lv, 12, lv, Color(0.23, 0.87, 1.0, 0.8))
			R(px - 6, b - 21, 2, 18, Color(1, 1, 1, 0.25))
			R(px - 8, b - 24, 16, 3, Color("6a7a82")); R(px - 8, b - 2, 16, 2, Color("6a7a82"))
		6:  # célula de soldagem do casco
			R(px - 14, b - 14, 28, 6, Color("9aa4b4")); R(px - 14, b - 8, 28, 3, Color("6a7384"))
			for m in 4: R(px - 12 + m * 8, b - 12, 2, 2, Color("556"))
			var wx: float = px + sin(a * 3 + j) * 10 if on else px
			_line(Vector2(px, b - 23), Vector2(wx, b - 15), Color("c8ccd6"), 2.0)
			if on:
				_glow(Vector2(wx, b - 14), 4, acc, 0.8)
				if randf() < 0.25: parts.append({"p": Vector2(wx, b - 14), "v": Vector2(randf_range(-2, 2), randf_range(-3, -1)), "l": 0.4, "c": Color("ffd86b")})
		7:  # bancada de teste do motor (chama de plasma)
			R(px - 5, b - 23, 10, 10, Color("8a94a8"))
			_tri(Vector2(px - 7, b - 13), Vector2(px + 7, b - 13), Vector2(px + 10, b - 4), Color("555a66"))
			_tri(Vector2(px - 7, b - 13), Vector2(px - 10, b - 4), Vector2(px + 10, b - 4), Color("555a66"))
			if on:
				R(px - 3, b - 4, 6, 4 + randf() * 4, Color("7ab0ff")); _glow(Vector2(px, b - 2), 9, acc, 0.25)
		8:  # rack de servidores + chip holográfico
			R(px - 10, b - 22, 20, 22, Color("1d2733")); R(px - 10, b - 22, 20, 2, Color("3a4556"))
			for m in 3:
				for k in 2:
					var blink: bool = on and sin(a * 6 + m * 2 + k + j) > 0
					R(px - 7 + k * 8, b - 18 + m * 6, 4, 3, Color("5aff8a") if blink else Color("1f3a2a"))
			var ch := Vector2(px + 15, b - 13 + sin(a * 2) * 2)
			var ang := a * 2.0
			var pts := PackedVector2Array([ch + Vector2(0, -5).rotated(ang), ch + Vector2(5, 0).rotated(ang), ch + Vector2(0, 5).rotated(ang), ch + Vector2(-5, 0).rotated(ang)])
			draw_colored_polygon(pts, Color(acc.r, acc.g, acc.b, 0.6 if on else 0.2))
		9:  # cortador a laser de aletas
			R(px - 15, b - 4, 30, 4, Color("2f3a4a"))
			_tri(Vector2(px - 8, b - 4), Vector2(px + 8, b - 4), Vector2(px - 8, b - 16), Color("d04a5a"))
			R(px - 15, b - 21, 30, 3, Color("4a5568"))
			var lx: float = px - 12 + ((sin(a * 2 + j) + 1) / 2) * 24 if on else px
			R(lx - 2, b - 20, 4, 4, Color("ff5a7a"))
			if on: _line(Vector2(lx, b - 16), Vector2(lx, b - 5), Color(1, 0.35, 0.45, 0.85), 1.0)
		10:  # placa cerâmica de escudo térmico
			R(px - 15, b - 13, 30, 11, Color("3a3a40")); R(px - 15, b - 15, 30, 3, Color("555560"))
			var hc := Color("ff9a3a") if (on and sin(a * 5 + j) > 0) else Color("7a3a1a")
			R(px - 13, b - 9, 26, 2, hc)
			if on:
				for m in 3: R(px - 10 + m * 9 + sin(a * 4 + m) * 2, b - 21 + (m % 2) * 2, 2, 5, Color(1, 0.6, 0.25, 0.25))
		11:  # cápsula da cabine com domo de vidro
			R(px - 10, b - 8, 20, 8, Color("b8c0cc"))
			_tri(Vector2(px - 10, b - 8), Vector2(px + 10, b - 8), Vector2(px, b - 22), Color("dde2ea"))
			draw_circle(Vector2(px, b - 6), 4.0, Color("7ac0ff") if on else Color("3a5a7a"))
			R(px + 13, b - 18, 8, 10, Color(acc.r, acc.g, acc.b, 0.25 if on else 0.08))


func _floor(f: int) -> void:
	var l: int = game.lv[f]
	var st: int = game.stage_of(l)
	var g := _fl(f)
	var w: float = g.w
	var y: float = g.y
	var x0: float = g.x0
	var acc := Color(ACC[f])
	var built: bool = l >= 1   # andar ainda não comprado: sala vazia e apagada
	var on: bool = built and game.run[f] > 0.0
	var gold := st >= 3
	# moldura de aço com rebites
	R(x0, y, w, FH, Color("222a36"))
	R(x0, y, 10, FH, Color("3a4556")); R(x0 + w - 10, y, 10, FH, Color("3a4556"))
	R(x0 + 2, y + 2, 2, FH - 4, Color(1, 1, 1, 0.12)); R(x0 + w - 8, y + 2, 2, FH - 4, Color(1, 1, 1, 0.12))
	for k in 2:
		R(x0 + 5, y + 10 + k * 14, 2, 2, Color("8a97ab")); R(x0 + w - 7, y + 10 + k * 14, 2, 2, Color("8a97ab"))
	# interior escuro com painéis
	var ix := x0 + 10
	var iw := w - 20
	var iy := y + 6
	var ih := FH - 10
	R(ix, iy, iw, ih, Color("0d1219"))
	for k in range(0, int(iw), 26): R(ix + k, iy, 1, ih, Color(1, 1, 1, 0.04))
	R(ix, iy + 1, iw, 3, Color("26313f"))  # tubulação no teto
	# viga superior com fita de neon (pulsa quando produz)
	R(x0, y, w, 6, Color("3a4556"))
	var pulse: float = 0.55 + 0.3 * sin(t * 3.0 + f) if on else 0.22
	if built: R(x0 + 12, y + 3, w - 24, 2, Color("ffd86b") if gold else Color(acc.r, acc.g, acc.b, pulse))
	else: R(x0 + 12, y + 3, w - 24, 2, Color(0.35, 0.4, 0.48, 0.5))
	# piso em grade
	R(ix, y + FH - 5, iw, 4, Color("3a4556"))
	for k in range(0, int(iw), 6): R(ix + k, y + FH - 4, 3, 1, Color("1a212c"))
	# luminárias penduradas
	for k in 3:
		var lx := ix + iw * (k + 0.5) / 3.0
		R(lx, iy + 3, 1, 4, Color("556070")); R(lx - 3, iy + 7, 7, 2, Color("c8d4e4"))
		if built: _glow(Vector2(lx, iy + 10), 9, acc, 0.14 if on else 0.05)
	_floor_belt(f, built, on)
	# máquinas (mais unidades conforme a evolução)
	var ax0 := x0 + 126
	var ax1 := x0 + w - 42
	var n := 1 + st
	if built:
		for j in n:
			_unit(f, ax0 + (ax1 - ax0) * (j + 0.5) / n, y + FH - 5, anim[f], j, on)
	if built and st >= 2:
		draw_rect(Rect2(x0 + 10, y + 6, w - 20, FH - 10), Color("ffd86b") if gold else Color(0.75, 0.8, 0.9, 0.5), false, 1.5)
	if not on: R(ix, iy, iw, ih, Color(0, 0, 0, 0.5 if built else 0.68))
	# placa do andar (nome, nível e eficiência) — compacta, para sobrar espaço para a esteira
	var eff: float = clampf(game.fac_eff[f], 0.0, 1.0)
	R(x0 + 14, y + 7, 106, 15, Color(0.02, 0.05, 0.09, 0.85))
	draw_rect(Rect2(x0 + 14, y + 7, 106, 15), Color(acc.r, acc.g, acc.b, 0.5 if built else 0.2), false, 1.0)
	var fs: int = 9 if game.F[f].short.length() > 8 else 10
	if built:
		_txt("%s · Nv %d" % [game.F[f].short, l], Vector2(x0 + 67, y + 17), fs, Color.WHITE if on else Color("ff8a8a"))
		R(x0 + 16, y + 19, 102, 2, Color(1, 1, 1, 0.15))
		R(x0 + 16, y + 19, 102 * eff, 2, Color("5ad19a") if eff > 0.9 else (Color("ffd86b") if eff > 0.5 else Color("ff6b6b")))
	else:
		_txt("%s · inativo" % game.F[f].short, Vector2(x0 + 67, y + 17), fs, Color(0.55, 0.6, 0.68))
	if flash[f] > 0.0:
		R(x0 - 6, y - 2, w + 12, FH + 4, Color(1, 1, 1, flash[f] * 0.6))
		flash[f] = maxf(0.0, flash[f] - 0.03)


func _belt_dots(a: Vector2, b: Vector2, on: bool, col: Color, spacing := 34.0, items: Array = [], lift := 0.0) -> void:  # itens andando de a para b
	var d := b - a
	var len := d.length()
	if len < 2.0: return
	var n := maxi(1, int(len / spacing))
	var dir := d / len
	for m in n:
		var u := fmod((t * 35.0 if on else 0.0) + m * len / n, len)
		var p := a + dir * u + Vector2(0, lift)
		var id: String = items[m % items.size()] if items.size() > 0 else ""
		if id != "" and item_tex.has(id):
			var tx: Texture2D = item_tex[id]
			var k := 24.0 / maxf(tx.get_width(), tx.get_height())   # maior lado = 24 px
			var ww := tx.get_width() * k
			var hh := tx.get_height() * k
			draw_texture_rect(tx, Rect2(p.x - ww / 2, p.y - hh / 2, ww, hh), false)
		else:
			var c := Color(ITEM_COL[id]) if id != "" else col
			R(p.x - 3, p.y - 3, 6, 6, c)


# Fluxo dos itens (como no desenho): o minério entra na fundição pela esquerda; dentro de cada andar a esteira
# cruza a sala; o item produzido sai pelo lado oposto e um elevador o leva ao andar de cima, que o recebe
# pelo mesmo lado. Os andares ímpares entram pela esquerda e saem pela direita; os pares, o contrário.
# Depois da cabine, o último elevador leva tudo ao centro de distribuição no telhado.
const LIFT_ITEMS := ["", "barra", "chapa", "parafuso", "engrenagem", "tanque", "casco", "motor", "avionica", "aleta", "escudo", "cabine"]


func _item(id: String, p: Vector2, maxside := 22.0) -> void:
	if item_tex.has(id):
		var tx: Texture2D = item_tex[id]
		var k := maxside / maxf(tx.get_width(), tx.get_height())
		draw_texture_rect(tx, Rect2(p.x - tx.get_width() * k / 2, p.y - tx.get_height() * k / 2, tx.get_width() * k, tx.get_height() * k), false)
	else:
		R(p.x - 4, p.y - 4, 8, 8, Color(ITEM_COL[id]))


func _bely(f: int) -> float:  # altura (centro) da esteira do andar f
	return _fl(f).y + FH - 6.0


func _floor_belt(f: int, built: bool, on: bool) -> void:
	var g := _fl(f)
	var by := _bely(f)
	var d := 1.0 if f % 2 == 1 else -1.0
	var xa: float = g.x0 - 2.0
	var xb: float = g.x0 + g.w + 2.0
	R(xa, by - 2, xb - xa, 5, Color("2a313c")); R(xa, by - 3, xb - xa, 1, Color(1, 1, 1, 0.14))
	if not built: return
	var in_id: String = "ferro" if f == 1 else LIFT_ITEMS[f - 1]
	var out_id: String = LIFT_ITEMS[f]
	var len := xb - xa
	var n := maxi(3, int(len / 30.0))
	for m in n:
		var sdist := fmod((t * 32.0 if on else 0.0) + m * len / n, len)
		var x := xa + sdist if d > 0.0 else xb - sdist
		_item(in_id if sdist < len / 2.0 else out_id, Vector2(x, by - 10), 14.0)


func _lift(k: int) -> void:  # elevador do andar k para o k+1 (k = 11: sobe até o centro de distribuição no telhado)
	var g1 := _fl(k)
	var side := 1.0 if k % 2 == 1 else -1.0           # ímpar: sai pela direita; par: pela esquerda
	var cx := TX + side * 160.0
	var y_out := _bely(k)
	var y_in: float
	var wall2 := 0.0
	if k < game.ASM - 1:
		var g2 := _fl(k + 1)
		y_in = _bely(k + 1)
		wall2 = g2.x0 + g2.w if side > 0.0 else g2.x0
	else:
		y_in = GY - (game.ASM - 1) * FH - 12.0           # entrada do centro de distribuição
		wall2 = TX + 150.0
	var wall1: float = g1.x0 + g1.w if side > 0.0 else g1.x0
	var on: bool = game.lv[k] >= 1
	var rail := Color("5a6474") if on else Color("3a4250")
	var bc := Color("2a313c")
	R(minf(wall1, cx) - 2, y_out - 2, absf(cx - wall1) + 4, 5, bc)        # saída do andar até o poço
	R(minf(wall2, cx) - 2, y_in - 2, absf(cx - wall2) + 4, 5, bc)         # poço até a entrada do próximo andar
	_line(Vector2(cx - 11, y_in - 9), Vector2(cx - 11, y_out + 8), rail, 2.0)
	_line(Vector2(cx + 11, y_in - 9), Vector2(cx + 11, y_out + 8), rail, 2.0)
	R(cx - 12, y_out + 6, 24, 3, rail); R(cx - 12, y_in - 11, 24, 3, rail)
	if not on: return
	var cyc := 3.0    # sobe devagar com o item e desce vazio
	var ph := fmod(anim[k], cyc) / cyc
	var up := ph < 0.65
	var u := smoothstep(0.0, 1.0, ph / 0.65) if up else 1.0 - smoothstep(0.0, 1.0, (ph - 0.65) / 0.35)
	if game.run[k] <= 0.0 and ph > 0.05: u = 0.0
	var cy: float = lerpf(y_out, y_in, u)
	R(cx - 10, cy - 10, 20, 20, Color(0.05, 0.08, 0.13, 0.9))
	draw_rect(Rect2(cx - 10, cy - 10, 20, 20), Color("8a97ab"), false, 1.5)
	if up and game.run[k] > 0.0: _item(LIFT_ITEMS[k], Vector2(cx, cy), 15.0)


func _belts() -> void:
	var belt_c := Color("2a313c")
	# minério: da recepção da mina até a entrada da fundição (esquerda do andar 1), na altura da esteira do andar
	var by := _bely(1)
	var bx0: float = ox + 764.0
	var tl: float = _fl(1).x0 - 2.0
	if tl > bx0:
		R(bx0, by - 2, tl - bx0, 5, belt_c); R(bx0, by - 3, tl - bx0, 1, Color(1, 1, 1, 0.14))
		_belt_dots(Vector2(bx0, by), Vector2(tl, by), game.lv[1] >= 1 and game.run[1] > 0.0, Color("9a8f80"), 34.0, ["ferro"], -8.0)
	for k in range(1, game.ASM): _lift(k)
	_dist_center()
	# com a base do foguete: um elevador leva os itens, um por vez, do centro de distribuição até a base
	if game.lv[game.ASM] >= 1:
		var fx := TX + 200.0
		var rt: float = GY - (game.ASM - 1) * FH
		var ytop := rt - 27.0
		var ygr := GY - 6.0
		var ax := AX - 62.0
		var rail := Color("7a8494")
		R(TX + 120, ytop - 2, fx - (TX + 120), 5, belt_c)              # esteira suspensa saindo do centro
		_line(Vector2(fx - 11, ytop - 9), Vector2(fx - 11, ygr + 4), rail, 2.0)
		_line(Vector2(fx + 11, ytop - 9), Vector2(fx + 11, ygr + 4), rail, 2.0)
		R(fx - 12, ytop - 11, 24, 3, rail)
		R(fx - 12, ygr - 2, ax - fx + 12, 5, belt_c)                   # esteira do chão até a base
		var ids := ["tanque", "casco", "motor", "avionica", "aleta", "escudo", "cabine"]
		var l1 := ygr - ytop
		var l2 := ax - fx
		var cyc := (l1 + l2) / 55.0 + 1.5                              # devagar: um item por vez
		var trip := int(anim[game.ASM] / cyc)
		var ph := fmod(anim[game.ASM], cyc) / cyc
		var d := minf(1.0, ph / 0.92) * (l1 + l2)
		var id: String = ids[trip % ids.size()]
		if game.run[game.ASM] > 0.0 or ph > 0.02:
			if d < l1:
				var cp := Vector2(fx, ytop + d)
				R(cp.x - 11, cp.y - 11, 22, 22, Color(0.05, 0.08, 0.13, 0.9))
				draw_rect(Rect2(cp.x - 11, cp.y - 11, 22, 22), Color("b8c0cc"), false, 1.5)
				_item(id, cp, 17.0)
			else:
				_item(id, Vector2(fx + (d - l1), ygr - 8), 20.0)


func _dist_center() -> void:  # centro de distribuição no telhado: recebe os itens pelo elevador da cabine
	var rt: float = GY - (game.ASM - 1) * FH
	var x0 := TX + 52.0
	R(x0, rt - 40, 98, 34, Color("2b3340")); R(x0, rt - 40, 98, 4, Color("4a5568"))
	R(x0 + 4, rt - 34, 90, 2, Color(0.35, 0.85, 1.0, 0.5 + 0.3 * sin(t * 3.0)))
	draw_rect(Rect2(x0 + 6, rt - 30, 58, 20), Color("0b1016")); draw_rect(Rect2(x0 + 6, rt - 30, 58, 20), Color("8a97ab"), false, 1.0)
	var ids := []
	for f in range(1, game.ASM):
		if game.lv[f] >= 1: ids.append(LIFT_ITEMS[f])
	if ids.size() > 0:
		var i := int(t * 0.9) % ids.size()
		_item(ids[i], Vector2(x0 + 35, rt - 20), 17.0)
		_txt("%d itens" % ids.size(), Vector2(x0 + 80, rt - 17), 9, Color("c8d4e4"))
	_txt("DISTRIBUIÇÃO", Vector2(x0 + 49, rt - 43), 8, Color("8a97ab"))


func _pad_base() -> void:  # base da plataforma: sempre pronta
	var dark := 1.0 - _light()
	# fundação de concreto com faixas de aviso
	R(AX - 78, GY - 6, 156, 6, Color("4a505c"))
	R(AX - 72, GY - 14, 144, 9, Color("6b7382")); R(AX - 72, GY - 14, 144, 2, Color("8a94a6"))
	for k in 14:
		R(AX - 70 + k * 10, GY - 10, 5, 4, Color("ffb547") if k % 2 == 0 else Color("20242c"))
	R(AX - 16, GY - 15, 32, 4, Color("12151b"))  # calha de exaustão
	# tanques de combustível esféricos de cada lado, com tubulação
	for side in [-1, 1]:
		var cx: float = AX + side * 98.0
		draw_circle(Vector2(cx, GY - 30), 15, Color("b8c0cc")); draw_circle(Vector2(cx - 4, GY - 34), 6, Color("e8ecf5"))
		draw_arc(Vector2(cx, GY - 30), 15, 0, TAU, 20, Color("6a7384"), 2.0)
		_line(Vector2(cx - 8, GY - 16), Vector2(cx - 10, GY - 6), Color("6a7384"), 3.0)
		_line(Vector2(cx + 8, GY - 16), Vector2(cx + 10, GY - 6), Color("6a7384"), 3.0)
		_line(Vector2(cx - side * 15, GY - 24), Vector2(AX + side * 60, GY - 10), Color("8a94a6"), 3.0)
		# para-raios com luz piscando
		_line(Vector2(cx + side * 26, GY), Vector2(cx + side * 26, GY - 80), Color("6a7384"), 2.0)
		if sin(t * 3.0 + side) > 0: R(cx + side * 26 - 2, GY - 84, 4, 4, Color("ff4a4a"))
		_glow(Vector2(cx + side * 26, GY - 74), 10.0, Color("fff3a8"), 0.04 + 0.22 * dark)


func _claw(p: Vector2, dir: float, ext: float, open: float) -> void:  # braço com garra; dir = -1 (direita -> esquerda) ou 1
	var reach := 26.0 * ext
	var tip := p + Vector2(dir * reach, 0)
	_line(p, tip, Color("9aa4b4"), 4.0)
	_line(p + Vector2(0, -3), tip + Vector2(0, -3), Color(1, 1, 1, 0.25), 1.0)
	var o := 3.0 + 4.0 * open
	_line(tip, tip + Vector2(dir * 7, -o), Color("ffb547"), 3.0)
	_line(tip, tip + Vector2(dir * 7, o), Color("ffb547"), 3.0)


func _assembly() -> void:
	var l: int = game.lv[game.ASM]
	_pad_base()
	if l < 1:
		_txt("Montagem do foguete · bloqueada", Vector2(AX, GY + 18), 11, Color(1, 1, 1, 0.45))
		return
	var py := GY - 14
	var inst: Dictionary = game.inst
	var req: Dictionary = game.REQ
	var fr := func(k: String) -> float: return float(inst[k]) / req[k]
	var launch: float = game.launch
	var working: bool = game.run[game.ASM] > 0.0 and launch < 0.0
	# colunas de treliça com garras que montam o foguete
	for side in [-1, 1]:
		var cx: float = AX + side * 56.0
		_line(Vector2(cx - 5, py), Vector2(cx - 5, py - 280), Color("5a6474"), 3.0)
		_line(Vector2(cx + 5, py), Vector2(cx + 5, py - 280), Color("5a6474"), 3.0)
		var yy := py - 10.0
		var k := 0
		while yy > py - 280:
			_line(Vector2(cx - 5, yy), Vector2(cx + 5, yy - 10), Color("4a5464"), 1.5)
			_line(Vector2(cx + 5, yy), Vector2(cx - 5, yy - 10), Color("4a5464"), 1.5)
			yy -= 10.0; k += 1
		R(cx - 8, py - 284, 16, 5, Color("7a8494"))
		if sin(t * 4.0 + side) > 0: R(cx - 2, py - 290, 4, 4, Color("ffb547"))
		for a_i in 4:  # 4 garras por coluna, em alturas diferentes
			var ay: float = py - 40.0 - a_i * 62.0
			var ext: float = 0.35 + 0.65 * (0.5 + 0.5 * sin(t * 2.2 + a_i * 1.4 + side)) if working else (0.0 if launch >= 3.0 else 0.12)
			_claw(Vector2(cx - side * 5, ay), -side, ext, 0.5 + 0.5 * sin(t * 6.0 + a_i))
			if working and ext > 0.8 and randf() < 0.12:
				parts.append({"p": Vector2(cx - side * (5 + 26 * ext), ay), "v": Vector2(randf_range(-2, 2), randf_range(-3, -1)), "l": 0.4, "c": Color("ffd86b")})
	if game.launch_ready():   # foguete pronto: o jogador decide a hora de lançar
		var br := _launch_rect()
		var pulse := 0.5 + 0.5 * sin(t * 4.0)
		_glow(br.get_center(), 54.0, Color("ff4a4a"), 0.10 + 0.12 * pulse)
		R(br.position.x, br.position.y, br.size.x, br.size.y, Color(0.75 + 0.2 * pulse, 0.16, 0.16))
		draw_rect(br, Color("ffd0d0"), false, 2.0)
		_txt("LANÇAR FOGUETE", br.get_center() + Vector2(0, 5), 13, Color.WHITE)
		_txt("clique para decolar", br.get_center() + Vector2(0, 26), 10, Color(1, 1, 1, 0.75))
	var dy := pow(launch - 6.0, 2) * 70.0 if launch > 6.0 else 0.0
	if launch >= 6.0 and not launched:
		launched = true
		game.sfx("launch")
	draw_set_transform_matrix(base * Transform2D(0.0, Vector2(0, -dy)))
	var bx := AX - 20
	var bw := 40.0
	var eng := 48.0
	var hull := 130.0
	var nose := 52.0
	var hy := py - eng - hull
	var oc := Color(1, 1, 1, 0.33)
	_dashed(bx, hy, bw, hull, oc)
	draw_dashed_line(Vector2(bx, hy), Vector2(AX, hy - nose), oc, 1.5, 4.0)
	draw_dashed_line(Vector2(AX, hy - nose), Vector2(bx + bw, hy), oc, 1.5, 4.0)
	_dashed(bx + 4, py - eng, bw - 8, eng, oc)
	var hc: float = hull * fr.call("casco")
	if hc > 0.0:
		R(bx, hy + hull - hc, bw, hc, Color("eef0f4")); R(bx, hy + hull - hc, 5, hc, Color.WHITE)
	if hc > 10.0:
		var y := hy + hull - 8
		while y > hy + hull - hc:
			R(bx, y, bw, 3, Color("cc3333")); y -= 22
	var tc: float = hull * 0.55 * fr.call("tanque")
	if tc > 0.0:
		R(bx + 8, hy + hull - 8 - tc, bw - 16, tc, Color("5aa0e0")); R(bx + 8, hy + hull - 8 - tc, 4, tc, Color("88aacc"))
	var fm: float = fr.call("motor")
	for k in 3:
		var ex := bx + 8 + k * 12
		if fm > k / 3.0:
			_tri(Vector2(ex - 2, py - eng + 8), Vector2(ex + 10, py - eng + 8), Vector2(ex + 4, py - 2), Color("888899") if fm >= (k + 1) / 3.0 else Color("666677"))
			R(ex, py - eng, 8, 10, Color("aaaabb"))
	var av: float = fr.call("avionica")
	_tri(Vector2(bx, hy), Vector2(bx + bw, hy), Vector2(AX, hy - nose), Color(0.8, 0.2, 0.2, 0.15 + 0.85 * av))
	# aletas (projeto + preenchimento progressivo)
	var fa: float = fr.call("aleta")
	var fl_a := PackedVector2Array([Vector2(bx, py - 30), Vector2(bx - 14, py - eng + 10), Vector2(bx, py - eng + 10)])
	var fl_b := PackedVector2Array([Vector2(bx + bw, py - 30), Vector2(bx + bw + 14, py - eng + 10), Vector2(bx + bw, py - eng + 10)])
	for poly in [fl_a, fl_b]:
		draw_colored_polygon(poly, Color(0.8, 0.2, 0.2, 0.08 + 0.92 * fa))
		draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[0]]), oc, 1.0)
	# escudo térmico: faixa escura entre o casco e os motores
	var fe: float = fr.call("escudo")
	R(bx - 3, py - eng - 3, bw + 6, 8, Color(1, 1, 1, 0.12))
	R(bx - 3, py - eng - 3, (bw + 6) * fe, 8, Color("3a3a40"))
	if fe > 0.0: R(bx - 3, py - eng + 3, (bw + 6) * fe, 2, Color("ff8a2a"))
	# cabine de comando: 3 janelas no alto do casco
	var fc: float = fr.call("cabine")
	for k in 3:
		var wp := Vector2(AX, hy + 16 + k * 20)
		draw_arc(wp, 6.0, 0.0, TAU, 16, oc, 1.5)
		if fc > k / 3.0: draw_circle(wp, 5.0, Color("7ac0ff"))
	if launch >= 3.0:
		var p := 1.0 if launch > 6.0 else (launch - 3.0) / 3.0
		R(AX - 8, py, 16, 8 + p * 40 * (randf() + 0.5), Color("ffb547"))
		R(AX - 4, py, 8, 4 + p * 30 * (randf() + 0.5), Color("fff3b0"))
		for i in 2:
			parts.append({"p": Vector2(AX + randf_range(-8, 8), py + 20 - dy), "v": Vector2(randf_range(-3, 3), randf_range(1, 3)), "l": 0.9, "c": Color("c8ccd6")})
	draw_set_transform_matrix(base)
	if launch >= 0.0 and launch < 6.0:
		_txt(str(maxi(1, ceili(6.0 - launch))), Vector2(AX, GY - 330), 26, Color("ffb547"))
	_txt("Montagem · Nv %d" % l, Vector2(AX, GY + 18), 11, Color("dddddd"))
	if flash[game.ASM] > 0.0:
		R(AX - 70, GY - 330, 140, 330, Color(1, 1, 1, flash[game.ASM] * 0.6))
		flash[game.ASM] = maxf(0.0, flash[game.ASM] - 0.03)
