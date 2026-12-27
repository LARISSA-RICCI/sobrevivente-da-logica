extends Node
# ---------------------------------------------------------------------------
# CHUTE MANUAL: um golpe que VOCÊ aperta (o tiro continua automático).
#
#   - Teclado: F  ·  Mouse: botão direito  ·  Celular: botão "Chutar"
#     (todos apertam a mesma ação "chutar", criada no project.godot).
#   - Acerta TODOS os bugs a até 'alcance' metros dela, tira 'dano' de vida
#     de cada um e empurra eles para longe (knockback).
#   - Depois de chutar, espera 'recarga' segundos para chutar de novo.
#   - Feedback: ela se agacha e avança, sai um arco de faíscas, o texto
#     "CHUTE!" flutua no acerto, e um indicador mostra a recarga.
#
# Este nó é filho do Jogador, então "get_parent()" é a própria personagem.
# ---------------------------------------------------------------------------

signal chutou(acertos: int)   # avisa quantos bugs o chute acertou (usado nos testes)
signal recarga_mudou(fracao: float)  # 1 = acabou de chutar, 0 = pronto de novo

@export var alcance: float = 2.5      # metros (medido no chão, sem contar a altura)
@export var dano: int = 3             # bug comum tem 3 de vida: 1 chute derruba
@export var forca: float = 14.0       # velocidade do empurrão (m/s), freia sozinho
@export var recarga: float = 0.5      # segundos entre um chute e outro

var _espera: float = 0.0
var _faisca: Texture2D = preload("res://assets/sprites/cenario/faisca.png")
var _fonte: Font = preload("res://assets/fontes/PressStart2P-Regular.ttf")
var _indicador: Control
var _barra_recarga: ColorRect
var _rotulo_recarga: Label

@onready var jogadora: CharacterBody3D = get_parent()


func _ready() -> void:
	_montar_indicador()


func _process(delta: float) -> void:
	var antes := _espera
	_espera -= delta
	if Input.is_action_just_pressed("chutar"):
		chutar()
	if antes > 0.0 or _espera > -0.05:
		_atualizar_indicador()


# Fração da recarga que ainda falta (1 = acabou de chutar, 0 = pode de novo).
func fracao_recarga() -> float:
	if recarga <= 0.0:
		return 0.0
	return clampf(_espera / recarga, 0.0, 1.0)


# Faz o chute. Devolve quantos bugs acertou (0 se ainda estava na recarga).
func chutar() -> int:
	if _espera > 0.0 or jogadora.esta_morto():
		return 0
	_espera = recarga
	var centro := jogadora.global_position
	var acertos := 0
	var mais_perto: Node3D = null
	for bug in get_tree().get_nodes_in_group("inimigos"):
		if not is_instance_valid(bug):
			continue
		if bug.has_method("esta_afogando") and bug.esta_afogando():
			continue
		var para_o_bug: Vector3 = bug.global_position - centro
		para_o_bug.y = 0.0
		# Chefes são grandes: o alcance conta a partir da "casca" deles.
		if para_o_bug.length() > alcance + float(bug.get_meta("raio", 0.0)):
			continue
		# Bug em cima dela (distância ~0)? Empurra para a frente da câmera.
		var direcao: Vector3 = para_o_bug.normalized() if para_o_bug.length() > 0.05 \
			else -jogadora.camera.global_transform.basis.z
		if bug.has_method("empurrar"):
			bug.empurrar(direcao * forca)
		soltar_faisca(bug.global_position + Vector3(0, 0.5, 0))
		texto_flutuante(bug.global_position + Vector3(0, 1.15, 0), "CHUTE!")
		bug.receber_dano(dano)          # pode matar o bug: por isso vem por último
		acertos += 1
		if mais_perto == null or para_o_bug.length() < (mais_perto.global_position - centro).length():
			mais_perto = bug
	_pose_e_arco(mais_perto)
	_atualizar_indicador()
	recarga_mudou.emit(fracao_recarga())
	chutou.emit(acertos)
	return acertos


# Agacha, avança e solta o arco de faíscas na direção do chute.
func _pose_e_arco(alvo: Node3D) -> void:
	var direcao: Vector3 = -jogadora.camera.global_transform.basis.z
	if is_instance_valid(alvo):
		direcao = alvo.global_position - jogadora.global_position
	direcao.y = 0.0
	if direcao.length() < 0.05:
		direcao = -jogadora.camera.global_transform.basis.z
	direcao = direcao.normalized()
	var modelo: Node3D = jogadora.modelo
	if modelo.has_method("pose_chute"):
		modelo.pose_chute()
	var tranco := direcao * 0.45
	var t := modelo.create_tween()
	t.tween_property(modelo, "position", tranco, 0.07)
	t.tween_property(modelo, "position", Vector3.ZERO, 0.16)
	_soltar_arco(jogadora.global_position + Vector3(0, 0.7, 0), direcao)


