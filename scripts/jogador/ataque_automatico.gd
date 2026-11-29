extends Node
# ---------------------------------------------------------------------------
# ATAQUE AUTOMÁTICO: de tempos em tempos, dispara um projétil no inimigo
# mais próximo. Você só precisa se mexer!
#
# Este nó é filho do Jogador, então "get_parent()" é a própria personagem.
# (Mesma lógica da versão 2D, só que agora com Vector3.)
# ---------------------------------------------------------------------------

@export var cena_projetil: PackedScene
@export var intervalo: float = 0.8     # segundos entre um tiro e outro
@export var alcance: float = 14.0      # só atira em inimigos até essa distância (metros)
@export var dano: int = 1

var _temporizador: Timer


func _ready() -> void:
	# Cria um Timer (cronômetro) por código e liga o "timeout" (tempo acabou)
	# à função _atirar.
	_temporizador = Timer.new()
	_temporizador.wait_time = intervalo
	_temporizador.autostart = true
	_temporizador.timeout.connect(_atirar)
	add_child(_temporizador)


# Deixa o ataque mais rápido (usado quando a jogadora sobe de nível).
func acelerar(fator: float) -> void:
	intervalo = maxf(0.25, intervalo * fator)
	_temporizador.wait_time = intervalo


func _atirar() -> void:
	var jogador: Node3D = get_parent()
	var origem: Vector3 = jogador.ponto_central()
	var alvo := _inimigo_mais_proximo(origem)
	if alvo == null or cena_projetil == null:
		return

	var projetil := cena_projetil.instantiate()
	# Mira no meio do corpo do inimigo (um pouco acima dos pés).
	var ponto_alvo: Vector3 = alvo.global_position + Vector3(0, 0.5, 0)
	projetil.direcao = (ponto_alvo - origem).normalized()
	projetil.dano = dano
	# Coloca o projétil na mesma cena em que a jogadora está (e não dentro dela),
	# para ele não andar junto com ela.
	jogador.get_parent().add_child(projetil)
	projetil.global_position = origem


# Procura o inimigo mais perto: percorre todos e guarda o de menor distância.
func _inimigo_mais_proximo(origem: Vector3) -> Node3D:
	var mais_proximo: Node3D = null
	var menor_distancia := alcance
	for inimigo in get_tree().get_nodes_in_group("inimigos"):
		var distancia := origem.distance_to(inimigo.global_position)
		if distancia < menor_distancia:
			menor_distancia = distancia
			mais_proximo = inimigo
	return mais_proximo
