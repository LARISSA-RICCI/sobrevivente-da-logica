extends CanvasLayer
# ---------------------------------------------------------------------------
# MENU DE PAUSA (arena 3D e Nave dos Arrays): Esc ou P pausa o jogo e mostra "Continuar" e
# "Tutorial". No canto de cima, à direita, tem um botãozinho "II" (bom no
# celular, que não tem Esc) que faz a mesma coisa.
#
#   - Continuar (ou Esc / P de novo): volta para o jogo.
#   - Tutorial: mostra os 5 passos do tutorial como cartões, com o jogo
#     ainda pausado. Ao fechar os cartões, o jogo volta direto.
#     Funciona SEMPRE, mesmo que o tutorial já tenha sido visto ou pulado.
#
# Quando a pausa NÃO abre (para não brigar com outras telas):
#   - durante o tutorial guiado (lá o Esc é "Pular tutorial");
#   - com uma tela de fase, história ou card aberto (o jogo já está pausado);
#   - depois que ela morreu (aparece o "Fim de jogo").
#
# process_mode = Sempre (no _ready): este nó continua recebendo teclas e
# cliques mesmo com o jogo pausado; o resto do jogo para.
# ---------------------------------------------------------------------------

signal pausa_mudou(pausado: bool)

const COR_CAIXA := Color(0.23, 0.13, 0.22, 0.97)
const COR_CONTORNO := Color(0.15, 0.086, 0.12, 1)
const COR_DESTAQUE := Color(0.94, 0.54, 0.14, 1)

var aberto: bool = false

@onready var principal: Node = get_parent()
@onready var tutorial: CanvasLayer = get_parent().get_node("Tutorial")

var _botao_pausa: Button
var _painel: Control
var _botao_continuar: Button
var _botao_tutorial: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 16   # acima da HUD (10) e do tutorial (15); abaixo das telas de fase (20)
	_montar_interface()


# Pode pausar agora? (veja a lista lá em cima)
func pode_pausar() -> bool:
	if aberto or get_tree().paused or tutorial.rodando or tutorial.em_cartoes:
		return false
	var jogador := principal.get_node_or_null("Jogador")
	if jogador and jogador.has_method("esta_morto") and jogador.esta_morto():
		return false
	var gerenciador := principal.get_node_or_null("GerenciadorFases")
	if gerenciador and gerenciador.has_method("ocupado") and gerenciador.ocupado():
		return false
	# Fase com cena própria (ex.: Nave dos Arrays) expõe ocupado/esta_morto no raiz.
	if principal.has_method("ocupado") and principal.ocupado():
		return false
	if principal.has_method("esta_morto") and principal.esta_morto():
		return false
	return true


func abrir() -> void:
	if not pode_pausar():
		return
	aberto = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE   # para conseguir clicar
	_painel.visible = true
	pausa_mudou.emit(true)


func continuar() -> void:
	if not aberto:
		return
	aberto = false
	_painel.visible = false
	get_tree().paused = false
	pausa_mudou.emit(false)


# "Tutorial": esconde o painel, mostra os cartões e, quando fecharem,
# volta para o jogo.
func abrir_tutorial() -> void:
	if not aberto:
		return
	_painel.visible = false
	await tutorial.abrir_cartoes()
	continuar()


func _process(_delta: float) -> void:
	# O "II" some quando não dá para pausar (telas abertas, tutorial...).
	_botao_pausa.visible = aberto == false and pode_pausar()


# _input vem antes da câmera: o Esc daqui não chega lá.
func _input(evento: InputEvent) -> void:
	if not (evento is InputEventKey and evento.pressed and not evento.echo):
		return
	var esc: bool = evento.is_action_pressed("ui_cancel")
	var p: bool = evento.keycode == KEY_P
	if not (esc or p):
		return
	if tutorial.rodando or tutorial.em_cartoes:
		return   # o tutorial cuida do Esc (pular / fechar cartões)
	if aberto:
		get_viewport().set_input_as_handled()
		continuar()
	elif pode_pausar():
		get_viewport().set_input_as_handled()
		abrir()


