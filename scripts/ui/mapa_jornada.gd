extends Control
# ---------------------------------------------------------------------------
# MAPA DA JORNADA: o mapa de cima, estilo "overworld", que aparece ENTRE as
# fases (e pelo botão Mapa da tela de título). Inspirado no mapa do Super
# Mario World e na arte "Mapa da Lógica de Programação" da Larissa.
#
#   - Fundo de grama com trilha de terra ligando as 6 paradas, laguinhos e
#     arvorezinhas (arte gerada por scripts/ferramentas/gerar_mapa_jornada.py).
#   - Cada parada tem um desenho: Vila das Variáveis, Trilha até o Lago,
#     Lago Loop, Templo dos Laços, Nave dos Arrays e o Castelo do Algoritmo
#     no alto.
#   - Fase concluída = estrelinha dourada. A próxima = brilhando. As
#     seguintes = apagadas, com cadeado.
#   - Depois de concluir uma fase, a Lex anda pela trilha até a próxima e
#     aparece "Nova fase desbloqueada: ...!".
#   - Controles: clique/toque numa parada para escolher; setas ou A/D
#     passeiam pelas fases liberadas; Enter/Espaço joga; Esc volta ao menu.
#
# O progresso fica em user://configuracoes.cfg (ProgressoJornada).
# ---------------------------------------------------------------------------

const CENA_PRINCIPAL := "res://cenas/mundo/principal.tscn"
const PASTA := "res://assets/sprites/mapa/"
const FONTE_TITULO := "res://assets/fontes/PressStart2P-Regular.ttf"
const FONTE_TEXTO := "res://assets/fontes/PixelOperator.ttf"

# Posição (na tela 1280x720) onde cada parada pisa. Igual ao gerador da arte.
const PARADAS := [Vector2(170, 505), Vector2(385, 405), Vector2(575, 490),
	Vector2(760, 370), Vector2(930, 455), Vector2(1012, 352), Vector2(1092, 232)]

const NOMES := ["Vila das Variáveis", "Trilha até o Lago", "Lago Loop",
	"Templo dos Laços", "Nave dos Arrays", "Fase dos Ares", "Castelo do Algoritmo"]
const MARCOS := ["vila", "trilha", "lago", "lacos", "nave", "ares", "castelo"]
const CONCEITOS := ["Variáveis e tipos de dados (int, String, float, bool)",
	"Sequência de passos e return;",
	"Condicionais: if / else",
	"Laços de repetição: for e while",
	"Arrays e matrizes: bugs[linha][coluna]",
	"POO: classe, encapsulamento, herança e polimorfismo",
	"Algoritmo: juntando tudo"]

var selecionada: int = 0
var animando: bool = false
var _tempo: float = 0.0
var _saindo: bool = false

var _marcos: Array[TextureRect] = []
var _selos: Array[TextureRect] = []
var _placas: Array[PanelContainer] = []
var _rotulos_placa: Array[Label] = []
var _brilho: Panel
var _aneis: Node2D
var _lex: TextureRect
var _lex_quadros: Array[Texture2D] = []
var _banner: PanelContainer
var _rotulo_banner: Label
var _cartao_nome: Label
var _cartao_conceito: Label
var _cartao_estado: Label
var _botao_jogar: Button
var _botao_menu: Button
var _fonte_titulo: Font
var _fonte_texto: Font


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fonte_titulo = load(FONTE_TITULO)
	_fonte_texto = load(FONTE_TEXTO)
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_montar()
	var de := ProgressoJornada.avanco_de
	ProgressoJornada.avanco_de = -1
	selecionada = ProgressoJornada.fase_da_vez()
	if de >= 0:
		selecionada = clampi(de, 0, PARADAS.size() - 1)
	_atualizar()
	_lex.position = _pos_lex(selecionada)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)
	if de >= 0 and de + 1 < PARADAS.size():
		_andar_ate_proxima(de)
	elif de >= 0:
		_comemorar("Você concluiu a jornada! Todas as fases estão liberadas.")


# ---------------------------------------------------------------- montagem

# Tudo é montado num "palco" de 1280x720 que é reduzido e centralizado
# quando a tela tem outro formato (celular em pé, por exemplo).
var palco: Control

func _encaixar_palco() -> void:
	var escala := minf(size.x / 1280.0, size.y / 720.0)
	palco.scale = Vector2(escala, escala)
	palco.position = (size - Vector2(1280.0, 720.0) * escala) / 2.0


