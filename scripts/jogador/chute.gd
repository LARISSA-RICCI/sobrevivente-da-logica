extends Node
# ---------------------------------------------------------------------------
# CHUTE MANUAL: um golpe que VOCÊ aperta (o tiro continua automático).
#
#   - Teclado: F  ·  Mouse: botão direito  ·  Celular: botão "Chutar"
#     (todos apertam a mesma ação "chutar", criada no project.godot).
#   - Acerta TODOS os bugs a até 'alcance' metros dela, tira 'dano' de vida
#     de cada um e empurra eles para longe (knockback).
#   - Depois de chutar, espera 'recarga' segundos para chutar de novo.
#   - Feedback: ela dá um "tranco" para a frente e sai uma faísca no bug.
#
# Este nó é filho do Jogador, então "get_parent()" é a própria personagem.
# ---------------------------------------------------------------------------

signal chutou(acertos: int)   # avisa quantos bugs o chute acertou (usado nos testes)

@export var alcance: float = 1.5      # metros (medido no chão, sem contar a altura)
@export var dano: int = 2             # o tiro faz 1; o Bug tem 3 de vida
@export var forca: float = 12.0       # velocidade do empurrão (m/s), freia sozinho
@export var recarga: float = 0.5      # segundos entre um chute e outro

var _espera: float = 0.0
var _faisca: Texture2D = preload("res://assets/sprites/cenario/faisca.png")

@onready var jogadora: CharacterBody3D = get_parent()


func _process(delta: float) -> void:
	_espera -= delta
	if Input.is_action_just_pressed("chutar"):
		chutar()


# Faz o chute. Devolve quantos bugs acertou (0 se ainda estava na recarga).
func chutar() -> int:
	if _espera > 0.0 or jogadora.esta_morto():
		return 0
	_espera = recarga
	var centro := jogadora.global_position
	var acertos := 0
	var mais_perto: Node3D = null
	for bug in get_tree().get_nodes_in_group("inimigos"):
		var para_o_bug: Vector3 = bug.global_position - centro
		para_o_bug.y = 0.0
		if para_o_bug.length() > alcance:
			continue
		# Bug em cima dela (distância ~0)? Empurra para a frente da câmera.
		var direcao: Vector3 = para_o_bug.normalized() if para_o_bug.length() > 0.05 \
			else -jogadora.camera.global_transform.basis.z
		if bug.has_method("empurrar"):
			bug.empurrar(direcao * forca)
		_soltar_faisca(bug.global_position + Vector3(0, 0.5, 0))
		bug.receber_dano(dano)          # pode matar o bug: por isso vem por último
		acertos += 1
		if mais_perto == null or para_o_bug.length() < (mais_perto.global_position - centro).length():
			mais_perto = bug
	_tranco(mais_perto)
	chutou.emit(acertos)
	return acertos


# "Tranco": o desenho dela vai um pouquinho na direção do chute e volta.
func _tranco(alvo: Node3D) -> void:
	var modelo: Node3D = jogadora.modelo
	var direcao: Vector3 = -jogadora.camera.global_transform.basis.z
	if is_instance_valid(alvo):
		direcao = alvo.global_position - jogadora.global_position
	direcao.y = 0.0
	direcao = direcao.normalized() * 0.3
	var t := modelo.create_tween()
	t.tween_property(modelo, "position", direcao, 0.06)
	t.tween_property(modelo, "position", Vector3.ZERO, 0.12)


# Faísca pixel art que cresce e some no lugar do golpe.
func _soltar_faisca(onde: Vector3) -> void:
	var s := Sprite3D.new()
	s.texture = _faisca
	s.pixel_size = 0.05
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.shaded = false
	s.no_depth_test = true          # aparece mesmo se o bug estiver atrás dela
	jogadora.get_parent().add_child(s)
	s.global_position = onde
	var t := s.create_tween().set_parallel()
	t.tween_property(s, "scale", Vector3.ONE * 2.2, 0.18)
	t.tween_property(s, "modulate:a", 0.0, 0.18)
	t.chain().tween_callback(s.queue_free)
