extends CharacterBody2D
# ---------------------------------------------------------------------------
# JOANINHA (inimigo da fase de plataforma): anda de um lado para o outro e
# vira quando bate numa parede ou chega na beirada de um buraco.
#   - Pisou em cima dela (caindo)? Ela fica amassada e você ganha XP.
#   - Encostou de lado? Você perde um pouco de vida e é empurrada.
# A origem do nó fica nos pés dela.
# ---------------------------------------------------------------------------

@export var velocidade: float = 42.0
@export var dano: int = 10
@export var xp_ao_pisar: int = 2

var fase: Node                  # a fase avisa quem ganhou XP / levou dano
var _direcao: float = -1.0
var _amassada: bool = false
var _relogio: float = 0.0
var _sprite: Sprite2D
var _olho_no_chao: RayCast2D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/sprites/plataforma/joaninha.png")
	_sprite.hframes = 3
	_sprite.offset = Vector2(0, -13)
	add_child(_sprite)
	var forma := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(28, 20)
	forma.shape = r
	forma.position = Vector2(0, -10)
	add_child(forma)
	# "olho" que olha o chão logo à frente (para não cair nos buracos)
	_olho_no_chao = RayCast2D.new()
	_olho_no_chao.position = Vector2(-16, -4)
	_olho_no_chao.target_position = Vector2(0, 16)
	add_child(_olho_no_chao)
	# área que percebe a jogadora
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var forma_area := CollisionShape2D.new()
	var ra := RectangleShape2D.new()
	ra.size = Vector2(30, 22)
	forma_area.shape = ra
	forma_area.position = Vector2(0, -11)
	area.add_child(forma_area)
	area.body_entered.connect(_ao_encostar)
	add_child(area)


func _physics_process(delta: float) -> void:
	if _amassada:
		return
	# só começa a andar quando a jogadora chega perto (fica no lugar planejado)
	var jogadora: Node2D = fase.jogadora if fase else null
	if jogadora and absf(jogadora.global_position.x - global_position.x) > 520.0:
		return
	_relogio += delta
	velocity.x = _direcao * velocidade
	velocity.y = minf(velocity.y + 1400.0 * delta, 600.0)
	move_and_slide()
	if is_on_wall() or (is_on_floor() and not _olho_no_chao.is_colliding()):
		_direcao = -_direcao
	_olho_no_chao.position.x = 16.0 * _direcao
	_sprite.flip_h = _direcao < 0.0
	_sprite.frame = int(_relogio * 6.0) % 2


func _ao_encostar(corpo: Node2D) -> void:
	if _amassada or not corpo.is_in_group("jogadora_2d"):
		return
	# Pisão = ela está caindo e os pés estão acima do meio da joaninha.
	var pisou: bool = corpo.velocity.y > 0.0 and corpo.global_position.y < global_position.y - 8.0
	if pisou:
		amassar()
		corpo.quicar()
		if fase:
			fase.ganhar_xp(xp_ao_pisar, global_position + Vector2(0, -24))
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