func _montar() -> void:
	var fundo_fora := ColorRect.new()
	fundo_fora.color = Color(0.30, 0.58, 0.22)
	fundo_fora.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo_fora.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo_fora)
	palco = Control.new()
	palco.name = "Palco"
	palco.size = Vector2(1280, 720)
	palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(palco)
	resized.connect(_encaixar_palco)
	_encaixar_palco()
	var fundo := TextureRect.new()
	fundo.name = "Fundo"
	fundo.texture = load(PASTA + "fundo.png")
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_SCALE
	fundo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	palco.add_child(fundo)

	# Anéis de luz: um pulsando na fase da vez e outro na parada escolhida.
	_aneis = Node2D.new()
	_aneis.name = "Aneis"
	_aneis.draw.connect(_desenhar_aneis)
	palco.add_child(_aneis)

	# Anel de seleção (atrás do desenho da parada escolhida).
	_brilho = Panel.new()
	_brilho.visible = false
	_brilho.name = "Brilho"
	_brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brilho.size = Vector2(150, 64)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(1.0, 0.95, 0.55, 0.28)
	estilo.border_color = Color(1.0, 0.86, 0.25, 1.0)
	estilo.set_border_width_all(4)
	estilo.set_corner_radius_all(32)
	_brilho.add_theme_stylebox_override("panel", estilo)
	palco.add_child(_brilho)

	for i in PARADAS.size():
		var marco := TextureRect.new()
		marco.name = "Marco_" + MARCOS[i]
		marco.texture = load(PASTA + "marco_" + MARCOS[i] + ".png")
		marco.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		marco.mouse_filter = Control.MOUSE_FILTER_STOP
		marco.gui_input.connect(_ao_tocar_parada.bind(i))
		palco.add_child(marco)
		marco.position = PARADAS[i] - Vector2(marco.texture.get_width() / 2.0, marco.texture.get_height() - 14.0)
		marco.size = marco.texture.get_size()
		marco.pivot_offset = marco.size / 2.0
		_marcos.append(marco)

	# Lex (marcador que anda pela trilha).
	_lex = TextureRect.new()
	_lex.name = "Lex"
	for q in ["andar_frente_0", "andar_frente_1", "andar_frente_2", "andar_frente_3"]:
		_lex_quadros.append(load("res://assets/sprites/personagem/%s.png" % q))
	_lex.texture = load("res://assets/sprites/personagem/frente.png")
	_lex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_lex.size = Vector2(44, 84)
	_lex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	palco.add_child(_lex)

	for i in PARADAS.size():
		var selo := TextureRect.new()
		selo.name = "Selo_" + MARCOS[i]
		selo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		palco.add_child(selo)
		_selos.append(selo)

	for i in PARADAS.size():
		_criar_placa(i)

	_criar_titulo()
	_criar_cartao()
	_criar_banner()


func _estilo_pergaminho(borda: Color, fundo: Color = Color(0.96, 0.87, 0.64, 0.97)) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = fundo
	e.border_color = borda
	e.set_border_width_all(4)
	e.set_corner_radius_all(6)
	e.shadow_color = Color(0, 0, 0, 0.28)
	e.shadow_size = 4
	e.shadow_offset = Vector2(0, 3)
	return e


func _criar_placa(i: int) -> void:
	var placa := PanelContainer.new()
	placa.name = "Placa_" + MARCOS[i]
	placa.add_theme_stylebox_override("panel", _estilo_pergaminho(Color(0.45, 0.30, 0.14)))
	placa.mouse_filter = Control.MOUSE_FILTER_STOP
	placa.gui_input.connect(_ao_tocar_parada.bind(i))
	var rotulo := Label.new()
	rotulo.text = NOMES[i]
	rotulo.add_theme_font_override("font", _fonte_texto)
	rotulo.add_theme_font_size_override("font_size", 24)
	rotulo.add_theme_color_override("font_color", Color(0.25, 0.15, 0.07))
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa.add_child(rotulo)
	palco.add_child(placa)
	placa.reset_size()
	_placas.append(placa)
	_rotulos_placa.append(rotulo)
	_posicionar_placa(i)


