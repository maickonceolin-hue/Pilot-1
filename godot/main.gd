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
	{"id": "aleta", "n": "Aletas estabilizadoras", "p": 45.0},
	{"id": "escudo", "n": "Escudos térmicos", "p": 70.0},
	{"id": "cabine", "n": "Cabines de comando", "p": 120.0},
	{"id": "cobre", "n": "Cobre", "p": 2.0},
	{"id": "petroleo", "n": "Petróleo", "p": 2.5},
	{"id": "combustivel", "n": "Combustível", "p": 18.0},
	{"id": "painel", "n": "Painéis solares", "p": 60.0},
	{"id": "bateria", "n": "Baterias", "p": 55.0},
	{"id": "trem", "n": "Trens de pouso", "p": 75.0},
	{"id": "ferramenta", "n": "Ferramentas (venda)", "p": 130.0},
	{"id": "ciencia", "n": "Pesquisa", "p": 0.0},
]
const IX := {"ferro": 0, "barra": 1, "chapa": 2, "parafuso": 3, "engrenagem": 4, "tanque": 5, "casco": 6, "motor": 7, "avionica": 8, "aleta": 9, "escudo": 10, "cabine": 11,
	"cobre": 12, "petroleo": 13, "combustivel": 14, "painel": 15, "bateria": 16, "trem": 17, "ferramenta": 18, "ciencia": 19}
# base = custo do nível 1; rate = ciclos/s por nível; in/out = [item, quantidade] por ciclo
const F := [
	{"n": "Mina de ferro", "short": "Mina", "base": 15.0, "rate": 10.0, "in": [], "out": [["ferro", 1]]},
	{"n": "Fundição", "short": "Fundição", "base": 100.0, "rate": 4.0, "in": [["ferro", 2]], "out": [["barra", 1]]},
	{"n": "Fábrica de chapas", "short": "Chapas", "base": 350.0, "rate": 1.0, "in": [["barra", 2]], "out": [["chapa", 1]]},
	{"n": "Fábrica de parafusos", "short": "Parafusos", "base": 800.0, "rate": 0.3, "in": [["barra", 1]], "out": [["parafuso", 4]]},
	{"n": "Fábrica de engrenagens", "short": "Engrenagens", "base": 1600.0, "rate": 0.15, "in": [["barra", 2]], "out": [["engrenagem", 1]]},
	{"n": "Fábrica de tanques", "short": "Tanques", "base": 3500.0, "rate": 0.06, "in": [["chapa", 3]], "out": [["tanque", 1]]},
	{"n": "Fábrica de casco", "short": "Casco", "base": 8000.0, "rate": 0.06, "in": [["chapa", 4], ["parafuso", 8]], "out": [["casco", 1]]},
	{"n": "Fábrica de motores", "short": "Motores", "base": 15000.0, "rate": 0.04, "in": [["engrenagem", 3], ["parafuso", 6], ["barra", 2]], "out": [["motor", 1]]},
	{"n": "Eletrônica", "short": "Eletrônica", "base": 18000.0, "rate": 0.1, "in": [["barra", 2], ["cobre", 2]], "out": [["avionica", 1]]},
	{"n": "Fábrica de aletas", "short": "Aletas", "base": 12000.0, "rate": 0.06, "in": [["chapa", 2], ["parafuso", 4]], "out": [["aleta", 1]]},
	{"n": "Escudo térmico", "short": "Escudo", "base": 18000.0, "rate": 0.05, "in": [["chapa", 4], ["barra", 2]], "out": [["escudo", 1]]},
	{"n": "Cabine de comando", "short": "Cabine", "base": 28000.0, "rate": 0.03, "in": [["chapa", 3], ["avionica", 2]], "out": [["cabine", 1]]},
	{"n": "Montagem do foguete", "short": "Montagem", "base": 120000.0, "rate": 0.2, "in": [], "out": []},
	# galeria industrial subterrânea
	{"n": "Mina de cobre", "short": "Cobre", "base": 120.0, "rate": 5.0, "in": [], "out": [["cobre", 1]]},
	{"n": "Poço de petróleo", "short": "Petróleo", "base": 120.0, "rate": 5.0, "in": [], "out": [["petroleo", 1]]},
	{"n": "Refinaria", "short": "Refinaria", "base": 300.0, "rate": 1.5, "in": [["petroleo", 2]], "out": [["combustivel", 1]]},
	{"n": "Painéis solares", "short": "Painéis", "base": 300.0, "rate": 0.05, "in": [["chapa", 2], ["cobre", 2]], "out": [["painel", 1]]},
	{"n": "Baterias", "short": "Baterias", "base": 300.0, "rate": 0.05, "in": [["cobre", 3], ["barra", 2]], "out": [["bateria", 1]]},
	{"n": "Trem de pouso", "short": "Trem", "base": 300.0, "rate": 0.05, "in": [["barra", 3], ["parafuso", 6], ["engrenagem", 1]], "out": [["trem", 1]]},
	{"n": "Fábrica de ferramentas", "short": "Ferramentas", "base": 600.0, "rate": 0.1, "in": [["barra", 2], ["parafuso", 3], ["engrenagem", 1]], "out": [["ferramenta", 1]]},
	{"n": "Usina de energia", "short": "Usina", "base": 400.0, "rate": 0.0, "in": [], "out": []},
	{"n": "Laboratório de pesquisa", "short": "Lab", "base": 900.0, "rate": 0.05, "in": [["chapa", 1], ["cobre", 1]], "out": [["ciencia", 1]]},
]
const NF := 22
const LAB := 21
const ASM := 12
const USINA := 20
const GALLERY := [13, 14, 15, 16, 17, 18, 19]
# ordem das fábricas na lista da interface
const ORDER := [0, 1, 2, 20, 3, 4, 5, 6, 13, 14, 15, 7, 8, 9, 10, 11, 16, 17, 18, 19, 21, 12]
# pré-requisitos para desbloquear (o padrão é a fábrica anterior)
const PREREQ := {13: [6], 14: [13], 15: [14], 8: [7, 13], 12: [11, 15, 18], 16: [11, 13], 17: [16], 18: [17], 19: [18], 20: [2], 21: [8]}
const REQ_BASE := {"casco": 10, "tanque": 8, "motor": 6, "avionica": 4, "aleta": 8, "escudo": 6, "cabine": 3, "combustivel": 6, "painel": 4, "bateria": 4, "trem": 4}
const DAY_SECS := 60.0  # segundos de jogo por dia (um ciclo completo de dia e noite)
const COST_K := 60.0
const UP_K := 3.0     # escala do custo das melhorias
const GROW := 1.15
const BELT := 100.0
const GRID_BASE := 40.0   # energia da rede elétrica (sem usina)
# kind: click | cap | eff
const UPS := [
	{"n": "Ferramentas melhores", "d": "Clique x2", "cost": 60.0, "kind": "click", "v": 2.0},
	{"n": "Armazém maior", "d": "Estoque máx. x2", "cost": 150.0, "kind": "cap", "v": 2.0},
	{"n": "Ferramentas de aço", "d": "Clique x2", "cost": 250.0, "kind": "click", "v": 2.0},
	{"n": "Martelo pneumático", "d": "Clique x2", "cost": 1000.0, "kind": "click", "v": 2.0},
	{"n": "Armazém industrial", "d": "Estoque máx. x2", "cost": 1500.0, "kind": "cap", "v": 2.0},
	{"n": "Eficiência I", "d": "Todas as fábricas +50%", "cost": 2500.0, "kind": "eff", "v": 1.5},
	{"n": "Luvas hidráulicas", "d": "Clique x2", "cost": 4000.0, "kind": "click", "v": 2.0},
	{"n": "Exoesqueleto", "d": "Clique x2", "cost": 15000.0, "kind": "click", "v": 2.0},
	{"n": "Armazém automatizado", "d": "Estoque máx. x2", "cost": 15000.0, "kind": "cap", "v": 2.0},
	{"n": "Eficiência II", "d": "Todas as fábricas +50%", "cost": 25000.0, "kind": "eff", "v": 1.5},
	{"n": "Braço robótico", "d": "Clique x2", "cost": 60000.0, "kind": "click", "v": 2.0},
	{"n": "Eficiência III", "d": "Todas as fábricas +50%", "cost": 120000.0, "kind": "eff", "v": 1.5},
	{"n": "Ferramentas de titânio", "d": "Clique x2", "cost": 250000.0, "kind": "click", "v": 2.0},
	{"n": "Ferramentas de plasma", "d": "Clique x2", "cost": 1000000.0, "kind": "click", "v": 2.0},
]
# missões: k = tipo de contagem, a = argumento, n = meta, r = recompensa mínima (ou ~75 s de renda)
const QUESTS := [
	{"t": "Extraia 100 de minério de ferro", "k": "made", "a": "ferro", "n": 100, "r": 40},
	{"t": "Compre a Mina de ferro", "k": "lv", "a": 0, "n": 1, "r": 60},
	{"t": "Construa a Fundição", "k": "lv", "a": 1, "n": 1, "r": 300},
	{"t": "Produza 200 barras de ferro", "k": "made", "a": "barra", "n": 200, "r": 500},
	{"t": "Clique 150 vezes nas máquinas", "k": "clicks", "a": "", "n": 150, "r": 600},
	{"t": "Construa a Fábrica de chapas", "k": "lv", "a": 2, "n": 1, "r": 2000},
	{"t": "Construa a Usina de energia", "k": "lv", "a": 20, "n": 1, "r": 3000},
	{"t": "Chegue ao dia 8", "k": "day", "a": "", "n": 8, "r": 3000},
	{"t": "Produza 400 parafusos", "k": "made", "a": "parafuso", "n": 400, "r": 4000},
	{"t": "Construa a Fábrica de engrenagens", "k": "lv", "a": 4, "n": 1, "r": 6000},
	{"t": "Modernize 2 fábricas (estrelas)", "k": "mods", "a": "", "n": 2, "r": 8000},
	{"t": "Construa a Fábrica de tanques", "k": "lv", "a": 5, "n": 1, "r": 10000},
	{"t": "Abra a Mina de cobre (galeria)", "k": "lv", "a": 13, "n": 1, "r": 15000},
	{"t": "Contrate 1 robô (aba Empresa)", "k": "robots", "a": "", "n": 1, "r": 25000},
	{"t": "Construa a Refinaria", "k": "lv", "a": 15, "n": 1, "r": 30000},
	{"t": "Venda $100K no total", "k": "earned", "a": "", "n": 100000, "r": 40000},
	{"t": "Produza 50 ferramentas para vender", "k": "made", "a": "ferramenta", "n": 50, "r": 60000},
	{"t": "Sobreviva a 3 eventos (clima, greve, pane...)", "k": "events", "a": "", "n": 3, "r": 80000},
	{"t": "Construa a Montagem do foguete", "k": "lv", "a": 12, "n": 1, "r": 100000},
	{"t": "Instale 15 peças no foguete", "k": "parts", "a": "", "n": 15, "r": 150000},
	{"t": "Instale 35 peças no foguete", "k": "parts", "a": "", "n": 35, "r": 250000},
	{"t": "Complete o foguete e lance!", "k": "launched", "a": "", "n": 1, "r": 500000},
]
# conquistas (permanentes: cada uma dá +2% em todas as vendas)
const ACHS := [
	{"t": "Primeiro clique", "d": "Clique uma vez", "k": "clicks", "a": "", "n": 1},
	{"t": "Mineirador", "d": "Extraia 1.000 de ferro", "k": "made", "a": "ferro", "n": 1000},
	{"t": "Dedos de aço", "d": "1.000 cliques", "k": "clicks", "a": "", "n": 1000},
	{"t": "Fundidor", "d": "Construa a Fundição", "k": "lv", "a": 1, "n": 1},
	{"t": "Andares completos", "d": "Construa os 11 andares da torre", "k": "floors", "a": "", "n": 11},
	{"t": "Minerador de cobre", "d": "Extraia 500 de cobre", "k": "made", "a": "cobre", "n": 500},
	{"t": "Petroleiro", "d": "Produza 300 de combustível", "k": "made", "a": "combustivel", "n": 300},
	{"t": "Energia própria", "d": "Construa a Usina", "k": "lv", "a": 20, "n": 1},
	{"t": "Usina potente", "d": "Usina nível 10", "k": "lv", "a": 20, "n": 10},
	{"t": "Automação", "d": "Contrate um robô", "k": "robots", "a": "", "n": 1},
	{"t": "Exército de robôs", "d": "10 robôs", "k": "robots", "a": "", "n": 10},
	{"t": "Modernizador", "d": "5 modernizações", "k": "mods", "a": "", "n": 5},
	{"t": "Indústria 4.0", "d": "15 modernizações", "k": "mods", "a": "", "n": 15},
	{"t": "Milionário", "d": "Ganhe $1M vendendo", "k": "earned", "a": "", "n": 1000000},
	{"t": "Bilionário", "d": "Ganhe $1B vendendo", "k": "earned", "a": "", "n": 1000000000},
	{"t": "Noites em claro", "d": "Chegue ao dia 40", "k": "day", "a": "", "n": 40},
	{"t": "Resiliente", "d": "Sobreviva a 10 eventos", "k": "events", "a": "", "n": 10},
	{"t": "Metade do caminho", "d": "Instale 25 peças no foguete", "k": "parts", "a": "", "n": 25},
	{"t": "Decolagem!", "d": "Lance o primeiro foguete", "k": "launched", "a": "", "n": 1},
	{"t": "Além do Mk I", "d": "Comece o Novo Jogo+", "k": "mk", "a": "", "n": 2},
]
# pesquisa: gasta pontos de ciência (gerados pelo Laboratório); cada item é permanente
const RESEARCH := [
	{"n": "Robótica avançada", "d": "Robôs clicam 50% mais rápido", "cost": 6},
	{"n": "Análise de mercado", "d": "Preços oscilam menos e +5% nas vendas", "cost": 10},
	{"n": "Rede inteligente", "d": "Consumo de energia -25%", "cost": 15},
	{"n": "Armazéns quânticos", "d": "Estoque máx. x2", "cost": 22},
	{"n": "Contratos premium", "d": "Contratos pagam +50%", "cost": 30},
	{"n": "Interface neural", "d": "Clique x2", "cost": 40},
	{"n": "Montagem acelerada", "d": "A montagem do foguete trabalha 2x mais rápido", "cost": 55},
	{"n": "Eficiência IV", "d": "Todas as fábricas +25%", "cost": 80},
]
const ERAS := ["Mina abandonada", "Mina e fundição", "Linha de produção", "Complexo industrial", "Rumo ao espaço"]
const SAVE_PATH := "user://save2.json"
const SPEEDS := [0.0, 1.0, 2.0, 4.0]

