extends CharacterBody2D
# ---------------------------------------------------------------------------
# JOGADORA NA FASE DE PLATAFORMA (2D, vista de lado).
#
# Controles: ←/→ ou A/D andam · Espaço, W ou ↑ pulam (ação "pular").
# No celular, os botões de toque "apertam" essas mesmas ações.
#
# Truques de "pulo gostoso" (comuns em jogos de plataforma):
#   - ALTURA VARIÁVEL: soltou o botão no meio do pulo = pulo mais baixo.
#   - COYOTE TIME: ainda dá para pular uns instantes depois de sair da beirada
#     (igual ao coiote do desenho, que só cai quando percebe).
#   - BUFFER DE PULO: apertou um pouquinho ANTES de encostar no chão? O pulo
#     sai assim que ela pisa.
#
# A origem do nó (posição) fica nos PÉS dela.
# ---------------------------------------------------------------------------

signal pulou

@export var velocidade: float = 190.0      # pixels por segundo
@export var aceleracao: float = 1500.0
@export var atrito: float = 1900.0
@export var gravidade: float = 1400.0
@export var forca_pulo: float = 560.0
@export var corte_do_pulo: float = 0.45     # soltou o botão: a subida cai para 45%
@export var tempo_coyote: float = 0.1
@export var tempo_buffer: float = 0.12
@export var queda_maxima: float = 720.0

var travada: bool = false        # true = não aceita controles (fim da fase)
var _coyote: float = 0.0
var _buffer: float = 0.0
var _invulneravel: float = 0.0
var _relogio: float = 0.0
var _estava_no_chao: bool = true

var sprite: Sprite2D


func _ready() -> void:
	add_to_group("jogadora_2d")
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 6.0
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/sprites/plataforma/jogadora.png")
	sprite.hframes = 8
	sprite.offset = Vector2(0, -38)            # desenho para cima: pés na origem
	add_child(sprite)
	var forma := CollisionShape2D.new()
	var retangulo := RectangleShape2D.new()
	retangulo.size = Vector2(20, 60)
	forma.shape = retangulo
	forma.position = Vector2(0, -31)
	add_child(forma)


func _physics_process(delta: float) -> void:
	_relogio += delta
	var direcao := 0.0 if travada else Input.get_axis("mover_esquerda", "mover_direita")

	# 1) andar (acelera e freia aos pouquinhos)
	if direcao != 0.0:
		velocity.x = move_toward(velocity.x, direcao * velocidade, aceleracao * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, atrito * delta)

	# 2) coyote time e buffer de pulo
	if is_on_floor():
		_coyote = tempo_coyote
	else:
		_coyote -= delta
	if not travada and Input.is_action_just_pressed("pular"):
		_buffer = tempo_buffer
	else:
		_buffer -= delta
	if _buffer > 0.0 and _coyote > 0.0:
		velocity.y = -forca_pulo
		_buffer = 0.0
		_coyote = 0.0
		_esticar(Vector2(0.8, 1.2))
		pulou.emit()
	# altura variável: soltou o botão subindo = corta o pulo
	if Input.is_action_just_released("pular") and velocity.y < 0.0:
		velocity.y *= corte_do_pulo

	# 3) gravidade (um pouco mais forte caindo: o pulo fica mais "firme")
	var g := gravidade * (1.25 if velocity.y > 0.0 else 1.0)
	velocity.y = minf(velocity.y + g * delta, queda_maxima)
	move_and_slide()

	# 4) bateu a cabeça em algo? Se for um bloco de código, ele "acorda"
	if is_on_ceiling():
		for i in get_slide_collision_count():
			var c := get_slide_collision(i)
			if c.get_normal().y > 0.5 and c.get_collider().has_method("bater"):
				c.get_collider().bater()

	# 5) pousou: "amassadinha" de leve
	if is_on_floor() and not _estava_no_chao:
		_esticar(Vector2(1.2, 0.82))
	_estava_no_chao = is_on_floor()
	sprite.scale = sprite.scale.lerp(Vector2.ONE, minf(1.0, 12.0 * delta))

	_animar(direcao)
	if _invulneravel > 0.0:
		_invulneravel -= delta
		sprite.visible = int(_invulneravel * 16.0) % 2 == 0
	else:
		sprite.visible = true


# Quadros da folha jogadora.png: 0 parada, 1-4 andando, 5 pulo, 6 queda, 7 de frente
func _animar(direcao: float) -> void:
	if travada:
		sprite.frame = 7
		return
	if direcao != 0.0:
		sprite.flip_h = direcao < 0.0
	if not is_on_floor():
		sprite.frame = 5 if velocity.y < 0.0 else 6
	elif absf(velocity.x) > 20.0:
		sprite.frame = 1 + int(_relogio * 10.0) % 4
	else:
		sprite.frame = 0


func _esticar(escala: Vector2) -> void:
	sprite.scale = escala


# Pisou numa joaninha: quica (mais alto se estiver segurando o pulo).
func quicar() -> void:
	velocity.y = -forca_pulo * (0.95 if Input.is_action_pressed("pular") else 0.6)
	_esticar(Vector2(0.85, 1.15))


# Encostou de lado num inimigo: é empurrada e fica piscando um pouco.
func levar_golpe(de_onde_x: float) -> bool:
	if _invulneravel > 0.0:
		return false
	_invulneravel = 1.2
	velocity = Vector2(signf(global_position.x - de_onde_x) * 260.0, -280.0)
	return true


func esta_invulneravel() -> bool:
	return _invulneravel > 0.0


func reaparecer(ponto: Vector2) -> void:
	global_position = ponto
	velocity = Vector2.ZERO
	_invulneravel = 1.2
