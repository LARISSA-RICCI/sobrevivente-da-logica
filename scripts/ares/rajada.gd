class_name Rajada
extends InimigoAr
# ---------------------------------------------------------------------------
# RAJADA : Inimigo  (herda de InimigoAr)
# Pássaro de vento azul e branco. Voa em zigue-zague em volta da Lex e, de
# vez em quando, mergulha e lança uma PENA CORTANTE brilhante.
# ---------------------------------------------------------------------------

const VELOCIDADE := 4.2
const ALCANCE_ATAQUE := 13.0

var _tempo: float = 0.0
var _angulo: float = 0.0
var _recarga: float = 2.5
var _mergulho: float = 0.0
var _asa_esq: Node3D
var _asa_dir: Node3D
var altura_voo: float = 2.3


func _init() -> void:
	nome = "Rajada"
	tipo = "Ar"
	vida = 4
	vida_maxima = 4


func _ready() -> void:
	super._ready()
	_tempo = randf() * TAU
	_angulo = randf() * TAU
	_recarga = randf_range(1.5, 3.0)
	colisor(0.7, 0.2)


func altura_do_rotulo() -> float:
	return 1.5


func _montar_visual() -> void:
	super._montar_visual()
	var azul := material(Color(0.25, 0.55, 0.98))
	var azul_claro := material(Color(0.55, 0.8, 1.0))
	var branco := material(Color(0.98, 0.99, 1.0))
	# corpo
	peca(modelo, esfera(0.42), azul, Vector3(0, 0, 0), Vector3(0.9, 0.8, 1.35))
	peca(modelo, esfera(0.3), branco, Vector3(0, -0.12, 0.12), Vector3(0.8, 0.6, 1.1))
	# cabeça
	peca(modelo, esfera(0.28), azul_claro, Vector3(0, 0.2, 0.48))
	var bico := CylinderMesh.new()
	bico.top_radius = 0.0
	bico.bottom_radius = 0.09
	bico.height = 0.32
	bico.radial_segments = 6
	peca(modelo, bico, material(Color(1.0, 0.72, 0.2)), Vector3(0, 0.16, 0.82), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	var olho := material(Color(0.08, 0.06, 0.15))
	peca(modelo, esfera(0.06, 6, 4), olho, Vector3(-0.14, 0.27, 0.66))
	peca(modelo, esfera(0.06, 6, 4), olho, Vector3(0.14, 0.27, 0.66))
	# topete
	peca(modelo, esfera(0.1), branco, Vector3(0, 0.48, 0.4), Vector3(0.6, 1.4, 1.2), Vector3(-0.5, 0, 0))
	# asas (giram para bater)
	_asa_esq = Node3D.new()
	_asa_dir = Node3D.new()
	modelo.add_child(_asa_esq)
	modelo.add_child(_asa_dir)
	for lado in [-1.0, 1.0]:
		var asa: Node3D = _asa_esq if lado < 0.0 else _asa_dir
		peca(asa, esfera(0.5), azul, Vector3(lado * 0.62, 0.05, -0.05), Vector3(1.25, 0.12, 0.55), Vector3(0, lado * 0.25, 0))
		peca(asa, esfera(0.36), branco, Vector3(lado * 1.15, 0.04, -0.18), Vector3(1.1, 0.1, 0.4), Vector3(0, lado * 0.5, 0))
	# cauda
	peca(modelo, esfera(0.3), branco, Vector3(0, 0.05, -0.62), Vector3(0.9, 0.1, 1.0))


func _physics_process(delta: float) -> void:
	if morrendo:
		return
	_tempo += delta
	_angulo += delta * 0.9
	if is_instance_valid(jogador):
		# zigue-zague: circula a Lex mudando o raio
		var raio := 6.0 + sin(_tempo * 2.3) * 2.2
		var centro := jogador.global_position
		var destino := centro + Vector3(cos(_angulo) * raio, 0, sin(_angulo) * raio)
		if _mergulho > 0.0:
			_mergulho -= delta
			destino = centro
		var passo := destino - global_position
		passo.y = 0.0
		if passo.length() > 0.05:
			global_position += passo.normalized() * minf(passo.length(), VELOCIDADE * delta * (2.0 if _mergulho > 0.0 else 1.0))
			modelo.rotation.y = lerp_angle(modelo.rotation.y, atan2(passo.x, passo.z), 6.0 * delta)
	aplicar_empurrao(delta)
	if fase and fase.has_method("altura_do_chao"):
		var chao: float = fase.altura_do_chao(global_position.x, global_position.z)
		if chao < -100.0:
			chao = 0.0
			if fase.has_method("ponto_seguro_mais_perto"):
				chao = fase.ponto_seguro_mais_perto(global_position).y
		var alvo_y: float = chao + altura_voo + sin(_tempo * 3.1) * 0.35 - (1.2 if _mergulho > 0.0 else 0.0)
		global_position.y = lerpf(global_position.y, alvo_y, minf(1.0, 3.0 * delta))
	# bate as asas
	var batida := sin(_tempo * 14.0) * 0.55
	if _asa_esq:
		_asa_esq.rotation.z = -batida
		_asa_dir.rotation.z = batida

	_recarga -= delta
	if _recarga <= 0.0 and distancia_ate_jogador() < ALCANCE_ATAQUE:
		atacar()
		_recarga = randf_range(3.0, 4.2)


# POLIMORFISMO: o ataque da Rajada é a PENA CORTANTE (projétil que dá dano).
func atacar() -> void:
	if morrendo or not is_instance_valid(jogador):
		return
	_mergulho = 0.6
	var dir: Vector3 = (jogador.ponto_central() - (global_position + Vector3(0, 0.2, 0))).normalized()
	if fase and fase.has_method("criar_pena"):
		fase.criar_pena(global_position + Vector3(0, 0.2, 0) + dir * 0.7, dir)
	texto_flutuante("PENA CORTANTE!", Color("ffe066"), 1.3)