# ---- estado ----
var REQ := {}          # peças do foguete (cresce a cada Novo Jogo+)
var money := 0.0
var science := 0.0
var research: Array = []
var contract := {}      # contrato ativo: i = item, n = quantidade, t = tempo restante, r = prêmio
var contracts_done := 0
var contracts_failed := 0
var next_contract := 90.0
var buy_amt := 1        # compra em lote: 1, 10 ou 0 (= máximo)
var st: Array = []     # estoque (para vender)
var belt: Array = []   # esteira (consumido pelas fábricas)
var bp: Array = []     # % da produção enviada à esteira
var lv: Array = []
var mod: Array = []    # modernizações por fábrica (0..3)
var off: Array = []    # fábrica pausada pelo jogador
var ups: Array = []
var inst := {}
var made: Array = []   # total produzido de cada item
var pm: Array = []     # preço de mercado de cada item (multiplicador)
var launch := -1.0
var won := false
var play := 0.0
var auto_sold := 0.0
var earned := 0.0      # dinheiro ganho vendendo (estatística)
var clicks := 0
var robots := 0
var mk := 1            # versão do foguete (1 = Mk I); a cada Novo Jogo+ sobe
var tut := 0           # passo do tutorial (5 = concluído)
var qdone: Array = []  # missões concluídas
var ach: Array = []    # conquistas (permanentes)
var events_done := 0
var energy_store := 0.0
var power_ratio := 1.0
var p_sup := GRID_BASE
var p_dem := 0.0
var money_rate := 0.0
var gain_step := 0.0
var robot_t := 0.0
var market_t := 0.0
var next_ev := 120.0
var ev := {}           # evento atual: k = rain|storm|blackout|buyer|breakdown|strike
var events_on := true
var offline := false
var speed := 1.0
var toasts: Array = []
var run: Array = []    # fábrica trabalhando (suavizado)
var acc: Array = []
var prod_r: Array = []   # produção real por item (un/s, média móvel)
var cons_r: Array = []   # consumo real por item
var dem_r: Array = []    # consumo desejado por item
var sc_r: Array = []     # fração do pedido que a esteira consegue atender (1 = folga)
var fac_eff: Array = []  # eficiência de cada fábrica (0..1)
var fac_lim: Array = []  # o que está limitando cada fábrica
var muted := false
var music_on := true
var sounds := {}
var music_p: AudioStreamPlayer
var amb_p := {}

# ---- UI ----
var stage: Control
var money_label: Label
var day_label: Label
var energy_label: Label
var diag_label: Label
var diag_btn: Button
var diag_target := -1
var era_label: Label
var tut_panel: PanelContainer
var tut_label: Label
var ev_panel: PanelContainer
var ev_label: Label
var ev_btn: Button
var stock_rows: Array = []
var fac_rows: Array = []
var up_buttons: Array = []
var rocket_bars: Dictionary = {}
var rocket_msg: Label
var end_panel: PanelContainer
var end_label: Label
var end_title: Label
var again_btn: Button
var quest_rows: Array = []
var quest_done_label: Label
var ach_labels: Array = []
var ach_head: Label
var co_label: Label
var robot_btn: Button
var contract_panel: PanelContainer
var contract_label: Label
var contract_btn: Button
var research_btns: Array = []
var science_label: Label
var speed_btns: Array = []
var icons := {}
var ui_t := 0.0
var save_t := 0.0


func _ready() -> void:
	for it in ITEMS:
		if ResourceLoader.exists("res://art/item_%s.png" % it.id): icons[it.id] = load("res://art/item_%s.png" % it.id)
	reset_state()
	offline = true
	load_game()
	offline = false
	for n in ["click", "buy", "sell", "stage", "launch", "win", "quest", "alert", "thunder"]:
		var stream = load("res://sounds/%s.wav" % n)
		sounds[n] = []
		for i in (4 if n == "click" else 1):
			var p := AudioStreamPlayer.new()
			p.stream = stream
			add_child(p)
			sounds[n].append(p)
	_setup_ambient()
	build_ui()
	refresh()


