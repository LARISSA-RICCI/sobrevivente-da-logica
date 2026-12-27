extends CanvasLayer
# ---------------------------------------------------------------------------
# TELA DE FASE: a "tela de abertura" que aparece no começo de cada fase
# (e a tela de título). Mostra a arte da fase, o título, o conceito de
# lógica, um texto curtinho e "dicas" (ex.: os pergaminhos de tipos).
#
# Como usar (de outro script):
#     await tela_de_fase.mostrar(DadosFases.FASES[0])
# "await" espera a jogadora tocar na tela, apertar uma tecla, ou
# (na capa) apertar o botão Jogar.
#
# Enquanto a tela está aberta, o jogo fica PAUSADO (get_tree().paused).
# Esta cena continua funcionando porque está com process_mode = Sempre.
#
# TELA DE TÍTULO (quando os dados têm "video"): o fundo é o vídeo de
# apresentação da Lex, em loop e SEM SOM. O vídeo é quadrado, mas a capa
# ocupa a TELA TODA: o shader assets/shaders/capa_video.gdshader desenha o
# vídeo inteiro encostado na direita (tela deitada) ou no meio (tela em pé)
# e continua as cores da borda do vídeo até as beiradas, sem faixa borrada.
# Por cima, um degradê índigo/violeta à esquerda (ou em cima e embaixo, no
# celular em pé) deixa o título e os botões legíveis.
# Visual novo (26/12/2026, pedido da Larissa): fonte Lilita One nos títulos
# e botões, Poppins nos textos, paleta violeta + magenta + ciano + dourado.
#
# Nas telas de FASE, a arte COBRE A TELA TODA (modo "cover"): ela cresce
# mantendo a proporção até não sobrar espaço vazio, e o que passar é
# cortado. O "foco" em dados_fases.gd escolhe qual parte aparece
# (veja _encaixar_imagem). Um cartão translúcido embaixo mostra o nome da
# fase, o conceito, a missão e o botão Começar.
# ---------------------------------------------------------------------------

signal fechou   # avisa quando a jogadora fechou a tela

# Botão "Tutorial" (só na tela de título): quem chama liga antes de mostrar.
# Se ela apertar o botão (ou a tecla T), a tela fecha e "pediu_tutorial"
# fica true; o gerenciador de fases roda o tutorial depois da Fase 1.
var com_botao_tutorial: bool = false
var pediu_tutorial: bool = false
# Botão "Mapa" (só na tela de título): abre o Mapa da Jornada.
var pediu_mapa: bool = false

@export var duracao_fade: float = 0.45    # segundos do "aparecer/sumir"
@export var espera_minima: float = 0.6    # evita pular a tela sem querer

var _esperando: bool = false   # true = esperando um toque/tecla
var _pode_fechar: bool = false
var _foco: Vector2 = Vector2(0.5, 0.5)   # ponto da arte que deve ficar à vista
var _modo_capa: bool = false             # true = tela de título com vídeo

@onready var raiz: Control = $Raiz
@onready var fundo_blur: TextureRect = $Raiz/FundoBlur
@onready var imagem: TextureRect = $Raiz/Imagem
@onready var video: VideoStreamPlayer = $Raiz/Video
@onready var poster: TextureRect = $Raiz/Poster
@onready var sombra: TextureRect = $Raiz/Sombra
@onready var painel: PanelContainer = $Raiz/Painel
@onready var capa: Control = $Raiz/Capa
@onready var rotulo_nome: Label = $Raiz/Painel/Margem/Linha/Textos/Nome
@onready var rotulo_conceito: Label = $Raiz/Painel/Margem/Linha/Textos/Conceito
@onready var rotulo_texto: Label = $Raiz/Painel/Margem/Linha/Textos/Texto
@onready var rotulo_continuar: Label = $Raiz/Painel/Margem/Linha/Textos/Continuar
@onready var caixa_dicas: HBoxContainer = $Raiz/Painel/Margem/Linha/Dicas
@onready var rotulo_capa_nome: Label = $Raiz/Capa/AreaTopo/PainelTitulo/Coluna/Nome
@onready var rotulo_capa_conceito: Label = $Raiz/Capa/AreaTopo/PainelTitulo/Coluna/Conceito
@onready var rotulo_capa_dica: Label = $Raiz/Capa/AreaBaixo/PainelDica/Dica
@onready var _botao_jogar: Button = $Raiz/Capa/AreaBaixo/Botoes/BotaoJogar
@onready var _botao_tutorial: Button = $Raiz/Capa/AreaBaixo/Botoes/BotaoTutorial
@onready var _botao_mapa: Button = $Raiz/Capa/AreaBaixo/Botoes/BotaoMapa
var rotulo_objetivos: Label   # "MISSÃO: • ... • ..." (dados_missoes.gd)

