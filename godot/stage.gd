extends Control
## Cena da fábrica: desenhada em coordenadas lógicas 960x380 e escalada ao tamanho do controle.

const W := 960.0
const H := 380.0
const GY := 300.0
const MX := 110.0

var game: Node
var t := 0.0
var shake := 0.0
var pops: Array = []   # {p, t, v}
var parts: Array = []  # {p, v, l, c}
var smoke: Array = []  # {p, r, l}
var rockets: Array = [] # {i, x, y, v}
var stars: Array = []
var base := Transform2D.IDENTITY


func _ready() -> void:
	clip_contents = true
	for i in 90:
		stars.append(Vector3(_h(i) * W, _h(i + 99) * GY, _h(i + 7) * 1.6 + 0.4))


func _h(n: float) -> float:
	var s := sin(n * 127.1) * 43758.5
	return s - floor(s)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = e.position / _scale()
		var v: float = game.do_click()
		shake = 4.0
		pops.append({"p": p, "t": 0.0, "v": "+" + game.fmt(v)})
		for i in 6:
			parts.append({"p": Vector2(MX, GY - 70), "v": Vector2(randf_range(-3, 3), randf_range(-5, -1)), "l": 1.0, "c": Color("c8ccd6")})


func _scale() -> Vector2:
	return Vector2(size.x / W, size.y / H)


func _process(dt: float) -> void:
	t += dt
	for s in smoke:
		s.p += Vector2(0.2, -0.4) * 60.0 * dt; s.r += 3.6 * dt; s.l -= 0.48 * dt
	smoke = smoke.filter(func(s): return s.l > 0.0)
	for p in parts:
		p.p += p.v * 60.0 * dt; p.v.y += 15.0 * dt; p.l -= 1.8 * dt
	parts = parts.filter(func(p): return p.l > 0.0)
	for p in pops:
		p.t += dt
	pops = pops.filter(func(p): return p.t < 1.0)
	shake *= pow(0.8, dt * 60.0)
	if shake < 0.3: shake = 0.0
	queue_redraw()


func R(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)


func _draw() -> void:
	var off := Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	base = Transform2D.IDENTITY.scaled(_scale())
	base.origin = off * _scale()
	draw_set_transform_matrix(base)
	var e: int = game.era()
	_sky(e)
	_ground()
	for i in 5:
		var st := _stage_of(game.gens[i])
		if st > last_st[i] and last_st[i] >= 0:
			flash[i] = 1.0
			shake = 6.0
		last_st[i] = st
	for i in range(4, -1, -1):
		_building(i)
	_old_machine()
	for s in smoke:
		draw_circle(s.p, s.r, Color(0.8, 0.8, 0.8, maxf(0.0, s.l) * 0.5))
	for p in parts:
		var c: Color = p.c
		c.a = maxf(0.0, p.l)
		R(p.p.x, p.p.y, 3, 3, c)
	var font := ThemeDB.fallback_font
	for p in pops:
		var pos: Vector2 = p.p + Vector2(-20, -p.t * 50.0)
		draw_string(font, pos, p.v, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.71, 0.28, 1.0 - p.t))


func _gear(c: Vector2, r: float, a: float) -> void:
	for i in 4:
		draw_set_transform_matrix(base * Transform2D(a + i * PI / 4.0, c))
		R(-r - 3, -2, 2 * r + 6, 4, Color("b8c0cc"))
	draw_set_transform_matrix(base)
	draw_circle(c, r, Color("b8c0cc"))
	draw_circle(c, r / 3.0, Color("333333"))


func _lerp_col(a: Array, b: Array, k: float) -> Color:
	return Color8(int(lerpf(a[0], b[0], k)), int(lerpf(a[1], b[1], k)), int(lerpf(a[2], b[2], k)))


func _sky(e: int) -> void:
	var tops := [[70, 110, 160], [60, 80, 120], [45, 55, 90], [30, 35, 65], [5, 5, 20]]
	var bots := [[190, 205, 215], [170, 170, 180], [150, 140, 140], [120, 100, 90], [25, 20, 50]]
	var top := _lerp_col(tops[e], tops[e], 0)
	var bot := _lerp_col(bots[e], bots[e], 0)
	var n := 30
	for i in n:
		var k := float(i) / n
		R(0, GY * k, W, GY / n + 1, top.lerp(bot, k))
	if e >= 3:
		var a := 0.4 if e == 3 else 1.0
		for s in stars:
			R(s.x, s.y, s.z, s.z, Color(1, 1, 1, a))
	if e == 4:
		draw_circle(Vector2(820, 90), 55, Color("b05a3a"))
		draw_circle(Vector2(805, 75), 40, Color("e8875a"))
		R(140, 60, 60, 8, Color("99aaaa")); R(165, 50, 10, 28, Color("ccccdd"))
		R(120, 62, 20, 4, Color("4488ff")); R(200, 62, 20, 4, Color("4488ff"))
	if e < 3:
		for i in 4:
			var cx := fmod(i * 260.0 + t * 8.0, W + 200.0) - 100.0
			var c := Color(1, 1, 1, 0.5)
			R(cx, 50 + i * 22, 90, 16, c); R(cx + 15, 42 + i * 22, 50, 14, c)