func _loop_stream(path: String) -> AudioStreamWAV:
	var s: AudioStreamWAV = load(path)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = s.data.size() / 2
	return s


func _setup_ambient() -> void:
	music_p = AudioStreamPlayer.new()
	music_p.stream = _loop_stream("res://sounds/music.wav")
	music_p.volume_db = -13.0
	add_child(music_p)
	music_p.play()
	for n in ["wind", "rain"]:
		var p := AudioStreamPlayer.new()
		p.stream = _loop_stream("res://sounds/amb_%s.wav" % n)
		p.volume_db = -80.0
		add_child(p)
		p.play()
		amb_p[n] = p


func _ambient_update() -> void:
	var lt := light()
	var rain: float = 1.0 if ev_k() in ["rain", "storm"] else 0.0
	var vols := {"wind": (0.35 + 0.4 * lt) * (1.0 - 0.5 * rain), "rain": rain * 0.7}
	for n in amb_p:
		var v: float = 0.0 if muted else vols[n] * 0.5
		amb_p[n].volume_db = linear_to_db(maxf(v, 0.0001))
	music_p.stream_paused = muted or not music_on


func rebuild_req() -> void:
	REQ = {}
	for k in REQ_BASE:
		REQ[k] = int(ceil(REQ_BASE[k] * (1.0 + 0.5 * (mk - 1))))


func reset_state() -> void:
	money = 0.0
	rebuild_req()
	st = []; belt = []; bp = []; made = []; pm = []
	for i in ITEMS.size():
		st.append(0.0); belt.append(0.0); bp.append(100.0); made.append(0.0); pm.append(1.0)
	lv = []; mod = []; off = []; run = []; acc = []; fac_eff = []; fac_lim = []
	prod_r = []; cons_r = []; dem_r = []; sc_r = []
	for i in ITEMS.size():
		prod_r.append(0.0); cons_r.append(0.0); dem_r.append(0.0); sc_r.append(1.0)
	for f in NF:
		lv.append(0); mod.append(0); off.append(false); run.append(0.0); acc.append(0.0); fac_eff.append(1.0); fac_lim.append("")
	ups = []
	inst = {}
	for k in REQ: inst[k] = 0.0
	launch = -1.0
	won = false
	play = 0.0
	earned = 0.0; clicks = 0; robots = 0; auto_sold = 0.0
	qdone = []; events_done = 0
	science = 0.0; research = []; contract = {}; contracts_done = 0; contracts_failed = 0; next_contract = 90.0
	energy_store = 0.0; power_ratio = 1.0; money_rate = 0.0; robot_t = 0.0
	ev = {}; next_ev = 120.0; market_t = 0.0
	toasts = []


func sfx(n: String) -> void:
	if muted: return
	for p in sounds.get(n, []):
		if not p.playing:
			p.play()
			return


func toast(msg: String) -> void:
	if offline: return
	toasts.append({"t": msg, "a": 5.0})
	if toasts.size() > 4: toasts.pop_front()


# ---------- Regras ----------
func stage_of(l: int) -> int:  # evoluções visuais: níveis 1, 5, 15 e 30
	if l < 1: return -1
	if l < 5: return 0
	if l < 15: return 1
	if l < 30: return 2
	return 3


func has_r(i: int) -> bool:
	return i in research


func click_pow() -> float:
	var p := 2.0 if has_r(5) else 1.0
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
	var c := 200.0 if has_r(3) else 100.0
	for i in ups:
		if UPS[i].kind == "cap": c *= UPS[i].v
	return c


func eff_mult() -> float:
	var m := 1.25 if has_r(7) else 1.0
	for i in ups:
		if UPS[i].kind == "eff": m *= UPS[i].v
	return m


func st_mult(f: int) -> float:  # cada evolução do prédio dobra a produção
	return pow(2.0, maxi(0, stage_of(lv[f])))


func mod_mult(f: int) -> float:  # cada modernização (estrela) dá +30%
	return 1.0 + 0.3 * mod[f]


func rate_of(f: int) -> float:
	return lv[f] * F[f].rate * eff_mult() * st_mult(f) * mod_mult(f)


func up_cost(i: int) -> float:
	return UPS[i].cost * UP_K


func fcost(f: int) -> float:
	return ceilf(F[f].base * (1.0 if f == 0 else COST_K) * pow(GROW, lv[f]))


func mod_cost(f: int) -> float:
	return ceilf(F[f].base * (1.0 if f == 0 else COST_K) * 30.0 * pow(4.0, mod[f]))


func mod_ok(f: int) -> bool:  # modernização liberada com níveis 5, 10 e 15
	return mod[f] < 3 and lv[f] >= 5 * (mod[f] + 1) and f != ASM


func is_unlocked(f: int) -> bool:
	if f == 0 or lv[f] >= 1: return true
	for p in PREREQ.get(f, [f - 1]):
		if lv[p] < 1: return false
	return true


func has_consumer(i: int) -> bool:
	var id: String = ITEMS[i].id
	for k in NF:
		if lv[k] >= 1:
			for a in F[k].in:
				if a[0] == id: return true
	return lv[ASM] >= 1 and REQ.has(id)


func rocket_done() -> bool:
	for k in REQ:
		if inst[k] < REQ[k] - 1e-6: return false
	return true


func parts_installed() -> int:
	var n := 0
	for k in REQ: n += int(inst[k] + 1e-6)
	return n


func parts_total() -> int:
	var n := 0
	for k in REQ: n += int(REQ[k])
	return n


func total_levels() -> int:
	var n := 0
	for f in NF: n += lv[f]
	return n


func producer_of(i: int) -> int:
	for f in NF:
		for a in F[f].out:
			if a[0] == ITEMS[i].id: return f
	return -1


# ---- tempo, energia, preços ----
func tod() -> float:  # hora do dia (0..24): o jogo começa às 6h (nascer do sol)
	return fmod(6.0 + 24.0 * fmod(play, DAY_SECS) / DAY_SECS, 24.0)


func light() -> float:  # 0 = noite, 1 = dia
	var h := tod()
	if h < 6.0 or h > 18.0: return 0.0
	return clampf(sin((h - 6.0) / 12.0 * PI) * 2.4, 0.0, 1.0)


func ev_k() -> String:
	return ev.get("k", "")


func legacy_mult() -> float:  # bônus permanente: Novo Jogo+ (+25% por foguete lançado) e conquistas (+2% cada)
	return (1.0 + 0.25 * (mk - 1)) * (1.0 + 0.02 * ach.size()) * (1.05 if has_r(1) else 1.0) * (1.0 + 0.01 * mini(contracts_done, 20))


func price(i: int) -> float:
	var p: float = ITEMS[i].p * pm[i] * legacy_mult()
	if ev_k() == "buyer" and ev.get("i", -1) == i: p *= 2.0
	return p


func gain(v: float) -> void:
	money += v
	earned += v
	gain_step += v


func energy_demand() -> float:
	var s := 0.0
	for f in NF:
		if f != USINA and lv[f] >= 1: s += lv[f]
	return s * (0.26 if has_r(2) else 0.35)


func solar_factor() -> float:  # o sol (e o clima) mudam o quanto a usina rende
	var w := 1.0
	if ev_k() == "rain": w = 0.6
	elif ev_k() == "storm": w = 0.3
	return light() * w


func energy_supply() -> float:
	if ev_k() == "blackout": return 0.0
	return GRID_BASE + 14.0 * lv[USINA] * (0.5 + 0.5 * solar_factor())


func energy_cap() -> float:
	return 120.0 + 60.0 * lv[USINA]


func _energy_step(dt: float) -> void:
	p_dem = energy_demand()
	p_sup = energy_supply()
	if p_sup >= p_dem:
		energy_store = minf(energy_cap(), energy_store + (p_sup - p_dem) * dt)
		power_ratio = 1.0
	else:
		var need := (p_dem - p_sup) * dt
		if energy_store >= need:
			energy_store -= need
			power_ratio = 1.0
		else:
			energy_store = 0.0
			power_ratio = maxf(0.5, p_sup / p_dem)


func _market_step(dt: float) -> void:
	market_t -= dt
	if market_t > 0.0: return
	market_t = 12.0
	for i in ITEMS.size():
		pm[i] = clampf(pm[i] + (1.0 - pm[i]) * 0.12 + randf_range(-0.07 if has_r(1) else -0.10, 0.07 if has_r(1) else 0.10), 0.8 if has_r(1) else 0.65, 1.6)


# ---- eventos ----
func is_broken(f: int) -> bool:
	return ev_k() == "breakdown" and ev.get("f", -1) == f


func fmul(f: int) -> float:  # multiplicador de produção da fábrica neste instante (energia, greve, pane, pausa)
	if off[f] or is_broken(f): return 0.0
	var m := power_ratio
	if ev_k() == "strike" and f != 0: m *= 0.3
	return m


func strike_cost() -> float:
	return maxf(400.0, 50.0 * money_rate)


func pay_strike() -> void:
	if ev_k() == "strike" and money >= strike_cost():
		money -= strike_cost()
		sfx("buy")
		toast("Acordo fechado: a greve acabou.")
		end_event()