# --- Visual novo da capa e das telas de fase -------------------------------
const FONTE_TITULO: Font = preload("res://assets/fontes/LilitaOne-Regular.ttf")
const FONTE_TEXTO: Font = preload("res://assets/fontes/Poppins-SemiBold.ttf")
const FONTE_TEXTO_LEVE: Font = preload("res://assets/fontes/Poppins-Medium.ttf")
const SHADER_CAPA: Shader = preload("res://assets/shaders/capa_video.gdshader")

const COR_VIOLETA := Color("160b33")
const COR_MAGENTA := Color("ec40a0")
const COR_MAGENTA_CLARA := Color("ff5cb8")
const COR_CIANO := Color("00e5ff")
const COR_DOURADO := Color("ffce40")
const COR_LILAS := Color("c8f2ff")

var _material_capa: ShaderMaterial
var _veu_capa: TextureRect          # degradê índigo por cima do vídeo
var _veu_capa_retrato: TextureRect  # degradê de cima/baixo (celular em pé)
var _linha_capa: ColorRect          # risquinho ciano embaixo do título
var _rotulo_capa_logica: Label       # "DA LÓGICA" em dourado
var _cartao_fase: PanelContainer    # cartão translúcido das telas de fase
var _botao_comecar: Button          # "Começar" nas telas de fase
var _etiqueta_fase: Label           # conceito, como uma etiqueta


func _ready() -> void:
	visible = false
	# Lista de objetivos da fase, entre o texto e o "Continuar".
	rotulo_objetivos = Label.new()
	rotulo_objetivos.name = "Objetivos"
	rotulo_objetivos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_objetivos.add_theme_color_override("font_color", Color("ffe08a"))
	rotulo_objetivos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var textos := rotulo_continuar.get_parent()
	textos.add_child(rotulo_objetivos)
	textos.move_child(rotulo_objetivos, rotulo_continuar.get_index())
	_botao_jogar.pressed.connect(_fechar)
	_botao_tutorial.pressed.connect(_abrir_tutorial)
	_botao_mapa.pressed.connect(_abrir_mapa)
	_montar_visual_novo()
	# Se a janela mudar de tamanho (ex.: celular girando), encaixa de novo.
	raiz.resized.connect(_ao_redimensionar)
	# O "Continuar" / a dica da capa ficam piscando devagar.
	var pisca := create_tween().set_loops()
	pisca.tween_property(rotulo_continuar, "modulate:a", 0.35, 0.7)
	pisca.parallel().tween_property(rotulo_capa_dica, "modulate:a", 0.45, 0.7)
	pisca.tween_property(rotulo_continuar, "modulate:a", 1.0, 0.7)
	pisca.parallel().tween_property(rotulo_capa_dica, "modulate:a", 1.0, 0.7)


# ---------------------------------------------------------------------------
# VISUAL NOVO (montado por código para não depender da estrutura da cena)
# ---------------------------------------------------------------------------

func _caixa(cor: Color, borda: Color, raio: int, largura_borda: int = 3) -> StyleBoxFlat:
	var cx := StyleBoxFlat.new()
	cx.bg_color = cor
	cx.border_color = borda
	cx.set_border_width_all(largura_borda)
	cx.set_corner_radius_all(raio)
	cx.content_margin_left = 26
	cx.content_margin_right = 26
	cx.content_margin_top = 8
	cx.content_margin_bottom = 10
	cx.shadow_color = Color(0.04, 0.02, 0.12, 0.55)
	cx.shadow_size = 10
	cx.shadow_offset = Vector2(0, 6)
	return cx


