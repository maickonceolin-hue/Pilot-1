extends Control
## Fábrica Clicker: mina -> fundição -> chapas/parafusos/engrenagens -> ... -> foguete.
## Tudo que é produzido vai para a esteira (consumido pela próxima fábrica) ou para o estoque (para vender).

const ITEMS := [
	{"id": "ferro", "n": "Minério de ferro", "p": 1.0},
	{"id": "barra", "n": "Barras de ferro", "p": 3.0},
	{"id": "chapa", "n": "Chapas", "p": 8.0},
	{"id": "parafuso", "n": "Parafusos", "p": 1.2},
	{"id": "engrenagem", "n": "Engrenagens", "p": 8.0},
	{"id": "tanque", "n": "Tanques", "p": 30.0},
	{"id": "casco", "n": "Seções de casco", "p": 80.0},
	{"id": "motor", "n": "Motores", "p": 90.0},
	{"id": "avionica", "n": "Aviônica", "p": 20.0},
]
const IX := {"ferro": 0, "barra": 1, "chapa": 2, "parafuso": 3, "engrenagem": 4, "tanque": 5, "casco": 6, "motor": 7, "avionica": 8}
# base = custo do nível 1; rate = ciclos/s por nível; in/out = [item, quantidade] por ciclo
const F := [
	{"n": "Mina de ferro", "short": "Mina", "base": 15.0, "rate": 0.5, "in": [], "out": [["ferro", 1]]},
	{"n": "Fundição", "short": "Fundição", "base": 100.0, "rate": 0.5, "in": [["ferro", 2]], "out": [["barra", 1]]},
	{"n": "Fábrica de chapas", "short": "Chapas", "base": 350.0, "rate": 0.4, "in": [["barra", 2]], "out": [["chapa", 1]]},
	{"n": "Fábrica de parafusos", "short": "Parafusos", "base": 800.0, "rate": 0.5, "in": [["barra", 1]], "out": [["parafuso", 4]]},
	{"n": "Fábrica de engrenagens", "short": "Engrenagens", "base": 1600.0, "rate": 0.3, "in": [["barra", 2]], "out": [["engrenagem", 1]]},
	{"n": "Fábrica de tanques", "short": "Tanques", "base": 3500.0, "rate": 0.15, "in": [["chapa", 3]], "out": [["tanque", 1]]},
	{"n": "Fábrica de casco", "short": "Casco", "base": 8000.0, "rate": 0.15, "in": [["chapa", 4], ["parafuso", 8]], "out": [["casco", 1]]},
	{"n": "Fábrica de motores", "short": "Motores", "base": 15000.0, "rate": 0.1, "in": [["engrenagem", 3], ["parafuso", 6], ["barra", 2]], "out": [["motor", 1]]},
	{"n": "Eletrônica", "short": "Eletrônica", "base": 30000.0, "rate": 0.1, "in": [["barra", 3]], "out": [["avionica", 1]]},
	{"n": "Montagem do foguete", "short": "Montagem", "base": 60000.0, "rate": 0.2, "in": [], "out": []},
]
const NF := 10
const ASM := 9
const REQ := {"casco": 10, "tanque": 8, "motor": 6, "avionica": 4}
const GROW := 1.15
const BELT := 100.0
# kind: click | cap | eff
const UPS := [
	{"n": "Ferramentas melhores", "d": "Clique x2", "cost": 60.0, "kind": "click", "v": 2.0},
	{"n": "Ferramentas de aço", "d": "Clique x2", "cost": 250.0, "kind": "click", "v": 2.0},
	{"n": "Martelo pneumático", "d": "Clique x2", "cost": 1000.0, "kind": "click", "v": 2.0},
	{"n": "Luvas hidráulicas", "d": "Clique x2", "cost": 4000.0, "kind": "click", "v": 2.0},
	{"n": "Exoesqueleto", "d": "Clique x2", "cost": 15000.0, "kind": "click", "v": 2.0},
	{"n": "Braço robótico", "d": "Clique x2", "cost": 60000.0, "kind": "click", "v": 2.0},
	{"n": "Ferramentas de titânio", "d": "Clique x2", "cost": 250000.0, "kind": "click", "v": 2.0},
	{"n": "Ferramentas de plasma", "d": "Clique x2", "cost": 1000000.0, "kind": "click", "v": 2.0},
	{"n": "Armazém maior", "d": "Estoque máx. x2", "cost": 150.0, "kind": "cap", "v": 2.0},
	{"n": "Armazém industrial", "d": "Estoque máx. x2", "cost": 1500.0, "kind": "cap", "v": 2.0},
	{"n": "Armazém automatizado", "d": "Estoque máx. x2", "cost": 15000.0, "kind": "cap", "v": 2.0},
	{"n": "Eficiência I", "d": "Todas as fábricas +50%", "cost": 2500.0, "kind": "eff", "v": 1.5},
	{"n": "Eficiência II", "d": "Todas as fábricas +50%", "cost": 25000.0, "kind": "eff", "v": 1.5},
	{"n": "Eficiência III", "d": "Todas as fábricas +50%", "cost": 120000.0, "kind": "eff", "v": 1.5},
]
const ERAS := ["Mina abandonada", "Mina e fundição", "Linha de produção", "Complexo industrial", "Rumo ao espaço"]
const SAVE_PATH := "user://save2.json"