func _start_event() -> void:
	if total_levels() < 12 or lv[1] < 1 or lv[2] < 1:
		next_ev = 20.0
		return
	var pool := [["rain", 25], ["storm", 15], ["buyer", 25], ["breakdown", 20], ["blackout", 8]]
	if lv[3] >= 1 or lv[4] >= 1: pool.append(["strike", 10])
	var tot := 0
	for p in pool: tot += p[1]
	var roll := randi() % tot
	var k: String = "rain"
	for p in pool:
		if roll < p[1]:
			k = p[0]; break
		roll -= p[1]
	match k:
		"rain":
			ev = {"k": k, "t": 40.0}
			toast("Chuva: os painéis rendem menos por um tempo.")
		"storm":
			ev = {"k": k, "t": 30.0}
			toast("Tempestade! Pode haver apagão.")
		"blackout":
			ev = {"k": k, "t": 20.0}
			toast("APAGÃO: sem geração de energia!")
		"buyer":
			var cands := []
			for i in ITEMS.size():
				if producer_of(i) >= 0 and lv[producer_of(i)] >= 1 and i != 0 and ITEMS[i].p > 0.0: cands.append(i)
			if cands.is_empty():
				next_ev = 20.0; return
			var it: int = cands[randi() % cands.size()]
			ev = {"k": k, "t": 45.0, "i": it}
			toast("Comprador especial: %s valem o dobro!" % ITEMS[it].n)
		"breakdown":
			var cands2 := []
			for f in NF:
				if f != USINA and f != ASM and f != 0 and lv[f] >= 1: cands2.append(f)
			if cands2.is_empty():
				next_ev = 20.0; return
			var bf: int = cands2[randi() % cands2.size()]
			ev = {"k": k, "t": 9999.0, "f": bf, "taps": 6, "rep": 0.0}
			toast("%s quebrou! Clique na fábrica para consertar." % F[bf].n)
		"strike":
			ev = {"k": k, "t": 30.0}
			toast("GREVE! Produção em 30%.")
	sfx("alert")


func end_event() -> void:
	var was := ev_k()
	events_done += 1
	if was == "storm" and randf() < 0.4:
		ev = {"k": "blackout", "t": 18.0}
		toast("Um raio derrubou a rede: APAGÃO!")
		sfx("alert")
		return
	ev = {}
	next_ev = randf_range(80.0, 150.0)


func _events_step(dt: float) -> void:
	if not events_on or offline: return
	if ev.is_empty():
		next_ev -= dt
		if next_ev <= 0.0: _start_event()
		return
	var k := ev_k()
	if k == "breakdown":
		if robots > 0:
			ev.rep += dt * robots
			if ev.rep >= 12.0:
				toast("Um robô consertou %s." % F[ev.f].n)
				end_event()
		return
	ev.t -= dt * (1.0 + 0.5 * robots if k == "strike" else 1.0)
	if ev.t <= 0.0: end_event()


func event_text() -> String:
	match ev_k():
		"rain": return "Chuva · energia solar reduzida (%ds)" % int(ev.t)
		"storm": return "Tempestade · raios à vista (%ds)" % int(ev.t)
		"blackout": return "APAGÃO · sem geração (%ds)" % int(ev.t)
		"buyer": return "Comprador especial: %s valem x2 (%ds)" % [ITEMS[ev.i].n, int(ev.t)]
		"breakdown": return "%s QUEBROU! Clique na fábrica (faltam %d toques)%s" % [F[ev.f].n, ev.taps, " — ou espere o robô" if robots > 0 else ""]
		"strike": return "GREVE · produção em 30%% (%ds)" % int(ev.t)
	return ""


# ---- produção ----
# a esteira comporta alguns segundos de fluxo (cresce com a produção, senão vira gargalo artificial)
func belt_cap(i: int) -> float:
	return maxf(BELT, 3.0 * maxf(dem_r[i], prod_r[i]))


func emit(i: int, amt: float) -> void:
	made[i] += amt
	if i == IX["ciencia"]:
		science += amt
		return
	var to_belt: float = amt * bp[i] / 100.0 if has_consumer(i) else 0.0
	to_belt = minf(to_belt, belt_cap(i) - belt[i])
	belt[i] += to_belt
	var total: float = st[i] + amt - to_belt
	var over: float = maxf(0.0, total - cap_max())   # estoque cheio: o excedente é vendido sozinho
	st[i] = maxf(0.0, minf(cap_max(), total))
	if over > 0.0:
		gain(over * price(i))
		auto_sold += over * price(i)


func install_one() -> String:  # instala 1 peça (a mais atrasada que já chegou pela esteira); devolve o id ou ""
	var best := ""
	var best_need := -1.0
	for k in REQ:
		if inst[k] < REQ[k] - 1e-6 and belt[IX[k]] >= 1.0:
			var need: float = float(REQ[k] - inst[k]) / REQ[k]
			if need > best_need:
				best_need = need; best = k
	if best == "": return ""
	belt[IX[best]] -= 1.0
	inst[best] = minf(float(REQ[best]), inst[best] + 1.0)
	return best


func work(f: int, c: float) -> float:  # ciclos manuais (clique)
	if f == ASM:
		var n := 0.0
		while n < c and install_one() != "": n += 1.0
		return n
	var d = F[f]
	for a in d.in: c = minf(c, belt[IX[a[0]]] / a[1])
	if c <= 1e-9: return 0.0
	for a in d.in: belt[IX[a[0]]] -= c * a[1]
	for a in d.out: emit(IX[a[0]], c * a[1])
	return c


# a peça ainda é necessária para terminar o foguete? (a própria peça ou algo que a usa)
func part_needed(id: String) -> bool:
	if REQ.has(id) and inst[id] < REQ[id] - 1e-6: return true
	for f in NF:
		for a in F[f].in:
			if a[0] == id:
				for o in F[f].out:
					if REQ.has(o[0]) and part_needed(o[0]): return true
	return false


# fábrica de peça do foguete que já cumpriu sua parte fica em espera (não gasta material à toa)
func factory_idle(f: int) -> bool:
	if f == ASM or lv[ASM] < 1 or lv[f] < 1 or F[f].out.is_empty(): return false
	for o in F[f].out:
		if not REQ.has(o[0]) or part_needed(o[0]): return false
	return true


func missing_parts() -> Array:  # peças do foguete que ainda faltam e não estão na esteira
	var out := []
	for k in REQ:
		if inst[k] < REQ[k] - 1e-6 and belt[IX[k]] < 0.05: out.append(k)
	return out


func step(dt: float) -> void:
	if not (dt > 0.0): return
	play += dt
	gain_step = 0.0
	_energy_step(dt)
	_events_step(dt)
	_market_step(dt)
	_contracts_step(dt)
	_robots_step(dt)
	var n_items := ITEMS.size()
	var prod_now: Array = []
	var cons_now: Array = []
	var dem: Array = []
	for i in n_items:
		prod_now.append(0.0); cons_now.append(0.0); dem.append(0.0)
	# desejo de cada fábrica neste passo (ciclos)
	var want: Array = []
	for f in NF:
		want.append(maxf(0.0, rate_of(f) * dt * fmul(f)) if (lv[f] >= 1 and f != ASM and f != USINA and not factory_idle(f)) else 0.0)
		for a in F[f].in: dem[IX[a[0]]] += want[f] * a[1]
	# a montagem pede as peças que faltam, repartidas conforme o que falta de cada uma
	var asm_dem := {}
	if lv[ASM] >= 1:
		var total_left := 0.0
		for k in REQ: total_left += maxf(0.0, REQ[k] - inst[k])
		if total_left > 1e-6:
			var w := rate_of(ASM) * dt * fmul(ASM) * (2.0 if has_r(6) else 1.0)
			for k in REQ:
				var left: float = maxf(0.0, REQ[k] - inst[k])
				var d: float = minf(left, w * left / total_left)
				asm_dem[k] = d
				dem[IX[k]] += d
	var sc: Array = []
	for i in n_items:
		sc.append(belt[i] / dem[i] if dem[i] > belt[i] else 1.0)
	for f in NF:
		if lv[f] < 1:
			run[f] = 0.0; fac_eff[f] = 1.0; fac_lim[f] = ""; continue
		if f == USINA:
			run[f] = 0.4; fac_eff[f] = power_ratio; fac_lim[f] = ""; continue
		var did := 0.0
		var eff := 1.0
		var lim := ""
		if factory_idle(f):
			run[f] = 0.0; fac_eff[f] = 1.0; fac_lim[f] = "peça completa · em espera"; continue
		if off[f]:
			run[f] = 0.0; fac_eff[f] = 1.0; fac_lim[f] = "pausada"; continue
		if is_broken(f):
			run[f] = 0.0; fac_eff[f] = 0.0; fac_lim[f] = "quebrada"; continue
		if f == ASM:
			var wanted := 0.0
			var names := []
			for k in asm_dem:
				var take: float = asm_dem[k] * sc[IX[k]]
				wanted += asm_dem[k]
				if take > 0.0:
					belt[IX[k]] = maxf(0.0, belt[IX[k]] - take)
					inst[k] = minf(float(REQ[k]), inst[k] + take)
					cons_now[IX[k]] += take
					did += take
				if sc[IX[k]] < 0.98: names.append(ITEMS[IX[k]].n)
			if wanted > 0.0:
				eff = did / wanted
				lim = ", ".join(names) if eff < 0.98 else ""
		else:
			var s := 1.0
			var worst := -1
			for a in F[f].in:
				if sc[IX[a[0]]] < s:
					s = sc[IX[a[0]]]; worst = IX[a[0]]
			did = want[f] * s
			eff = s
			if s < 0.98 and worst >= 0: lim = ITEMS[worst].n
			if did > 1e-12:
				for a in F[f].in:
					belt[IX[a[0]]] = maxf(0.0, belt[IX[a[0]]] - did * a[1])
					cons_now[IX[a[0]]] += did * a[1]
				for a in F[f].out:
					emit(IX[a[0]], did * a[1])
					prod_now[IX[a[0]]] += did * a[1]
			else:
				did = 0.0
		run[f] = 0.4 if did > 1e-9 else maxf(0.0, run[f] - dt)
		var k2: float = minf(1.0, dt / 1.0)
		fac_eff[f] += (eff - fac_eff[f]) * k2
		fac_lim[f] = lim
	var a2: float = minf(1.0, dt / 1.5)
	for i in n_items:
		prod_r[i] += (prod_now[i] / dt - prod_r[i]) * a2
		cons_r[i] += (cons_now[i] / dt - cons_r[i]) * a2
		dem_r[i] += (dem[i] / dt - dem_r[i]) * a2
		sc_r[i] += ((sc[i] if dem[i] > 0.0 else 1.0) - sc_r[i]) * a2
	money_rate += (gain_step / dt - money_rate) * minf(1.0, dt / 20.0)
	if launch >= 0.0:
		launch += dt
		if launch > 12.0 and not won:
			won = true
			sfx("win")
			show_end()


