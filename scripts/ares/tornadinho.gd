class_name Tornadinho
extends InimigoAr
# ---------------------------------------------------------------------------
# TORNADINHO : Inimigo  (chefe da Fase dos Ares, herda de InimigoAr)
# Mini tornado com rosto bravo, que gira sem parar.
#
# ENCAPSULAMENTO: de tempos em tempos ele liga um ESCUDO DE CADEADO.
#   - O tiro automático (fraco) é bloqueado: aparece um X vermelho e
#     "VALOR INVÁLIDO! (dano <= 0)".
#   - Só um golpe de perto e forte, o CHUTE (F / botão direito / Chutar) ou
#     o PISÃO (pular em cima), quebra o cadeado. Aí ele fica vulnerável por
#     alguns segundos e qualquer golpe tira vida.
#
# POLIMORFISMO: de tempos em tempos aparece o banner
#   "for inimigo in inimigos: inimigo.atacar()"
# e ele chama uma Brisa e uma Rajada. O MESMO atacar() faz cada um atacar
# do seu jeito: RAJADA! (Brisa), PENA CORTANTE! (Rajada), REDEMOINHO! (ele).
#
# Também puxa a Lex de leve para perto e depois solta um REDEMOINHO avisado
# (círculo no chão). Pule ou saia do círculo!
# ---------------------------------------------------------------------------

signal derrotado

const VIDA_CHEFE := 36
const TEMPO_ESCUDO := 6.0          # quanto tempo o cadeado fica ligado
const JANELA_VULNERAVEL := 7.0     # depois de quebrar o cadeado
const INTERVALO_POLI := 9.0
const INTERVALO_PUXAO := 7.5
const RAIO_CORPO := 1.6
const RAIO_REDEMOINHO := 4.2

var escudo: bool = true
var _tempo_escudo: float = TEMPO_ESCUDO
var _janela: float = 0.0
var _tempo_poli: float = 5.0
var _tempo_puxao: float = 4.0
var _puxando: float = 0.0
var _aviso_redemoinho: float = 0.0
var _centro_redemoinho := Vector3.ZERO
var _tempo: float = 0.0
var _morto: bool = false
var _aviso_bloqueio: float = 0.0
var ajudantes: Array[Node] = []

var _funil: Node3D
var _escudo_no: Node3D
var _cadeado: Node3D
var _marca: MeshInstance3D
var _marca_mat: StandardMaterial3D
var _aneis: Array[MeshInstance3D] = []


func _init() -> void:
	nome = "Tornadinho"
	tipo = "Ar"
	vida = VIDA_CHEFE
	vida_maxima = VIDA_CHEFE
	conta_para_missao = false


func _ready() -> void:
	super._ready()
	add_to_group("chefes")
	set_meta("raio", RAIO_CORPO)
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = 1.3
	s.height = 3.6
	c.shape = s
	c.position = Vector3(0, 1.8, 0)
	add_child(c)
	_ligar_escudo()


func altura_do_rotulo() -> float:
	return 4.6


