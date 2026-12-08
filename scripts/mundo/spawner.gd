extends Node
# ---------------------------------------------------------------------------
# SPAWNER: cria inimigos aos poucos, num ANEL em volta da jogadora (longe o
# bastante para ela ter tempo de reagir).
# Quanto mais tempo passa, mais rápido e em maior quantidade eles aparecem.
# ---------------------------------------------------------------------------

@export var cena_inimigo: PackedScene        # qual inimigo criar
@export var distancia_spawn: float = 18.0    # raio do anel, em metros
@export var limite_arena: float = MapaVila.LIMITE_SPAWN  # não cria bugs fora da arena (66 m)
@export var intervalo_inicial: float = 1.2   # segundos entre ondas no começo
@export var intervalo_minimo: float = 0.25   # o mais rápido que pode ficar
@export var max_inimigos: int = 120          # limite para o jogo não travar

# Enquanto um CHEFE está na arena, os bugs comuns vêm bem mais devagar
# (o gerenciador de missões liga e desliga).
var modo_chefe: bool = false
const MAX_COM_CHEFE := 10

var _tempo: float = 0.0       # há quanto tempo o spawner está rodando
var _contagem: float = 1.0    # segundos até a próxima onda
var _jogador: Node3D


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
	# Vila, depois do tutorial: os primeiros ~20 s são mais calmos
	# (ondas mais espaçadas, 1 bug por vez), para ela olhar os pergaminhos.
	if _tempo < 20.0 and _esta_na_vila():
		_contagem = maxf(_contagem, intervalo_inicial * 2.0)
		quantidade = 1
	if modo_chefe:
		_contagem = maxf(_contagem, 2.6)
		quantidade = 1
		if get_tree().get_nodes_in_group("inimigos").size() >= MAX_COM_CHEFE:
			return
	for i in quantidade:
		if get_tree().get_nodes_in_group("inimigos").size() >= max_inimigos:
			return
		_criar_inimigo()


func _criar_inimigo() -> void:
	var inimigo := cena_inimigo.instantiate()
	inimigo.position = _posicao_spawn()
	# Adiciona o inimigo na mesma cena onde o spawner está.
	get_parent().add_child(inimigo)


# Sorteia um ponto no anel em volta da jogadora, dentro da arena, FORA
# do lago (água e deck) e FORA das casas, barracas e do poço (mapa_vila.gd).
# Se cair num lugar proibido, tenta de novo; no fim empurra o ponto para a
# beira de fora do lago (e, se ainda cair numa casa, tenta mais longe).
func _posicao_spawn() -> Vector3:
	var posicao := Vector3.ZERO
	for tentativa in 12:
		# Escolhe um ângulo aleatório (0 a 360 graus, em radianos) em volta da jogadora.
		var angulo := randf() * TAU
		# Vector3.FORWARD girado no eixo Y = um ponto no anel, no chão.
		var deslocamento := Vector3.FORWARD.rotated(Vector3.UP, angulo) * distancia_spawn
		posicao = _jogador.global_position + deslocamento
		# clampf "prende" o valor entre um mínimo e um máximo (fica dentro da arena).
		posicao.x = clampf(posicao.x, -limite_arena, limite_arena)
		posicao.z = clampf(posicao.z, -limite_arena, limite_arena)
		posicao.y = 0.0
		if not ZonaSegura.proibida_para_spawn(posicao) and not MapaVila.dentro_de_construcao(posicao):
			return posicao
	posicao = ZonaSegura.empurrar_para_fora(posicao)
	var passo := 0
	while MapaVila.dentro_de_construcao(posicao) and passo < 12:
		# anda para longe da construção (em direção à jogadora) até achar chão livre
		posicao = posicao.move_toward(Vector3(_jogador.global_position.x, 0.0, _jogador.global_position.z), 1.5)
		passo += 1
	return posicao


func _esta_na_vila() -> bool:
	var fases := get_parent().get_node_or_null("GerenciadorFases")
	return fases != null and fases.fase_atual == 0
