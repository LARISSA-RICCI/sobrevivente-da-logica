extends Node3D
# ---------------------------------------------------------------------------
# GEMA DE XP: solta pelos inimigos. Quando a jogadora chega perto, a gema é
# puxada até ela e vira XP. Enquanto espera, fica brilhando e flutuando.
# ---------------------------------------------------------------------------

@export var valor: int = 1               # quanto XP vale
@export var raio_atracao: float = 3.5    # a partir de qual distância ela é puxada (metros)
@export var raio_coleta: float = 0.6     # distância para contar como coletada
@export var velocidade: float = 10.0

var _jogador: Node3D
var _tempo: float = 0.0
var _sendo_puxada: bool = false

@onready var visual: Sprite3D = $Visual


func _ready() -> void:
	_jogador = get_tree().get_first_node_in_group("jogador")
	_tempo = randf() * TAU


func _process(delta: float) -> void:
	# Animação: o brilho passeia pela gema (4 quadros) e ela sobe/desce de leve.
	_tempo += delta
	visual.frame = int(_tempo * 6.0) % visual.hframes
	visual.position.y = sin(_tempo * 3.0) * 0.1

	if not is_instance_valid(_jogador):
		return
	# A gema voa até o peito da jogadora.
	var alvo: Vector3 = _jogador.ponto_central()
	var distancia := global_position.distance_to(alvo)

	if distancia < raio_coleta:
		_jogador.ganhar_xp(valor)
		queue_free()
	elif distancia < raio_atracao or _sendo_puxada:
		# Depois que começou a ser puxada, vai até o fim (não "desiste").
		_sendo_puxada = true
		global_position = global_position.move_toward(alvo, velocidade * delta)
