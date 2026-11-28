extends CharacterBody2D
# ---------------------------------------------------------------------------
# BUG: o inimigo básico. Ele persegue a jogadora e causa dano ao encostar.
# (Todo programador conhece esse inimigo. 🐛)
# ---------------------------------------------------------------------------

@export var velocidade: float = 40.0
@export var vida: int = 3
@export var dano: int = 8                    # dano causado ao encostar
@export var intervalo_dano: float = 0.8      # tempo entre um golpe e outro
@export var distancia_ataque: float = 12.0   # a que distância ele "encosta"
@export var cena_gema: PackedScene           # gema de XP que ele solta ao morrer

var _jogador: Node2D
var _recarga: float = 0.0
var _morrendo: bool = false

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	# Etiqueta para a jogadora (e o ataque automático) encontrarem os inimigos.
	add_to_group("inimigos")
	# Procura quem tem a etiqueta "jogador".
	_jogador = get_tree().get_first_node_in_group("jogador")
	# Cada bug anda numa velocidade um pouquinho diferente, para não virarem uma bolinha só.
	velocidade *= randf_range(0.85, 1.15)


func _physics_process(delta: float) -> void:
	# is_instance_valid evita erro caso a jogadora não exista mais.
	if _morrendo or not is_instance_valid(_jogador):
		return

	# Vetor que aponta de mim até a jogadora.
	var ate_jogador: Vector2 = _jogador.global_position - global_position
	var distancia := ate_jogador.length()

	# normalized() deixa o vetor com tamanho 1: só a direção.
	velocity = ate_jogador.normalized() * velocidade
	move_and_slide()
	sprite.flip_h = ate_jogador.x < 0.0

	# Contagem regressiva do tempo de recarga do golpe.
	_recarga -= delta
	if distancia < distancia_ataque and _recarga <= 0.0:
		_jogador.receber_dano(dano)
		_recarga = intervalo_dano


# Chamada pelo projétil quando ele acerta este inimigo.
func receber_dano(quantidade: int) -> void:
	if _morrendo:
		return
	vida -= quantidade
	_piscar()
	if vida <= 0:
		_morrer()


# Pisca em branco rapidinho para mostrar que levou dano.
func _piscar() -> void:
	sprite.modulate = Color(3, 3, 3)   # valor > 1 deixa mais claro
	var tween := create_tween()
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)


func _morrer() -> void:
	_morrendo = true
	# Solta a gema de XP (se a cena da gema foi configurada).
	if cena_gema != null:
		var gema := cena_gema.instantiate()
		gema.position = global_position
		# call_deferred = "faça isso no fim do quadro". Necessário porque
		# estamos no meio de um cálculo de física e o Godot não deixa criar
		# objetos físicos nesse instante.
		get_parent().call_deferred("add_child", gema)
	queue_free()   # remove o inimigo do jogo
