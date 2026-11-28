extends Node
# ---------------------------------------------------------------------------
# SPAWNER: cria inimigos aos poucos, em volta da jogadora, fora da tela.
# Quanto mais tempo passa, mais rápido e em maior quantidade eles aparecem.
# ---------------------------------------------------------------------------

@export var cena_inimigo: PackedScene        # qual inimigo criar
@export var distancia_spawn: float = 380.0   # longe o bastante para ficar fora da tela
@export var intervalo_inicial: float = 1.2   # segundos entre ondas no começo
@export var intervalo_minimo: float = 0.25   # o mais rápido que pode ficar
@export var max_inimigos: int = 150          # limite para o jogo não travar

var _tempo: float = 0.0       # há quanto tempo o spawner está rodando
var _contagem: float = 1.0    # segundos até a próxima onda
var _jogador: Node2D


func _ready() -> void:
	_jogador = get_tree().get_first_node_in_group("jogador")


func _process(delta: float) -> void:
	if cena_inimigo == null or not is_instance_valid(_jogador):
		return

	_tempo += delta
	_contagem -= delta
	if _contagem > 0.0:
		return

	# Hora de uma nova onda! O intervalo diminui conforme o tempo passa.
	_contagem = maxf(intervalo_minimo, intervalo_inicial - _tempo * 0.012)

	# A cada 40 segundos entra mais 1 inimigo por onda.
	var quantidade := 1 + int(_tempo / 40.0)
	for i in quantidade:
		if get_tree().get_nodes_in_group("inimigos").size() >= max_inimigos:
			return
		_criar_inimigo()


func _criar_inimigo() -> void:
	var inimigo := cena_inimigo.instantiate()
	# Escolhe um ângulo aleatório (0 a 360 graus, em radianos) em volta da jogadora.
	var angulo := randf() * TAU
	var deslocamento := Vector2.RIGHT.rotated(angulo) * distancia_spawn
	inimigo.position = _jogador.global_position + deslocamento
	# Adiciona o inimigo na mesma cena onde o spawner está.
	get_parent().add_child(inimigo)