# ---- estado ----
var money := 0.0
var st: Array = []     # estoque (para vender)
var belt: Array = []   # esteira (consumido pelas fábricas)
var bp: Array = []     # % da produção enviada à esteira
var lv: Array = []
var ups: Array = []
var inst := {"casco": 0, "tanque": 0, "motor": 0, "avionica": 0}
var launch := -1.0
var won := false
var play := 0.0
var auto_sold := 0.0
var run: Array = []    # fábrica trabalhando (suavizado)
var acc: Array = []
var muted := false
var sounds := {}

# ---- UI ----
var stage: Control
var money_label: Label
var click_label: Label
var era_label: Label
var stock_rows: Array = []
var fac_buttons: Array = []
var up_buttons: Array = []
var rocket_bars: Dictionary = {}
var rocket_msg: Label
var end_panel: PanelContainer
var end_label: Label
var ui_t := 0.0
var save_t := 0.0


func _ready() -> void:
	reset_state()
	load_game()
	for n in ["click", "buy", "sell", "stage", "launch", "win"]:
		var stream = load("res://sounds/%s.wav" % n)
		sounds[n] = []
		for i in (4 if n == "click" else 1):
			var p := AudioStreamPlayer.new()
			p.stream = stream
			add_child(p)
			sounds[n].append(p)
	build_ui()
	refresh()


func reset_state() -> void:
	money = 0.0
	st = []; belt = []; bp = []
	for i in ITEMS.size():
		st.append(0.0); belt.append(0.0); bp.append(100.0)
	lv = []; run = []; acc = []
	for f in NF:
		lv.append(0); run.append(0.0); acc.append(0.0)
	ups = []
	inst = {"casco": 0, "tanque": 0, "motor": 0, "avionica": 0}
	launch = -1.0
	won = false
	play = 0.0


func sfx(n: String) -> void:
	if muted: return
	for p in sounds.get(n, []):
		if not p.playing:
			p.play()
			return


# ---------- Regras ----------
func stage_of(l: int) -> int:  # evoluções visuais: níveis 1, 5, 15 e 30
	if l < 1: return -1
	if l < 5: return 0
	if l < 15: return 1
	if l < 30: return 2
	return 3


func click_pow() -> float:
	var p := 1.0
	for i in ups:
		if UPS[i].kind == "click": p *= UPS[i].v
	return p


func click_upgrades() -> int:
	var n := 0
	for i in ups:
		if UPS[i].kind == "click": n += 1
	return n


# um clique roda: (bônus fixo das melhorias) + (uma fração de segundo da produção da fábrica, cresce com as melhorias)
func click_cycles(f: int) -> float:
	var c := click_pow()
	if lv[f] > 0: c += rate_of(f) * 0.03 * click_upgrades()
	return c


func cap_max() -> float:
	var c := 100.0
	for i in ups:
		if UPS[i].kind == "cap": c *= UPS[i].v
	return c


func eff_mult() -> float:
	var m := 1.0
	for i in ups:
		if UPS[i].kind == "eff": m *= UPS[i].v
	return m


func st_mult(f: int) -> float:  # cada evolução do prédio dobra a produção
	return pow(2.0, maxi(0, stage_of(lv[f])))


func rate_of(f: int) -> float:
	return lv[f] * F[f].rate * eff_mult() * st_mult(f)


func fcost(f: int) -> float:
	return ceilf(F[f].base * pow(GROW, lv[f]))


func is_unlocked(f: int) -> bool:
	return f == 0 or lv[f - 1] >= 1 or lv[f] >= 1