func _estilizar_botao(botao: Button, principal: bool) -> void:
	botao.add_theme_font_override("font", FONTE_TITULO)
	botao.add_theme_font_size_override("font_size", 34)
	botao.add_theme_color_override("font_color", Color.WHITE)
	botao.add_theme_color_override("font_hover_color", Color.WHITE)
	botao.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 0.9))
	botao.add_theme_color_override("font_outline_color", Color(0.25, 0.05, 0.3, 0.6))
	botao.add_theme_constant_override("outline_size", 0)
	botao.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	if principal:
		botao.add_theme_stylebox_override("normal", _caixa(COR_MAGENTA, Color("ffb0e0"), 24))
		botao.add_theme_stylebox_override("hover", _caixa(COR_MAGENTA_CLARA, Color.WHITE, 24))
		botao.add_theme_stylebox_override("pressed", _caixa(Color("c42a82"), Color("ffb0e0"), 24))
	else:
		botao.add_theme_stylebox_override("normal", _caixa(Color(0.14, 0.10, 0.34, 0.92), COR_CIANO, 24))
		botao.add_theme_stylebox_override("hover", _caixa(Color(0.24, 0.18, 0.52, 0.96), Color.WHITE, 24))
		botao.add_theme_stylebox_override("pressed", _caixa(Color(0.10, 0.07, 0.26, 0.96), COR_CIANO, 24))
	botao.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	botao.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _degrade(cores: Array, pontos: Array, de: Vector2, ate: Vector2) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(pontos)
	g.colors = PackedColorArray(cores)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 256
	t.height = 256
	t.fill_from = de
	t.fill_to = ate
	return t


func _veu(nome: String, textura: Texture2D, pai: Node) -> TextureRect:
	var v := TextureRect.new()
	v.name = nome
	v.texture = textura
	v.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	v.stretch_mode = TextureRect.STRETCH_SCALE
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	pai.add_child(v)
	return v