func _posicionar_placa(i: int) -> void:
	var placa := _placas[i]
	var tam := placa.get_combined_minimum_size()
	placa.size = tam
	var p: Vector2 = PARADAS[i]
	var pos := Vector2.ZERO
	match i:
		0: pos = Vector2(p.x - tam.x / 2.0, p.y + 22.0)
		1: pos = Vector2(p.x - tam.x / 2.0, p.y - 150.0 - tam.y + 8.0)
		2: pos = Vector2(p.x - tam.x / 2.0, p.y + 22.0)
		3: pos = Vector2(p.x - tam.x / 2.0, p.y - 136.0 - tam.y + 4.0)
		4: pos = Vector2(p.x - tam.x / 2.0, p.y + 22.0)
		5: pos = Vector2(p.x - tam.x / 2.0 + 30.0, p.y + 26.0)   # Fase dos Ares: embaixo da ilha
		_: pos = Vector2(p.x - tam.x - 118.0, p.y - 120.0)
	pos.x = clampf(pos.x, 8.0, 1280.0 - tam.x - 8.0)
	placa.position = pos


func _criar_titulo() -> void:
	var faixa := PanelContainer.new()
	faixa.name = "FaixaTitulo"
	faixa.add_theme_stylebox_override("panel", _estilo_pergaminho(Color(0.55, 0.38, 0.16), Color(0.93, 0.80, 0.52, 0.98)))
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rotulo := Label.new()
	rotulo.name = "Titulo"
	rotulo.text = "MAPA DA LÓGICA DE PROGRAMAÇÃO"
	rotulo.add_theme_font_override("font", _fonte_titulo)
	rotulo.add_theme_font_size_override("font_size", 26)
	rotulo.add_theme_color_override("font_color", Color(0.42, 0.25, 0.08))
	rotulo.add_theme_color_override("font_outline_color", Color(1.0, 0.95, 0.78))
	rotulo.add_theme_constant_override("outline_size", 6)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	faixa.add_child(rotulo)
	palco.add_child(faixa)
	var tam := faixa.get_combined_minimum_size()
	tam.x += 40
	faixa.size = tam
	faixa.position = Vector2((1280.0 - tam.x) / 2.0, 14.0)


func _criar_cartao() -> void:
	var cartao := PanelContainer.new()
	cartao.name = "Cartao"
	cartao.add_theme_stylebox_override("panel", _estilo_pergaminho(Color(0.45, 0.30, 0.14), Color(0.98, 0.91, 0.72, 0.98)))
	cartao.position = Vector2(40, 596)
	cartao.size = Vector2(1200, 112)
	palco.add_child(cartao)
	var margem := MarginContainer.new()
	for lado in ["left", "right"]:
		margem.add_theme_constant_override("margin_" + lado, 22)
	for lado in ["top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 10)
	cartao.add_child(margem)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 18)
	margem.add_child(linha)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_child(textos)
	_cartao_nome = Label.new()
	_cartao_nome.name = "NomeFase"
	_cartao_nome.add_theme_font_override("font", _fonte_titulo)
	_cartao_nome.add_theme_font_size_override("font_size", 20)
	_cartao_nome.add_theme_color_override("font_color", Color(0.36, 0.20, 0.06))
	textos.add_child(_cartao_nome)
	_cartao_conceito = Label.new()
	_cartao_conceito.name = "Conceito"
	_cartao_conceito.add_theme_font_override("font", _fonte_texto)
	_cartao_conceito.add_theme_font_size_override("font_size", 26)
	_cartao_conceito.add_theme_color_override("font_color", Color(0.12, 0.36, 0.52))
	textos.add_child(_cartao_conceito)
	_cartao_estado = Label.new()
	_cartao_estado.name = "Estado"
	_cartao_estado.add_theme_font_override("font", _fonte_texto)
	_cartao_estado.add_theme_font_size_override("font_size", 22)
	_cartao_estado.add_theme_color_override("font_color", Color(0.35, 0.25, 0.15))
	textos.add_child(_cartao_estado)

	_botao_menu = _botao("Voltar ao Menu", Color(0.36, 0.30, 0.42))
	_botao_menu.name = "BotaoMenu"
	_botao_menu.pressed.connect(voltar_ao_menu)
	linha.add_child(_botao_menu)
	_botao_jogar = _botao("Jogar Fase", Color(0.86, 0.46, 0.10))
	_botao_jogar.name = "BotaoJogarFase"
	_botao_jogar.pressed.connect(jogar_selecionada)
	linha.add_child(_botao_jogar)