# Arco de faíscas à frente dela, para o chute aparecer de longe.
func _soltar_arco(origem: Vector3, direcao: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var lado := Vector3.UP.cross(direcao).normalized()
	if lado.length() < 0.2:
		lado = Vector3.RIGHT
	var pai: Node = jogadora.get_parent()
	for i in 7:
		var t := (i / 6.0) - 0.5          # -0.5 ... 0.5
		var onde := origem + direcao * 1.1 + lado * (t * 1.4) + Vector3(0, 0.55 - absf(t) * 0.7, 0)
		var s := Sprite3D.new()
		s.texture = _faisca
		s.pixel_size = 0.045
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.shaded = false
		s.no_depth_test = true
		s.modulate = Color(1.0, 0.92, 0.35, 1.0)
		pai.add_child(s)
		s.global_position = origem + direcao * 0.3
		var tw := s.create_tween()
		tw.tween_property(s, "global_position", onde, 0.10)
		tw.parallel().tween_property(s, "scale", Vector3.ONE * 1.8, 0.10)
		tw.tween_property(s, "modulate:a", 0.0, 0.14)
		tw.tween_callback(s.queue_free)


# Faísca pixel art que cresce e some no lugar do golpe.
func soltar_faisca(onde: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var s := Sprite3D.new()
	s.texture = _faisca
	s.pixel_size = 0.055
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.shaded = false
	s.no_depth_test = true          # aparece mesmo se o bug estiver atrás dela
	s.modulate = Color(1.0, 0.95, 0.45, 1.0)
	jogadora.get_parent().add_child(s)
	s.global_position = onde
	var t := s.create_tween().set_parallel()
	t.tween_property(s, "scale", Vector3.ONE * 2.6, 0.2)
	t.tween_property(s, "modulate:a", 0.0, 0.2)
	t.chain().tween_callback(s.queue_free)


# Texto que sobe e some ("CHUTE!", "PISÃO!").
func texto_flutuante(onde: Vector3, texto: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var l := Label3D.new()
	l.text = texto
	l.font = _fonte
	l.font_size = 42
	l.outline_size = 10
	l.outline_modulate = Color(0.15, 0.08, 0.1, 1)
	l.modulate = Color(1.0, 0.86, 0.2, 1)
	l.pixel_size = 0.012
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.shaded = false
	jogadora.get_parent().add_child(l)
	l.global_position = onde
	var t := l.create_tween()
	t.tween_property(l, "global_position", onde + Vector3(0, 0.7, 0), 0.45)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.45)
	t.tween_callback(l.queue_free)


func _montar_indicador() -> void:
	# Barrinha discreta no canto: aparece só enquanto o chute recarrega.
	# mouse_filter IGNORE para não "comer" o clique direito do chute.
	var camada := CanvasLayer.new()
	camada.layer = 11
	camada.name = "IndicadorChute"
	add_child(camada)
	_indicador = Control.new()
	_indicador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_indicador.anchor_left = 1.0
	_indicador.anchor_top = 1.0
	_indicador.anchor_right = 1.0
	_indicador.anchor_bottom = 1.0
	_indicador.offset_left = -210.0
	_indicador.offset_top = -28.0
	_indicador.offset_right = -20.0
	_indicador.offset_bottom = -10.0
	_indicador.visible = false
	camada.add_child(_indicador)

	var fundo := ColorRect.new()
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.color = Color(0.15, 0.08, 0.12, 0.75)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_indicador.add_child(fundo)

	_barra_recarga = ColorRect.new()
	_barra_recarga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra_recarga.color = Color(1.0, 0.82, 0.28, 0.95)
	_barra_recarga.set_anchors_preset(Control.PRESET_FULL_RECT)
	_indicador.add_child(_barra_recarga)

	_rotulo_recarga = Label.new()
	_rotulo_recarga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotulo_recarga.text = "CHUTE"
	_rotulo_recarga.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_recarga.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rotulo_recarga.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rotulo_recarga.add_theme_font_size_override("font_size", 8)
	_indicador.add_child(_rotulo_recarga)


func _atualizar_indicador() -> void:
	var fracao := fracao_recarga()
	recarga_mudou.emit(fracao)
	if _indicador:
		# No toque o botão "Chutar" já escurece; no PC a barrinha aparece.
		var toque := DisplayServer.is_touchscreen_available() \
			or get_tree().root.has_meta("simular_toque")
		_indicador.visible = fracao > 0.0 and not toque
		if _barra_recarga:
			_barra_recarga.anchor_right = fracao
	var botao := get_tree().get_first_node_in_group("botao_chutar")
	if botao is CanvasItem:
		(botao as CanvasItem).modulate = Color(0.45, 0.45, 0.55, 0.85) if fracao > 0.0 \
			else Color(1, 1, 1, 0.85)