func _montar_visual_novo() -> void:
	# Vídeo e cartaz em tela cheia, com o shader que continua a borda.
	_material_capa = ShaderMaterial.new()
	_material_capa.shader = SHADER_CAPA
	video.material = _material_capa
	poster.material = _material_capa
	video.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	poster.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fundo_blur.visible = false

	# Degradês da capa: índigo/violeta à esquerda (deitada) ou em cima e
	# embaixo (em pé). Ficam logo acima do vídeo/cartaz e abaixo do título.
	var indigo := Color(0.075, 0.035, 0.19)
	var lado := _degrade(
		[Color(indigo, 0.95), Color(indigo, 0.90), Color(indigo, 0.55), Color(indigo, 0.0)],
		[0.0, 0.26, 0.42, 0.60], Vector2(0, 0.5), Vector2(1, 0.5))
	_veu_capa = _veu("VeuCapa", lado, raiz)
	var base_lado := _degrade(
		[Color(indigo, 0.0), Color(indigo, 0.45)], [0.0, 1.0], Vector2(0.5, 0.72), Vector2(0.5, 1))
	var veu_base := _veu("VeuCapaBase", base_lado, raiz)
	_veu_capa.set_meta("base", veu_base)
	var retrato := _degrade(
		[Color(indigo, 0.92), Color(indigo, 0.55), Color(indigo, 0.0), Color(indigo, 0.0),
			Color(indigo, 0.55), Color(indigo, 0.95)],
		[0.0, 0.12, 0.25, 0.62, 0.76, 1.0], Vector2(0.5, 0), Vector2(0.5, 1))
	_veu_capa_retrato = _veu("VeuCapaRetrato", retrato, raiz)
	# Ordem: vídeo/cartaz < véus < sombras antigas < painéis.
	for v in [_veu_capa, veu_base, _veu_capa_retrato]:
		raiz.move_child(v, poster.get_index() + 1)
	# As faixas escuras antigas da capa saem de cena (os véus fazem o papel).
	capa.get_node("SombraTopo").visible = false
	capa.get_node("SombraBaixo").visible = false

	# Título em duas cores: "SOBREVIVENTE" branco, "DA LÓGICA" dourado.
	var painel_titulo: PanelContainer = capa.get_node("AreaTopo/PainelTitulo")
	painel_titulo.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	rotulo_capa_nome.add_theme_font_override("font", FONTE_TITULO)
	rotulo_capa_nome.add_theme_color_override("font_color", Color.WHITE)
	rotulo_capa_nome.add_theme_color_override("font_outline_color", Color("4e2096"))
	rotulo_capa_nome.add_theme_constant_override("outline_size", 10)
	rotulo_capa_nome.add_theme_color_override("font_shadow_color", Color(0.05, 0.02, 0.15, 0.6))
	var coluna: VBoxContainer = rotulo_capa_nome.get_parent()
	_rotulo_capa_logica = Label.new()
	_rotulo_capa_logica.name = "NomeLogica"
	_rotulo_capa_logica.text = "DA LÓGICA"
	_rotulo_capa_logica.add_theme_font_override("font", FONTE_TITULO)
	_rotulo_capa_logica.add_theme_color_override("font_color", COR_DOURADO)
	_rotulo_capa_logica.add_theme_color_override("font_outline_color", Color("782896"))
	_rotulo_capa_logica.add_theme_constant_override("outline_size", 10)
	_rotulo_capa_logica.add_theme_color_override("font_shadow_color", Color(0.05, 0.02, 0.15, 0.6))
	_rotulo_capa_logica.add_theme_constant_override("shadow_offset_x", 0)
	_rotulo_capa_logica.add_theme_constant_override("shadow_offset_y", 6)
	coluna.add_child(_rotulo_capa_logica)
	coluna.move_child(_rotulo_capa_logica, rotulo_capa_nome.get_index() + 1)
	coluna.add_theme_constant_override("separation", 0)
	_linha_capa = ColorRect.new()
	_linha_capa.name = "LinhaCiano"
	_linha_capa.color = COR_CIANO
	_linha_capa.custom_minimum_size = Vector2(300, 6)
	_linha_capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(_linha_capa)
	coluna.move_child(_linha_capa, _rotulo_capa_logica.get_index() + 1)
	rotulo_capa_conceito.add_theme_font_override("font", FONTE_TEXTO)
	rotulo_capa_conceito.add_theme_color_override("font_color", COR_LILAS)
	rotulo_capa_conceito.add_theme_constant_override("outline_size", 0)
	rotulo_capa_conceito.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))

	rotulo_capa_dica.add_theme_font_override("font", FONTE_TEXTO_LEVE)
	rotulo_capa_dica.add_theme_constant_override("outline_size", 0)
	rotulo_capa_dica.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0, 0.9))
	capa.get_node("AreaBaixo/PainelDica").add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	_estilizar_botoes_da_capa()

	# --- Telas de fase ---
	sombra.texture = _degrade(
		[Color(indigo, 0.0), Color(indigo, 0.35), Color(indigo, 0.72)],
		[0.0, 0.55, 1.0], Vector2(0.5, 0), Vector2(0.5, 1))
	rotulo_nome.add_theme_font_override("font", FONTE_TITULO)
	rotulo_nome.add_theme_color_override("font_color", Color.WHITE)
	rotulo_nome.add_theme_color_override("font_outline_color", Color("4e2096"))
	rotulo_nome.add_theme_constant_override("outline_size", 8)
	rotulo_conceito.add_theme_font_override("font", FONTE_TEXTO)
	rotulo_conceito.add_theme_color_override("font_color", COR_CIANO)
	rotulo_conceito.add_theme_constant_override("outline_size", 0)
	rotulo_texto.add_theme_font_override("font", FONTE_TEXTO_LEVE)
	rotulo_texto.add_theme_color_override("font_color", Color(0.95, 0.95, 1.0))
	rotulo_texto.add_theme_constant_override("outline_size", 0)
	rotulo_objetivos.add_theme_font_override("font", FONTE_TEXTO)
	rotulo_objetivos.add_theme_color_override("font_color", COR_DOURADO)
	rotulo_objetivos.add_theme_constant_override("outline_size", 0)
	rotulo_continuar.add_theme_font_override("font", FONTE_TEXTO_LEVE)
	rotulo_continuar.add_theme_constant_override("outline_size", 0)
	rotulo_continuar.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))

	# Botão "Começar" das telas de fase (qualquer toque/tecla também continua).
	_botao_comecar = Button.new()
	_botao_comecar.name = "BotaoComecar"
	_botao_comecar.text = "Começar"
	_botao_comecar.focus_mode = Control.FOCUS_NONE
	_botao_comecar.custom_minimum_size = Vector2(230, 76)
	_botao_comecar.size_flags_vertical = Control.SIZE_SHRINK_END
	_estilizar_botao(_botao_comecar, true)
	_botao_comecar.pressed.connect(_ao_apertar_comecar)
	painel.get_node("Margem/Linha").add_child(_botao_comecar)


func _estilizar_botoes_da_capa() -> void:
	var botoes: Node = capa.get_node("AreaBaixo/Botoes")
	for b in botoes.get_children():
		if b is Button:
			_estilizar_botao(b, b.name == "BotaoJogar")
			if b.name == "BotaoJogar":
				b.text = "Jogar"


