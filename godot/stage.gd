extends Control
## Cena: mina (esquerda), torre com um andar por fábrica (centro) e montagem do foguete (direita).
## Desenhada em coordenadas lógicas 960x520, escalada de forma uniforme e centralizada.

const W := 960.0
const H := 540.0
const GY := 470.0
const MX := 100.0
const AX := 840.0
const TX := 520.0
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


func _ready() -> void:
	clip_contents = true
	font = ThemeDB.fallback_font
	reset_fx()
	for i in 110:
		stars.append(Vector3(_h(i) * W, _h(i + 99) * GY, _h(i + 7) * 1.6 + 0.4))


func reset_fx() -> void:
	anim = []; flash = []; last_st = []
	for f in game.NF:
		anim.append(0.0); flash.append(0.0); last_st.append(game.stage_of(game.lv[f]) if game else -1)
	launched = false
	pops = []; parts = []; smoke = []


func _h(n: float) -> float:
	var s := sin(n * 127.1) * 43758.5
	return s - floor(s)


func _fl(f: int) -> Dictionary:
	var j := f - 1
	var w := 300.0 - j * 4
	return {"w": w, "y": GY - (j + 1) * FH, "x0": TX - w / 2}


func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	var p: Vector2 = (e.position - origin) / sc
	var f := -1
	if p.x < 215: f = 0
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
			parts.append({"p": Vector2(MX + 24, GY - _hill_h(MX + 24)), "v": Vector2(randf_range(-3, 3), randf_range(-5, -1.5)), "l": 1.0, "c": Color("6b4a2e") if i % 2 == 0 else Color("64b04a")})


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
	sc = minf(size.x / W, size.y / H)
	origin = (size - Vector2(W, H) * sc) / 2.0
	base = Transform2D.IDENTITY.scaled(Vector2(sc, sc))
	base.origin = origin + Vector2(randf_range(-shake, shake), randf_range(-shake, shake)) * sc
	draw_set_transform_matrix(base)
	_sky(game.era())
	_mine()
	_belts()
	for f in range(game.ASM - 1, 0, -1): _floor(f)
	var any_run := false
	for f in range(1, game.ASM):
		if game.run[f] > 0.0: any_run = true
	if any_run:
		var rt: float = GY - (game.ASM - 1) * FH
		R(TX - 160, rt - 6, 320, 6, Color("333333"))
		_chimney(TX - 130, rt - 6); _chimney(TX - 105, rt - 6)
	_assembly()
	for s in smoke:
		draw_circle(s.p, s.r, Color(0.8, 0.8, 0.8, maxf(0.0, s.l) * 0.5))
	for p in parts:
		var c: Color = p.c
		c.a = maxf(0.0, p.l)
		R(p.p.x, p.p.y, 3, 3, c)
	for p in pops:
		var col := Color(1, 0.54, 0.54, 1.0 - p.t) if p.v == "sem material" else Color(1, 0.71, 0.28, 1.0 - p.t)
		_txt(p.v, p.p + Vector2(0, -p.t * 50.0), 18, col)


func _sky(e: int) -> void:
	var tops := [[70, 110, 160], [60, 80, 120], [45, 55, 90], [30, 35, 65], [5, 5, 20]]
	var bots := [[190, 205, 215], [170, 170, 180], [150, 140, 140], [120, 100, 90], [25, 20, 50]]
	var top := Color8(tops[e][0], tops[e][1], tops[e][2])
	var bot := Color8(bots[e][0], bots[e][1], bots[e][2])
	var n := 30
	for i in n:
		R(0, GY * i / n, W, GY / n + 1, top.lerp(bot, float(i) / n))
	if e >= 3:
		for s in stars: R(s.x, s.y, s.z, s.z, Color(1, 1, 1, 0.4 if e == 3 else 1.0))
	if e == 4:
		draw_circle(Vector2(830, 110), 50, Color("b05a3a"))
		draw_circle(Vector2(818, 98), 38, Color("e8875a"))
	if e < 3:
		for i in 4:
			var cx := fmod(i * 260.0 + t * 8.0, W + 200.0) - 100.0
			var c := Color(1, 1, 1, 0.5)
			R(cx, 50 + i * 26, 90, 16, c); R(cx + 15, 42 + i * 26, 50, 14, c)
	for i in 32:
		var h := 30.0 + _h(i + 50) * 90.0
		R(i * 30, GY - h, 24, h, Color(0, 0, 0, 0.16))
	R(0, GY, W, H - GY, Color("2b2a2a")); R(0, GY, W, 6, Color("3a3836"))
	for i in range(0, int(W), 48): R(i, GY + 30, 26, 3, Color(1, 1, 1, 0.07))


func _hill_h(x: float) -> float:  # altura do morro (cúpula) em x
	var u := (x - MX) / 88.0
	return 66.0 * pow(maxf(0.0, 1.0 - u * u), 0.7)


