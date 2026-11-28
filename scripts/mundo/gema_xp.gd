extends Node2D
# ---------------------------------------------------------------------------
# GEMA DE XP: solta pelos inimigos. Quando a jogadora chega perto, a gema é
# puxada até ela e vira XP.
# ---------------------------------------------------------------------------

@export var valor: int = 1               # quanto XP vale
@export var raio_atracao: float = 50.0   # a partir de qual distância ela é puxada
@export var raio_coleta: float = 8.0     # distância para contar como coletada
@export var velocidade: float = 140.0

var _jogador: Node2D


func _ready() -> void:
	_jogador = get_tree().get_first_node_in_group("jogador")


func _process(delta: float) -> void:
	if not is_instance_valid(_jogador):
		return
	# O ponto do "corpo" da jogadora fica um pouco acima dos pés.
	var alvo := _jogador.global_position + Vector2(0, -6)
	var distancia := global_position.distance_to(alvo)

	if distancia < raio_coleta:
		_jogador.ganhar_xp(valor)
		queue_free()
	elif distancia < raio_atracao:
		# Anda em direção à jogadora.
		global_position = global_position.move_toward(alvo, velocidade * delta)
