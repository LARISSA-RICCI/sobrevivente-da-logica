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
# apresentação da Lex, em loop e SEM SOM (navegadores bloqueiam autoplay
# com áudio). O vídeo é quadrado: ele entra inteiro na tela ("contain"),
# sem esticar. As laterais (ou a faixa de cima/baixo) recebem uma versão
# desfocada e escurecida do pôr do sol. Por cima ficam o título grande,
# o subtítulo e os botões Jogar e Tutorial, atrás de faixas escuras.
#
# Nas telas de FASE, a arte COBRE A TELA TODA (modo "cover"): ela cresce
# mantendo a proporção até não sobrar espaço vazio, e o que passar é
# cortado. O "foco" em dados_fases.gd escolhe qual parte aparece
# (veja _encaixar_imagem). Embaixo, um gradiente escuro deixa o texto
# legível sem tampar a arte.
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
	# Se a janela mudar de tamanho (ex.: celular girando), encaixa de novo.
	raiz.resized.connect(_ao_redimensionar)
	# O "Continuar" / a dica da capa ficam piscando devagar.
	var pisca := create_tween().set_loops()
	pisca.tween_property(rotulo_continuar, "modulate:a", 0.25, 0.7)
	pisca.parallel().tween_property(rotulo_capa_dica, "modulate:a", 0.25, 0.7)
	pisca.tween_property(rotulo_continuar, "modulate:a", 1.0, 0.7)
	pisca.parallel().tween_property(rotulo_capa_dica, "modulate:a", 1.0, 0.7)


func _ao_redimensionar() -> void:
	if _modo_capa:
		_encaixar_video()
	else:
		_encaixar_imagem()


# Coloca os textos e as imagens de uma fase na tela (sem mostrar ainda).
func preencher(dados: Dictionary) -> void:
	_modo_capa = not str(dados.get("video", "")).is_empty()
	capa.visible = _modo_capa
	fundo_blur.visible = _modo_capa
	video.visible = _modo_capa
	poster.visible = false
	imagem.visible = not _modo_capa
	sombra.visible = not _modo_capa
	painel.visible = not _modo_capa
	if rotulo_objetivos:
		rotulo_objetivos.visible = false

	if _modo_capa:
		_preencher_capa(dados)
	else:
		_parar_video()
		_preencher_fase(dados)


func _preencher_capa(dados: Dictionary) -> void:
	var fundo: Texture2D = load(dados.get("fundo", "res://assets/video/fundo_capa.jpg"))
	fundo_blur.texture = fundo
	var cartaz: Texture2D = load(dados.get("poster", "res://assets/video/capa_poster.jpg"))
	poster.texture = cartaz
	# O poster aparece até o primeiro quadro do vídeo (evita tela preta).
	poster.visible = true
	rotulo_capa_nome.text = "SOBREVIVENTE\nDA LÓGICA"
	rotulo_capa_conceito.text = dados.get("conceito", "")
	rotulo_capa_dica.text = "Enter ou toque para jogar  |  T para o tutorial  |  M para o mapa"
	var caminho_video := str(dados.get("video", ""))
	var stream: VideoStream = load(caminho_video) if caminho_video != "" else null
	if stream != null:
		video.stream = stream
		video.volume_db = -80.0     # mudo: navegadores bloqueiam autoplay com som
		video.loop = true
		video.expand = true
		_encaixar_video()
		video.play()
	else:
		# Sem o arquivo do vídeo, mostra o cartaz no mesmo encaixe (sem esticar).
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
	var objetivos := DadosMissoes.linhas_para_tela(str(dados.get("id", "")))
	if rotulo_objetivos:
		rotulo_objetivos.text = "MISSÃO:\n" + objetivos if objetivos != "" else ""
		rotulo_objetivos.visible = objetivos != ""
	# Dicas: apaga as antigas e cria uma imagem pequena para cada uma.
	for antiga in caixa_dicas.get_children():
		antiga.queue_free()
	for caminho in dados.get("dicas", []):
		var dica := TextureRect.new()
		dica.texture = load(caminho)
		dica.custom_minimum_size = Vector2(118, 160)
		dica.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		dica.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		caixa_dicas.add_child(dica)
	caixa_dicas.visible = not dados.get("dicas", []).is_empty()


# Modo "cover" com ponto de foco (telas de fase).
#   1. escala = o MAIOR entre (largura da tela / largura da arte) e
#      (altura da tela / altura da arte). Assim a arte cobre tudo.
#   2. Posição: tenta colocar o ponto de foco no meio da tela, mas sem
#      deixar aparecer borda vazia (clampf "trava" dentro dos limites).
# O foco vai de (0, 0) = canto de cima à esquerda até (1, 1) = canto de
# baixo à direita. (0.5, 0.5) = centro da arte.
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


# Modo "contain": o vídeo (quadrado) cabe INTEIRO na tela, sem esticar.
# As faixas que sobram nas laterais (16:9, 20:9) ou em cima/embaixo
# (retrato) mostram o fundo desfocado.
func _encaixar_video() -> void:
	var tela := raiz.size
	if tela.x <= 1.0 or tela.y <= 1.0:
		return
	var lado := minf(tela.x, tela.y)
	var posicao := (tela - Vector2(lado, lado)) / 2.0
	video.position = posicao
	video.size = Vector2(lado, lado)
	poster.position = posicao
	poster.size = Vector2(lado, lado)
	# Botões grandes o bastante para o dedo, mas cabem mesmo em tela estreita.
	# Três botões (Jogar, Mapa, Tutorial) lado a lado, grandes para o dedo.
	var largura_botao := clampf((tela.x - 110.0) / 3.0, 120.0, 250.0)
	_botao_jogar.custom_minimum_size = Vector2(largura_botao, 92)
	_botao_tutorial.custom_minimum_size = Vector2(largura_botao, 92)
	_botao_mapa.custom_minimum_size = Vector2(largura_botao, 92)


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
	if not capa.visible or evento is InputEventKey:
		return false
	if not "position" in evento:
		return false
	var ponto: Vector2 = evento.position
	if _botao_tutorial.visible and _botao_tutorial.get_global_rect().has_point(ponto):
		return true
	if _botao_jogar.visible and _botao_jogar.get_global_rect().has_point(ponto):
		return true
	if _botao_mapa.visible and _botao_mapa.get_global_rect().has_point(ponto):
		return true
	return false