func _hill() -> void:
	var top := PackedVector2Array()
	var xx := MX - 88.0
	while xx <= MX + 88.0 + 0.1:
		top.append(Vector2(xx, GY - _hill_h(xx)))
		xx += 4.0
	var body := PackedVector2Array(top)
	body.append(Vector2(MX + 88, GY)); body.append(Vector2(MX - 88, GY))
	draw_colored_polygon(body, Color("6b4a2e"))
	# terra: manchas e pedrinhas
	for i in 26:
		var px := MX - 80 + _h(i * 3.1) * 160.0
		var hh := _hill_h(px)
		if hh < 12.0: continue
		var py := GY - 4 - _h(i * 7.7 + 3) * (hh - 16.0)
		R(px, py, 4 + _h(i) * 4, 3, Color("8a6a44") if i % 3 else Color("4f3620"))
	for i in 5:  # veios de minério
		var px := MX - 60 + _h(i * 5.3 + 1) * 120.0
		var hh := _hill_h(px)
		R(px, GY - 8 - _h(i * 2.9) * (hh - 22.0), 5, 4, Color("b8c0cc"))
	# grama no topo
	var g := PackedVector2Array()
	for p in top: g.append(p + Vector2(0, 3))
	draw_polyline(g, Color("3f8a3a"), 9.0)
	draw_polyline(top, Color("64b04a"), 3.0)
	for i in 14:  # tufos
		var px := MX - 76 + i * 11.5
		var hh := _hill_h(px)
		if hh > 8.0: R(px, GY - hh - 6, 2, 4, Color("64b04a"))


func _mine() -> void:
	var l: int = game.lv[0]
	var st: int = game.stage_of(l)
	_hill()
	if l < 1:  # morro de terra: clique para minerar
		var hp := Vector2(MX + 24, GY - _hill_h(MX + 24))
		var swing := -0.9 + sin(hit / 0.25 * PI) * 1.1 if hit > 0.0 else -0.9
		draw_set_transform_matrix(base * Transform2D(swing, hp))
		_line(Vector2(0, 0), Vector2(0, -34), Color("8a5a2a"), 4.0)  # cabo da picareta
		_line(Vector2(-13, -34), Vector2(13, -34), Color("aab0bb"), 5.0)
		draw_set_transform_matrix(base)
		_txt("Clique no morro para minerar", Vector2(MX, GY + 18), 11, Color("dddddd"))
		return
	var cols := [Color("e5b23a"), Color("e07a2a"), Color("7a8fa8"), Color("d4a72c")]
	var body_c: Color = cols[clampi(st, 0, 3)]
	var n := 1 + st
	for i in n:
		var px: float = MX if n == 1 else MX - 54.0 + 108.0 * i / (n - 1)
		var ys: float = GY - _hill_h(px)
		var mh := 100.0 + st * 10
		var ph: float = anim[0] * 2.4 + i * 1.3
		var d: float = (1.0 - cos(ph)) / 2.0
		var cy: float = lerpf(ys - mh + 8, ys - 26, d)
		var ls := 60.0
		var tip: float = cy + 18 + ls
		# estrutura (trilhos) e topo
		_line(Vector2(px - 8, ys), Vector2(px - 8, ys - mh), Color("666a74"), 3.0)
		_line(Vector2(px + 8, ys), Vector2(px + 8, ys - mh), Color("666a74"), 3.0)
		_line(Vector2(px - 8, ys - mh * 0.5), Vector2(px + 8, ys - mh * 0.5), Color("666a74"), 2.0)
		R(px - 13, ys - mh - 6, 26, 6, body_c)
		_line(Vector2(px, ys - mh), Vector2(px, cy), Color("333333"), 1.5)  # cabo
		# buraco no chão, eixo e broca (só a ponta entra na terra)
		R(px - 10, ys - 1, 20, 5, Color("2a1c10"))
		R(px - 3, cy + 18, 6, ls, Color("9aa0ac"))
		var bt := tip - 26.0
		_tri(Vector2(px - 8, bt), Vector2(px + 8, bt), Vector2(px, tip), Color("c8ccd6"))
		for k in 4:  # espiral da broca girando
			var yy: float = bt + fmod(k * 6.5 + anim[0] * 60.0, 26.0)
			var w: float = 16.0 * (1.0 - (yy - bt) / 26.0)
			R(px - w / 2, yy, w, 2, Color("6a707c"))
		R(px - 11, cy, 22, 18, body_c); R(px - 11, cy, 22, 4, Color(1, 1, 1, 0.25))
		R(px - 4, cy + 7, 8, 6, Color("222222"))
		if tip > ys and game.run[0] > 0.0 and randf() < 0.3:
			parts.append({"p": Vector2(px + randf_range(-7, 7), ys), "v": Vector2(randf_range(-2, 2), randf_range(-4, -1.5)), "l": 0.6, "c": Color("6b4a2e")})
	if st >= 3 and sin(t * 4) > 0: R(MX - 3, GY - _hill_h(MX) - 100 - st * 10 - 16, 6, 6, Color("ff3333"))
	# caçamba na saída da esteira
	R(MX + 78, GY - 26, 22, 26, Color("555560")); R(MX + 76, GY - 30, 26, 5, Color("777785"))
	_txt("Mina · Nv %d" % l, Vector2(MX, GY + 18), 11, Color("dddddd"))