func _botao(texto: String, cor: Color) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(230, 76)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_override("font", _fonte_titulo)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 0.8))
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 0.8))
	b.add_theme_color_override("font_disabled_color", Color(0.85, 0.85, 0.85))
	for estado in ["normal", "hover", "pressed", "disabled"]:
		var e := StyleBoxFlat.new()
		e.bg_color = cor
		if estado == "hover":
			e.bg_color = cor.lightened(0.12)
		elif estado == "pressed":
			e.bg_color = cor.darkened(0.15)
		elif estado == "disabled":
			e.bg_color = Color(0.45, 0.45, 0.48)
		e.border_color = Color(0.18, 0.10, 0.08)
		e.set_border_width_all(4)
		e.set_corner_radius_all(8)
		b.add_theme_stylebox_override(estado, e)
	return b


func _criar_banner() -> void:
	_banner = PanelContainer.new()
	_banner.name = "Banner"
	_banner.visible = false
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var e := StyleBoxFlat.new()
	e.bg_color = Color(0.20, 0.12, 0.24, 0.95)
	e.border_color = Color(1.0, 0.84, 0.30)
	e.set_border_width_all(4)
	e.set_corner_radius_all(8)
	_banner.add_theme_stylebox_override("panel", e)
	_rotulo_banner = Label.new()
	_rotulo_banner.add_theme_font_override("font", _fonte_titulo)
	_rotulo_banner.add_theme_font_size_override("font_size", 18)
	_rotulo_banner.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	_rotulo_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var m := MarginContainer.new()
	for lado in ["left", "right"]:
		m.add_theme_constant_override("margin_" + lado, 26)
	for lado in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + lado, 14)
	m.add_child(_rotulo_banner)
	_banner.add_child(m)
	palco.add_child(_banner)


# ---------------------------------------------------------------- estado

func estado_da_fase(i: int) -> String:
	if ProgressoJornada.esta_concluida(i):
		return "concluida"
	if ProgressoJornada.esta_desbloqueada(i):
		return "liberada"
	return "trancada"


func _atualizar() -> void:
	var vez := ProgressoJornada.fase_da_vez()
	for i in PARADAS.size():
		var estado := estado_da_fase(i)
		var marco := _marcos[i]
		var selo := _selos[i]
		match estado:
			"concluida":
				marco.modulate = Color(1, 1, 1)
				selo.texture = load(PASTA + "estrela.png")
			"liberada":
				marco.modulate = Color(1, 1, 1)
				selo.texture = null
			_:
				marco.modulate = Color(0.45, 0.45, 0.5, 0.9)
				selo.texture = load(PASTA + "cadeado.png")
		if selo.texture:
			selo.size = selo.texture.get_size()
			selo.position = PARADAS[i] + Vector2(marco.size.x / 2.0 - 22.0, -marco.size.y + 4.0)
			if i == 5:
				selo.position = PARADAS[i] + Vector2(marco.size.x / 2.0 - 30.0, -marco.size.y + 30.0)
		_placas[i].modulate = Color(1, 1, 1) if estado != "trancada" else Color(0.7, 0.7, 0.72)
		_rotulos_placa[i].text = NOMES[i]
	_brilho.position = PARADAS[selecionada] - Vector2(_brilho.size.x / 2.0, _brilho.size.y / 2.0 + 4.0)
	_cartao_nome.text = "%d. %s" % [selecionada + 1, NOMES[selecionada]]
	_cartao_conceito.text = "Conceito: " + CONCEITOS[selecionada]
	var estado_sel := estado_da_fase(selecionada)
	match estado_sel:
		"concluida":
			_cartao_estado.text = "Fase concluída! Você pode jogar de novo."
		"liberada":
			_cartao_estado.text = "Próxima parada da jornada!" if selecionada == vez else "Fase liberada."
		_:
			_cartao_estado.text = "Trancada: conclua a fase anterior para liberar."
	_botao_jogar.disabled = estado_sel == "trancada" or animando
	_botao_jogar.text = "Jogar de novo" if estado_sel == "concluida" else "Jogar Fase"


func _process(delta: float) -> void:
	_tempo += delta
	var pulso := 0.5 + 0.5 * sin(_tempo * 4.0)
	_brilho.modulate.a = 0.55 + 0.45 * pulso
	var vez := ProgressoJornada.fase_da_vez()
	if not ProgressoJornada.esta_concluida(vez) and not animando:
		var m := _marcos[vez]
		var s := 1.0 + 0.05 * pulso
		m.scale = Vector2(s, s)
	_aneis.queue_redraw()
	if animando:
		var q := int(_tempo * 8.0) % _lex_quadros.size()
		_lex.texture = _lex_quadros[q]
		_lex.position.y = _lex_base_y + absf(sin(_tempo * 10.0)) * -4.0