func _ao_apertar_comecar() -> void:
	if _esperando and _pode_fechar:
		_fechar()


func _ao_redimensionar() -> void:
	if _modo_capa:
		_encaixar_video()
	else:
		_encaixar_imagem()
		_ajustar_tela_de_fase()


# Coloca os textos e as imagens de uma fase na tela (sem mostrar ainda).
func preencher(dados: Dictionary) -> void:
	_modo_capa = not str(dados.get("video", "")).is_empty()
	capa.visible = _modo_capa
	fundo_blur.visible = false
	video.visible = _modo_capa
	poster.visible = false
	imagem.visible = not _modo_capa
	sombra.visible = not _modo_capa
	painel.visible = not _modo_capa
	_veu_capa.visible = _modo_capa
	(_veu_capa.get_meta("base") as TextureRect).visible = _modo_capa
	_veu_capa_retrato.visible = false
	if _botao_comecar:
		_botao_comecar.visible = not _modo_capa
	if rotulo_objetivos:
		rotulo_objetivos.visible = false

	if _modo_capa:
		_preencher_capa(dados)
	else:
		_parar_video()
		_preencher_fase(dados)
		_ajustar_tela_de_fase()


func _preencher_capa(dados: Dictionary) -> void:
	var cartaz: Texture2D = load(dados.get("poster", "res://assets/video/capa_poster.jpg"))
	poster.texture = cartaz
	# O poster aparece até o primeiro quadro do vídeo (evita tela preta).
	poster.visible = true
	rotulo_capa_nome.text = "SOBREVIVENTE"
	_rotulo_capa_logica.text = "DA LÓGICA"
	rotulo_capa_conceito.text = dados.get("conceito", "")
	var caminho_video := str(dados.get("video", ""))
	var stream: VideoStream = load(caminho_video) if caminho_video != "" else null
	if stream != null:
		video.stream = stream
		video.volume_db = -80.0     # mudo: navegadores bloqueiam autoplay com som
		video.loop = true
		video.expand = true
		video.play()
	else:
		# Sem o arquivo do vídeo, mostra o cartaz no mesmo encaixe.
		video.visible = false
		poster.visible = true
	_encaixar_video()


func _preencher_fase(dados: Dictionary) -> void:
	var textura: Texture2D = load(dados.get("imagem", ""))
	imagem.texture = textura
	_foco = dados.get("foco", Vector2(0.5, 0.5))
	# Filtro: "pixel" = pixels nítidos (bom para pixel art pequena ampliada);
	# "suave" (padrão) = mistura os pixels, bom para artes grandes.
	if dados.get("filtro", "suave") == "pixel":
		imagem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	else:
		imagem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_encaixar_imagem()
	rotulo_nome.text = dados.get("nome", "")
	rotulo_conceito.text = dados.get("conceito", "")
	rotulo_texto.text = dados.get("texto", "")
	rotulo_continuar.text = "Toque na tela ou aperte uma tecla para continuar"
	var objetivos := DadosMissoes.linhas_para_tela(str(dados.get("id", "")))
	if rotulo_objetivos:
		rotulo_objetivos.text = "MISSÃO\n" + objetivos if objetivos != "" else ""
		rotulo_objetivos.visible = objetivos != ""
	# Dicas: apaga as antigas e cria uma imagem pequena para cada uma.
	for antiga in caixa_dicas.get_children():
		antiga.queue_free()
	for caminho in dados.get("dicas", []):
		var dica := TextureRect.new()
		dica.texture = load(caminho)
		dica.custom_minimum_size = Vector2(104, 140)
		dica.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		dica.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		caixa_dicas.add_child(dica)
	caixa_dicas.visible = not dados.get("dicas", []).is_empty()


# Modo "cover" com ponto de foco (telas de fase).
func _encaixar_imagem() -> void:
	if imagem.texture == null:
		return
	var tela := raiz.size
	var arte := imagem.texture.get_size()
	var escala := maxf(tela.x / arte.x, tela.y / arte.y)
	var tamanho := arte * escala
	var posicao := tela / 2.0 - tamanho * _foco
	posicao.x = clampf(posicao.x, tela.x - tamanho.x, 0.0)
	posicao.y = clampf(posicao.y, tela.y - tamanho.y, 0.0)
	imagem.position = posicao
	imagem.size = tamanho