func _unit(f: int, px: float, ry: float, b: float, rh: float, a: float, j: int, on: bool) -> void:
	match f:
		1:
			R(px - 13, b - 22, 26, 22, Color("4a2418"))
			R(px - 9, b - 16, 18, 12, (Color("ff8a2a") if sin(a * 8 + j) > 0 else Color("ff6a1a")) if on else Color("555533"))
			R(px - 5, b - 20, 10, 3, Color("222222"))
		2:
			var d := absf(sin(a * 3 + j)) * 8 if on else 0.0
			R(px - 12, ry + 1, 24, 6, Color("aaaabb")); R(px - 9, ry + 7, 18, d, Color("888899"))
			R(px - 12, b - 5, 24, 5, Color("333333")); R(px - 10, b - 7, 20, 2, Color("cfd8e2"))
		3:
			var d := absf(sin(a * 3 + j)) * 9 if on else 0.0
			R(px - 9, ry + 1, 18, 9, Color("4a6a8a")); R(px - 3, ry + 10, 6, d, Color("aaaabb"))
			for m in 3: _hex(Vector2(px - 9 + m * 9, b - 4), 3)
		4:
			_gear(Vector2(px, ry + rh / 2.0), 7.0 + (j % 2) * 3, a * 2 * (-1 if j % 2 == 1 else 1))
		5:
			R(px - 8, b - 21, 16, 21, Color("9fb0b8")); R(px - 8, b - 21, 4, 21, Color("cfe0e6"))
			R(px - 8, b - 23, 16, 3, Color("6a7a82")); R(px - 8, b - 3, 16, 3, Color("6a7a82"))
		6:
			R(px - 15, b - 20, 30, 20, Color("9aa4b4"))
			for m in 4:
				R(px - 12 + m * 8, b - 17, 3, 3, Color("555566")); R(px - 12 + m * 8, b - 7, 3, 3, Color("555566"))
			R(px - 15, b - 11, 30, 2, Color("6a7384"))
		7:
			R(px - 6, b - 24, 12, 16, Color("aaaabb"))
			_tri(Vector2(px - 8, b - 8), Vector2(px + 8, b - 8), Vector2(px + 11, b - 1), Color("666666"))
			_tri(Vector2(px - 8, b - 8), Vector2(px - 11, b - 1), Vector2(px + 11, b - 1), Color("666666"))
			if on: R(px - 3, b - 1, 6, 3 + randf() * 3, Color("ffb547"))
		9:  # aletas: barbatanas vermelhas
			_tri(Vector2(px - 14, b), Vector2(px - 2, b), Vector2(px - 14, b - 20), Color("cc3333"))
			_tri(Vector2(px + 14, b), Vector2(px + 2, b), Vector2(px + 14, b - 20), Color("cc3333"))
			R(px - 1, b - 14, 2, 14, Color("aaaabb"))
		10:  # escudo térmico: placa escura com brilho de calor
			R(px - 15, b - 12, 30, 12, Color("3a3a40"))
			R(px - 13, b - 10, 26, 3, Color("ff8a2a") if (on and sin(a * 5 + j) > 0) else Color("7a3a1a"))
			R(px - 15, b - 16, 30, 4, Color("555560"))
		11:  # cabine de comando: cápsula com janela
			_tri(Vector2(px - 10, b - 8), Vector2(px + 10, b - 8), Vector2(px, b - 24), Color("dde2ea"))
			R(px - 10, b - 8, 20, 8, Color("c8ccd6"))
			draw_circle(Vector2(px, b - 5), 3.5, Color("7ac0ff") if on else Color("3a5a7a"))
		8:
			R(px - 15, b - 20, 30, 18, Color("1d6b3a"))
			_line(Vector2(px - 12, b - 14), Vector2(px + 12, b - 14), Color("8fdc9f"), 1.0)
			_line(Vector2(px - 12, b - 8), Vector2(px + 4, b - 8), Color("8fdc9f"), 1.0)
			for m in 3: R(px - 11 + m * 9, b - 19, 4, 4, Color("ff5a5a") if (on and sin(a * 6 + m + j) > 0) else Color("5a2a2a"))


