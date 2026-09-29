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
			game.sfx("stage")
		last_st[i] = st
	_tower()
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


# Torre industrial: um andar por produto, cada andar evolui com o nível
const TX := 560.0
const FH := 46.0
const COL := ["7a6a58", "a0523d", "587a5a", "5a5f70", "dde2ea"]
const TRIM := ["4a3f34", "6b3324", "34503a", "3d4150", "999aaa"]
const FN := ["Mineração", "Parafusos", "Engrenagens", "Complexo", "Espaço"]
var launching := false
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


func _text(p: Vector2, s: String, size: int, c: Color, center := false) -> void:
	var f := ThemeDB.fallback_font
	if center:
		p.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2.0
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)


func _chimney(px: float, top: float, w: float) -> void:
	R(px, top - 30, w, 30, Color("444444")); R(px - 2, top - 33, w + 4, 4, Color("333333"))
	_puff(Vector2(px + w / 2, top - 36), 0.06)


func _belt(x0: float, x1: float, y: float, n: int) -> void:
	R(x0, y, x1 - x0, 5, Color("333333"))
	for m in n:
		R(x0 + fmod(t * 30.0 + m * (x1 - x0) / n, x1 - x0), y - 5, 5, 5, Color("9a8f80"))


func _floor(k: int) -> void:
	var l: int = game.gens[k]
	var st := _stage_of(l)
	var w := 340.0 - k * 10
	var y := GY - (k + 1) * FH
	var x0 := TX - w / 2
	if st < 0:
		draw_rect(Rect2(x0, y, w, FH), Color(1, 1, 1, 0.2), false, 2.0)
		_text(Vector2(TX, y + FH / 2 + 4), "Andar %d · %s · bloqueado" % [k + 1, FN[k]], 12, Color(1, 1, 1, 0.4), true)
		return
	R(x0, y, w, FH, Color(COL[k])); R(x0 + 8, y + 6, w - 16, FH - 12, Color("161a22"))
	R(x0 - 4, y + FH - 5, w + 8, 5, Color("d4a72c") if st >= 3 else Color(TRIM[k]))
	if st >= 2:
		draw_rect(Rect2(x0 + 8, y + 6, w - 16, FH - 12), Color("d4a72c") if st >= 3 else Color("c0c8d4"), false, 2.0)
	var ry := y + 6
	var rh := FH - 12
	var fl := ry + rh
	var ax0 := x0 + 18
	var ax1 := x0 + w - 116
	var n := 1 + st
	for j in n:
		var px := ax0 + (ax1 - ax0) * (j + 0.5) / n
		match k:
			0:
				_gear(Vector2(px, ry + 11), 8, t * 3)
				_line(Vector2(px, ry + 18), Vector2(px, fl), Color("888888"))
				for m in 3:
					R(px - 7 + m * 5, ry + 10 + fmod(t * 40 + m * 17 + j * 9, rh - 12), 4, 4, Color("9a8f80"))
			1:
				var d := absf(sin(t * 3 + j)) * 9
				R(px - 9, ry + 1, 18, 9, Color("4a6a8a")); R(px - 3, ry + 10, 6, d, Color("aaaabb"))
			2:
				_gear(Vector2(px, ry + rh / 2.0), 10.0 + (j % 2) * 4, t * 2 * (-1 if j % 2 == 1 else 1))
			3:
				R(px - 11, fl - 16, 22, 16, Color("8a90a0")); R(px + 4, fl - 26, 5, 10, Color("555555")); R(px - 7, fl - 12, 6, 6, Color("ffd86b"))
				if randf() < 0.04:
					parts.append({"p": Vector2(px, fl - 10), "v": Vector2(randf_range(-2, 2), randf_range(-3, -1)), "l": 0.5, "c": Color("ffb547")})
			4:
				R(px - 4, fl - 26, 8, 24, Color("eeeeee")); _tri(Vector2(px - 4, fl - 26), Vector2(px + 4, fl - 26), Vector2(px, fl - 34), Color("cc3333"))
				R(px - 4, fl - 14, 8, 3, Color("cc3333"))
				_tri(Vector2(px - 4, fl - 6), Vector2(px - 9, fl - 2), Vector2(px - 4, fl - 2), Color("cc3333"))
				_tri(Vector2(px + 4, fl - 6), Vector2(px + 9, fl - 2), Vector2(px + 4, fl - 2), Color("cc3333"))
	if k == 0: _belt(ax0, ax1, fl - 5, 4)
	if k == 1: _belt(ax0, ax1, fl - 5, 3 + st * 2)
	R(x0 + w - 108, y + 9, 100, 20, Color(0, 0, 0, 0.65))
	_text(Vector2(x0 + w - 58, y + 23), "%s · Nv %d" % [FN[k], l], 11, Color.WHITE, true)
	if flash[k] > 0.0:
		R(x0 - 6, y - 2, w + 12, FH + 4, Color(1, 1, 1, flash[k] * 0.6))
		flash[k] = maxf(0.0, flash[k] - 0.03)


func _tower() -> void:
	for i in 26:
		var h := 30.0 + _h(i + 50) * 80.0
		R(190 + i * 30, GY - h, 24, h, Color(0, 0, 0, 0.19))
	if game.gens[0] > 0:
		var span := TX - 170 - 160
		R(160, GY - 10, span, 6, Color("333333"))
		for m in 6:
			R(160 + fmod(t * 35.0 + m * 40.0, span), GY - 16, 6, 6, Color("9a8f80"))
	for k in 5:
		_floor(k)
	var rt := GY - 5 * FH
	var c3 := _stage_of(game.gens[3])
	if game.gens[4] > 0 or game.gens[3] > 0:
		R(TX - 176, rt - 6, 352, 6, Color("333333"))
	if c3 >= 0:
		for k in c3 + 1:
			_chimney(TX - 160 + k * 24, rt - 6, 10)
	if game.gens[4] > 0: # foguete no topo
		var st := _stage_of(game.gens[4])
		var rx := TX + 80
		var rh := 26.0 + st * 8
		var rw := 10.0 + st * 2
		var ph := fmod(t, 14.0)
		var dy := pow(ph - 11.0, 2) * 45.0 if ph > 11.0 else 0.0
		if ph > 11.0 and not launching:
			game.sfx("launch")
		launching = ph > 11.0
		R(rx - 24, rt - 10, 48, 4, Color("777777"))
		_line(Vector2(rx - 20, rt - 6), Vector2(rx - 20, rt - 6 - rh - 8), Color("666666"))
		if dy < 420.0:
			var ry := rt - 6 - dy
			R(rx - rw / 2, ry - rh, rw, rh, Color("eeeeee")); R(rx - rw / 2, ry - rh * 0.55, rw, 3, Color("cc3333"))
			_tri(Vector2(rx - rw / 2, ry - rh), Vector2(rx + rw / 2, ry - rh), Vector2(rx, ry - rh - rw * 1.3), Color("cc3333"))
			_tri(Vector2(rx - rw / 2, ry - 5), Vector2(rx - rw / 2 - 7, ry), Vector2(rx - rw / 2, ry), Color("cc3333"))
			_tri(Vector2(rx + rw / 2, ry - 5), Vector2(rx + rw / 2 + 7, ry), Vector2(rx + rw / 2, ry), Color("cc3333"))
			if dy > 0.0:
				R(rx - 3, ry, 6, 10, Color("ffb547"))
				parts.append({"p": Vector2(rx, ry + 8), "v": Vector2(randf_range(-1, 1), randf_range(1, 4)), "l": 0.7, "c": Color("ffb547")})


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