# Botões da capa, incluindo o "Mapa" se ele existir nesta versão do jogo.
func _botoes_da_capa() -> Array[Button]:
	var lista: Array[Button] = []
	for b in capa.get_node("AreaBaixo/Botoes").get_children():
		if b is Button:
			lista.append(b)
	return lista


# Capa em tela cheia: vídeo e cartaz cobrem a tela; o shader continua a borda.
func _encaixar_video() -> void:
	var tela := raiz.size
	if tela.x <= 1.0 or tela.y <= 1.0:
		return
	for no in [video, poster]:
		no.position = Vector2.ZERO
		no.size = tela
	_material_capa.set_shader_parameter("tela", tela)
	var deitada := tela.x >= tela.y
	_veu_capa.visible = _modo_capa and deitada
	(_veu_capa.get_meta("base") as TextureRect).visible = _modo_capa and deitada
	_veu_capa_retrato.visible = _modo_capa and not deitada
	_estilizar_botoes_da_capa()

	var area_topo: Control = capa.get_node("AreaTopo")
	var area_baixo: Control = capa.get_node("AreaBaixo")
	var coluna: VBoxContainer = rotulo_capa_nome.get_parent()
	var botoes: BoxContainer = capa.get_node("AreaBaixo/Botoes")
	var escala := clampf(minf(tela.x / 1280.0, tela.y / 720.0), 0.6, 1.4)
	var visiveis := 0
	for b in _botoes_da_capa():
		if b.visible:
			visiveis += 1
	visiveis = maxi(visiveis, 1)

	if deitada:
		var k := tela.y / 720.0
		var tam := int(round(clampf(66.0 * k, 40.0, 96.0)))
		rotulo_capa_nome.add_theme_font_size_override("font_size", tam)
		_rotulo_capa_logica.add_theme_font_size_override("font_size", tam)
		rotulo_capa_conceito.add_theme_font_size_override("font_size", int(round(clampf(22.0 * k, 15.0, 30.0))))
		for r in [rotulo_capa_nome, _rotulo_capa_logica, rotulo_capa_conceito]:
			r.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		coluna.alignment = BoxContainer.ALIGNMENT_BEGIN
		_linha_capa.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_linha_capa.custom_minimum_size = Vector2(300 * k, 6)
		var margem := 64.0 * k
		# O título fica na faixa da esquerda (onde o degradê é mais escuro).
		area_topo.set_anchors_preset(Control.PRESET_TOP_LEFT)
		area_topo.offset_left = margem
		area_topo.offset_top = tela.y * 0.20
		area_topo.offset_right = margem + tela.x * 0.42
		area_topo.offset_bottom = tela.y * 0.62
		area_topo.grow_horizontal = Control.GROW_DIRECTION_END
		coluna.get_parent().size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

		area_baixo.set_anchors_preset(Control.PRESET_TOP_LEFT)
		area_baixo.offset_left = margem
		area_baixo.offset_top = tela.y * 0.66
		area_baixo.offset_right = margem + tela.x * 0.46
		area_baixo.offset_bottom = tela.y * 0.66 + 150.0 * k
		area_baixo.alignment = BoxContainer.ALIGNMENT_BEGIN
		botoes.alignment = BoxContainer.ALIGNMENT_BEGIN
		var largura := clampf(tela.x * 0.44 / float(visiveis) - 16.0, 120.0, 220.0 * k)
		for b in _botoes_da_capa():
			b.custom_minimum_size = Vector2(largura, 74.0 * k)
			b.add_theme_font_size_override("font_size", int(round(clampf(34.0 * k, 22.0, 46.0))))
		rotulo_capa_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	else:
		var k := tela.x / 720.0
		var tam := int(round(clampf(80.0 * k, 44.0, 110.0)))
		rotulo_capa_nome.add_theme_font_size_override("font_size", tam)
		_rotulo_capa_logica.add_theme_font_size_override("font_size", tam)
		rotulo_capa_conceito.add_theme_font_size_override("font_size", int(round(clampf(24.0 * k, 16.0, 32.0))))
		for r in [rotulo_capa_nome, _rotulo_capa_logica, rotulo_capa_conceito]:
			r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_linha_capa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_linha_capa.custom_minimum_size = Vector2(260 * k, 6)
		coluna.get_parent().size_flags_horizontal = Control.SIZE_FILL
		area_topo.set_anchors_preset(Control.PRESET_TOP_WIDE)
		area_topo.offset_left = 24
		area_topo.offset_right = -24
		area_topo.offset_top = tela.y * 0.035
		area_topo.offset_bottom = tela.y * 0.30

		area_baixo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		area_baixo.offset_left = 24
		area_baixo.offset_right = -24
		area_baixo.offset_bottom = -28.0 * k
		area_baixo.offset_top = -28.0 * k - (visiveis * 92.0 + 60.0) * k
		area_baixo.alignment = BoxContainer.ALIGNMENT_END
		# Botões empilhados no celular em pé.
		botoes.alignment = BoxContainer.ALIGNMENT_CENTER
		botoes.vertical = true
		for b in _botoes_da_capa():
			b.custom_minimum_size = Vector2(minf(tela.x - 120.0, 340.0 * k), 80.0 * k)
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			b.add_theme_font_size_override("font_size", int(round(clampf(38.0 * k, 24.0, 50.0))))
		rotulo_capa_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if deitada:
		botoes.vertical = false
		for b in _botoes_da_capa():
			b.size_flags_horizontal = Control.SIZE_FILL
	rotulo_capa_dica.add_theme_font_size_override("font_size", int(round(clampf(18.0 * escala, 13.0, 24.0))))
	var mapa := capa.get_node_or_null("AreaBaixo/Botoes/BotaoMapa")
	if mapa != null:
		rotulo_capa_dica.text = "Enter ou toque para jogar   •   T tutorial   •   M mapa"
	else:
		rotulo_capa_dica.text = "Enter ou toque para jogar   •   T para o tutorial"


