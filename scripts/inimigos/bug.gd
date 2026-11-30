extends CharacterBody3D
# ---------------------------------------------------------------------------
# BUG: o inimigo básico. Ele persegue a jogadora e causa dano ao encostar.
# (Todo programador conhece esse inimigo. 🐛)
#
# Anda no chão (X e Z) atrás da jogadora e dá uns pulinhos enquanto anda.
# O visual é um sprite pixel art de 4 quadros (assets/sprites/inimigos/bug.png,
# gerado por scripts/ferramentas/gerar_pixel_art.py) que sempre olha para a
# câmera, como a personagem.
# ---------------------------------------------------------------------------

@export var velocidade: float = 2.6           # metros por segundo
@export var vida: int = 3
@export var dano: int = 8                     # dano causado ao encostar
@export var intervalo_dano: float = 0.8       # tempo entre um golpe e outro
@export var distancia_ataque: float = 1.1     # a que distância ele "encosta"
@export var cena_gema: PackedScene            # gema de XP que ele solta ao morrer

var _jogador: Node3D
var _recarga: float = 0.0
var _morrendo: bool = false
var _tempo: float = 0.0
var _empurrao: Vector3 = Vector3.ZERO         # velocidade extra de um chute (vai diminuindo)

@onready var modelo: Node3D = $Modelo
@onready var sprite: Sprite3D = $Modelo/Sprite


func _ready() -> void:
	# Etiqueta para a jogadora (e o ataque automático) encontrarem os inimigos.
	add_to_group("inimigos")
	# Procura quem tem a etiqueta "jogador".
	_jogador = get_tree().get_first_node_in_group("jogador")
	# Cada bug anda numa velocidade um pouquinho diferente, para não virarem um bolo só.
	velocidade *= randf_range(0.85, 1.15)
	_tempo = randf() * TAU   # cada um pula num ritmo diferente


func _physics_process(delta: float) -> void:
	# is_instance_valid evita erro caso a jogadora não exista mais.
	if _morrendo or not is_instance_valid(_jogador):
		return

	# Vetor que aponta de mim até a jogadora (ignorando a altura).
	var ate_jogador: Vector3 = _jogador.global_position - global_position
	ate_jogador.y = 0.0
	var distancia := ate_jogador.length()

	# normalized() deixa o vetor com tamanho 1: só a direção.
	var direcao := ate_jogador.normalized()
	velocity = direcao * velocidade + _empurrao
	move_and_slide()
	# O empurrão do chute vai "freando" até sumir (move_toward = chegar perto aos poucos).
	_empurrao = _empurrao.move_toward(Vector3.ZERO, 28.0 * delta)

	# Pulinhos enquanto anda e troca de quadro (perninhas mexendo).
	_tempo += delta * 10.0
	modelo.position.y = absf(sin(_tempo)) * 0.12
	sprite.frame = int(_tempo * 0.8) % sprite.hframes

	# Contagem regressiva do tempo de recarga do golpe.
	_recarga -= delta
	# (dano 0 = bug de treino do tutorial: encosta, mas não machuca)
	if distancia < distancia_ataque and _recarga <= 0.0 and dano > 0:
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


# Pisca bem claro rapidinho e "amassa" para mostrar que levou dano.
# (modulate multiplica as cores do sprite: valores acima de 1 clareiam.)
func _piscar() -> void:
	sprite.modulate = Color(4, 4, 4)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.12)
	modelo.scale = Vector3(1.25, 0.75, 1.25)
	create_tween().tween_property(modelo, "scale", Vector3.ONE, 0.15)


# Chamada pelo chute da jogadora: joga o bug para longe dela.
# 'impulso' é uma velocidade (metros por segundo) que diminui sozinha.
func empurrar(impulso: Vector3) -> void:
	impulso.y = 0.0
	_empurrao = impulso


func _morrer() -> void:
	_morrendo = true
	# Solta a gema de XP (se a cena da gema foi configurada).
	if cena_gema != null:
		var gema := cena_gema.instantiate()
		gema.position = global_position + Vector3(0, 0.5, 0)
		# call_deferred = "faça isso no fim do quadro". Necessário porque
		# estamos no meio de um cálculo de física e o Godot não deixa criar
		# objetos físicos nesse instante.
		get_parent().call_deferred("add_child", gema)
	queue_free()   # remove o inimigo do jogo
