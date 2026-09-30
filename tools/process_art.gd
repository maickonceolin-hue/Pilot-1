extends SceneTree
## Gera os sprites do jogo a partir das imagens originais (godot/art/src_*.webp).
## Uso (na pasta godot/):  godot --headless --script res://../tools/process_art.gd   (ou copie para godot/ e rode)
## - art/fundo.png : paisagem com a mina, SEM o céu (o céu é desenhado pelo jogo, com ciclo dia/noite)
## - art/broca1..4.png : as 4 brocas (vista lateral, viradas para a direita), sem fundo e sem trilhos

func _init() -> void:
	_fundo()
	_brocas()
	_itens()
	_foguete()
	quit()


func _fundo() -> void:
	var im := Image.load_from_file("res://art/src_fundo.webp")
	im.convert(Image.FORMAT_RGBA8)
	var w := im.get_width()
	var h := im.get_height()
	for y in h:
		for x in w:
			var c := im.get_pixel(x, y)
			var r := c.r * 255.0
			var g := c.g * 255.0
			var b := c.b * 255.0
			var sky := false
			if y < 420:
				if b - r > 35.0 and b >= g: sky = true                          # azul do céu
				elif y < 360 and x > 400 and r > 170 and g > 170 and b > 170: sky = true  # nuvens
				elif x > 1700 and y < 170: sky = true                           # sol
			if sky: im.set_pixel(x, y, Color(0, 0, 0, 0))
	im.save_png("res://art/fundo.png")
	print("fundo ok ", w, "x", h)


func _brocas() -> void:
	var sheet := Image.load_from_file("res://art/src_brocas.webp")
	sheet.convert(Image.FORMAT_RGBA8)
	# [origem x, origem y, largura, altura, y do topo dos trilhos dentro do recorte]
	var cfg := [[20, 15, 400, 150, 116], [20, 180, 420, 150, 118], [20, 340, 420, 150, 120], [20, 500, 420, 140, 122]]
	for i in 4:
		var c = cfg[i]
		var im := sheet.get_region(Rect2i(c[0], c[1], c[2], c[3]))
		var w := im.get_width()
		var h: int = c[4]
		# fundo azul-marinho: remove por inundação a partir das bordas
		var seen := PackedByteArray()
		seen.resize(w * h)
		var stack: Array = []
		for x in w:
			stack.append(Vector2i(x, 0))
		for y in h:
			stack.append(Vector2i(0, y)); stack.append(Vector2i(w - 1, y))
		while not stack.is_empty():
			var p: Vector2i = stack.pop_back()
			if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h: continue
			if seen[p.y * w + p.x] == 1: continue
			var col := im.get_pixelv(p)
			var d: float = (absf(col.r * 255 - 8) + absf(col.g * 255 - 16) + absf(col.b * 255 - 28))
			if d > 34.0: continue
			seen[p.y * w + p.x] = 1
			im.set_pixelv(p, Color(0, 0, 0, 0))
			stack.append(p + Vector2i(1, 0)); stack.append(p + Vector2i(-1, 0)); stack.append(p + Vector2i(0, 1)); stack.append(p + Vector2i(0, -1))
		# título no canto superior esquerdo
		for y in 26:
			for x in 150: im.set_pixel(x, y, Color(0, 0, 0, 0))
		# corta os trilhos e apara as bordas vazias
		var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
		out.blit_rect(im, Rect2i(0, 0, w, h), Vector2i(0, 0))
		var used := out.get_used_rect()
		out = out.get_region(used)
		out.save_png("res://art/broca%d.png" % (i + 1))
		print("broca", i + 1, " ", out.get_size())


# itens que andam nas esteiras: imagens com "fundo transparente" falso (xadrez + marca d'água) -> alfa de verdade
func _itens() -> void:
	for id in ["barra", "chapa", "parafuso", "engrenagem", "tanque", "casco", "motor", "avionica", "aleta", "escudo", "cabine"]:
		var im := Image.load_from_file("res://art/src_item_%s.webp" % id)
		im.convert(Image.FORMAT_RGBA8)
		var w := im.get_width()
		var h := im.get_height()
		var seen := PackedByteArray()
		seen.resize(w * h)
		var stack: Array = []
		for x in w:
			stack.append(Vector2i(x, 0)); stack.append(Vector2i(x, h - 1))
		for y in h:
			stack.append(Vector2i(0, y)); stack.append(Vector2i(w - 1, y))
		while not stack.is_empty():
			var p: Vector2i = stack.pop_back()
			if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h: continue
			var k := p.y * w + p.x
			if seen[k] == 1: continue
			var c := im.get_pixelv(p)
			var r := c.r * 255.0
			var g := c.g * 255.0
			var b := c.b * 255.0
			var mx := maxf(r, maxf(g, b))
			var mn := minf(r, minf(g, b))
			var bright := (r + g + b) / 3.0
			var is_bg := bright > 205.0 and mx - mn < 50.0                       # xadrez claro / branco
			var is_shadow := bright > 120.0 and bright <= 205.0 and mx - mn < 70.0 and b >= r - 5.0 and mx < 235.0  # sombra lavanda
			if not (is_bg or is_shadow): continue
			seen[k] = 1
			im.set_pixelv(p, Color(0, 0, 0, 0))
			stack.append(p + Vector2i(1, 0)); stack.append(p + Vector2i(-1, 0)); stack.append(p + Vector2i(0, 1)); stack.append(p + Vector2i(0, -1))
		var used := im.get_used_rect()
		var out := im.get_region(used)
		var m := maxi(out.get_width(), out.get_height())
		var s := 96.0 / m
		out.resize(int(out.get_width() * s), int(out.get_height() * s), Image.INTERPOLATE_LANCZOS)
		out.save_png("res://art/item_%s.png" % id)
		print("item ", id, " ", out.get_size())


func _foguete() -> void:  # sprite do foguete pronto (recorta a marca d'água e o fundo xadrez)
	var im := Image.load_from_file("res://art/src_item_foguete.webp")
	im.convert(Image.FORMAT_RGBA8)
	im = im.get_region(Rect2i(380, 130, 1200, 1660))
	var w := im.get_width()
	var h := im.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack: Array = []
	for x in w:
		stack.append(Vector2i(x, 0)); stack.append(Vector2i(x, h - 1))
	for y in h:
		stack.append(Vector2i(0, y)); stack.append(Vector2i(w - 1, y))
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h: continue
		var k := p.y * w + p.x
		if seen[k] == 1: continue
		var c := im.get_pixelv(p)
		var mx := maxf(c.r, maxf(c.g, c.b)) * 255.0
		var mn := minf(c.r, minf(c.g, c.b)) * 255.0
		if not ((c.r + c.g + c.b) / 3.0 * 255.0 > 200.0 and mx - mn < 50.0): continue
		seen[k] = 1
		im.set_pixelv(p, Color(0, 0, 0, 0))
		stack.append(p + Vector2i(1, 0)); stack.append(p + Vector2i(-1, 0)); stack.append(p + Vector2i(0, 1)); stack.append(p + Vector2i(0, -1))
	var out := im.get_region(im.get_used_rect())
	var s := 320.0 / out.get_height()
	out.resize(int(out.get_width() * s), 320, Image.INTERPOLATE_NEAREST)
	out.save_png("res://art/foguete.png")
	print("foguete ", out.get_size())