# item em falta (faltando para quem consome): o mais "a montante" da cadeia
func item_short(i: int) -> bool:  # consumo pedido > produção E a esteira não tem estoque para cobrir
	return dem_r[i] > 0.05 and prod_r[i] < dem_r[i] * 0.97 and sc_r[i] < 0.98


func item_surplus(i: int) -> bool:  # esteira cheia: quem produz está gerando mais do que se consome
	return has_consumer(i) and belt[i] >= belt_cap(i) * 0.95 and not item_short(i)


func bottleneck() -> int:
	for i in ITEMS.size():
		if item_short(i): return i
	return -1


func clock() -> String:  # relógio do jogo: o dia começa às 06:00
	var h: float = tod()
	return "%02d:%02d" % [int(h), int((h - floor(h)) * 60.0)]


func day() -> int:
	return int(play / DAY_SECS) + 1


func launch_ready() -> bool:  # foguete completo e ainda no chão: o jogador lança pelo botão da base
	return lv[ASM] >= 1 and launch < 0.0 and rocket_done()


func start_launch() -> void:
	if launch_ready():
		launch = 0.0
		sfx("stage")


func sell(i: int) -> float:
	var v: float = st[i] * price(i)
	if v > 0.0:
		gain(v); st[i] = 0.0
		sfx("sell")
	return v


func buy_level(f: int, one := false) -> void:
	if not is_unlocked(f): return
	var want := 1 if one else (buy_amt if buy_amt > 0 else 100000)
	var n := 0
	while n < want and money >= fcost(f):
		money -= fcost(f); lv[f] += 1; n += 1
	if n > 0:
		sfx("buy"); save_game()


func buy_cost_text(f: int) -> String:  # custo do lote atual (o que o botão vai gastar)
	if buy_amt == 1: return "$" + fmt(fcost(f))
	var tot := 0.0
	var l: int = lv[f]
	var n := 0
	var lim := buy_amt if buy_amt > 0 else 1000
	while n < lim:
		var c: float = ceilf(F[f].base * (1.0 if f == 0 else COST_K) * pow(GROW, l))
		if buy_amt == 0 and tot + c > money: break
		tot += c; l += 1; n += 1
	if n == 0: return "$" + fmt(fcost(f))
	return "%d níveis $%s" % [n, fmt(tot)]


func buy_research(i: int) -> void:
	if i in research or science < RESEARCH[i].cost: return
	science -= RESEARCH[i].cost
	research.append(i)
	sfx("stage"); save_game()
	toast("Pesquisa concluída: %s" % RESEARCH[i].n)


# contratos: um cliente pede N unidades do estoque dentro do prazo
func contract_reward() -> float:
	var it: int = contract.i
	return contract.n * ITEMS[it].p * 1.5 * legacy_mult() * (1.5 if has_r(4) else 1.0)


func _contracts_step(dt: float) -> void:
	if offline: return
	if contract.is_empty():
		if total_levels() < 15 or lv[2] < 1: return
		next_contract -= dt
		if next_contract > 0.0: return
		var cands := []
		for i in ITEMS.size():
			var pf := producer_of(i)
			if i != 0 and ITEMS[i].p > 0.0 and pf >= 0 and lv[pf] >= 1: cands.append(i)
		if cands.is_empty(): return
		var it: int = cands[randi() % cands.size()]
		var n: int = int(clampf(prod_r[it] * 90.0, 6.0, cap_max() * 0.8))
		contract = {"i": it, "n": n, "t": 150.0}
		toast("Novo contrato: %d %s em 150 s" % [n, ITEMS[it].n])
		sfx("alert")
		return
	contract.t -= dt
	if contract.t <= 0.0:
		contracts_failed += 1
		toast("Contrato vencido: o cliente foi embora.")
		contract = {}
		next_contract = 60.0


func deliver_contract() -> void:
	if contract.is_empty(): return
	var it: int = contract.i
	if st[it] < contract.n: return
	st[it] -= contract.n
	var r := contract_reward()
	gain(r)
	contracts_done += 1
	sfx("quest")
	toast("Contrato entregue: +$%s" % fmt(r))
	contract = {}
	next_contract = randf_range(40.0, 80.0)


func buy_mod(f: int) -> void:
	if mod_ok(f) and money >= mod_cost(f):
		money -= mod_cost(f); mod[f] += 1
		sfx("stage"); save_game()
		toast("%s modernizada (+30%%)!" % F[f].n)


func toggle_off(f: int) -> void:
	off[f] = not off[f]


func robot_cost() -> float:
	return ceilf(100000.0 * pow(1.6, robots))


func buy_robot() -> void:
	if money >= robot_cost():
		money -= robot_cost(); robots += 1
		sfx("buy"); save_game()


func buy_up(i: int) -> void:
	if i in ups: return
	if money >= up_cost(i):
		money -= up_cost(i); ups.append(i)
		sfx("buy"); save_game()


# robôs: clicam sozinhos na fábrica do gargalo (ou na mina, se não há gargalo) e consertam máquinas quebradas
func _robots_step(dt: float) -> void:
	if robots <= 0: return
	robot_t += dt * robots * (0.6 if has_r(0) else 0.4)
	var n := 0
	while robot_t >= 1.0 and n < 10:
		robot_t -= 1.0; n += 1
		var bn := bottleneck()
		var f := producer_of(bn) if bn >= 0 else 0
		if f < 0 or lv[f] < 1 and f != 0: f = 0
		click_factory(f, false)
	if robot_t > 10.0: robot_t = 0.0


func click_factory(f: int, manual := true) -> String:  # devolve o texto flutuante ("" = nada)
	if manual: clicks += 1
	if is_broken(f):
		if not manual: return ""
		ev.taps -= 1
		sfx("click")
		if ev.taps <= 0:
			toast("%s consertada!" % F[f].n)
			end_event()
			return "consertada!"
		return "conserta: %d" % ev.taps
	if off[f] and f != 0: return "pausada"
	if f == 0:
		var n0 := click_cycles(0)
		emit(0, n0)
		return "+%s ferro" % fmt(n0)
	if lv[f] < 1 or (F[f].out.is_empty() and f != ASM): return ""
	var n := work(f, click_cycles(f))
	if n <= 0.0: return "sem material"
	return "+" + fmt(n if f == ASM else n * F[f].out[0][1])


func era() -> int:
	var h := -1
	for i in ASM + 1:
		if lv[i] > 0: h = i
	if h < 1: return 0
	if h <= 2: return 1
	if h <= 4: return 2
	if h <= 9: return 3
	return 4


func fmt(n: float) -> String:
	if n < 1000.0:
		return "%.1f" % n if n < 10.0 and fmod(n, 1.0) > 0.0 else str(int(n))
	if n < 1e6: return "%.1fK" % (n / 1e3)
	if n < 1e9: return "%.1fM" % (n / 1e6)
	return "%.1fB" % (n / 1e9)


func fmt_time(s: float) -> String:
	return "%d min %02d s" % [int(s) / 60, int(s) % 60]


# ---------- missões e conquistas ----------
func stat(k: String, a) -> float:
	match k:
		"made": return made[IX[a]]
		"lv": return float(lv[int(a)])
		"earned": return earned
		"clicks": return float(clicks)
		"parts": return float(parts_installed())
		"day": return float(day())
		"robots": return float(robots)
		"mods": return float(mod.reduce(func(s, v): return s + v, 0))
		"events": return float(events_done)
		"launched": return 1.0 if (won or launch >= 0.0) else 0.0
		"mk": return float(mk)
		"floors":
			var n := 0
			for f in range(1, ASM):
				if lv[f] >= 1: n += 1
			return float(n)
	return 0.0


func quest_reward(i: int) -> float:
	return maxf(float(QUESTS[i].r) * UP_K * 0.35, money_rate * 75.0)