func _ground() -> void:
	R(0, GY, W, H - GY, Color("2b2a2a")); R(0, GY, W, 6, Color("3a3836"))
	for i in range(0, int(W), 48):
		R(i, GY + 30, 26, 3, Color(1, 1, 1, 0.07))


const XS := [290.0, 445.0, 600.0, 755.0, 900.0]
const PAL := ["7a6a58", "a0523d", "587a5a", "5a5f70", "dde2ea"]
const DK := ["4a3f34", "6b3324", "34503a", "3d4150", "999aaa"]
var last_st: Array = [-1, -1, -1, -1, -1]
var flash: Array = [0.0, 0.0, 0.0, 0.0, 0.0]


func _stage_of(l: int) -> int:  # níveis 1, 10, 25, 50
	if l < 1: return -1
	if l < 10: return 0
	if l < 25: return 1
	if l < 50: return 2
	return 3


func _puff(p: Vector2, chance: float) -> void:
	if randf() < chance:
		smoke.append({"p": p, "r": 5.0, "l": 1.0})


func _line(a: Vector2, b: Vector2, c: Color, w := 3.0) -> void:
	draw_line(a, b, c, w)


func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([a, b, c]), col)


func _wins(px: float, w: float, h: float, seed_: int) -> void:
	var rows := maxi(1, int((h - 20) / 24))
	var cols := int((w - 12) / 20)
	var ox := px - (cols * 20 - 8) / 2.0
	for r in rows:
		for c in cols:
			var lit := _h(seed_ * 9 + r * 3 + c) + sin(t + c) * 0.1 > 0.35
			R(ox + c * 20, GY - h + 14 + r * 24, 12, 13, Color("ffd86b") if lit else Color("2a2d38"))


func _chimney(px: float, top: float, w: float) -> void:
	R(px, top - 30, w, 30, Color("444444")); R(px - 2, top - 33, w + 4, 4, Color("333333"))
	_puff(Vector2(px + w / 2, top - 36), 0.06)