func has_consumer(i: int) -> bool:
	var id: String = ITEMS[i].id
	for k in NF:
		if lv[k] >= 1:
			for a in F[k].in:
				if a[0] == id: return true
	return lv[ASM] >= 1 and REQ.has(id)


func rocket_done() -> bool:
	for k in REQ:
		if inst[k] < REQ[k]: return false
	return true


func emit(i: int, amt: float) -> void:
	var to_belt: float = amt * bp[i] / 100.0 if has_consumer(i) else 0.0
	to_belt = minf(to_belt, BELT - belt[i])
	belt[i] += to_belt
	var total: float = st[i] + amt - to_belt
	var over: float = maxf(0.0, total - cap_max())   # estoque cheio: o excedente é vendido sozinho
	st[i] = maxf(0.0, minf(cap_max(), total))
	if over > 0.0:
		money += over * ITEMS[i].p
		auto_sold += over * ITEMS[i].p


func install_one() -> bool:
	var best := ""
	var best_need := -1.0
	for k in REQ:
		if inst[k] < REQ[k] and belt[IX[k]] >= 1.0:
			var need: float = float(REQ[k] - inst[k]) / REQ[k]
			if need > best_need:
				best_need = need; best = k
	if best == "": return false
	belt[IX[best]] -= 1.0
	inst[best] += 1
	return true


func work(f: int, c: float) -> float:  # ciclos manuais (clique)
	if f == ASM:
		var n := 0.0
		while n < c and install_one(): n += 1.0
		return n
	var d = F[f]
	for a in d.in: c = minf(c, belt[IX[a[0]]] / a[1])
	if c <= 1e-9: return 0.0
	for a in d.in: belt[IX[a[0]]] -= c * a[1]
	for a in d.out: emit(IX[a[0]], c * a[1])
	return c


func step(dt: float) -> void:
	play += dt
	var want: Array = []
	for f in NF:
		if lv[f] < 1 or f == ASM:
			want.append(0.0); continue
		var c := rate_of(f) * dt
		want.append(maxf(0.0, c))
	var dem: Array = []
	for i in ITEMS.size(): dem.append(0.0)
	for f in NF:
		for a in F[f].in: dem[IX[a[0]]] += want[f] * a[1]
	var sc: Array = []
	for i in ITEMS.size():
		sc.append(belt[i] / dem[i] if dem[i] > belt[i] else 1.0)
	for f in NF:
		if lv[f] < 1:
			run[f] = 0.0; continue
		var did := 0.0
		if f == ASM:
			acc[f] += rate_of(f) * dt
			while acc[f] >= 1.0:
				if install_one():
					acc[f] -= 1.0; did += 1.0
				else:
					acc[f] = 1.0; break
		else:
			var s := 1.0
			for a in F[f].in: s = minf(s, sc[IX[a[0]]])
			did = want[f] * s
			if did > 1e-12:
				for a in F[f].in: belt[IX[a[0]]] = maxf(0.0, belt[IX[a[0]]] - did * a[1])
				for a in F[f].out: emit(IX[a[0]], did * a[1])
			else:
				did = 0.0
		run[f] = 0.4 if did > 1e-9 else maxf(0.0, run[f] - dt)
	if launch < 0.0 and rocket_done():
		launch = 0.0
		sfx("stage")
	if launch >= 0.0:
		launch += dt
		if launch > 9.0 and not won:
			won = true
			sfx("win")
			show_end()


func sell(i: int) -> float:
	var v: float = st[i] * ITEMS[i].p
	if v > 0.0:
		money += v; st[i] = 0.0
		sfx("sell")
	return v


func buy_level(f: int) -> void:
	var c := fcost(f)
	if money >= c and is_unlocked(f):
		money -= c; lv[f] += 1
		sfx("buy"); save_game()


func buy_up(i: int) -> void:
	if i in ups: return
	if money >= UPS[i].cost:
		money -= UPS[i].cost; ups.append(i)
		sfx("buy"); save_game()


func click_factory(f: int) -> String:  # devolve o texto flutuante ("" = nada)
	if f == 0:
		var n0 := click_cycles(0)
		emit(0, n0)
		return "+%s ferro" % fmt(n0)
	if lv[f] < 1: return ""
	var n := work(f, click_cycles(f))
	if n <= 0.0: return "sem material"
	return "+" + fmt(n if f == ASM else n * F[f].out[0][1])