func active_quests() -> Array:
	var out := []
	for i in QUESTS.size():
		if not (i in qdone):
			out.append(i)
			if out.size() >= 3: break
	return out


func _check_quests() -> void:
	for i in active_quests():
		var q = QUESTS[i]
		if stat(q.k, q.a) >= q.n:
			qdone.append(i)
			var r := quest_reward(i)
			money += r
			sfx("quest")
			toast("Missão cumprida: %s  (+$%s)" % [q.t, fmt(r)])
	for i in ACHS.size():
		if not (i in ach):
			var a = ACHS[i]
			if stat(a.k, a.a) >= a.n:
				ach.append(i)
				sfx("quest")
				toast("Conquista: %s — %s (+2%% nas vendas)" % [a.t, a.d])


# ---------- tutorial ----------
const TUT := [
	"Bem-vindo! Clique na mina (canto esquerdo da cena) várias vezes para extrair minério de ferro.",
	"Ótimo! Agora venda o ferro: use o botão 'Vender' na lista Estoque e esteiras (abaixo).",
	"Compre a Mina de ferro na aba Fábricas (à direita): ela passa a minerar sozinha.",
	"Agora a Fundição: ela transforma minério em barras de ferro pela esteira. Compre-a quando tiver dinheiro.",
	"Use o slider % de cada item para dividir entre esteira e estoque. O Diagnóstico aponta gargalos — e as Missões guiam o caminho. Boa sorte!",
]


func _tut_done(s: int) -> bool:
	match s:
		0: return clicks >= 6
		1: return earned >= 2.0
		2: return lv[0] >= 1
		3: return lv[1] >= 1
		4: return lv[2] >= 1 or play > 900.0
	return true


# ---------- Save ----------
func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"ver": 4, "money": money, "st": st, "belt": belt, "bp": bp, "lv": lv, "mod": mod, "off": off, "ups": ups, "inst": inst, "made": made,
			"launch": launch, "won": won, "play": play, "earned": earned, "clicks": clicks, "robots": robots, "mk": mk, "tut": tut, "qdone": qdone, "ach": ach,
			"events": events_done, "energy": energy_store, "science": science, "research": research, "cdone": contracts_done, "cfail": contracts_failed, "t": Time.get_unix_time_from_system()}))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(d) != TYPE_DICTIONARY or int(d.get("ver", 0)) != 4: return
	mk = int(d.get("mk", 1))
	rebuild_req()
	inst = {}
	for k in REQ: inst[k] = 0.0
	money = float(d.get("money", 0.0))
	for key in ["st", "belt", "bp", "made"]:
		var src: Array = d.get(key, [])
		var dst: Array = get(key)
		for i in mini(src.size(), dst.size()): dst[i] = float(src[i])
	var l: Array = d.get("lv", [])
	for i in mini(l.size(), NF): lv[i] = int(l[i])
	var md: Array = d.get("mod", [])
	for i in mini(md.size(), NF): mod[i] = int(md[i])
	var of: Array = d.get("off", [])
	for i in mini(of.size(), NF): off[i] = bool(of[i])
	ups = []
	for v in d.get("ups", []): ups.append(int(v))
	var ins: Dictionary = d.get("inst", {})
	for k in inst: inst[k] = float(ins.get(k, 0.0))
	launch = float(d.get("launch", -1.0))
	won = d.get("won", false)
	play = float(d.get("play", 0.0))
	earned = float(d.get("earned", 0.0))
	clicks = int(d.get("clicks", 0))
	robots = int(d.get("robots", 0))
	tut = int(d.get("tut", 0))
	events_done = int(d.get("events", 0))
	science = float(d.get("science", 0.0))
	contracts_done = int(d.get("cdone", 0))
	contracts_failed = int(d.get("cfail", 0))
	research = []
	for v in d.get("research", []): research.append(int(v))
	energy_store = float(d.get("energy", 0.0))
	qdone = []
	for v in d.get("qdone", []): qdone.append(int(v))
	ach = []
	for v in d.get("ach", []): ach.append(int(v))
	var away := minf(600.0, Time.get_unix_time_from_system() - float(d.get("t", 0)))  # offline: até 10 min
	if away > 10.0:
		var keep := play
		for i in int(away): step(1.0)
		play = keep


func new_game() -> void:  # recomeça do zero (mantém as conquistas)
	mk = 1
	reset_state()
	_after_reset()


func new_game_plus() -> void:  # Novo Jogo+: foguete maior, bônus permanente de vendas
	mk += 1
	reset_state()
	_after_reset()


func _after_reset() -> void:
	stage.reset_fx()
	end_panel.visible = false
	for i in ITEMS.size(): stock_rows[i].slider.value = 100
	for k in rocket_bars.keys():
		rocket_bars[k].bar.max_value = REQ.get(k, 1)
	save_game()


func show_end() -> void:
	if end_label == null: return  # ainda sem interface (progresso offline durante o carregamento)
	var tot_made := 0.0
	for i in ITEMS.size(): tot_made += made[i]
	end_title.text = "O foguete Mk %s decolou!" % ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"][clampi(mk - 1, 0, 9)]
	end_label.text = "Da mina de ferro até o espaço: você construiu uma indústria inteira.\n\nTempo de jogo: %s (%d dias)\nCliques: %d    Robôs: %d\nDinheiro ganho: $%s\nItens produzidos: %s\nPeças instaladas no foguete: %d\nConquistas: %d / %d    Missões: %d / %d\n\nNo Novo Jogo+ o foguete Mk %d é maior (+50%% de peças) e todas as vendas ganham +25%% permanente." % [
		fmt_time(play), day(), clicks, robots, fmt(earned), fmt(tot_made), parts_installed(), ach.size(), ACHS.size(), qdone.size(), QUESTS.size(), mk + 1]
	again_btn.text = "Novo Jogo+ (Foguete Mk %d)" % (mk + 1)
	end_panel.visible = true


# ---------- UI ----------
func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	var sdt := dt * speed
	var n := maxi(1, ceili(sdt / 0.1))
	if sdt > 0.0:
		for i in n: step(sdt / n)
	for t in toasts: t.a -= dt
	toasts = toasts.filter(func(t): return t.a > 0.0)
	save_t += dt
	if save_t > 5.0:
		save_t = 0.0
		save_game()
	ui_t += dt
	if ui_t > 0.1:
		ui_t = 0.0
		_check_quests()
		while tut < TUT.size() and _tut_done(tut): tut += 1
		_ambient_update()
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


func _box(parent: Control, bg := Color("1c1f29")) -> VBoxContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg; sb.border_color = Color("2c3140")
	sb.set_border_width_all(1); sb.set_corner_radius_all(8); sb.set_content_margin_all(10)
	pc.add_theme_stylebox_override("panel", sb)
	parent.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	pc.add_child(v)
	return v


func _panel(parent: Control, title: String) -> VBoxContainer:
	var v := _box(parent)
	v.add_child(_label(title.to_upper(), 12, Color("8b92a5")))
	return v