# Telas de fase: tamanhos de letra e cartão conforme a tela.
func _ajustar_tela_de_fase() -> void:
	if _modo_capa:
		return
	var tela := raiz.size
	if tela.x <= 1.0 or tela.y <= 1.0:
		return
	var deitada := tela.x >= tela.y
	var k := clampf(minf(tela.x / 1280.0, tela.y / 720.0) if deitada else tela.x / 720.0, 0.6, 1.5)
	rotulo_nome.add_theme_font_size_override("font_size", int(round((54.0 if deitada else 58.0) * k)))
	rotulo_conceito.add_theme_font_size_override("font_size", int(round(24.0 * k)))
	rotulo_texto.add_theme_font_size_override("font_size", int(round(21.0 * k)))
	rotulo_objetivos.add_theme_font_size_override("font_size", int(round(21.0 * k)))
	rotulo_continuar.add_theme_font_size_override("font_size", int(round(17.0 * k)))
	_botao_comecar.add_theme_font_size_override("font_size", int(round(34.0 * k)))
	_botao_comecar.custom_minimum_size = Vector2(230.0 * k, 76.0 * k)
	# Títulos longos podem quebrar linha em vez de empurrar o cartão
	# para fora da tela.
	rotulo_nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_conceito.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_continuar.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var vivas := 0
	for d in caixa_dicas.get_children():
		if d is TextureRect and not d.is_queued_for_deletion():
			vivas += 1
	# Muitas dicas lado a lado (os 4 pergaminhos da Vila): diminui um pouco.
	var kd := k * (0.78 if vivas >= 4 and deitada else 1.0)
	for d in caixa_dicas.get_children():
		if d is TextureRect:
			d.custom_minimum_size = Vector2(104.0 * kd, 140.0 * kd)
	# Em pé, as dicas pequenas e o botão não cabem lado a lado com o texto:
	# o botão vai para baixo do texto.
	var linha: BoxContainer = painel.get_node("Margem/Linha")
	linha.vertical = not deitada
	_botao_comecar.size_flags_horizontal = Control.SIZE_SHRINK_END if deitada else Control.SIZE_SHRINK_CENTER
	_botao_comecar.size_flags_vertical = Control.SIZE_SHRINK_CENTER if deitada else Control.SIZE_SHRINK_END
	caixa_dicas.visible = caixa_dicas.get_child_count() > 0 and deitada
	# O cartão cresce para cima conforme o conteúdo.
	var altura := painel.get_combined_minimum_size().y
	# Com o painel escondido (logo depois da capa), os textos com quebra de
	# linha ainda não sabem a própria largura e pedem uma altura enorme.
	# Nesse caso mede de novo no próximo quadro, quando o layout já existe.
	if not painel.is_visible_in_tree() or altura > tela.y * 0.85:
		_reagendar_ajuste()
		altura = minf(altura, tela.y * 0.62)
	painel.offset_top = -altura - 28.0
	painel.offset_bottom = -24.0
	sombra.offset_top = painel.offset_top - 120.0