func era() -> int:
	var h := -1
	for i in NF:
		if lv[i] > 0: h = i
	if h < 1: return 0
	if h <= 2: return 1
	if h <= 4: return 2
	if h <= 7: return 3
	return 4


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
		f.store_string(JSON.stringify({"money": money, "st": st, "belt": belt, "bp": bp, "lv": lv, "ups": ups, "inst": inst,
			"launch": launch, "won": won, "play": play, "t": Time.get_unix_time_from_system()}))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(d) != TYPE_DICTIONARY: return
	money = float(d.get("money", 0.0))
	for key in ["st", "belt", "bp"]:
		var src: Array = d.get(key, [])
		var dst: Array = get(key)
		for i in mini(src.size(), dst.size()): dst[i] = float(src[i])
	var l: Array = d.get("lv", [])
	for i in mini(l.size(), NF): lv[i] = int(l[i])
	ups = []
	for v in d.get("ups", []): ups.append(int(v))
	var ins: Dictionary = d.get("inst", {})
	for k in inst: inst[k] = int(ins.get(k, 0))
	launch = float(d.get("launch", -1.0))
	won = d.get("won", false)
	play = float(d.get("play", 0.0))
	var away := minf(600.0, Time.get_unix_time_from_system() - float(d.get("t", 0)))  # offline: até 10 min
	if away > 10.0:
		var keep := play
		for i in int(away): step(1.0)
		play = keep


func new_game() -> void:
	reset_state()
	stage.reset_fx()
	end_panel.visible = false
	for r in stock_rows: r.slider.value = 100
	save_game()


func show_end() -> void:
	end_label.text = "Da mina de ferro até o espaço: você construiu uma indústria inteira.\nTempo de jogo: %d min %d s" % [int(play) / 60, int(play) % 60]
	end_panel.visible = true


# ---------- UI ----------
func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	step(dt)
	save_t += dt
	if save_t > 5.0:
		save_t = 0.0
		save_game()
	ui_t += dt
	if ui_t > 0.1:
		ui_t = 0.0
		refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func _label(text := "", size := 14, col := Color("e8eaf0")) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


func _panel(parent: Control, title: String) -> VBoxContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1c1f29"); sb.border_color = Color("2c3140")
	sb.set_border_width_all(1); sb.set_corner_radius_all(8); sb.set_content_margin_all(10)
	pc.add_theme_stylebox_override("panel", sb)
	parent.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	pc.add_child(v)
	v.add_child(_label(title.to_upper(), 12, Color("8b92a5")))
	return v