# --------------------------------------------------------------- visual
func _montar_interface() -> void:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE   # cliques "vazam" para o jogo
	add_child(raiz)

	# Botãozinho "II" (pausa), embaixo do contador de pergaminhos.
	_botao_pausa = Button.new()
	_botao_pausa.name = "BotaoPausa"
	_botao_pausa.text = "II"
	_botao_pausa.tooltip_text = "Pausa (Esc ou P)"
	_botao_pausa.focus_mode = Control.FOCUS_NONE
	_botao_pausa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_botao_pausa.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_botao_pausa.offset_top = 46
	_botao_pausa.offset_right = -16
	_botao_pausa.custom_minimum_size = Vector2(56, 48)
	if DisplayServer.is_touchscreen_available():
		_botao_pausa.custom_minimum_size = Vector2(84, 72)   # dedo é maior que o mouse
	_botao_pausa.pressed.connect(abrir)
	# Visual Hand-Painted 2D: botão redondo azul-noite com borda dourada.
	for estado in ["normal", "hover", "pressed", "focus"]:
		var eb := StyleBoxFlat.new()
		eb.bg_color = Color(0.10, 0.08, 0.22, 0.78)
		if estado == "hover":
			eb.bg_color = Color(0.20, 0.16, 0.38, 0.88)
		elif estado == "pressed":
			eb.bg_color = Color(0.30, 0.22, 0.48, 0.92)
		eb.border_color = Color(0.95, 0.78, 0.40, 0.95)
		eb.set_border_width_all(2)
		eb.set_corner_radius_all(14)
		eb.shadow_color = Color(0.03, 0.02, 0.06, 0.35)
		eb.shadow_size = 5
		_botao_pausa.add_theme_stylebox_override(estado, eb)
	_botao_pausa.add_theme_color_override("font_color", Color(1.0, 0.90, 0.60))
	raiz.add_child(_botao_pausa)

	# Painel da pausa: fundo escuro + caixa no meio.
	_painel = ColorRect.new()
	_painel.name = "PainelPausa"
	(_painel as ColorRect).color = Color(0.05, 0.02, 0.08, 0.6)
	_painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel.visible = false
	raiz.add_child(_painel)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel.add_child(centro)

	var caixa := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.11, 0.09, 0.24, 0.96)
	estilo.border_color = Color(0.95, 0.78, 0.40, 0.95)
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(22)
	estilo.shadow_color = Color(0.02, 0.01, 0.05, 0.5)
	estilo.shadow_size = 14
	estilo.set_content_margin_all(28)
	caixa.add_theme_stylebox_override("panel", estilo)
	caixa.custom_minimum_size = Vector2(380, 0)
	centro.add_child(caixa)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 16)
	caixa.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "PAUSA"
	titulo.theme_type_variation = "TituloGrande"   # Press Start 2P, do tema
	titulo.add_theme_color_override("font_color", COR_DESTAQUE)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(titulo)

	_botao_continuar = Button.new()
	_botao_continuar.name = "BotaoContinuar"
	_botao_continuar.text = "Continuar"
	_botao_continuar.focus_mode = Control.FOCUS_NONE
	_botao_continuar.pressed.connect(continuar)
	coluna.add_child(_botao_continuar)

	_botao_tutorial = Button.new()
	_botao_tutorial.name = "BotaoTutorial"
	_botao_tutorial.text = "Tutorial"
	_botao_tutorial.focus_mode = Control.FOCUS_NONE
	_botao_tutorial.pressed.connect(abrir_tutorial)
	coluna.add_child(_botao_tutorial)

	var dica := Label.new()
	dica.text = "Esc ou P: continuar"
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.modulate = Color(1, 1, 1, 0.75)
	dica.visible = not DisplayServer.is_touchscreen_available()   # celular não tem teclado
	coluna.add_child(dica)