func _lot(i: int) -> void:
	var px: float = XS[i]
	draw_rect(Rect2(px - 40, GY - 50, 80, 50), Color(1, 1, 1, 0.25), false, 2.0)
	R(px - 2, GY - 70, 4, 20, Color("666666")); R(px - 22, GY - 88, 44, 18, Color("3a3a3a"))
	draw_string(ThemeDB.fallback_font, Vector2(px - 12, GY - 75), "Nv 0", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ffb547"))


func _building(i: int) -> void:
	var l: int = game.gens[i]
	var st := _stage_of(l)
	var px: float = XS[i]
	if st < 0:
		_lot(i); return
	var c := Color(PAL[i])
	var d := Color(DK[i])
	var w := 0.0
	var h := 0.0
	var top := 0.0
	match i:
		0: # mineradora: galpão + torres de perfuração
			w = 70.0 + st * 14; h = 34.0 + st * 8; top = GY - h
			R(px - w / 2, top, w, h, c); R(px - w / 2 - 3, top - 6, w + 6, 6, d)
			for k in (2 if st >= 2 else 1):
				var tx := px + (w / 2 - 14 if k == 1 else -w / 2 + 14)
				var th := 60.0 + st * 24
				_line(Vector2(tx - 11, top), Vector2(tx, top - th), Color("888888"))
				_line(Vector2(tx + 11, top), Vector2(tx, top - th), Color("888888"))
				_line(Vector2(tx - 7, top - th / 2), Vector2(tx + 7, top - th / 2), Color("888888"), 2.0)
				_gear(Vector2(tx, top - th), 8, t * 3 * (-1 if k == 1 else 1))
			if st >= 1:
				_line(Vector2(px + w / 2, GY - h / 2), Vector2(px + w / 2 + 34, GY - 8), Color("333333"), 6.0)
				_tri(Vector2(px + w / 2 + 22, GY), Vector2(px + w / 2 + 46, GY), Vector2(px + w / 2 + 34, GY - 16 - st * 3), Color("9a8f80"))
			_wins(px, w, h, i)
			if st >= 1: _chimney(px - 4, top, 8)
		1: # fábrica de parafusos
			w = 76.0 + st * 14; h = 60.0 + st * 26; top = GY - h
			R(px - w / 2, top, w, h, c)
			if st >= 2:
				for k in int(w / 26):
					_tri(Vector2(px - w / 2 + k * 26, top), Vector2(px - w / 2 + k * 26, top - 16), Vector2(px - w / 2 + (k + 1) * 26, top), d)
			else:
				R(px - w / 2 - 3, top - 8, w + 6, 8, d)
			_wins(px, w, h, i)
			for k in mini(3, st + 1):
				_chimney(px - w / 2 + 10 + k * 18, top - (16 if st >= 2 else 8), 9)
			var hs := 8.0 + st * 3
			var pts := PackedVector2Array()
			for k in 6:
				pts.append(Vector2(px + cos(k * PI / 3) * hs, GY - 14 - hs + sin(k * PI / 3) * hs))
			draw_colored_polygon(pts, Color("ccccdd"))
		2: # engrenagens
			w = 76.0 + st * 14; h = 64.0 + st * 26; top = GY - h
			R(px - w / 2, top, w, h, c); R(px - w / 2 - 3, top - 6, w + 6, 6, d)
			_wins(px, w, h, i)
			if st >= 1:
				R(px + w / 2, GY - h + 10, 6, h - 10, Color("777777")); R(px - w / 2 - 6, GY - h + 10, 6, h - 10, Color("777777"))
			_gear(Vector2(px, top - 14 - st * 5), 14.0 + st * 7, t * 2)
			if st >= 3: _gear(Vector2(px + 38, top - 8), 10, -t * 3.2)
		3: # complexo industrial
			w = 84.0 + st * 10; h = 80.0 + st * 22; top = GY - h
			R(px - w / 2, top, w, h, c); R(px - w / 2 - 3, top - 8, w + 6, 8, d)
			_wins(px, w, h, i)
			for k in 2 + mini(st, 2):
				_chimney(px - w / 2 + 8 + k * 22, top - 8, 10)
			for k in st:
				R(px + w / 2 - 18 - k * 20, top - 30, 14, 22, Color("9aa4b4")); R(px + w / 2 - 19 - k * 20, top - 32, 16, 4, Color("6a7384"))
		4: # centro espacial
			R(px - 46, GY - 8, 92, 8, Color("777777"))
			var rh := 44.0 + st * 22
			var rw := 12.0 + st * 3
			var rx := px + 6
			var ph := fmod(t, 14.0)
			var dy := pow(ph - 11.0, 2) * 45.0 if ph > 11.0 else 0.0
			var th := 70.0 + st * 22
			_line(Vector2(px - 34, GY - 8), Vector2(px - 34, GY - th), Color("666666"), 5.0)
			var yy := GY - 20.0
			while yy > GY - th:
				_line(Vector2(px - 34, yy), Vector2(px - 20, yy), Color("555555")); yy -= 16
			if dy < 420.0:
				var ry := GY - 8 - dy
				R(rx - rw / 2, ry - rh, rw, rh, Color("eeeeee")); R(rx - rw / 2, ry - rh * 0.55, rw, 4, Color("cc3333"))
				_tri(Vector2(rx - rw / 2, ry - rh), Vector2(rx + rw / 2, ry - rh), Vector2(rx, ry - rh - rw * 1.4), Color("cc3333"))
				_tri(Vector2(rx - rw / 2, ry - 6), Vector2(rx - rw / 2 - 9, ry), Vector2(rx - rw / 2, ry), Color("cc3333"))
				_tri(Vector2(rx + rw / 2, ry - 6), Vector2(rx + rw / 2 + 9, ry), Vector2(rx + rw / 2, ry), Color("cc3333"))
				if dy > 0.0:
					R(rx - 4, ry, 8, 12, Color("ffb547"))
					parts.append({"p": Vector2(rx, ry + 8), "v": Vector2(randf_range(-1, 1), randf_range(1, 4)), "l": 0.7, "c": Color("ffb547")})
			if st >= 2:
				R(px + 24, GY - 40, 32, 32, Color("5a5f70")); R(px + 30, GY - 32, 10, 8, Color("5ad19a"))
			if st >= 3:
				R(px - 34, GY - th - 10, 26, 4, Color("888888"))
				if sin(t * 5) > 0: R(px - 38, GY - th - 14, 5, 5, Color("ff3333"))
	if flash[i] > 0.0:
		R(px - 70, GY - 190, 140, 190, Color(1, 1, 1, flash[i] * 0.6))
		flash[i] = maxf(0.0, flash[i] - 0.03)
	draw_string(ThemeDB.fallback_font, Vector2(px - 14, GY + 18), "Nv %d" % l, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("ddddee"))


func _old_machine() -> void:
	var x0 := MX - 45.0
	var y0 := GY - 90.0
	R(x0, y0, 90, 90, Color("8d9bb0") if game.ups.size() > 1 else Color("7a6a58"))
	R(x0 + 10, y0 + 12, 70, 26, Color("232830"))
	R(x0 + 14, y0 + 16, 10 + fmod(t * 40.0, 60.0), 18, Color("ffb547"))
	R(x0 + 65, y0 - 24, 12, 24, Color("555555"))
	_gear(Vector2(x0 + 30, y0 + 66), 13, t * 2.0)
	_gear(Vector2(x0 + 62, y0 + 66), 10, -t * 2.6)
	_puff(Vector2(x0 + 71, y0 - 26), 0.12)


