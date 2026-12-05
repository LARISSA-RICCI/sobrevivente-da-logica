extends CanvasLayer
# ---------------------------------------------------------------------------
# CARD DO PERGAMINHO: uma caixinha didática que aparece ao coletar um
# pergaminho. Pausa o jogo. Fecha com clique, toque, Enter ou espaço.
#
# process_mode = Sempre, para funcionar com a árvore pausada.
# ---------------------------------------------------------------------------

signal fechou

@export var espera_minima: float = 0.35

const COR_CAIXA := Color(0.23, 0.13, 0.22, 0.96)
const COR_CONTORNO := Color(0.15, 0.086, 0.12, 1)
const COR_TITULO := Color(1, 0.82, 0.4, 1)
const COR_FUNDO := Color(0.08, 0.04, 0.08, 0.55)

var _aberto: bool = false
var _pode_fechar: bool = false
var _ja_pausado: bool = false
var _mouse_antes: Input.MouseMode = Input.MOUSE_MODE_VISIBLE

var _raiz: Control
var _escurecer: ColorRect
var _caixa: PanelContainer
var _icone: TextureRect
var _titulo: Label
var _texto: Label
var _continuar: Label


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_montar()


func esta_aberto() -> bool:
	return _aberto


func mostrar(dados: Dictionary) -> void:
	_preencher(dados)
	_aberto = true
	_pode_fechar = false
	_ja_pausado = get_tree().paused
	_mouse_antes = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	_raiz.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(_raiz, "modulate:a", 1.0, 0.2)
	await get_tree().create_timer(espera_minima).timeout
	if _aberto:
		_pode_fechar = true
	# Espera a jogadora fechar (o sinal "fechou" é emitido em _fechar).
	if _aberto:
		await fechou


func _preencher(dados: Dictionary) -> void:
	var id: String = str(dados.get("id", "int"))
	var caminho := "res://assets/sprites/itens/pergaminho_mundo_%s.png" % id
	if ResourceLoader.exists(caminho):
		_icone.texture = load(caminho)
	_titulo.text = str(dados.get("titulo", ""))
	_texto.text = str(dados.get("texto", ""))


func _unhandled_input(evento: InputEvent) -> void:
	if not _aberto or not _pode_fechar:
		return
	var fecha := false
	if evento is InputEventKey and evento.pressed and not evento.echo:
		if evento.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			fecha = true
	elif evento is InputEventMouseButton and evento.pressed:
		fecha = true
	elif evento is InputEventScreenTouch and evento.pressed:
		fecha = true
	if fecha:
		get_viewport().set_input_as_handled()
		_fechar()


func _fechar() -> void:
	if not _aberto:
		return
	_aberto = false
	_pode_fechar = false
	var t := create_tween()
	t.tween_property(_raiz, "modulate:a", 0.0, 0.15)
	await t.finished
	visible = false
	if not _ja_pausado:
		get_tree().paused = false
	Input.mouse_mode = _mouse_antes
	fechou.emit()


func _montar() -> void:
	_raiz = Control.new()
	_raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_raiz)

	_escurecer = ColorRect.new()
	_escurecer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_escurecer.color = COR_FUNDO
	_raiz.add_child(_escurecer)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_raiz.add_child(centro)

	_caixa = PanelContainer.new()
	_caixa.custom_minimum_size = Vector2(560, 0)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COR_CAIXA
	estilo.border_color = COR_CONTORNO
	estilo.set_border_width_all(4)
	estilo.set_corner_radius_all(0)
	estilo.set_content_margin_all(28)
	_caixa.add_theme_stylebox_override("panel", estilo)
	centro.add_child(_caixa)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	_caixa.add_child(col)

	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 20)
	topo.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(topo)

	_icone = TextureRect.new()
	_icone.custom_minimum_size = Vector2(80, 80)
	_icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	topo.add_child(_icone)

	_titulo = Label.new()
	_titulo.theme_type_variation = &"TituloGrande"
	_titulo.add_theme_color_override("font_color", COR_TITULO)
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	topo.add_child(_titulo)

	_texto = Label.new()
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_texto)

	_continuar = Label.new()
	_continuar.text = "Clique, toque ou Enter para continuar"
	_continuar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_continuar.add_theme_font_size_override("font_size", 16)
	_continuar.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	col.add_child(_continuar)

	var pisca := create_tween().set_loops()
	pisca.tween_property(_continuar, "modulate:a", 0.25, 0.7)
	pisca.tween_property(_continuar, "modulate:a", 1.0, 0.7)