var _lex_base_y: float = 0.0

func _pos_lex(i: int) -> Vector2:
	# Em pé na frente da parada, um pouco à direita, sem tampar o desenho.
	return PARADAS[i] + Vector2(34.0, -_lex.size.y + 16.0)


# ---------------------------------------------------------------- animação

func _curva() -> Curve2D:
	var c := Curve2D.new()
	var pts: Array[Vector2] = [Vector2(-20, 560), Vector2(80, 530)]
	for p in PARADAS:
		pts.append(p)
	pts.append(Vector2(1130, 215))
	for i in pts.size():
		var ant: Vector2 = pts[maxi(i - 1, 0)]
		var prox: Vector2 = pts[mini(i + 1, pts.size() - 1)]
		var tang := (prox - ant) * 0.25
		c.add_point(pts[i], -tang, tang)
	return c


# Pontos da trilha entre a parada "de" e a "ate".
func pontos_do_caminho(de: int, ate: int) -> PackedVector2Array:
	var c := _curva()
	var assados := c.get_baked_points()
	var ia := _mais_perto(assados, PARADAS[de])
	var ib := _mais_perto(assados, PARADAS[ate])
	var saida := PackedVector2Array()
	var passo := 1 if ib >= ia else -1
	var i := ia
	while true:
		saida.append(assados[i])
		if i == ib:
			break
		i += passo
	return saida


func _mais_perto(pontos: PackedVector2Array, alvo: Vector2) -> int:
	var melhor := 0
	var dist := INF
	for i in pontos.size():
		var d := pontos[i].distance_squared_to(alvo)
		if d < dist:
			dist = d
			melhor = i
	return melhor


func _andar_ate_proxima(de: int) -> void:
	animando = true
	_atualizar()
	await get_tree().create_timer(0.6).timeout
	var caminho := pontos_do_caminho(de, de + 1)
	var desloc: Vector2 = _pos_lex(de) - PARADAS[de]
	var duracao := 2.2
	var t := 0.0
	var comprimento := 0.0
	for i in range(1, caminho.size()):
		comprimento += caminho[i].distance_to(caminho[i - 1])
	while t < duracao:
		await get_tree().process_frame
		t += get_process_delta_time()
		var alvo := comprimento * clampf(t / duracao, 0.0, 1.0)
		var p: Vector2 = _ponto_no_caminho(caminho, alvo)
		_lex.position = p + desloc
		_lex_base_y = _lex.position.y
		if caminho.size() > 1:
			_lex.flip_h = false
	animando = false
	_lex.texture = load("res://assets/sprites/personagem/frente.png")
	selecionada = de + 1
	_lex.position = _pos_lex(selecionada)
	_atualizar()
	var texto := "Nova fase desbloqueada: %s!" % NOMES[selecionada]
	if not ProgressoJornada.esta_desbloqueada(selecionada):
		texto = "Fase concluída: %s!" % NOMES[de]
	_comemorar(texto)


func _ponto_no_caminho(caminho: PackedVector2Array, dist: float) -> Vector2:
	for i in range(1, caminho.size()):
		var d := caminho[i].distance_to(caminho[i - 1])
		if dist <= d:
			return caminho[i - 1].lerp(caminho[i], dist / maxf(d, 0.001))
		dist -= d
	return caminho[caminho.size() - 1]


func _comemorar(texto: String) -> void:
	_rotulo_banner.text = texto
	_banner.visible = true
	_banner.reset_size()
	var tam := _banner.get_combined_minimum_size()
	_banner.size = tam
	_banner.position = Vector2((1280.0 - tam.x) / 2.0, 92.0)
	_banner.pivot_offset = tam / 2.0
	_banner.scale = Vector2(0.6, 0.6)
	var tw := create_tween()
	tw.tween_property(_banner, "scale", Vector2(1.06, 1.06), 0.25).set_trans(Tween.TRANS_BACK)
	tw.tween_property(_banner, "scale", Vector2.ONE, 0.12)


# ---------------------------------------------------------------- controles

