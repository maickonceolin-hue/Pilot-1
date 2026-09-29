extends Control
## Fábrica Clicker: ferro -> peças -> máquinas -> fábricas -> indústria espacial

const TIERS := ["Ferro", "Peças", "Máquinas", "Fábricas", "Espaço"]
const ERAS := ["Máquina velha", "Oficina", "Linha de montagem", "Andar 4 · Complexo industrial", "Indústria espacial"]
const WIN_SPACE := 100.0
const SAVE_PATH := "user://save.json"

# p = recurso produzido, c = recurso usado como custo
const GENS := [
	{"n": "Andar 1 · Mineração", "p": 0, "c": 0, "base": 15.0, "rate": 1.0},
	{"n": "Andar 2 · Parafusos", "p": 1, "c": 0, "base": 150.0, "rate": 0.5},
	{"n": "Andar 3 · Engrenagens", "p": 2, "c": 1, "base": 60.0, "rate": 0.25},
	{"n": "Andar 4 · Complexo industrial", "p": 3, "c": 2, "base": 40.0, "rate": 0.1},
	{"n": "Andar 5 · Centro espacial", "p": 4, "c": 3, "base": 30.0, "rate": 0.05},
]
# click = multiplicador de clique; t/m = multiplicador de produção do recurso t
const UPS := [
	{"n": "Martelo reforçado", "d": "Clique x2", "c": 0, "cost": 100.0, "click": 2.0},
	{"n": "Picareta de aço", "d": "Clique x3", "c": 0, "cost": 1500.0, "click": 3.0},
	{"n": "Óleo lubrificante", "d": "Ferro x2", "c": 1, "cost": 25.0, "t": 0, "m": 2.0},
	{"n": "Automação", "d": "Peças x2", "c": 2, "cost": 10.0, "t": 1, "m": 2.0},
	{"n": "Energia industrial", "d": "Máquinas x2", "c": 3, "cost": 8.0, "t": 2, "m": 2.0},
	{"n": "Combustível de foguete", "d": "Fábricas x2", "c": 4, "cost": 5.0, "t": 3, "m": 2.0},
	{"n": "Motor de dobra", "d": "Espaço x2", "c": 4, "cost": 40.0, "t": 4, "m": 2.0},
]

var res: Array = [0.0, 0.0, 0.0, 0.0, 0.0]
var best: Array = [0.0, 0.0, 0.0, 0.0, 0.0]
var gens: Array = [0, 0, 0, 0, 0]
var ups: Array = []
var won := false

var stage: Control
var res_labels: Array = []
var rate_labels: Array = []
var gen_buttons: Array = []
var up_buttons: Array = []
var era_label: Label
var click_label: Label
var win_label: Label
var save_timer := 0.0
var muted := false
var sounds := {}   # nome -> [AudioStreamPlayer, ...]


func _ready() -> void:
	load_game()
	for n in ["click", "buy", "stage", "launch", "win"]:
		var stream = load("res://sounds/%s.wav" % n)
		sounds[n] = []
		for i in (4 if n == "click" else 1):
			var p := AudioStreamPlayer.new()
			p.stream = stream
			add_child(p)
			sounds[n].append(p)
	build_ui()
	refresh()


func _process(dt: float) -> void:
	for t in 5:
		var g := per_sec(t) * dt
		if g > 0.0:
			add_res(t, g)
	save_timer += dt
	if save_timer > 5.0:
		save_timer = 0.0
		save_game()
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func sfx(n: String) -> void:
	if muted: return
	for p in sounds.get(n, []):
		if not p.playing:
			p.play()
			return


# ---------- Regras ----------
func add_res(t: int, v: float) -> void:
	res[t] += v
	best[t] = maxf(best[t], res[t])


func gen_cost(i: int) -> float:
	return ceilf(GENS[i].base * pow(1.15, gens[i]))


func click_power() -> float:
	var p := 1.0
	for i in ups:
		if UPS[i].has("click"):
			p *= UPS[i].click
	return p


func mult(t: int) -> float:
	var m := 1.0
	for i in ups:
		if UPS[i].get("t", -1) == t:
			m *= UPS[i].m
	return m


func per_sec(t: int) -> float:
	var s := 0.0
	for i in GENS.size():
		if GENS[i].p == t:
			s += gens[i] * GENS[i].rate * mult(t)
	return s


func era() -> int:
	if gens[4] > 0: return 4
	if gens[3] > 0: return 3
	if gens[2] > 0: return 2
	if gens[1] > 0 or gens[0] > 2: return 1
	return 0


func do_click() -> float:
	var p := click_power()
	add_res(0, p)
	sfx("click")
	return p


func buy_gen(i: int) -> void:
	var c := gen_cost(i)
	if res[GENS[i].c] >= c:
		res[GENS[i].c] -= c
		gens[i] += 1
		sfx("buy")
		save_game()


