extends CanvasLayer
# ---------------------------------------------------------------------------
# TELA DE FASE: a "tela de abertura" que aparece no começo de cada fase
# (e a tela de título). Mostra a arte da fase, o título, o conceito de
# lógica, um texto curtinho e "dicas" (ex.: os pergaminhos de tipos).
#
# Como usar (de outro script):
#     await tela_de_fase.mostrar(DadosFases.FASES[0])
# "await" espera a jogadora tocar na tela ou apertar uma tecla.
#
# Enquanto a tela está aberta, o jogo fica PAUSADO (get_tree().paused).
# Esta cena continua funcionando porque está com process_mode = Sempre.
#
# A arte COBRE A TELA TODA (modo "cover"): ela cresce mantendo a proporção
# até não sobrar nenhum espaço vazio, e o que passar da tela é cortado.
# Nada fica esticado/distorcido. Para escolher QUAL parte da arte aparece,
# cada fase pode ter um "foco" em dados_fases.gd (veja _encaixar_imagem).
# Embaixo, um gradiente escuro deixa o texto legível sem tampar a arte.
# ---------------------------------------------------------------------------

signal fechou   # avisa quando a jogadora fechou a tela

@export var duracao_fade: float = 0.45    # segundos do "aparecer/sumir"
@export var espera_minima: float = 0.6    # evita pular a tela sem querer

var _esperando: bool = false   # true = esperando um toque/tecla
var _pode_fechar: bool = false
var _foco: Vector2 = Vector2(0.5, 0.5)   # ponto da arte que deve ficar à vista

@onready var raiz: Control = $Raiz
@onready var imagem: TextureRect = $Raiz/Imagem
@onready var rotulo_nome: Label = $Raiz/Painel/Margem/Linha/Textos/Nome
@onready var rotulo_conceito: Label = $Raiz/Painel/Margem/Linha/Textos/Conceito
@onready var rotulo_texto: Label = $Raiz/Painel/Margem/Linha/Textos/Texto
@onready var rotulo_continuar: Label = $Raiz/Painel/Margem/Linha/Textos/Continuar
@onready var caixa_dicas: HBoxContainer = $Raiz/Painel/Margem/Linha/Dicas


func _ready() -> void:
	visible = false
	# Se a janela mudar de tamanho (ex.: celular girando), encaixa de novo.
	raiz.resized.connect(_encaixar_imagem)
	# O "Continuar" fica piscando devagar (vai e volta para sempre).
	var pisca := create_tween().set_loops()
	pisca.tween_property(rotulo_continuar, "modulate:a", 0.25, 0.7)
	pisca.tween_property(rotulo_continuar, "modulate:a", 1.0, 0.7)


# Coloca os textos e as imagens de uma fase na tela (sem mostrar ainda).
func preencher(dados: Dictionary) -> void:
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


# Modo "cover" com ponto de foco.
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


# Mostra a tela, pausa o jogo e espera a jogadora continuar.
func mostrar(dados: Dictionary) -> void:
	preencher(dados)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE   # solta o mouse para poder clicar
	visible = true
	raiz.modulate.a = 0.0
	await create_tween().tween_property(raiz, "modulate:a", 1.0, duracao_fade).finished
	_esperando = true
	_pode_fechar = false
	await get_tree().create_timer(espera_minima).timeout
	_pode_fechar = true
	await fechou   # fica parado aqui até _input() chamar _fechar()


func _fechar() -> void:
	_esperando = false
	await create_tween().tween_property(raiz, "modulate:a", 0.0, duracao_fade).finished
	visible = false
	get_tree().paused = false
	fechou.emit()


# Qualquer tecla, clique ou toque fecha a tela.
func _input(evento: InputEvent) -> void:
	if not _esperando:
		return
	var apertou: bool = (evento is InputEventKey and evento.pressed and not evento.echo) \
		or (evento is InputEventMouseButton and evento.pressed) \
		or (evento is InputEventScreenTouch and evento.pressed)
	if apertou:
		get_viewport().set_input_as_handled()   # o jogo não recebe esse toque
		if _pode_fechar:
			_fechar()