func _montar_visual() -> void:
	super._montar_visual()
	_funil = Node3D.new()
	modelo.add_child(_funil)
	# funil: anéis empilhados, cada vez mais largos, em tons de cinza-azulado e branco
	var cores := [Color(0.36, 0.42, 0.78), Color(0.95, 0.96, 1.0), Color(0.42, 0.55, 0.92),
		Color(0.98, 0.98, 1.0), Color(0.5, 0.4, 0.85), Color(0.93, 0.95, 1.0)]
	for i in 6:
		var anel := TorusMesh.new()
		var r := 0.35 + i * 0.27
		anel.inner_radius = r - 0.2
		anel.outer_radius = r + 0.12
		anel.rings = 14
		anel.ring_segments = 6
		var m := peca(_funil, anel, material(cores[i]), Vector3(0, 0.3 + i * 0.5, 0))
		# "pá" de vento girando em cada anel, para o giro aparecer
		var pá := peca(m, BoxMesh.new(), material(Color(1.0, 0.85, 0.35) if i % 2 == 0 else Color(0.35, 0.9, 1.0)), Vector3(r + 0.05, 0, 0), Vector3(0.45, 0.22, 0.3))
		m.set_meta("giro", 1.0 + i * 0.35)
		_aneis.append(m)
	# rosto bravo na parte de cima
	var olho := material(Color(0.1, 0.06, 0.18))
	peca(modelo, esfera(0.24, 8, 5), material(Color(1, 1, 1)), Vector3(-0.42, 3.25, 1.72), Vector3(1, 1, 0.5))
	peca(modelo, esfera(0.24, 8, 5), material(Color(1, 1, 1)), Vector3(0.42, 3.25, 1.72), Vector3(1, 1, 0.5))
	peca(modelo, esfera(0.12, 6, 4), olho, Vector3(-0.4, 3.22, 1.84))
	peca(modelo, esfera(0.12, 6, 4), olho, Vector3(0.4, 3.22, 1.84))
	var sob := material(Color(0.2, 0.12, 0.3))
	peca(modelo, BoxMesh.new(), sob, Vector3(-0.44, 3.5, 1.78), Vector3(0.46, 0.09, 0.08), Vector3(0, 0, -0.5))
	peca(modelo, BoxMesh.new(), sob, Vector3(0.44, 3.5, 1.78), Vector3(0.46, 0.09, 0.08), Vector3(0, 0, 0.5))
	peca(modelo, BoxMesh.new(), material(Color(0.75, 0.15, 0.3)), Vector3(0, 2.92, 1.7), Vector3(0.42, 0.1, 0.06))
	# poeira girando na base
	var poeira := TorusMesh.new()
	poeira.inner_radius = 0.6
	poeira.outer_radius = 1.5
	peca(modelo, poeira, material(Color(1.0, 0.85, 0.6), Color(1.0, 0.8, 0.5), 0.4, 0.55), Vector3(0, 0.08, 0))

	# escudo de vento com cadeado
	_escudo_no = Node3D.new()
	modelo.add_child(_escudo_no)
	var bolha := esfera(2.5, 16, 10)
	peca(_escudo_no, bolha, material(Color(0.45, 0.9, 1.0), Color(0.4, 0.85, 1.0), 0.8, 0.22), Vector3(0, 1.9, 0), Vector3(1, 1.15, 1))
	var aro := TorusMesh.new()
	aro.inner_radius = 2.45
	aro.outer_radius = 2.65
	peca(_escudo_no, aro, material(Color(0.6, 0.95, 1.0), Color(0.5, 0.95, 1.0), 1.6), Vector3(0, 0.25, 0))
	_cadeado = Node3D.new()
	_cadeado.position = Vector3(0, 4.0, 0)
	_escudo_no.add_child(_cadeado)
	peca(_cadeado, BoxMesh.new(), material(Color(1.0, 0.82, 0.25), Color(1.0, 0.75, 0.2), 0.8), Vector3(0, 0, 0), Vector3(0.7, 0.55, 0.25))
	var arco := TorusMesh.new()
	arco.inner_radius = 0.16
	arco.outer_radius = 0.27
	peca(_cadeado, arco, material(Color(0.9, 0.92, 1.0)), Vector3(0, 0.36, 0), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	peca(_cadeado, esfera(0.08, 6, 4), material(Color(0.25, 0.15, 0.05)), Vector3(0, 0.02, 0.14))

	# marca do redemoinho no chão (aviso)
	_marca = MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = RAIO_REDEMOINHO
	cil.bottom_radius = RAIO_REDEMOINHO
	cil.height = 0.06
	cil.radial_segments = 28
	_marca.mesh = cil
	_marca_mat = material(Color(1.0, 0.35, 0.3), Color(1.0, 0.3, 0.3), 1.2, 0.45)
	_marca.material_override = _marca_mat
	_marca.visible = false
	_marca.top_level = true
	add_child(_marca)


# ---------- estado para a HUD ----------

func vulneravel() -> bool:
	return not escudo


func esta_morto() -> bool:
	return _morto


func texto_estado() -> String:
	if escudo:
		return "Cadeado ligado: chute (F) ou pise para quebrar!"
	return "Sem cadeado: vulnerável por %.0f s" % maxf(_janela, 0.0)


func texto_codigo() -> String:
	if escudo:
		return "receber_dano(dano): if dano <= 0: return"
	return "escudo = False  # dano válido entra"


# ---------- escudo (encapsulamento) ----------

func _ligar_escudo() -> void:
	escudo = true
	_tempo_escudo = TEMPO_ESCUDO
	if _escudo_no:
		_escudo_no.visible = true


func quebrar_escudo() -> void:
	escudo = false
	_janela = JANELA_VULNERAVEL
	if _escudo_no:
		_escudo_no.visible = false
	texto_flutuante("CADEADO QUEBRADO!", Color("7af07a"), 4.2)


func _bloquear() -> void:
	if _aviso_bloqueio <= 0.0:
		_aviso_bloqueio = 0.7
		if fase and fase.has_method("texto_flutuante"):
			fase.texto_flutuante("X", global_position + Vector3(0, 4.3, 0), Color("ff2a3a"), 96)
			fase.texto_flutuante("VALOR INVÁLIDO! (dano <= 0)", global_position + Vector3(0, 3.4, 0), Color("ff5a6a"))
	if modelo:
		modelo.scale = Vector3(1.08, 0.95, 1.08)
		create_tween().tween_property(modelo, "scale", Vector3.ONE, 0.15)


func receber_dano(dano: int) -> void:
	if _morto:
		return
	# Encapsulamento: valor inválido nunca entra.
	if dano <= 0:
		recusar_dano()
		return
	var de_perto := golpe_de_perto()
	if escudo:
		if de_perto:
			# chute ou pisão: golpe forte e válido, quebra o cadeado e machuca
			quebrar_escudo()
		else:
			# tiro automático fraco: bloqueado como valor inválido
			_bloquear()
			return
	vida = maxi(vida - dano, 0)
	_piscar()
	if vida <= 0:
		_morrer()


func morrer() -> void:
	_morrer()


func _morrer() -> void:
	if _morto:
		return
	_morto = true
	morrendo = true
	collision_layer = 0
	_marca.visible = false
	for a in ajudantes:
		if is_instance_valid(a):
			a.conta_para_missao = false
			a.morrer()
	for i in 4:
		if is_inside_tree() and get_parent():
			var gema := CENA_GEMA.instantiate()
			gema.position = global_position + Vector3(cos(i * 1.6) * 1.5, 0.5, sin(i * 1.6) * 1.5)
			get_parent().call_deferred("add_child", gema)
	derrotado.emit()
	var tw := create_tween()
	tw.tween_property(modelo, "scale", Vector3(2.0, 0.05, 2.0), 0.6)
	tw.tween_callback(queue_free)


# ---------- comportamento ----------

func _physics_process(delta: float) -> void:
	if _morto:
		return
	_tempo += delta
	_aviso_bloqueio = maxf(0.0, _aviso_bloqueio - delta)
	# gira sem parar
	for m in _aneis:
		m.rotation.y += delta * 4.0 * float(m.get_meta("giro"))
	modelo.position.y = sin(_tempo * 2.0) * 0.12
	if _cadeado:
		_cadeado.rotation.y += delta * 1.5
		_cadeado.position.y = 4.0 + sin(_tempo * 3.0) * 0.12

	# escudo
	if escudo:
		_tempo_escudo -= delta
		if _tempo_escudo <= 0.0:
			# o cadeado descansa um pouco mesmo sem golpe, para não travar
			escudo = false
			_janela = 3.0
			_escudo_no.visible = false
			texto_flutuante("O cadeado cansou...", Color("bff4ff"), 4.2)
	else:
		_janela -= delta
		if _janela <= 0.0:
			_ligar_escudo()
			texto_flutuante("Escudo de cadeado!", Color("7fe8ff"), 4.2)

	if not is_instance_valid(jogador):
		return

	# anda devagar atrás da Lex (menos enquanto puxa)
	var d := distancia_ate_jogador()
	if _puxando <= 0.0 and _aviso_redemoinho <= 0.0 and d > 3.2:
		var dir := direcao_para_jogador()
		global_position += dir * 1.6 * delta
	aplicar_empurrao(delta)
	if fase and fase.has_method("altura_do_chao"):
		var chao: float = fase.altura_do_chao(global_position.x, global_position.z)
		if chao < -100.0 and fase.has_method("ponto_seguro_mais_perto"):
			var seguro: Vector3 = fase.ponto_seguro_mais_perto(global_position)
			global_position.x = seguro.x
			global_position.z = seguro.z
			chao = seguro.y
		global_position.y = lerpf(global_position.y, chao, 0.2)
	# rosto para a Lex
	var dj := direcao_para_jogador()
	modelo.rotation.y = lerp_angle(modelo.rotation.y, atan2(dj.x, dj.z), 3.0 * delta)

	# puxão + redemoinho
	if _puxando > 0.0:
		_puxando -= delta
		if fase and fase.has_method("puxar_jogador"):
			fase.puxar_jogador(global_position, 2.6 * delta)
		if _puxando <= 0.0:
			_soltar_aviso_redemoinho()
	elif _aviso_redemoinho > 0.0:
		_aviso_redemoinho -= delta
		_marca_mat.albedo_color.a = 0.3 + 0.3 * absf(sin(_tempo * 12.0))
		if _aviso_redemoinho <= 0.0:
			_estourar_redemoinho()
	else:
		_tempo_puxao -= delta
		if _tempo_puxao <= 0.0:
			_tempo_puxao = INTERVALO_PUXAO
			_puxando = 1.6
			texto_flutuante("Vem cá...", Color("d8c8ff"), 4.2)

	# polimorfismo
	_tempo_poli -= delta
	if _tempo_poli <= 0.0:
		_tempo_poli = INTERVALO_POLI
		chamar_polimorfismo()


func _soltar_aviso_redemoinho() -> void:
	_aviso_redemoinho = 1.1
	_centro_redemoinho = global_position
	_marca.visible = true
	_marca.global_position = Vector3(global_position.x, global_position.y + 0.08, global_position.z)


# POLIMORFISMO: o ataque do Tornadinho é o REDEMOINHO.
func atacar() -> void:
	if _morto:
		return
	_estourar_redemoinho(true)


func _estourar_redemoinho(sempre_texto := false) -> void:
	_marca.visible = false
	if _centro_redemoinho == Vector3.ZERO or sempre_texto:
		_centro_redemoinho = global_position
	texto_flutuante("REDEMOINHO!", Color("ff9a3c"), 4.4)
	if fase and fase.has_method("redemoinho"):
		fase.redemoinho(_centro_redemoinho, RAIO_REDEMOINHO)
	_centro_redemoinho = Vector3.ZERO


# Chama Brisa + Rajada e manda o MESMO atacar() para todos.
func chamar_polimorfismo() -> void:
	if _morto or fase == null:
		return
	if fase.has_method("banner"):
		fase.banner("for inimigo in inimigos: inimigo.atacar()", Color("9fffe0"), 2.6)
	ajudantes = ajudantes.filter(func(a): return is_instance_valid(a) and not a.morrendo)
	if fase.has_method("invocar_ajudante"):
		if not ajudantes.any(func(a): return a is Brisa):
			ajudantes.append(fase.invocar_ajudante("brisa", global_position + Vector3(-3.5, 0, 1.5)))
		if not ajudantes.any(func(a): return a is Rajada):
			ajudantes.append(fase.invocar_ajudante("rajada", global_position + Vector3(3.5, 0, 1.5)))
	var inimigos: Array = [self]
	for a in ajudantes:
		if is_instance_valid(a):
			inimigos.append(a)
	# dá um tempinho para os ajudantes aparecerem antes de atacar
	get_tree().create_timer(0.9).timeout.connect(func():
		for inimigo in inimigos:
			if is_instance_valid(inimigo) and not inimigo.morrendo:
				inimigo.atacar()
	)