func selecionar(i: int) -> void:
	if animando or _saindo:
		return
	if i < 0 or i >= PARADAS.size():
		return
	if not ProgressoJornada.esta_desbloqueada(i):
		_cartao_estado.text = "%s está trancada: conclua a fase anterior." % NOMES[i]
		return
	selecionada = i
	_lex.position = _pos_lex(i)
	_atualizar()


func _mover(passo: int) -> void:
	var i := selecionada + passo
	while i >= 0 and i < PARADAS.size():
		if ProgressoJornada.esta_desbloqueada(i):
			selecionar(i)
			return
		i += passo


func _ao_tocar_parada(evento: InputEvent, i: int) -> void:
	var toque: bool = (evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT) \
		or (evento is InputEventScreenTouch and evento.pressed)
	if toque:
		selecionar(i)
		accept_event()


func _unhandled_input(evento: InputEvent) -> void:
	if not (evento is InputEventKey and evento.pressed and not evento.echo):
		return
	match evento.keycode:
		KEY_LEFT, KEY_A, KEY_UP, KEY_W:
			_mover(-1)
		KEY_RIGHT, KEY_D, KEY_DOWN, KEY_S:
			_mover(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			jogar_selecionada()
		KEY_ESCAPE:
			voltar_ao_menu()
		_:
			return
	get_viewport().set_input_as_handled()


# Começa a fase escolhida (se estiver liberada).
func jogar_selecionada() -> void:
	if animando or _saindo:
		return
	if not ProgressoJornada.esta_desbloqueada(selecionada):
		return
	_saindo = true
	var i := selecionada
	ProgressoJornada.fase_escolhida = i
	var continuar := ProgressoJornada.viagem and Progresso.ativo
	ProgressoJornada.viagem = false
	if not continuar:
		# Veio do menu: começa a fase do zero, no nível em que ela costuma começar.
		Progresso.ativo = false
	var dados: Dictionary = DadosFases.FASES[i]
	var tipo := str(dados.get("tipo", "arena"))
	await create_tween().tween_property(self, "modulate:a", 0.0, 0.3).finished
	if tipo != "arena" and dados.get("cena", "") != "":
		if continuar:
			Progresso.ativo = true
		else:
			Progresso.comecar_do_zero(i + 1)
		Progresso.proxima_fase = i + 1
		get_tree().change_scene_to_file(dados["cena"])
	else:
		if continuar:
			Progresso.ativo = true
			Progresso.proxima_fase = i
		get_tree().change_scene_to_file(CENA_PRINCIPAL)


func voltar_ao_menu() -> void:
	if _saindo:
		return
	_saindo = true
	ProgressoJornada.viagem = false
	ProgressoJornada.fase_escolhida = -1
	Progresso.ativo = false
	ProgressoJornada.pedido_mapa = false
	ProgressoJornada.desbloqueadas_teste = -1
	load("res://scripts/mundo/gerenciador_fases.gd").titulo_ja_mostrado = false
	get_tree().change_scene_to_file(CENA_PRINCIPAL)


func _desenhar_aneis() -> void:
	var pulso := 0.5 + 0.5 * sin(_tempo * 4.0)
	var vez := ProgressoJornada.fase_da_vez()
	# Fase da vez: brilho dourado pulsando no chão.
	if not ProgressoJornada.esta_concluida(vez):
		var centro: Vector2 = PARADAS[vez] + Vector2(0, 2)
		_elipse(centro, 78.0 + 8.0 * pulso, 30.0 + 3.0 * pulso, Color(1.0, 0.92, 0.35, 0.22 + 0.18 * pulso), true)
		_elipse(centro, 70.0 + 6.0 * pulso, 26.0 + 2.0 * pulso, Color(1.0, 0.95, 0.55, 0.55 + 0.4 * pulso), false, 4.0)
	# Parada escolhida: anel branco/azul em volta.
	var c: Vector2 = PARADAS[selecionada] + Vector2(0, 2)
	_elipse(c, 88.0, 35.0, Color(1, 1, 1, 0.95), false, 4.0)
	_elipse(c, 93.0, 38.0, Color(0.25, 0.55, 0.95, 0.9), false, 3.0)


func _elipse(centro: Vector2, rx: float, ry: float, cor: Color, cheia: bool, largura: float = 3.0) -> void:
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		pts.append(centro + Vector2(cos(a) * rx, sin(a) * ry))
	if cheia:
		_aneis.draw_colored_polygon(pts, cor)
	else:
		pts.append(pts[0])
		_aneis.draw_polyline(pts, cor, largura, true)