func build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("12141a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + s, 10)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	margin.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	var title := _label("Fábrica Clicker", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	money_label = _label("", 24, Color("ffb547"))
	head.add_child(money_label)
	click_label = _label("", 13, Color("8b92a5"))
	head.add_child(click_label)
	var sell_all := Button.new()
	sell_all.text = "Vender tudo"
	sell_all.pressed.connect(func(): for i in ITEMS.size(): sell(i))
	head.add_child(sell_all)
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
	reset.pressed.connect(new_game)
	head.add_child(reset)

	stage = preload("res://stage.gd").new()
	stage.game = self
	stage.custom_minimum_size = Vector2(0, 470)
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(stage)
	era_label = _label("", 13)
	era_label.position = Vector2(10, 6)
	stage.add_child(era_label)

	end_panel = PanelContainer.new()
	end_panel.visible = false
	end_panel.set_anchors_preset(Control.PRESET_CENTER)
	var ev := VBoxContainer.new()
	end_panel.add_child(ev)
	ev.add_child(_label("O foguete decolou!", 28, Color("5ad19a")))
	end_label = _label("", 16)
	ev.add_child(end_label)
	var again := Button.new()
	again.text = "Jogar de novo"
	again.pressed.connect(new_game)
	ev.add_child(again)
	stage.add_child(end_panel)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var cols := HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	scroll.add_child(cols)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.25
	left.add_theme_constant_override("separation", 10)
	cols.add_child(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	cols.add_child(right)

	# estoque e esteiras
	var sv := _panel(left, "Estoque e esteiras")
	for i in ITEMS.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var nm := _label(ITEMS[i].n, 13)
		nm.custom_minimum_size.x = 120
		var info := _label("", 12, Color("8b92a5"))
		info.custom_minimum_size.x = 250
		var btn := Button.new()
		btn.custom_minimum_size.x = 120
		btn.pressed.connect(func(): sell(i))
		var sl := HSlider.new()
		sl.min_value = 0; sl.max_value = 100; sl.step = 5; sl.value = 100
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.custom_minimum_size.x = 90
		sl.value_changed.connect(func(v: float): bp[i] = v)
		var pct := _label("", 12, Color("8b92a5"))
		pct.custom_minimum_size.x = 44
		row.add_child(nm); row.add_child(info); row.add_child(btn); row.add_child(sl); row.add_child(pct)
		sv.add_child(row)
		stock_rows.append({"row": row, "info": info, "btn": btn, "slider": sl, "pct": pct})

	# foguete
	var rv := _panel(left, "Foguete")
	for k in REQ:
		var l := _label("", 13)
		var bar := ProgressBar.new()
		bar.max_value = REQ[k]; bar.show_percentage = false
		bar.custom_minimum_size.y = 10
		rv.add_child(l); rv.add_child(bar)
		rocket_bars[k] = {"label": l, "bar": bar}
	rocket_msg = _label("", 12, Color("8b92a5"))
	rv.add_child(rocket_msg)

	# fábricas
	var fv := _panel(right, "Fábricas (clique para melhorar)")
	for f in NF:
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(buy_level.bind(f))
		fv.add_child(b); fac_buttons.append(b)
	var uv := _panel(right, "Melhorias")
	for i in UPS.size():
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(buy_up.bind(i))
		uv.add_child(b); up_buttons.append(b)
	if won: show_end()
	for i in ITEMS.size(): stock_rows[i].slider.value = bp[i]


func rate_text(f: int) -> String:
	var d = F[f]
	var per: float = rate_of(f) if lv[f] > 0 else float(d.rate)
	if f == ASM: return "instala %.2f peças/s" % per
	var parts_in := []
	for a in d.in: parts_in.append("%s %s" % [fmt(a[1] * per), ITEMS[IX[a[0]]].n.to_lower()])
	var parts_out := []
	for a in d.out: parts_out.append("%s %s" % [fmt(a[1] * per), ITEMS[IX[a[0]]].n.to_lower()])
	return ("%s → " % " + ".join(parts_in) if parts_in.size() > 0 else "") + " + ".join(parts_out) + " /s"


func refresh() -> void:
	money_label.text = "$ " + fmt(money) + "  "
	click_label.text = "Clique: +%s ciclos  " % fmt(click_pow())
	for i in ITEMS.size():
		var pf := -1
		for f in NF:
			for a in F[f].out:
				if a[0] == ITEMS[i].id: pf = f
		var vis: bool = (pf >= 0 and lv[pf] >= 1) or st[i] >= 1.0
		var r = stock_rows[i]
		r.row.visible = vis
		if not vis: continue
		var hc := has_consumer(i)
		var full: bool = st[i] >= cap_max() - 0.5
		r.info.text = ("esteira %d/%d · estoque %d/%s" % [int(belt[i]), int(BELT), int(st[i]), fmt(cap_max())] if hc else "estoque %d/%s" % [int(st[i]), fmt(cap_max())]) + (" · AUTO-VENDA" if full else "")
		r.btn.text = "Vender $" + fmt(st[i] * ITEMS[i].p)
		r.btn.disabled = st[i] < 1.0
		r.slider.visible = hc
		r.pct.visible = hc
		r.pct.text = "%d%%" % int(bp[i])
	for f in NF:
		var b: Button = fac_buttons[f]
		b.visible = is_unlocked(f)
		var lab := "Nv %d" % lv[f] if lv[f] > 0 else ("desbloquear" if f > 0 else "comprar")
		b.text = "%s  (%s)  $%s\n%s" % [F[f].n, lab, fmt(fcost(f)), rate_text(f)]
		b.disabled = money < fcost(f)
	for i in UPS.size():
		var u = UPS[i]
		var own: bool = i in ups
		var prev := -1
		for j in UPS.size():
			if UPS[j].kind == u.kind and not (j in ups):
				prev = j; break
		up_buttons[i].visible = own or (money >= u.cost * 0.3 and prev == i)
		up_buttons[i].text = "%s — %s   %s" % [u.n, u.d, "comprado" if own else "$" + fmt(u.cost)]
		up_buttons[i].disabled = own or money < u.cost
	for k in REQ:
		rocket_bars[k].label.text = "%s  %d / %d" % [ITEMS[IX[k]].n, inst[k], REQ[k]]
		rocket_bars[k].bar.value = inst[k]
	rocket_msg.text = "Desbloqueie a Montagem do foguete para instalar as peças." if lv[ASM] < 1 else ("Foguete completo!" if launch >= 0.0 else "A montagem instala as peças que chegarem pela esteira.")
	era_label.text = ERAS[era()]