func _floor(f: int) -> void:
	var l: int = game.lv[f]
	var st: int = game.stage_of(l)
	var g := _fl(f)
	var w: float = g.w
	var y: float = g.y
	var x0: float = g.x0
	if l < 1:
		_dashed(x0, y, w, FH, Color(1, 1, 1, 0.22))
		_txt("Andar %d · %s · bloqueado" % [f, game.F[f].short], Vector2(TX, y + FH / 2 + 4), 12, Color(1, 1, 1, 0.33))
		return
	R(x0, y, w, FH, Color(COL[f])); R(x0 + 8, y + 6, w - 16, FH - 12, Color("161a22"))
	R(x0 - 4, y + FH - 5, w + 8, 5, Color("d4a72c") if st >= 3 else Color(TR[f]))
	if st >= 2:
		draw_rect(Rect2(x0 + 8, y + 6, w - 16, FH - 12), Color("d4a72c") if st >= 3 else Color("c0c8d4"), false, 2.0)
	var ry := y + 6
	var rh := FH - 12
	var b := ry + rh
	var ax0 := x0 + 18
	var ax1 := x0 + w - 116
	var n := 1 + st
	var on: bool = game.run[f] > 0.0
	for j in n:
		_unit(f, ax0 + (ax1 - ax0) * (j + 0.5) / n, ry, b, rh, anim[f], j, on)
	if not on: R(x0 + 8, y + 6, w - 16, FH - 12, Color(0, 0, 0, 0.55))
	var eff: float = clampf(game.fac_eff[f], 0.0, 1.0)
	R(x0 + w - 108, y + 6, 100, 26, Color(0, 0, 0, 0.7))
	_txt("%s · Nv %d" % [game.F[f].short, l], Vector2(x0 + w - 58, y + 17), 11, Color.WHITE if on else Color("ff8a8a"))
	R(x0 + w - 104, y + 24, 92, 4, Color(1, 1, 1, 0.15))
	R(x0 + w - 104, y + 24, 92 * eff, 4, Color("5ad19a") if eff > 0.9 else (Color("ffd86b") if eff > 0.5 else Color("ff6b6b")))
	if flash[f] > 0.0:
		R(x0 - 6, y - 2, w + 12, FH + 4, Color(1, 1, 1, flash[f] * 0.6))
		flash[f] = maxf(0.0, flash[f] - 0.03)


func _belts() -> void:
	var tl := TX - 150
	if game.lv[1] >= 1:
		R(190, GY - 10, tl - 190, 6, Color("333333"))
		var on: bool = game.run[0] > 0.0
		for m in 7:
			R(190 + fmod((t * 35.0 if on else 0.0) + m * (tl - 190) / 7.0, tl - 190), GY - 16, 6, 6, Color("9a8f80"))
	var top := 0
	for f in range(1, game.ASM):
		if game.lv[f] >= 1: top = f
	if top >= 2:
		var rx := TX - 158
		var y1: float = _fl(top).y + FH / 2
		R(rx, y1, 4, GY - y1, Color("333333"))
		for m in 8:
			R(rx - 1, GY - fmod(t * 30.0 + m * (GY - y1) / 8.0, GY - y1), 6, 4, Color("8a8f9a"))
	if game.lv[game.ASM] >= 1:
		var ax := AX - 60
		var rx := TX + 156
		var y0: float = _fl(maxi(5, top)).y + FH / 2
		var v := GY - 10 - y0
		R(rx, y0, 4, v, Color("333333")); R(rx, GY - 10, ax - rx, 6, Color("333333"))
		var length := v + (ax - rx)
		for m in 10:
			var d := fmod((t * 35.0 if game.run[game.ASM] > 0.0 else 0.0) + m * length / 10.0, length)
			if d < v: R(rx - 1, y0 + d, 5, 5, Color("c8ccd6"))
			else: R(rx + d - v, GY - 16, 5, 5, Color("c8ccd6"))


func _assembly() -> void:
	var l: int = game.lv[game.ASM]
	if l < 1:
		_dashed(AX - 70, GY - 120, 140, 120, Color(1, 1, 1, 0.22))
		_txt("Montagem do foguete · bloqueada", Vector2(AX, GY - 55), 11, Color(1, 1, 1, 0.33))
		return
	var py := GY - 8
	var inst: Dictionary = game.inst
	var req: Dictionary = game.REQ
	var fr := func(k: String) -> float: return float(inst[k]) / req[k]
	R(AX - 60, py, 120, 8, Color("777777"))
	_line(Vector2(AX - 52, py), Vector2(AX - 52, py - 270), Color("666666"), 6.0)
	var yy := py - 14
	while yy > py - 270:
		_line(Vector2(AX - 52, yy), Vector2(AX - 34, yy), Color("555555")); yy -= 18
	var launch: float = game.launch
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
