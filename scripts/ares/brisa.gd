class_name Brisa
extends InimigoAr
# ---------------------------------------------------------------------------
# BRISA : Inimigo  (herda de InimigoAr)
# Nuvenzinha pequena e fofa com olhinhos bravos. Flutua de um lado para o
# outro e ataca com uma rajada de vento curta que EMPURRA a Lex para trás.
# O atacar() dela é o dela: é isso que o polimorfismo mostra.
# ---------------------------------------------------------------------------

const VELOCIDADE := 2.2
const ALCANCE_ATAQUE := 9.0

var casa: Vector3 = Vector3.ZERO      # ponto em volta do qual ela flutua
var _tempo: float = 0.0
var _lado: float = 1.0
var _recarga: float = 2.0
var _sopro: float = 0.0


func _init() -> void:
	nome = "Brisa"
	tipo = "Ar"
	vida = 3
	vida_maxima = 3


func _ready() -> void:
	super._ready()
	casa = global_position
	_tempo = randf() * TAU
	_recarga = randf_range(1.2, 2.6)
	colisor(0.75, 0.7)


func altura_do_rotulo() -> float:
	return 2.0


func _montar_visual() -> void:
	super._montar_visual()
	var branco := material(Color(0.97, 0.98, 1.0))
	var sombra := material(Color(0.78, 0.86, 0.98))
	# corpo de nuvem: bolotas
	peca(modelo, esfera(0.62), branco, Vector3(0, 0.7, 0), Vector3(1.25, 0.85, 1.0))
	peca(modelo, esfera(0.42), branco, Vector3(-0.55, 0.62, 0.05))
	peca(modelo, esfera(0.46), branco, Vector3(0.55, 0.66, 0.0))
	peca(modelo, esfera(0.38), branco, Vector3(-0.2, 1.05, 0.0))
	peca(modelo, esfera(0.36), branco, Vector3(0.25, 1.02, 0.05))
	peca(modelo, esfera(0.6), sombra, Vector3(0, 0.42, 0), Vector3(1.2, 0.45, 0.95))
	# rostinho bravo virado para +Z? O modelo olha para a jogadora girando.
	var olho := material(Color(0.12, 0.08, 0.2))
	peca(modelo, esfera(0.09, 8, 5), olho, Vector3(-0.2, 0.74, 0.56))
	peca(modelo, esfera(0.09, 8, 5), olho, Vector3(0.2, 0.74, 0.56))
	var sobrancelha := material(Color(0.25, 0.2, 0.45))
	peca(modelo, BoxMesh.new(), sobrancelha, Vector3(-0.2, 0.9, 0.55), Vector3(0.26, 0.05, 0.05), Vector3(0, 0, -0.45))
	peca(modelo, BoxMesh.new(), sobrancelha, Vector3(0.2, 0.9, 0.55), Vector3(0.26, 0.05, 0.05), Vector3(0, 0, 0.45))
	var boca := material(Color(0.85, 0.3, 0.45))
	peca(modelo, BoxMesh.new(), boca, Vector3(0, 0.52, 0.6), Vector3(0.18, 0.05, 0.04))
	var bochecha := material(Color(1.0, 0.62, 0.72))
	peca(modelo, esfera(0.08, 6, 4), bochecha, Vector3(-0.38, 0.6, 0.5))
	peca(modelo, esfera(0.08, 6, 4), bochecha, Vector3(0.38, 0.6, 0.5))


func _physics_process(delta: float) -> void:
	if morrendo:
		return
	_tempo += delta
	# Flutua de um lado para o outro em volta da "casa", e a casa vai
	# chegando perto da Lex devagar.
	if is_instance_valid(jogador):
		var alvo := jogador.global_position
		var d := alvo - casa
		d.y = 0.0
		if d.length() > 5.0:
			casa += d.normalized() * VELOCIDADE * 0.6 * delta
	_lado = 1.0 if sin(_tempo * 0.7) >= 0.0 else -1.0
	var destino := casa + Vector3(sin(_tempo * 1.3) * 2.2, 0, cos(_tempo * 0.9) * 1.2)
	var passo := destino - global_position
	passo.y = 0.0
	global_position += passo * minf(1.0, 2.5 * delta)
	aplicar_empurrao(delta)
	if fase and fase.has_method("altura_do_chao"):
		var chao: float = fase.altura_do_chao(global_position.x, global_position.z)
		if chao < -100.0 and fase.has_method("ponto_seguro_mais_perto"):
			var seguro: Vector3 = fase.ponto_seguro_mais_perto(global_position)
			casa = seguro
			global_position.x = seguro.x
			global_position.z = seguro.z
			chao = seguro.y
		global_position.y = lerpf(global_position.y, chao + 0.9 + sin(_tempo * 2.2) * 0.18, minf(1.0, 4.0 * delta))
	# vira o rostinho para a Lex
	if is_instance_valid(jogador):
		var dir := direcao_para_jogador()
		modelo.rotation.y = lerp_angle(modelo.rotation.y, atan2(dir.x, dir.z), 5.0 * delta)
	_sopro = maxf(0.0, _sopro - delta)
	modelo.scale = modelo.scale.lerp(Vector3(1.15, 0.9, 1.15) if _sopro > 0.0 else Vector3.ONE, 8.0 * delta) if _sopro <= 0.0 else modelo.scale

	_recarga -= delta
	if _recarga <= 0.0 and distancia_ate_jogador() < ALCANCE_ATAQUE:
		atacar()
		_recarga = randf_range(2.6, 3.6)


# POLIMORFISMO: o ataque da Brisa é a RAJADA de vento curta (empurra a Lex).
func atacar() -> void:
	if morrendo or not is_instance_valid(jogador):
		return
	_sopro = 0.3
	modelo.scale = Vector3(0.85, 1.15, 0.85)
	var dir := direcao_para_jogador()
	if fase and fase.has_method("criar_sopro"):
		fase.criar_sopro(global_position + Vector3(0, 0.7, 0) + dir * 0.8, dir, self)
	texto_flutuante("RAJADA!", Color("bff4ff"), 1.6)