func buy_up(i: int) -> void:
	if i in ups: return
	if res[UPS[i].c] >= UPS[i].cost:
		res[UPS[i].c] -= UPS[i].cost
		ups.append(i)
		sfx("buy")
		save_game()


func fmt(n: float) -> String:
	if n < 1000.0:
		return "%.1f" % n if n < 10.0 and fmod(n, 1.0) > 0.0 else str(int(n))
	if n < 1e6: return "%.1fK" % (n / 1e3)
	if n < 1e9: return "%.1fM" % (n / 1e6)
	return "%.1fB" % (n / 1e9)


# ---------- Save ----------
func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"res": res, "best": best, "gens": gens, "ups": ups, "won": won, "t": Time.get_unix_time_from_system()}))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(d) != TYPE_DICTIONARY: return
	res = d.get("res", res)
	best = d.get("best", best)
	gens = []
	for v in d.get("gens", [0, 0, 0, 0, 0]): gens.append(int(v))
	ups = []
	for v in d.get("ups", []): ups.append(int(v))
	won = d.get("won", false)
	# progresso offline: até 1h a 50%
	var away := minf(3600.0, Time.get_unix_time_from_system() - float(d.get("t", 0)))
	if away > 10.0:
		for t in 5: add_res(t, per_sec(t) * away * 0.5)


func reset_game() -> void:
	res = [0.0, 0.0, 0.0, 0.0, 0.0]
	best = [0.0, 0.0, 0.0, 0.0, 0.0]
	gens = [0, 0, 0, 0, 0]
	ups = []
	won = false
	save_game()


# ---------- UI ----------
func build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("12141a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + s, 12)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	var title := Label.new()
	title.text = "Fábrica Clicker"
	title.add_theme_font_size_override("font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	click_label = Label.new()
	head.add_child(click_label)
	var mute := Button.new()
	mute.text = "Som: ligado"
	mute.toggle_mode = true
	mute.toggled.connect(func(on: bool):
		muted = on
		mute.text = "Som: desligado" if on else "Som: ligado"
	)
	head.add_child(mute)
	var reset := Button.new()
	reset.text = "Reiniciar"
	reset.pressed.connect(func():
		reset_game()
	)
	head.add_child(reset)

	stage = preload("res://stage.gd").new()
	stage.game = self
	stage.custom_minimum_size = Vector2(0, 380)
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(stage)
	era_label = Label.new()
	era_label.position = Vector2(10, 6)
	stage.add_child(era_label)

	win_label = Label.new()
	win_label.text = "Você colonizou o espaço! Continue jogando para expandir ainda mais."
	win_label.modulate = Color("5ad19a")
	root.add_child(win_label)

	var rrow := HBoxContainer.new()
	rrow.add_theme_constant_override("separation", 8)
	root.add_child(rrow)
	for t in 5:
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var n := Label.new(); n.text = TIERS[t]; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.modulate = Color("8b92a5")
		var v := Label.new(); v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_theme_font_size_override("font_size", 22)
		var r := Label.new(); r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r.modulate = Color("8b92a5")
		box.add_child(n); box.add_child(v); box.add_child(r)
		rrow.add_child(box)
		res_labels.append(v); rate_labels.append(r)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 12)
	root.add_child(cols)
	var gv := _column(cols, "CONSTRUÇÕES")
	var uv := _column(cols, "MELHORIAS")
	for i in GENS.size():
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(buy_gen.bind(i))
		gv.add_child(b); gen_buttons.append(b)
	for i in UPS.size():
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(buy_up.bind(i))
		uv.add_child(b); up_buttons.append(b)


func _column(parent: Control, title: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	var l := Label.new(); l.text = title; l.modulate = Color("8b92a5")
	v.add_child(l)
	return v


func refresh() -> void:
	for t in 5:
		res_labels[t].text = fmt(res[t])
		rate_labels[t].text = fmt(per_sec(t)) + "/s"
	for i in GENS.size():
		var g = GENS[i]
		var c := gen_cost(i)
		gen_buttons[i].visible = i == 0 or best[g.c] >= c * 0.5 or gens[i] > 0
		gen_buttons[i].text = "%s  Nv %d  (+%s/s por nível)  ->  %s %s" % [g.n, gens[i], fmt(g.rate * mult(g.p)), fmt(c), TIERS[g.c]]
		gen_buttons[i].disabled = res[g.c] < c
	for i in UPS.size():
		var u = UPS[i]
		var own: bool = i in ups
		up_buttons[i].visible = own or best[u.c] >= u.cost * 0.4
		up_buttons[i].text = "%s — %s   %s" % [u.n, u.d, "comprado" if own else "custo: %s %s" % [fmt(u.cost), TIERS[u.c]]]
		up_buttons[i].disabled = own or res[u.c] < u.cost
	if res[4] >= WIN_SPACE and not won:
		won = true
		sfx("win")
	win_label.visible = won
	era_label.text = ERAS[era()]
	click_label.text = "Clique: +%s ferro" % fmt(click_power())
