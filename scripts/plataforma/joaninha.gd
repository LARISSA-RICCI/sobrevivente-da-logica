extends CharacterBody3D
# ---------------------------------------------------------------------------
# JOANINHA (inimigo da fase de plataforma): anda de um lado para o outro e
# vira quando bate numa parede ou chega na beirada de um buraco.
#   - Pisou em cima dela (caindo)? Ela fica amassada e você ganha XP.
#   - Encostou de lado? Você perde um pouco de vida e é empurrada.
# A origem do nó fica nos pés dela. Ela anda só no plano X/Y (z = 0).
# ---------------------------------------------------------------------------

const PX := 1.0 / 32.0

@export var velocidade: float = 42.0 * PX
@export var dano: int = 10
@export var xp_ao_pisar: int = 2

var fase: Node                  # a fase avisa quem ganhou XP / levou dano
var _direcao: float = -1.0
var _amassada: bool = false
var _relogio: float = 0.0
var _sprite: Sprite3D
var _olho_no_chao: RayCast3D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 8           # chão e plataformas finas
	axis_lock_linear_z = true
	_sprite = FasePlataforma.criar_sprite(
		load("res://assets/sprites/plataforma/joaninha.png"), 3)
	_sprite.position = Vector3(0, 13.0 * PX, 0.02)
	add_child(_sprite)
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(28.0 * PX, 20.0 * PX, 0.5)
	forma.shape = caixa
	forma.position = Vector3(0, 10.0 * PX, 0)
	add_child(forma)
	# "olho" que olha o chão logo à frente (para não cair nos buracos)
	_olho_no_chao = RayCast3D.new()
	_olho_no_chao.position = Vector3(-16.0 * PX, 4.0 * PX, 0)
	_olho_no_chao.target_position = Vector3(0, -16.0 * PX, 0)
	_olho_no_chao.collision_mask = 1 | 8
	add_child(_olho_no_chao)
	# área que percebe a jogadora
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var forma_area := CollisionShape3D.new()
	var ca := BoxShape3D.new()
	ca.size = Vector3(30.0 * PX, 22.0 * PX, 0.8)
	forma_area.shape = ca
	forma_area.position = Vector3(0, 11.0 * PX, 0)
	area.add_child(forma_area)
	area.body_entered.connect(_ao_encostar)
	add_child(area)


func _physics_process(delta: float) -> void:
	if _amassada:
		return
	# só começa a andar quando a jogadora chega perto (fica no lugar planejado)
	var jogadora: Node3D = fase.jogadora if fase else null
	if jogadora and absf(jogadora.global_position.x - global_position.x) > 520.0 * PX:
		return
	_relogio += delta
	velocity.x = _direcao * velocidade
	velocity.y = maxf(velocity.y - 1400.0 * PX * delta, -600.0 * PX)
	velocity.z = 0.0
	move_and_slide()
	if is_on_wall() or (is_on_floor() and not _olho_no_chao.is_colliding()):
		_direcao = -_direcao
	_olho_no_chao.position.x = 16.0 * PX * _direcao
	_sprite.flip_h = _direcao < 0.0
	_sprite.frame = int(_relogio * 6.0) % 2


func _ao_encostar(corpo: Node3D) -> void:
	if _amassada or not corpo.is_in_group("jogadora_plataforma"):
		return
	# Pisão = ela está caindo e os pés estão acima do meio da joaninha.
	var pisou: bool = corpo.velocity.y < 0.0 and corpo.global_position.y > global_position.y + 8.0 * PX
	if pisou:
		amassar()
		corpo.quicar()
		if fase:
			fase.ganhar_xp(xp_ao_pisar, global_position + Vector3(0, 24.0 * PX, 0))
	elif corpo.levar_golpe(global_position.x) and fase:
		fase.perder_vida(dano)


func amassar() -> void:
	_amassada = true
	_sprite.frame = 2
	collision_layer = 0
	var t := create_tween()
	t.tween_interval(0.5)
	t.tween_property(_sprite, "modulate:a", 0.0, 0.3)
	t.tween_callback(queue_free)