func _icon(id: String, size := 26) -> TextureRect:
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(size, size)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if icons.has(id): tr.texture = icons[id]
	return tr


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
	var title := _label("Fábrica Clicker", 20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	day_label = _label("", 18, Color("8fd3ff"))
	head.add_child(day_label)
	energy_label = _label("", 15, Color("ffe066"))
	head.add_child(energy_label)
	money_label = _label("", 24, Color("ffb547"))
	head.add_child(money_label)
	var grp := ButtonGroup.new()
	var names := ["II", "x1", "x2", "x4"]
	for i in 4:
		var sb := Button.new()
		sb.text = names[i]
		sb.toggle_mode = true
		sb.button_group = grp
		sb.button_pressed = (SPEEDS[i] == speed)
		sb.pressed.connect(func(): speed = SPEEDS[i])
		head.add_child(sb)
		speed_btns.append(sb)
	var bgrp := ButtonGroup.new()
	var bnames := ["Lote x1", "x10", "Máx"]
	var bvals := [1, 10, 0]
	for i in 3:
		var bb := Button.new()
		bb.text = bnames[i]
		bb.toggle_mode = true
		bb.button_group = bgrp
		bb.button_pressed = (bvals[i] == buy_amt)
		bb.tooltip_text = "Quantos níveis comprar por clique nas fábricas"
		bb.pressed.connect(func(): buy_amt = bvals[i])
		head.add_child(bb)
	var sell_all := Button.new()
	sell_all.text = "Vender tudo"
	sell_all.pressed.connect(func(): for i in ITEMS.size(): sell(i))
	head.add_child(sell_all)
	var mus := Button.new()
	mus.text = "Música"
	mus.tooltip_text = "Liga/desliga a música"
	mus.toggle_mode = true
	mus.button_pressed = music_on
	mus.toggled.connect(func(on: bool): music_on = on)
	head.add_child(mus)
	var mute := Button.new()
	mute.text = "Som"
	mute.toggle_mode = true
	mute.tooltip_text = "Liga/desliga todos os sons"
	mute.toggled.connect(func(on: bool):
		muted = on
		mute.text = "Mudo" if on else "Som"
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
	end_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	end_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	end_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var esb := StyleBoxFlat.new()
	esb.bg_color = Color(0.05, 0.07, 0.12, 0.98); esb.border_color = Color("5ad19a")
	esb.set_border_width_all(2); esb.set_corner_radius_all(10); esb.set_content_margin_all(18)
	end_panel.add_theme_stylebox_override("panel", esb)
	var ev_box := VBoxContainer.new()
	end_panel.add_child(ev_box)
	end_title = _label("O foguete decolou!", 28, Color("5ad19a"))
	ev_box.add_child(end_title)
	end_label = _label("", 15)
	ev_box.add_child(end_label)
	again_btn = Button.new()
	again_btn.text = "Novo Jogo+"
	again_btn.pressed.connect(new_game_plus)
	ev_box.add_child(again_btn)
	var zero := Button.new()
	zero.text = "Recomeçar do zero"
	zero.pressed.connect(new_game)
	ev_box.add_child(zero)
	add_child(end_panel)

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

	# tutorial
	var tv := _box(left, Color("1f2a3a"))
	tut_panel = tv.get_parent()
	tut_label = _label("", 14, Color("cfe6ff"))
	tut_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(tut_label)
	var skip := Button.new()
	skip.text = "Pular tutorial"
	skip.pressed.connect(func(): tut = TUT.size())
	tv.add_child(skip)
	# evento em andamento
	var evv := _box(left, Color("3a2424"))
	ev_panel = evv.get_parent()
	ev_label = _label("", 14, Color("ffd0a0"))
	ev_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	evv.add_child(ev_label)
	ev_btn = Button.new()
	ev_btn.clip_text = true
	ev_btn.pressed.connect(pay_strike)
	evv.add_child(ev_btn)

	# contrato
	var cv2 := _box(left, Color("26302a"))
	contract_panel = cv2.get_parent()
	contract_label = _label("", 14, Color("c8f0d0"))
	contract_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv2.add_child(contract_label)
	contract_btn = Button.new()
	contract_btn.clip_text = true
	contract_btn.pressed.connect(deliver_contract)
	cv2.add_child(contract_btn)

	# estoque e esteiras
	var dv := _panel(left, "Diagnóstico da fábrica")
	diag_label = _label("", 14)
	diag_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(diag_label)
	diag_btn = Button.new()
	diag_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	diag_btn.clip_text = true
	diag_btn.pressed.connect(func(): if diag_target >= 0: buy_level(diag_target, true))
	dv.add_child(diag_btn)
	var sv := _panel(left, "Estoque e esteiras")
	for i in ITEMS.size():
		var item_box := VBoxContainer.new()
		item_box.add_theme_constant_override("separation", 0)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var ic := _icon(ITEMS[i].id)
		var nm := _label(ITEMS[i].n, 13)
		nm.custom_minimum_size.x = 118
		var mkt := _label("", 12, Color("8b92a5"))
		mkt.custom_minimum_size.x = 58
		var info := _label("", 12, Color("8b92a5"))
		info.custom_minimum_size.x = 200
		var btn := Button.new()
		btn.custom_minimum_size.x = 112
		btn.pressed.connect(func(): sell(i))
		var sl := HSlider.new()
		sl.min_value = 0; sl.max_value = 100; sl.step = 5; sl.value = 100
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.custom_minimum_size.x = 60
		sl.value_changed.connect(func(v: float): bp[i] = v)
		var pct := _label("", 12, Color("8b92a5"))
		pct.custom_minimum_size.x = 40
		row.add_child(ic); row.add_child(nm); row.add_child(mkt); row.add_child(info); row.add_child(btn); row.add_child(sl); row.add_child(pct)
		var flow := _label("", 12, Color("8b92a5"))
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flow.clip_text = true
		item_box.add_child(row); item_box.add_child(flow)
		sv.add_child(item_box)
		var sep := HSeparator.new()
		sv.add_child(sep)
		stock_rows.append({"sep": sep, "row": item_box, "info": info, "btn": btn, "slider": sl, "pct": pct, "flow": flow, "mkt": mkt})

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

	# abas da direita
	var tabs := TabContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(tabs)
	var page_f := VBoxContainer.new()
	page_f.name = "Fábricas"
	page_f.add_theme_constant_override("separation", 6)
	tabs.add_child(page_f)
	page_f.add_child(_label("CLIQUE PARA MELHORAR  ·  ★ MODERNIZA (+30%)  ·  II PAUSA", 12, Color("8b92a5")))
	fac_rows.resize(NF)
	for f in ORDER:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 4)
		var out_id: String = F[f].out[0][0] if F[f].out.size() > 0 else ("ferro" if f == 0 else "")
		h.add_child(_icon(out_id, 30))
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.pressed.connect(buy_level.bind(f))
		h.add_child(b)
		var mb := Button.new()
		mb.custom_minimum_size.x = 92
		mb.pressed.connect(buy_mod.bind(f))
		mb.tooltip_text = "Modernização (níveis 5, 10 e 15): +30% de produção desta fábrica"
		h.add_child(mb)
		var ob := Button.new()
		ob.text = "II"
		ob.toggle_mode = true
		ob.tooltip_text = "Pausar esta fábrica (ela deixa de consumir material)"
		ob.toggled.connect(func(on: bool): off[f] = on)
		h.add_child(ob)
		page_f.add_child(h)
		fac_rows[f] = {"row": h, "btn": b, "mod": mb, "off": ob}
	var uv := _panel(page_f, "Melhorias")
	for i in UPS.size():
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.pressed.connect(buy_up.bind(i))
		uv.add_child(b); up_buttons.append(b)

	var page_q := VBoxContainer.new()
	page_q.name = "Missões"
	page_q.add_theme_constant_override("separation", 8)
	tabs.add_child(page_q)
	page_q.add_child(_label("MISSÕES (pagam dinheiro)", 12, Color("8b92a5")))
	for k in 3:
		var qv := _box(page_q)
		var ql := _label("", 14)
		ql.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var qb := ProgressBar.new()
		qb.show_percentage = false
		qb.custom_minimum_size.y = 10
		var qr := _label("", 12, Color("ffb547"))
		qv.add_child(ql); qv.add_child(qb); qv.add_child(qr)
		quest_rows.append({"box": qv.get_parent(), "label": ql, "bar": qb, "reward": qr})
	quest_done_label = _label("", 13, Color("8b92a5"))
	page_q.add_child(quest_done_label)

	var page_a := VBoxContainer.new()
	page_a.name = "Conquistas"
	page_a.add_theme_constant_override("separation", 4)
	tabs.add_child(page_a)
	ach_head = _label("", 13, Color("ffb547"))
	page_a.add_child(ach_head)
	for i in ACHS.size():
		var al := _label("", 14)
		al.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page_a.add_child(al)
		ach_labels.append(al)

	var page_r := VBoxContainer.new()
	page_r.name = "Pesquisa"
	page_r.add_theme_constant_override("separation", 6)
	tabs.add_child(page_r)
	science_label = _label("", 14, Color("8fd3ff"))
	science_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page_r.add_child(science_label)
	for i in RESEARCH.size():
		var rb := Button.new()
		rb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		rb.clip_text = true
		rb.pressed.connect(buy_research.bind(i))
		page_r.add_child(rb)
		research_btns.append(rb)

	var page_c := VBoxContainer.new()
	page_c.name = "Empresa"
	page_c.add_theme_constant_override("separation", 8)
	tabs.add_child(page_c)
	var rbv := _panel(page_c, "Robôs de manutenção")
	var rl := _label("Cada robô clica sozinho na fábrica do gargalo (0,4 cliques/s cada), conserta máquinas quebradas e reduz o tempo de greve.", 13, Color("8b92a5"))
	rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rbv.add_child(rl)
	robot_btn = Button.new()
	robot_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	robot_btn.clip_text = true
	robot_btn.pressed.connect(buy_robot)
	rbv.add_child(robot_btn)
	var cv := _panel(page_c, "Empresa e energia")
	co_label = _label("", 13)
	co_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(co_label)

	if won: show_end()
	for i in ITEMS.size(): stock_rows[i].slider.value = bp[i]
	for f in NF: fac_rows[f].off.button_pressed = off[f]


func rate_text(f: int) -> String:
	var d = F[f]
	if f == USINA:
		return "gera +%d de energia (mais com sol) · bateria %d" % [14 * maxi(lv[f], 1), int(energy_cap())]
	var per: float = rate_of(f) if lv[f] > 0 else float(d.rate)
	if f == ASM: return "instala %.2f peças/s" % per
	var parts_in := []
	for a in d.in: parts_in.append("%s %s" % [fmt(a[1] * per), ITEMS[IX[a[0]]].n.to_lower()])
	var parts_out := []
	for a in d.out: parts_out.append("%s %s" % [fmt(a[1] * per), ITEMS[IX[a[0]]].n.to_lower()])
	return ("%s → " % " + ".join(parts_in) if parts_in.size() > 0 else "") + " + ".join(parts_out) + " /s"


func refresh() -> void:
	money_label.text = "$ " + fmt(money) + "  "
	day_label.text = "Dia %d · %s  " % [day(), clock()]
	var ecol := Color("ffe066") if power_ratio >= 1.0 else Color("ff6b6b")
	energy_label.text = "⚡ %d/%d  " % [int(p_sup), int(p_dem)]
	energy_label.add_theme_color_override("font_color", ecol)
	# tutorial e evento
	tut_panel.visible = tut < TUT.size()
	if tut < TUT.size(): tut_label.text = "Tutorial %d/%d — %s" % [tut + 1, TUT.size(), TUT[tut]]
	ev_panel.visible = not ev.is_empty()
	if not ev.is_empty():
		ev_label.text = event_text()
		ev_btn.visible = ev_k() == "strike"
		ev_btn.text = "Pagar acordo ($%s) e encerrar a greve" % fmt(strike_cost())
		ev_btn.disabled = money < strike_cost()
	contract_panel.visible = not contract.is_empty()
	if not contract.is_empty():
		var ci: int = contract.i
		contract_label.text = "CONTRATO: entregar %d × %s do estoque em %d s  (prêmio $%s)\nNo estoque: %d" % [contract.n, ITEMS[ci].n, int(contract.t), fmt(contract_reward()), int(st[ci])]
		contract_btn.text = "Entregar contrato" if st[ci] >= contract.n else "Faltam %d no estoque (diminua o slider %% da esteira para guardar)" % int(ceil(contract.n - st[ci]))
		contract_btn.disabled = st[ci] < contract.n
	science_label.text = "Pontos de ciência: %.1f  (o Laboratório gera pontos consumindo chapas e cobre). Contratos entregues: %d" % [science, contracts_done]
	for i in RESEARCH.size():
		var done: bool = has_r(i)
		research_btns[i].text = ("✔ %s — %s" if done else "%s — %s   [%d pts]") % ([RESEARCH[i].n, RESEARCH[i].d] if done else [RESEARCH[i].n, RESEARCH[i].d, RESEARCH[i].cost])
		research_btns[i].disabled = done or science < RESEARCH[i].cost
	# diagnóstico
	var bn := bottleneck()
	diag_target = -1
	var dtxt := ""
	if power_ratio < 0.99:
		dtxt = "Energia insuficiente: a fábrica roda a %d%%. Melhore a Usina de energia (ou espere o sol voltar).\n" % int(power_ratio * 100)
		diag_target = USINA
	if bn >= 0:
		dtxt += "Gargalo: %s — as fábricas que dependem dele pedem %s/s e só recebem %s/s. Melhore quem produz esse item." % [ITEMS[bn].n, fmt(dem_r[bn]) if dem_r[bn] > 0.05 else "mais", fmt(cons_r[bn])]
		if diag_target < 0: diag_target = producer_of(bn)
		diag_label.add_theme_color_override("font_color", Color("ff8a8a"))
	elif dtxt != "":
		diag_label.add_theme_color_override("font_color", Color("ff8a8a"))
	else:
		dtxt = "Sem gargalos: a produção está fluindo."
		diag_label.add_theme_color_override("font_color", Color("5ad19a"))
	diag_label.text = dtxt.strip_edges()
	diag_btn.visible = diag_target >= 0 and is_unlocked(diag_target)
	if diag_btn.visible:
		diag_btn.text = "Melhorar %s (Nv %d → %d)  $%s" % [F[diag_target].n, lv[diag_target], lv[diag_target] + 1, fmt(fcost(diag_target))]
		diag_btn.disabled = money < fcost(diag_target)
	for i in ITEMS.size():
		var pf := producer_of(i)
		var vis: bool = ((pf >= 0 and lv[pf] >= 1) or st[i] >= 1.0) and ITEMS[i].p > 0.0
		var r = stock_rows[i]
		r.row.visible = vis
		r.sep.visible = vis
		if not vis: continue
		var hc := has_consumer(i)
		var full: bool = st[i] >= cap_max() - 0.5
		r.info.text = ("esteira %d/%d · estoque %d/%s" % [int(belt[i]), int(belt_cap(i)), int(st[i]), fmt(cap_max())] if hc else "estoque %d/%s" % [int(st[i]), fmt(cap_max())]) + (" · AUTO" if full else "")
		r.btn.text = "Vender $" + fmt(st[i] * price(i))
		r.btn.disabled = st[i] < 1.0
		var pr: float = price(i) / (ITEMS[i].p * legacy_mult())
		r.mkt.text = "%s%d%%" % ["▲" if pr > 1.03 else ("▼" if pr < 0.97 else "■"), int(round(pr * 100.0))]
		r.mkt.add_theme_color_override("font_color", Color("5ad19a") if pr > 1.03 else (Color("ff8a8a") if pr < 0.97 else Color("8b92a5")))
		r.slider.visible = hc
		r.pct.visible = hc
		r.pct.text = "%d%%" % int(bp[i])
		var flow := "▲ produz %s/s" % fmt(prod_r[i])
		var col := Color("5ad19a")
		if hc: flow += "   ▼ consome %s/s" % fmt(cons_r[i])
		if item_short(i):
			flow += "   ● GARGALO: quem consome está esperando"; col = Color("ff8a8a")
		elif item_surplus(i):
			flow += "   ● sobrando (esteira cheia)"; col = Color("ffd86b")
		r.flow.text = flow
		r.flow.add_theme_color_override("font_color", col)
	for f in NF:
		var fr = fac_rows[f]
		fr.row.visible = is_unlocked(f)
		var b: Button = fr.btn
		var lab := "Nv %d" % lv[f] if lv[f] > 0 else ("desbloquear" if f > 0 else "comprar")
		var status := ""
		if lv[f] > 0:
			if is_broken(f): status = "\n● QUEBRADA — clique na cena para consertar (%d)" % ev.taps
			elif off[f]: status = "\n● pausada"
			elif f == USINA: status = "\n● %d de %d" % [int(p_sup), int(p_dem)] + (" · bateria %d/%d" % [int(energy_store), int(energy_cap())])
			elif factory_idle(f): status = "\n● em espera: peças desta fábrica já completas"
			else: status = "\n" + ("● %d%% · falta: %s" % [int(fac_eff[f] * 100), fac_lim[f]] if fac_lim[f] != "" else "● %d%% · trabalhando" % int(fac_eff[f] * 100))
		elif not is_unlocked(f):
			status = ""
		b.text = "%s %s (%s)  %s\n%s%s" % [F[f].n, "★".repeat(mod[f]), lab, buy_cost_text(f) if lv[f] > 0 else "$" + fmt(fcost(f)), rate_text(f), status]
		b.add_theme_color_override("font_color", Color("ffb0b0") if (lv[f] > 0 and (fac_eff[f] < 0.7 or is_broken(f))) else Color("e8eaf0"))
		b.disabled = money < fcost(f)
		fr.mod.visible = lv[f] >= 1 and f != ASM
		fr.mod.text = "★ $%s" % fmt(mod_cost(f)) if mod[f] < 3 else "★★★ máx."
		fr.mod.disabled = not mod_ok(f) or money < mod_cost(f)
		fr.off.visible = lv[f] >= 1 and f != ASM and f != USINA and f != 0
	for i in UPS.size():
		var u = UPS[i]
		var own: bool = i in ups
		up_buttons[i].visible = not own
		up_buttons[i].text = "%s — %s   $%s" % [u.n, u.d, fmt(up_cost(i))]
		up_buttons[i].disabled = money < up_cost(i)
	for k in REQ:
		rocket_bars[k].label.text = "%s  %d / %d" % [ITEMS[IX[k]].n, int(inst[k] + 1e-6), REQ[k]]
		rocket_bars[k].bar.value = inst[k]
	rocket_msg.text = "Desbloqueie a Montagem do foguete para instalar as peças." if lv[ASM] < 1 else (("Foguete em lançamento!" if launch >= 0.0 else ("Foguete Mk %d pronto! Clique em LANÇAR FOGUETE na base para decolar." % mk if rocket_done() else "A montagem instala as peças que chegarem pela esteira.")))
	era_label.text = "Mina em funcionamento" if (lv[0] >= 1 and era() == 0) else ERAS[era()]
	# missões
	var act := active_quests()
	for k in 3:
		var qr = quest_rows[k]
		qr.box.visible = k < act.size()
		if k >= act.size(): continue
		var q = QUESTS[act[k]]
		var cur := minf(stat(q.k, q.a), float(q.n))
		qr.label.text = "%s   (%s / %s)" % [q.t, fmt(cur), fmt(float(q.n))]
		qr.bar.max_value = q.n
		qr.bar.value = cur
		qr.reward.text = "Recompensa: $%s" % fmt(quest_reward(act[k]))
	quest_done_label.text = "Missões concluídas: %d / %d" % [qdone.size(), QUESTS.size()]
	ach_head.text = "Conquistas: %d / %d  ·  bônus permanente de vendas: +%d%%" % [ach.size(), ACHS.size(), ach.size() * 2]
	for i in ACHS.size():
		var has: bool = i in ach
		ach_labels[i].text = ("✔ %s — %s" if has else "○ %s — %s") % [ACHS[i].t, ACHS[i].d]
		ach_labels[i].add_theme_color_override("font_color", Color("ffd86b") if has else Color("6b7285"))
	robot_btn.text = "Contratar robô (você tem %d) — $%s" % [robots, fmt(robot_cost())]
	robot_btn.disabled = money < robot_cost()
	var tot_made := 0.0
	for i in ITEMS.size(): tot_made += made[i]
	co_label.text = "Foguete Mk %d · bônus de vendas: x%.2f (Novo Jogo+ e conquistas)\nRenda média: $%s/s\nEnergia: geração %d · consumo %d · bateria %d/%d\nTempo de jogo: %s\nCliques: %d · itens produzidos: %s · dinheiro ganho: $%s" % [
		mk, legacy_mult(), fmt(money_rate), int(p_sup), int(p_dem), int(energy_store), int(energy_cap()), fmt_time(play), clicks, fmt(tot_made), fmt(earned)]
