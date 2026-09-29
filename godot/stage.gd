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
	_factories(game.gens[3])
	_ground()
	_pads(game.gens[4])
	_machines(game.gens[2])
	_presses(game.gens[1])
	_drills(game.gens[0])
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


func _slots(n: int, x0: float, x1: float, seed_: int) -> Array:
	var out := []
	for i in n:
		out.append(lerpf(x0, x1, 0.5 if n < 2 else float(i) / (n - 1)) + (_h(i + seed_) - 0.5) * 14.0)
	return out


func _puff(p: Vector2, chance: float) -> void:
	if randf() < chance:
		smoke.append({"p": p, "r": 5.0, "l": 1.0})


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


func _drills(n: int) -> void:
	var xs := _slots(mini(n, 10), 200, 470, 1)
	for i in xs.size():
		var px: float = xs[i]
		R(px - 2, GY - 40, 4, 40, Color("666666")); R(px - 16, GY - 46, 32, 6, Color("cc9933"))
		draw_set_transform_matrix(base * Transform2D(sin(t * 4 + i) * 0.3, Vector2(px, GY - 46)))
		R(-18, -4, 36, 5, Color("e5b23a")); R(14, -4, 4, 14, Color("888888"))
		draw_set_transform_matrix(base)


func _presses(n: int) -> void:
	var xs := _slots(mini(n, 8), 480, 700, 2)
	for i in xs.size():
		var px: float = xs[i]
		var d := absf(sin(t * 3 + i)) * 14.0
		R(px - 14, GY - 46, 28, 46, Color("4a6a8a")); R(px - 10, GY - 34, 20, 8, Color("cfd8e2"))
		R(px - 4, GY - 46, 8, 14 + d, Color("aaaabb")); R(px - 16, GY - 8, 32, 8, Color("222222"))
		if d > 12.0 and randf() < 0.3:
			parts.append({"p": Vector2(px, GY - 8), "v": Vector2(randf_range(-2, 2), randf_range(-3, -1)), "l": 0.6, "c": Color("ffb547")})


func _machines(n: int) -> void:
	var xs := _slots(mini(n, 8), 260, 650, 3)
	for i in xs.size():
		var px: float = xs[i]
		var y := GY - 58.0
		R(px - 20, y, 40, 58, Color("587a5a")); R(px - 14, y + 8, 28, 14, Color("1c2a20"))
		R(px - 14, y + 8, 28.0 * (sin(t * 2 + i) + 1.0) / 2.0, 14, Color("5ad19a"))
		_gear(Vector2(px, y + 40), 9, t * 3 + i)


func _factories(n: int) -> void:
	var xs := _slots(mini(n, 6), 300, 900, 4)
	for i in xs.size():
		var px: float = xs[i]
		var w := 70.0 + _h(i + 3) * 30.0
		var h := 80.0 + _h(i + 8) * 40.0
		R(px - w / 2, GY - h, w, h, Color("5a5f70")); R(px - w / 2, GY - h - 8, w, 8, Color("3d4150"))
		for r in 3:
			for c in int(w / 22.0):
				var lit := _h(i * 9 + r * 3 + c) + sin(t + c) * 0.1 > 0.4
				R(px - w / 2 + 8 + c * 22, GY - h + 12 + r * 22, 12, 12, Color("ffd86b") if lit else Color("2a2d38"))
		R(px + w / 2 - 18, GY - h - 34, 10, 34, Color("444444")); R(px - w / 2 + 8, GY - h - 24, 10, 24, Color("444444"))
		_puff(Vector2(px + w / 2 - 13, GY - h - 36), 0.08)


func _rocket(px: float, py: float, fire: bool) -> void:
	R(px - 6, py - 46, 12, 40, Color("eeeeee")); R(px - 6, py - 26, 12, 4, Color("cc3333"))
	R(px - 3, py - 58, 6, 12, Color("cc3333")); R(px - 12, py - 14, 6, 14, Color("cc3333")); R(px + 6, py - 14, 6, 14, Color("cc3333"))
	if fire: R(px - 4, py, 8, 10, Color("ffb547"))


func _pads(n: int) -> void:
	var m := mini(n, 5)
	var xs := _slots(m, 560, 930, 5)
	for i in m:
		var px: float = xs[i]
		R(px - 24, GY - 6, 48, 6, Color("777777")); R(px - 3, GY - 90, 4, 84, Color("555555"))
		R(px + 2, GY - 80, 10, 3, Color("555555")); R(px + 2, GY - 55, 10, 3, Color("555555"))
		var launching := false
		for k in rockets:
			if k.i == i: launching = true
		if not launching:
			_rocket(px - 14, GY - 6, false)
	if m > 0 and randf() < 0.004 * m:
		var i := randi() % m
		var busy := false
		for k in rockets:
			if k.i == i: busy = true
		if not busy:
			rockets.append({"i": i, "x": xs[i] - 14, "y": GY - 6.0, "v": 0.0})
	for k in rockets:
		k.v += 0.15
		k.y -= k.v
		_rocket(k.x, k.y, true)
		parts.append({"p": Vector2(k.x, k.y + 2), "v": Vector2(randf_range(-1, 1), randf_range(1, 4)), "l": 0.7, "c": Color("ffb547")})
	rockets = rockets.filter(func(k): return k.y > -80 and k.i < m)