var _ajuste_agendado := false

func _reagendar_ajuste() -> void:
	if _ajuste_agendado:
		return
	_ajuste_agendado = true
	_medir_de_novo()

func _medir_de_novo() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_ajuste_agendado = false
	if not _modo_capa:
		_ajustar_tela_de_fase()


func _parar_video() -> void:
	if video.is_playing():
		video.stop()
	video.stream = null
	poster.visible = false


# Mostra a tela, pausa o jogo e espera a jogadora continuar.
func mostrar(dados: Dictionary) -> void:
	preencher(dados)
	pediu_tutorial = false
	pediu_mapa = false
	_botao_tutorial.visible = _modo_capa and com_botao_tutorial
	_botao_mapa.visible = _modo_capa and com_botao_tutorial
	_botao_jogar.visible = _modo_capa
	var mapa := capa.get_node_or_null("AreaBaixo/Botoes/BotaoMapa")
	if mapa != null:
		mapa.visible = _modo_capa and com_botao_tutorial
	if _modo_capa:
		_encaixar_video()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE   # solta o mouse para poder clicar
	visible = true
	raiz.modulate.a = 0.0
	await create_tween().tween_property(raiz, "modulate:a", 1.0, duracao_fade).finished
	_esperando = true
	_pode_fechar = false
	await get_tree().create_timer(espera_minima).timeout
	_pode_fechar = true
	# Se o vídeo já desenhou o primeiro quadro, esconde o cartaz.
	if _modo_capa and video.is_playing() and video.stream_position > 0.05:
		poster.visible = false
	await fechou   # fica parado aqui até _input() ou um botão chamar _fechar()


func _process(_delta: float) -> void:
	# Esconde o cartaz assim que o vídeo começar a andar de verdade.
	if _modo_capa and poster.visible and video.is_playing() and video.stream_position > 0.05:
		poster.visible = false


func _fechar() -> void:
	if not _esperando and not visible:
		return
	_esperando = false
	await create_tween().tween_property(raiz, "modulate:a", 0.0, duracao_fade).finished
	_parar_video()
	visible = false
	get_tree().paused = false
	fechou.emit()


# Qualquer tecla, clique ou toque fecha a tela (na capa: Jogar / Enter /
# toque fora dos botões). T (ou o botão Tutorial) pede o tutorial.
func _input(evento: InputEvent) -> void:
	if not _esperando:
		return
	var apertou: bool = (evento is InputEventKey and evento.pressed and not evento.echo) \
		or (evento is InputEventMouseButton and evento.pressed) \
		or (evento is InputEventScreenTouch and evento.pressed)
	if apertou and _no_botao_da_capa(evento):
		return   # deixa o próprio botão receber o clique/toque
	if apertou and evento is InputEventKey and evento.keycode == KEY_M and _botao_mapa.visible:
		get_viewport().set_input_as_handled()
		_abrir_mapa()
		return
	if apertou and evento is InputEventKey and evento.keycode == KEY_T and _botao_tutorial.visible:
		get_viewport().set_input_as_handled()
		_abrir_tutorial()
		return
	if apertou:
		get_viewport().set_input_as_handled()   # o jogo não recebe esse toque
		if _pode_fechar:
			_fechar()


func _abrir_mapa() -> void:
	if not _esperando:
		return
	pediu_mapa = true
	_pode_fechar = true
	_fechar()


func _abrir_tutorial() -> void:
	if not _esperando:
		return
	pediu_tutorial = true
	_pode_fechar = true
	_fechar()


# O clique/toque caiu em cima de um botão da capa? (aí não fecha "por fora")
func _no_botao_da_capa(evento: InputEvent) -> bool:
	if evento is InputEventKey:
		return false
	if not "position" in evento:
		return false
	var ponto: Vector2 = evento.position
	if not capa.visible:
		# Tela de fase: o botão Começar trata o próprio clique.
		return _botao_comecar != null and _botao_comecar.visible \
			and _botao_comecar.get_global_rect().has_point(ponto)
	for b in _botoes_da_capa():
		if b.visible and b.get_global_rect().has_point(ponto):
			return true
	return false
