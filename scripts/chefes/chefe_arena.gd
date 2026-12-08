class_name ChefeArena
extends CharacterBody3D
# ---------------------------------------------------------------------------
# CHEFE DAS ARENAS (Vila, Lago Loop, Laços e Castelo).
#
# Um bichão 3D low-poly (bem maior que os bugs, com brilho colorido) que só
# pode ser derrotado USANDO o conceito da fase. Cada "etapa" é uma regra:
#
#   "tipo"   (Vila, Bug Sem Tipo): ele tem um ESCUDO com um tipo (INT,
#            STRING, FLOAT ou BOOLEAN) que muda de tempos em tempos. Em volta
#            da Lex aparecem 4 bolinhas com valores (42, "oi", 3.14, true...).
#            Encoste na bolinha do TIPO CERTO: o escudo quebra por alguns
#            segundos e aí ele leva dano. Tipo errado: "Tipo errado!" e ele
#            se cura um pouco.
#   "if"     (Lago Loop, Condicional): o escudo alterna entre VERDE e
#            VERMELHO. if (escudo == verde) { atacar(); } else { esquivar(); }
#            Só leva dano no verde. No vermelho ele solta ondas de choque no
#            chão: PULE por cima delas. Chutar no vermelho reflete o golpe.
#   "for"    (Laços, Loop Infinito): for (i = 0; i < 5; i++) cria
#            exatamente N clones, com contador. Derrubou todos? Ele entra no
#            WHILE (while (vida > 0)): fica vulnerável e ataca num padrão que
#            se repete (anel de tiros). Na metade da vida, um novo FOR (3).
#   "indice" (Castelo): 4 pilares pilar[0..3] em volta. A HUD pede um
#            índice; tocar no pilar certo abre o escudo.
#   "revisao"(Castelo, O Algoritmo): tipo -> if -> for -> indice, uma etapa
#            a cada quarto da vida.
#
# Ataque de todos: ele persegue devagar e, de vez em quando, faz uma
# INVESTIDA avisada (uma faixa vermelha no chão pisca antes). Saia da faixa!
#
# Quem cria: scripts/mundo/gerenciador_missoes.gd (quando os outros
# objetivos da fase terminam). A barra de vida fica na HUD.
# ---------------------------------------------------------------------------

signal derrotado

const FONTE := preload("res://assets/fontes/PressStart2P-Regular.ttf")
const FONTE_CORPO := preload("res://assets/fontes/PixelOperator.ttf")
const CENA_GEMA := preload("res://cenas/mundo/gema_xp.tscn")

const TIPOS := ["INT", "STRING", "FLOAT", "BOOLEAN"]
const VALORES := {
	"INT": ["42", "7", "-3", "100", "0"],
	"STRING": ["\"oi\"", "\"Lex\"", "\"42\"", "\"true\""],
	"FLOAT": ["3.14", "0.5", "-2.5", "9.99"],
	"BOOLEAN": ["true", "false"],
}
const COR_TIPO := {
	"INT": Color("ff5a4a"), "STRING": Color("5adc6a"),
	"FLOAT": Color("4aa8ff"), "BOOLEAN": Color("ffa23a"),
}
const COR_VERDE := Color("4dff7a")
const COR_VERMELHO := Color("ff3a4a")

# Ajustes (segundos / metros)
const JANELA_VULNERAVEL := 6.0     # escudo quebrado (tipo / índice)
const TROCA_DE_TIPO := 9.0         # se ninguém acertar, o tipo muda
const TEMPO_VERDE := 5.0
const TEMPO_VERMELHO := 4.5
const AVISO_TROCA := 1.0           # o escudo pisca antes de mudar
const VELOCIDADE := 1.7
const VELOCIDADE_INVESTIDA := 11.0
const DANO_CONTATO := 8
const DANO_INVESTIDA := 14
const DANO_ONDA := 10
const DANO_TIRO := 8
const DISTANCIA_CONTATO := 2.9   # medido do centro: o corpo é grande
const RAIO_CORPO := 1.35

var id_fase: String = "vila"
var nome: String = "Chefe"
var modo: String = "tipo"
var etapa: String = "tipo"
var vida_maxima: int = 60
var vida: int = 60
var cena_bug: PackedScene
var velocidade: float = VELOCIDADE

# etapa "tipo" / "indice"
var escudo: bool = true
var tipo_pedido: String = "INT"
var indice_pedido: int = 0
var orbes: Array[Node3D] = []
var _janela: float = 0.0
var _tempo_troca: float = 0.0

# etapa "if"
var condicao_verdadeira: bool = false
var _tempo_if: float = 0.0
var _tempo_onda: float = 0.0
var ondas: Array[Dictionary] = []    # {no, raio, acertou}

# etapa "for" / "while"
var for_total: int = 5
var clones_criados: int = 0
var clones_derrotados: int = 0
var clones: Array[Node3D] = []
var em_while: bool = false
var _segundo_for_feito: bool = false
var _tempo_clone: float = 0.0
var _tempo_rajada: float = 0.0
var _avisando_rajada: float = 0.0
var tiros: Array[Dictionary] = []     # {no, dir, vida}

# revisão (Castelo)
var _etapas_revisao: Array[String] = ["tipo", "if", "for", "indice"]
var _etapa_revisao: int = 0

# movimento
var _estado: String = "andar"         # andar | mirar | investida
var _tempo_estado: float = 3.5
var _dir_investida := Vector3.ZERO
var _recarga_contato: float = 0.0
var _morto: bool = false
var _jogador: Node3D
var _relogio: float = 0.0
var _ultimo_empurrao_quadro: int = -10
var _aviso_bloqueio: float = 0.0
var _sorteio := RandomNumberGenerator.new()

# visual
var modelo: Node3D
var _corpo_mat: StandardMaterial3D
var _anel_mat: StandardMaterial3D
var _escudo_no: MeshInstance3D
var _escudo_mat: StandardMaterial3D
var _faixa: MeshInstance3D
var _faixa_mat: StandardMaterial3D
var _rotulo: Label3D
var _nome_3d: Label3D


# Prepara o chefe da fase (chamar ANTES de add_child).
func configurar(fase: String, cena_dos_bugs: PackedScene) -> void:
	id_fase = fase
	cena_bug = cena_dos_bugs
	var dados := DadosMissoes.chefe_da_fase(fase)
	nome = dados.get("nome", "Chefe")
	modo = dados.get("modo", "tipo")
	match modo:
		"tipo":
			vida_maxima = 60
		"if":
			vida_maxima = 70
		"for":
			vida_maxima = 50
		"revisao":
			vida_maxima = 100
		_:
			vida_maxima = 60
	vida = vida_maxima


func _ready() -> void:
	add_to_group("inimigos")
	add_to_group("chefes")
	set_meta("raio", RAIO_CORPO)
	_sorteio.seed = hash(id_fase) + 7
	collision_layer = 4
	collision_mask = 1
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	_jogador = get_tree().get_first_node_in_group("jogador")
	_montar_corpo()
	if modo == "revisao":
		_etapa_revisao = 0
		_iniciar_etapa(_etapas_revisao[0])
	else:
		_iniciar_etapa(modo)


# ======== REGRAS (o que deixa ele vulnerável) ========

func vulneravel() -> bool:
	if _morto:
		return false
	match etapa:
		"tipo", "indice":
			return not escudo
		"if":
			return condicao_verdadeira
		"for":
			return em_while
	return true


func esta_morto() -> bool:
	return _morto


func _iniciar_etapa(nova: String) -> void:
	etapa = nova
	_limpar_orbes()
	_limpar_ondas()
	escudo = true
	_janela = 0.0
	em_while = false
	match etapa:
		"tipo":
			_novo_tipo()
		"indice":
			_novo_indice()
		"if":
			condicao_verdadeira = false
			_tempo_if = TEMPO_VERMELHO
			_tempo_onda = 1.2
		"for":
			_comecar_for(3 if modo == "revisao" else 5)
	_atualizar_visual()


# --- tipo ---

func _novo_tipo() -> void:
	var antes := tipo_pedido
	while tipo_pedido == antes:
		tipo_pedido = TIPOS[_sorteio.randi_range(0, TIPOS.size() - 1)]
	escudo = true
	_tempo_troca = TROCA_DE_TIPO
	_limpar_orbes()
	var tipos := TIPOS.duplicate()
	for i in tipos.size():
		var t: String = tipos[i]
		var lista: Array = VALORES[t]
		var valor: String = lista[_sorteio.randi_range(0, lista.size() - 1)]
		_criar_orbe(valor, t, COR_TIPO[t], i, tipos.size())
	_atualizar_visual()


# --- índice ---

func _novo_indice() -> void:
	escudo = true
	var antes := indice_pedido
	while indice_pedido == antes:
		indice_pedido = _sorteio.randi_range(0, 3)
	_tempo_troca = TROCA_DE_TIPO + 3.0
	_limpar_orbes()
	for i in 4:
		_criar_orbe("pilar[%d]" % i, str(i), Color("ffd24a"), i, 4, true)
	_atualizar_visual()


# Valores ou pilares em volta da Lex (a 4,5–7 m, fora do lago e das casas).
func _criar_orbe(texto: String, tipo: String, cor: Color, i: int, total: int, pilar := false) -> void:
	var o := Node3D.new()
	o.name = "Orbe_%d" % i
	o.set_meta("tipo", tipo)
	o.set_meta("texto", texto)
	var malha := MeshInstance3D.new()
	if pilar:
		var cil := CylinderMesh.new()
		cil.top_radius = 0.0
		cil.bottom_radius = 0.55
		cil.height = 1.8
		cil.radial_segments = 6
		cil.rings = 1
		malha.mesh = cil
		malha.position = Vector3(0, 0.9, 0)
	else:
		var esfera := SphereMesh.new()
		esfera.radius = 0.42
		esfera.height = 0.84
		esfera.radial_segments = 10
		esfera.rings = 6
		malha.mesh = esfera
		malha.position = Vector3(0, 0.75, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.emission_enabled = true
	mat.emission = cor
	mat.emission_energy_multiplier = 1.2
	malha.material_override = mat
	malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malha.name = "Malha"
	o.add_child(malha)
	var r := Label3D.new()
	r.name = "Rotulo"
	r.text = texto
	r.font = FONTE
	r.font_size = 30
	r.outline_size = 9
	r.outline_modulate = Color(0.12, 0.06, 0.1)
	r.modulate = Color(1, 1, 1)
	r.pixel_size = 0.012
	r.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	r.no_depth_test = true
	r.position = Vector3(0, 1.75 if not pilar else 2.3, 0)
	o.add_child(r)
	get_parent().add_child(o)
	o.global_position = _ponto_para_orbe(i, total)
	orbes.append(o)


func _ponto_para_orbe(i: int, total: int) -> Vector3:
	var centro := _jogador.global_position if is_instance_valid(_jogador) else global_position
	centro.y = 0.0
	var base := _sorteio.randf() * TAU
	for tentativa in 16:
		var ang := base + TAU * float(i) / float(total) + _sorteio.randf_range(-0.35, 0.35)
		var dist := _sorteio.randf_range(4.5, 7.0)
		var p := centro + Vector3(cos(ang), 0, sin(ang)) * dist
		p.x = clampf(p.x, -MapaVila.LIMITE_SPAWN, MapaVila.LIMITE_SPAWN)
		p.z = clampf(p.z, -MapaVila.LIMITE_SPAWN, MapaVila.LIMITE_SPAWN)
		if not ZonaSegura.no_lago(p) and not MapaVila.dentro_de_construcao(p, 0.8):
			return p
	return centro + Vector3(cos(base + i), 0, sin(base + i)) * 3.0


func _limpar_orbes() -> void:
	for o in orbes:
		if is_instance_valid(o):
			o.queue_free()
	orbes.clear()


# A Lex encostou numa bolinha (ou num pilar). Público para os testes.
func tocar_orbe(o: Node3D) -> bool:
	if not is_instance_valid(o) or _morto or not escudo:
		return false
	var tipo: String = o.get_meta("tipo")
	var texto: String = o.get_meta("texto")
	var certo := false
	if etapa == "tipo":
		certo = tipo == tipo_pedido
	elif etapa == "indice":
		certo = int(tipo) == indice_pedido
	if certo:
		escudo = false
		_janela = JANELA_VULNERAVEL
		_limpar_orbes()
		if etapa == "tipo":
			_texto(global_position + Vector3(0, 3.0, 0), "%s é %s! Escudo quebrado!" % [texto, tipo], COR_VERDE)
		else:
			_texto(global_position + Vector3(0, 3.0, 0), "%s certo! Escudo aberto!" % texto, COR_VERDE)
		_hud_banner("ESCUDO QUEBRADO! ATAQUE!", COR_VERDE, 1.2)
	else:
		orbes.erase(o)
		o.queue_free()
		vida = mini(vida + 5, vida_maxima)
		if etapa == "tipo":
			_texto(o.global_position + Vector3(0, 2.0, 0), "Tipo errado! %s é %s" % [texto, tipo], COR_VERMELHO)
			_hud_banner("TIPO ERRADO! %s é %s" % [texto, tipo], COR_VERMELHO, 1.2)
		else:
			_texto(o.global_position + Vector3(0, 2.6, 0), "Índice errado! pediu pilar[%d]" % indice_pedido, COR_VERMELHO)
			_hud_banner("ÍNDICE ERRADO!", COR_VERMELHO, 1.0)
		if orbes.is_empty():
			if etapa == "tipo":
				_novo_tipo()
			else:
				_novo_indice()
	_atualizar_visual()
	return certo


# Para os testes: a bolinha certa / uma errada.
func orbe_certo() -> Node3D:
	for o in orbes:
		if not is_instance_valid(o):
			continue
		if etapa == "tipo" and o.get_meta("tipo") == tipo_pedido:
			return o
		if etapa == "indice" and int(o.get_meta("tipo")) == indice_pedido:
			return o
	return null


func orbe_errado() -> Node3D:
	var certo := orbe_certo()
	for o in orbes:
		if is_instance_valid(o) and o != certo:
			return o
	return null


# --- if ---

func definir_condicao(verdadeira: bool) -> void:
	condicao_verdadeira = verdadeira
	_tempo_if = TEMPO_VERDE if verdadeira else TEMPO_VERMELHO
	_tempo_onda = 1.0
	_atualizar_visual()


# --- for / while ---

func _comecar_for(n: int) -> void:
	for_total = n
	clones_criados = 0
	clones_derrotados = 0
	em_while = false
	_tempo_clone = 0.6
	_hud_banner("for (i = 0; i < %d; i++)" % n, Color("c08aff"), 1.6)


func _criar_clone() -> void:
	if cena_bug == null:
		clones_criados += 1
		clones_derrotados += 1
		return
	var b: Node3D = cena_bug.instantiate()
	b.set("vida", 4)
	b.set("velocidade", 3.0)
	b.set("dano", 6)
	b.set_meta("clone_do_chefe", true)
	var ang := TAU * float(clones_criados) / float(for_total) + _relogio
	var p := global_position + Vector3(cos(ang), 0, sin(ang)) * 2.6
	p.y = 0.0
	if ZonaSegura.no_lago(p) or MapaVila.dentro_de_construcao(p, 0.4):
		p = global_position + Vector3(0, 0, 2.6)
		p.y = 0.0
	b.position = p
	var r := Label3D.new()
	r.text = "clone[%d]" % clones_criados
	r.font = FONTE
	r.font_size = 22
	r.outline_size = 7
	r.pixel_size = 0.012
	r.modulate = Color("e0b0ff")
	r.outline_modulate = Color(0.12, 0.05, 0.15)
	r.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	r.no_depth_test = true
	r.position = Vector3(0, 1.45, 0)
	b.add_child(r)
	get_parent().add_child(b)
	var spr := b.get_node_or_null("Modelo/Sprite") as Sprite3D
	if spr:
		spr.modulate = Color(0.75, 0.5, 1.8)   # clone = joaninha roxa
	b.tree_exiting.connect(_clone_saiu.bind(b))
	clones.append(b)
	clones_criados += 1


func _clone_saiu(b: Node3D) -> void:
	if _morto or not is_inside_tree():
		return
	clones.erase(b)
	clones_derrotados += 1
	if etapa == "for" and clones_derrotados >= for_total and clones_criados >= for_total and not em_while:
		em_while = true
		_tempo_rajada = 1.5
		_hud_banner("while (vida > 0)  ATAQUE!", COR_VERDE, 1.6)
	_atualizar_visual()


# ======== DANO ========

func empurrar(_impulso: Vector3) -> void:
	# É pesado: quase não sai do lugar. Guardamos que foi um golpe de perto
	# (chute / pisão), para o "if" refletir.
	_ultimo_empurrao_quadro = Engine.get_process_frames()


func receber_dano(quantidade: int) -> void:
	if _morto:
		return
	var de_perto: bool = Engine.get_process_frames() - _ultimo_empurrao_quadro <= 1
	if not vulneravel():
		if etapa == "if" and de_perto and is_instance_valid(_jogador):
			_jogador.receber_dano(5)
			_texto(global_position + Vector3(0, 2.8, 0), "else: REFLETIDO!", COR_VERMELHO)
		elif _aviso_bloqueio <= 0.0:
			_aviso_bloqueio = 0.6
			_texto(global_position + Vector3(0, 2.8, 0), _texto_bloqueado(), Color("c0d8ff"))
		_piscar(Color(0.6, 0.8, 2.0))
		return
	vida = maxi(vida - quantidade, 0)
	_piscar(Color(3, 3, 3))
	if modo == "revisao":
		# Cada etapa vale 1/4 da vida: um golpe não pula a etapa seguinte.
		var limite := int(ceil(vida_maxima * (1.0 - float(_etapa_revisao + 1) / _etapas_revisao.size())))
		if vida <= limite and limite > 0:
			vida = limite
			_etapa_revisao += 1
			if _etapa_revisao < _etapas_revisao.size():
				_iniciar_etapa(_etapas_revisao[_etapa_revisao])
				_hud_banner("Próximo passo: " + titulo_da_etapa(), Color("ffd24a"), 1.6)
	elif modo == "for" and not _segundo_for_feito and vida <= vida_maxima / 2:
		vida = maxi(vida, vida_maxima / 2)
		_segundo_for_feito = true
		_iniciar_etapa("for")
		_comecar_for(3)
	if vida <= 0:
		_morrer()


func _texto_bloqueado() -> String:
	match etapa:
		"tipo":
			return "ESCUDO %s!" % tipo_pedido
		"indice":
			return "ESCUDO! pilar[%d]" % indice_pedido
		"if":
			return "false: sem dano"
		"for":
			return "Derrube os clones!"
	return "ESCUDO!"


func _morrer() -> void:
	_morto = true
	_limpar_orbes()
	_limpar_ondas()
	_limpar_tiros()
	if is_instance_valid(_faixa):
		_faixa.visible = false
	for c in clones:
		if is_instance_valid(c):
			c.queue_free()
	clones.clear()
	collision_layer = 0
	remove_from_group("inimigos")
	# Solta várias gemas de XP em volta.
	for i in 8:
		var g := CENA_GEMA.instantiate()
		var ang := TAU * i / 8.0
		g.position = global_position + Vector3(cos(ang) * 1.6, 0.5, sin(ang) * 1.6)
		get_parent().call_deferred("add_child", g)
	_explodir()
	derrotado.emit()
	var t := create_tween()
	t.tween_property(modelo, "scale", Vector3(1.4, 0.2, 1.4), 0.45)
	t.tween_callback(queue_free)


# ======== A CADA QUADRO ========

func _physics_process(delta: float) -> void:
	if _morto:
		return
	_relogio += delta
	_aviso_bloqueio -= delta
	_recarga_contato -= delta
	if not is_instance_valid(_jogador):
		return
	match etapa:
		"tipo", "indice":
			_processar_escudo(delta)
		"if":
			_processar_if(delta)
		"for":
			_processar_for(delta)
	_mover(delta)
	_mover_tiros(delta)
	_mover_ondas(delta)
	_animar(delta)
	_conferir_orbes()


func _processar_escudo(delta: float) -> void:
	if not escudo:
		_janela -= delta
		if _janela <= 0.0:
			if etapa == "tipo":
				_novo_tipo()
			else:
				_novo_indice()
	else:
		_tempo_troca -= delta
		if _tempo_troca <= 0.0:
			if etapa == "tipo":
				_novo_tipo()
				_texto(global_position + Vector3(0, 3.0, 0), "tipo = %s" % tipo_pedido, COR_TIPO[tipo_pedido])
			else:
				_novo_indice()


func _processar_if(delta: float) -> void:
	_tempo_if -= delta
	if _tempo_if <= 0.0:
		definir_condicao(not condicao_verdadeira)
		if condicao_verdadeira:
			_hud_banner("if (true): ATAQUE!", COR_VERDE, 1.0)
		else:
			_hud_banner("else: ESQUIVE! (pule as ondas)", COR_VERMELHO, 1.0)
	if not condicao_verdadeira:
		_tempo_onda -= delta
		if _tempo_onda <= 0.0:
			_tempo_onda = 1.9
			_soltar_onda()
	_atualizar_visual()


func _processar_for(delta: float) -> void:
	if not em_while:
		if clones_criados < for_total:
			_tempo_clone -= delta
			if _tempo_clone <= 0.0:
				_tempo_clone = 0.7
				_criar_clone()
				_atualizar_visual()
		return
	# WHILE: ataque que se repete (anel de 8 tiros), avisado antes.
	if _avisando_rajada > 0.0:
		_avisando_rajada -= delta
		if _avisando_rajada <= 0.0:
			_rajada()
		return
	_tempo_rajada -= delta
	if _tempo_rajada <= 0.0:
		_tempo_rajada = 2.6
		_avisando_rajada = 0.7
		_texto(global_position + Vector3(0, 3.0, 0), "atacar();", Color("ffd24a"))


func _conferir_orbes() -> void:
	if orbes.is_empty() or not is_instance_valid(_jogador):
		return
	var pj := _jogador.global_position
	for o in orbes.duplicate():
		if not is_instance_valid(o):
			continue
		var d := Vector2(o.global_position.x - pj.x, o.global_position.z - pj.z).length()
		if d < 1.25 and pj.y < 2.2:
			tocar_orbe(o)
			return


# Persegue devagar; de vez em quando mira (faixa vermelha) e faz a investida.
func _mover(delta: float) -> void:
	var para_ela := _jogador.global_position - global_position
	para_ela.y = 0.0
	var dist := para_ela.length()
	var parado := etapa == "for" and not em_while   # chamando os clones
	_tempo_estado -= delta
	var v := Vector3.ZERO
	match _estado:
		"andar":
			if not parado and dist > 2.7:   # para encostado nela, sem cobrir a Lex
				v = para_ela.normalized() * velocidade
			if _tempo_estado <= 0.0 and not parado and dist < 16.0:
				_estado = "mirar"
				_tempo_estado = 0.9
				_dir_investida = para_ela.normalized() if dist > 0.1 else Vector3.FORWARD
				_mostrar_faixa(true)
		"mirar":
			_atualizar_faixa()
			if _tempo_estado <= 0.0:
				_estado = "investida"
				_tempo_estado = 0.75
				_mostrar_faixa(false)
		"investida":
			v = _dir_investida * VELOCIDADE_INVESTIDA
			# a investida termina ao chegar nela: não atravessa a Lex nem a câmera
			var passou := para_ela.dot(_dir_investida) < 0.0 or dist < DISTANCIA_CONTATO * 0.9
			if _tempo_estado <= 0.0 or passou:
				_estado = "andar"
				_tempo_estado = _sorteio.randf_range(5.0, 7.0)
	var proximo := global_position + v * delta
	if ZonaSegura.na_agua(proximo) or absf(proximo.x) > MapaVila.LIMITE_SPAWN or absf(proximo.z) > MapaVila.LIMITE_SPAWN:
		v = Vector3.ZERO
		if _estado == "investida":
			_estado = "andar"
			_tempo_estado = 4.0
	velocity = v
	move_and_slide()
	global_position.y = 0.0
	# encostou na Lex
	if dist < DISTANCIA_CONTATO and _recarga_contato <= 0.0:
		var dano := DANO_INVESTIDA if _estado == "investida" else DANO_CONTATO
		_jogador.receber_dano(dano)
		_recarga_contato = 1.0
	# vira para ela
	if dist > 0.2:
		# a cabeça (frente do modelo) fica em -Z: vira a cabeça para ela
		modelo.rotation.y = lerp_angle(modelo.rotation.y, atan2(-para_ela.x, -para_ela.z), 4.0 * delta)


# ---- ondas de choque (else do "if") ----

func _soltar_onda() -> void:
	var anel := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.7
	t.outer_radius = 1.2
	t.rings = 32
	t.ring_segments = 4
	anel.mesh = t
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.25, 0.3, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	anel.material_override = m
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(anel)
	anel.global_position = global_position + Vector3(0, 0.15, 0)
	anel.scale = Vector3(1, 0.3, 1)
	ondas.append({"no": anel, "raio": 1.0, "acertou": false})
	modelo.scale = Vector3(1.15, 0.8, 1.15)
	create_tween().tween_property(modelo, "scale", Vector3.ONE, 0.25)


func _mover_ondas(delta: float) -> void:
	if ondas.is_empty():
		return
	var vivas: Array[Dictionary] = []
	for o in ondas:
		var no: Node3D = o["no"]
		if not is_instance_valid(no):
			continue
		o["raio"] = float(o["raio"]) + 6.5 * delta
		var r: float = o["raio"]
		# espessura fixa (~1 m): o anel cresce, a faixa não engorda
		var malha := (no as MeshInstance3D).mesh as TorusMesh
		malha.inner_radius = maxf(0.1, r - 0.5)
		malha.outer_radius = r + 0.5
		if is_instance_valid(_jogador) and not o["acertou"]:
			var pj := _jogador.global_position
			var d := Vector2(pj.x - no.global_position.x, pj.z - no.global_position.z).length()
			var no_chao: bool = pj.y < 0.45
			if absf(d - r) < 0.55 and no_chao:
				o["acertou"] = true
				_jogador.receber_dano(DANO_ONDA)
		if r > 15.0:
			no.queue_free()
		else:
			vivas.append(o)
	ondas = vivas


func _limpar_ondas() -> void:
	for o in ondas:
		if is_instance_valid(o["no"]):
			o["no"].queue_free()
	ondas.clear()


# ---- rajada do while ----

func _rajada() -> void:
	var base := _relogio
	for i in 8:
		var ang := base + TAU * i / 8.0
		var dir := Vector3(cos(ang), 0, sin(ang))
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.28
		s.height = 0.56
		s.radial_segments = 8
		s.rings = 4
		mi.mesh = s
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("ffd24a")
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().add_child(mi)
		mi.global_position = global_position + dir * 1.4 + Vector3(0, 0.6, 0)
		tiros.append({"no": mi, "dir": dir, "vida": 3.0})


func _mover_tiros(delta: float) -> void:
	if tiros.is_empty():
		return
	var vivos: Array[Dictionary] = []
	for t in tiros:
		var no: Node3D = t["no"]
		if not is_instance_valid(no):
			continue
		no.global_position += t["dir"] * 6.0 * delta
		t["vida"] = float(t["vida"]) - delta
		if is_instance_valid(_jogador):
			var alvo: Vector3 = _jogador.global_position + Vector3(0, 0.6, 0)
			if no.global_position.distance_to(alvo) < 0.75:
				_jogador.receber_dano(DANO_TIRO)
				no.queue_free()
				continue
		if float(t["vida"]) <= 0.0:
			no.queue_free()
		else:
			vivos.append(t)
	tiros = vivos


func _limpar_tiros() -> void:
	for t in tiros:
		if is_instance_valid(t["no"]):
			t["no"].queue_free()
	tiros.clear()


# ======== TEXTOS PARA A HUD ========

func titulo_da_etapa() -> String:
	match etapa:
		"tipo":
			return "TIPO"
		"if":
			return "IF / ELSE"
		"for":
			return "WHILE" if em_while else "FOR"
		"indice":
			return "ÍNDICE"
	return etapa.to_upper()


func texto_estado() -> String:
	match etapa:
		"tipo":
			if escudo:
				return "Escudo do tipo %s: pegue a bolinha com um valor %s!" % [tipo_pedido, tipo_pedido]
			return "Escudo quebrado! Ataque! (%d s)" % int(ceil(_janela))
		"indice":
			if escudo:
				return "Toque no pilar[%d] para abrir o escudo" % indice_pedido
			return "Escudo aberto! Ataque! (%d s)" % int(ceil(_janela))
		"if":
			if condicao_verdadeira:
				return "escudo == verde  é  true: ATAQUE!"
			return "escudo == vermelho: false. ESQUIVE! Pule as ondas"
		"for":
			if em_while:
				return "WHILE: vulnerável! Ataque até a vida chegar a 0"
			return "Clones derrotados: %d de %d  (i = %d)" % [clones_derrotados, for_total, clones_criados]
	return ""


func texto_codigo() -> String:
	match etapa:
		"tipo":
			if escudo:
				return "if (valor is %s) { escudo = null; }" % tipo_pedido
			return "escudo = null;  // pode atacar!"
		"indice":
			return "pilares[%d].tocar();" % indice_pedido
		"if":
			var marca := ">> " if condicao_verdadeira else "   "
			var marca2 := "   " if condicao_verdadeira else ">> "
			return "%sif (escudo == verde) { atacar(); }\n%selse { esquivar(); }" % [marca, marca2]
		"for":
			if em_while:
				return "while (vida > 0) { atacar(); }   vida = %d" % vida
			return "for (int i = 0; i < %d; i++) { clone(i); }" % for_total
	return ""


# ======== VISUAL (3D low-poly) ========

func _cores() -> Array:
	# [casco, brilho]
	match id_fase:
		"vila":
			return [Color("8d86a8"), Color("7af0e0")]
		"lago":
			return [Color("2f7fc0"), Color("4dff7a")]
		"lacos":
			return [Color("8a4ad0"), Color("e0b0ff")]
		"castelo":
			return [Color("b02a3a"), Color("ffd24a")]
	return [Color("888888"), Color("ffffff")]


func _material(cor: Color, brilho := Color.BLACK, energia := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.6
	m.metallic = 0.15
	if energia > 0.0:
		m.emission_enabled = true
		m.emission = brilho
		m.emission_energy_multiplier = energia
	return m


func _peca(malha: Mesh, mat: Material, pos: Vector3, escala := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	mi.scale = escala
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var corpo := modelo.get_node_or_null("Corpo")
	(corpo if corpo else modelo).add_child(mi)
	return mi


func _esfera(r: float, seg := 9, aneis := 5) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	s.rings = aneis
	return s


var _pintas_mat: StandardMaterial3D

func _montar_corpo() -> void:
	modelo = Node3D.new()
	modelo.name = "Modelo"
	add_child(modelo)
	var corpo := Node3D.new()      # tudo 25% maior: ~2,8 m (o bug comum tem ~1 m)
	corpo.name = "Corpo"
	corpo.scale = Vector3.ONE * 1.25
	modelo.add_child(corpo)
	var cores := _cores()
	var cor_corpo: Color = cores[0]
	var cor_brilho: Color = cores[1]
	# Casco com um leve brilho próprio, para não ficar preto no pôr do sol.
	_corpo_mat = _material(cor_corpo, cor_corpo, 0.45)
	var escuro := _material(Color("2a1a2e"), Color("2a1a2e"), 0.0)
	_anel_mat = _material(cor_brilho, cor_brilho, 2.2)
	_anel_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pintas_mat = _material(cor_brilho, cor_brilho, 2.6)
	_pintas_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var olho := _material(Color.WHITE, Color.WHITE, 2.0)
	var pupila := _material(Color("1a0a14"))
	# barriga escura + duas metades do casco (élitros), como uma joaninha
	# gigante — o mesmo bicho dos bugs, só que chefe.
	_peca(_esfera(1.0, 8, 5), escuro, Vector3(0, 0.85, 0.2), Vector3(1.05, 0.6, 1.25))
	_peca(_esfera(1.0, 8, 5), _corpo_mat, Vector3(-0.5, 1.15, 0.3), Vector3(0.62, 0.72, 1.3), Vector3(0, 0, 8))
	_peca(_esfera(1.0, 8, 5), _corpo_mat, Vector3(0.5, 1.15, 0.3), Vector3(0.62, 0.72, 1.3), Vector3(0, 0, -8))
	# risca brilhante no meio do casco
	var faixa := BoxMesh.new()
	faixa.size = Vector3(0.1, 0.1, 2.3)
	_peca(faixa, _anel_mat, Vector3(0, 1.86, 0.3))
	# pintas brilhantes (mudam de cor com o estado do chefe)
	for p in [Vector3(-0.55, 1.72, -0.25), Vector3(0.55, 1.72, -0.25), Vector3(-0.7, 1.6, 0.6),
			Vector3(0.7, 1.6, 0.6), Vector3(-0.42, 1.45, 1.25), Vector3(0.42, 1.45, 1.25)]:
		_peca(_esfera(0.2, 6, 3), _pintas_mat, p, Vector3(1, 0.5, 1))
	# cabeça, olhos grandes e antenas
	_peca(_esfera(0.62, 8, 4), escuro, Vector3(0, 1.0, -1.05), Vector3(1.05, 0.8, 0.85))
	_peca(_esfera(0.2, 6, 3), olho, Vector3(-0.28, 1.2, -1.5))
	_peca(_esfera(0.2, 6, 3), olho, Vector3(0.28, 1.2, -1.5))
	_peca(_esfera(0.09, 5, 3), pupila, Vector3(-0.28, 1.2, -1.68))
	_peca(_esfera(0.09, 5, 3), pupila, Vector3(0.28, 1.2, -1.68))
	var antena := CylinderMesh.new()
	antena.top_radius = 0.03
	antena.bottom_radius = 0.06
	antena.height = 1.0
	antena.radial_segments = 4
	antena.rings = 1
	_peca(antena, escuro, Vector3(-0.3, 1.7, -1.3), Vector3.ONE, Vector3(-35, 0, -25))
	_peca(antena, escuro, Vector3(0.3, 1.7, -1.3), Vector3.ONE, Vector3(-35, 0, 25))
	_peca(_esfera(0.12, 6, 3), _pintas_mat, Vector3(-0.55, 2.12, -1.6))
	_peca(_esfera(0.12, 6, 3), _pintas_mat, Vector3(0.55, 2.12, -1.6))
	# anel de energia em volta do corpo (a "aura" de chefe)
	var toro := TorusMesh.new()
	toro.inner_radius = 1.4
	toro.outer_radius = 1.52
	toro.rings = 18
	toro.ring_segments = 4
	_peca(toro, _anel_mat, Vector3(0, 0.55, 0.1), Vector3(1, 1, 1.15))
	# 6 patas
	var pata := BoxMesh.new()
	pata.size = Vector3(0.14, 0.9, 0.14)
	for lado in [-1.0, 1.0]:
		for i in 3:
			var z := -0.5 + i * 0.6
			_peca(pata, escuro, Vector3(lado * 1.1, 0.4, z), Vector3.ONE, Vector3(0, 0, lado * 35.0))
	# escudo (bolha)
	_escudo_mat = StandardMaterial3D.new()
	_escudo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_escudo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_escudo_mat.albedo_color = Color(cor_brilho.r, cor_brilho.g, cor_brilho.b, 0.14)
	_escudo_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_escudo_no = _peca(_esfera(1.95, 12, 6), _escudo_mat, Vector3(0, 1.05, -0.1), Vector3(1.0, 0.85, 1.05))
	# sombra no chão
	var sombra := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.4, 2.6)
	q.orientation = PlaneMesh.FACE_Y
	var ms := StandardMaterial3D.new()
	ms.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ms.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ms.albedo_texture = load("res://assets/sprites/sombra.png")
	ms.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	q.material = ms
	sombra.mesh = q
	sombra.position = Vector3(0, 0.03, 0)
	sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sombra)
	# rótulo do estado (tipo pedido, if true/false, i = ...)
	_rotulo = Label3D.new()
	_rotulo.font = FONTE
	_rotulo.font_size = 36
	_rotulo.outline_size = 12
	_rotulo.outline_modulate = Color(0.1, 0.05, 0.1)
	_rotulo.pixel_size = 0.014
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.position = Vector3(0, 2.45, 0)
	add_child(_rotulo)
	_nome_3d = Label3D.new()
	_nome_3d.font = FONTE_CORPO
	_nome_3d.text = nome
	_nome_3d.font_size = 40
	_nome_3d.outline_size = 10
	_nome_3d.outline_modulate = Color(0.1, 0.05, 0.1)
	_nome_3d.modulate = Color("ff9ab0")
	_nome_3d.pixel_size = 0.012
	_nome_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_nome_3d.no_depth_test = true
	_nome_3d.position = Vector3(0, 2.9, 0)
	_nome_3d.visible = false   # o nome já está na barra da HUD (aqui só tampava o rótulo)
	add_child(_nome_3d)
	# faixa da investida (aviso no chão)
	_faixa = MeshInstance3D.new()
	var bf := BoxMesh.new()
	bf.size = Vector3(2.2, 0.04, 1.0)
	_faixa.mesh = bf
	_faixa_mat = StandardMaterial3D.new()
	_faixa_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_faixa_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_faixa_mat.albedo_color = Color(1, 0.15, 0.2, 0.5)
	_faixa.material_override = _faixa_mat
	_faixa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_faixa.visible = false
	_faixa.top_level = true
	add_child(_faixa)
	var col := CollisionShape3D.new()
	var forma := CapsuleShape3D.new()
	forma.radius = RAIO_CORPO
	forma.height = 2.8
	col.shape = forma
	col.position = Vector3(0, 1.4, 0)
	add_child(col)


func _mostrar_faixa(mostrar: bool) -> void:
	_faixa.visible = mostrar
	if mostrar:
		_atualizar_faixa()


func _atualizar_faixa() -> void:
	var comprimento := VELOCIDADE_INVESTIDA * 0.75 + 1.5
	var centro := global_position + _dir_investida * (comprimento * 0.5)
	centro.y = 0.06
	_faixa.global_position = centro
	_faixa.global_basis = Basis.looking_at(_dir_investida, Vector3.UP).scaled(Vector3(1, 1, comprimento))
	_faixa_mat.albedo_color.a = 0.25 + 0.45 * absf(sin(_relogio * 14.0))


func _atualizar_visual() -> void:
	if _rotulo == null:
		return
	var cor_escudo := Color(0.5, 0.8, 1.0)
	var mostrar_escudo := not vulneravel()
	match etapa:
		"tipo":
			_rotulo.text = "tipo: %s" % tipo_pedido if escudo else "escudo = null"
			cor_escudo = COR_TIPO.get(tipo_pedido, Color.WHITE)
		"indice":
			_rotulo.text = "pilar[%d]?" % indice_pedido if escudo else "aberto!"
			cor_escudo = Color("ffd24a")
		"if":
			var piscando := _tempo_if < AVISO_TROCA and fmod(_relogio * 6.0, 2.0) < 1.0
			_rotulo.text = "if: true" if condicao_verdadeira else "if: false"
			cor_escudo = COR_VERDE if condicao_verdadeira else COR_VERMELHO
			if piscando:
				cor_escudo = Color.WHITE
			mostrar_escudo = true   # no "if" a bolha mostra a cor da condição
		"for":
			_rotulo.text = "while" if em_while else "i = %d" % clones_criados
			cor_escudo = Color("c08aff")
	_rotulo.modulate = cor_escudo.lightened(0.3)
	if _escudo_no:
		_escudo_no.visible = mostrar_escudo
		var a := 0.15
		if etapa == "if" and condicao_verdadeira:
			a = 0.08
		_escudo_mat.albedo_color = Color(cor_escudo.r, cor_escudo.g, cor_escudo.b, a)
	if _anel_mat:
		var c := cor_escudo if etapa != "for" or em_while else Color("c08aff")
		_anel_mat.albedo_color = c
		_anel_mat.emission = c
	if _pintas_mat:
		_pintas_mat.albedo_color = cor_escudo
		_pintas_mat.emission = cor_escudo


func _animar(delta: float) -> void:
	if modelo == null:
		return
	modelo.position.y = 0.12 * sin(_relogio * 2.4) + 0.1
	if _avisando_rajada > 0.0:
		var s := 1.0 + 0.12 * sin(_relogio * 30.0)
		modelo.scale = Vector3(s, s, s)
	if _escudo_no and _escudo_no.visible:
		_escudo_no.rotate_y(delta * 0.8)
	if etapa == "if":
		_atualizar_visual()


func _piscar(cor: Color) -> void:
	if _corpo_mat == null:
		return
	_corpo_mat.albedo_color = _cores()[0] * cor
	var t := create_tween()
	t.tween_property(_corpo_mat, "albedo_color", _cores()[0], 0.15)


func _explodir() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var pai := get_parent()
	var cor: Color = _cores()[1]
	for i in 18:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3.ONE * randf_range(0.15, 0.35)
		mi.mesh = b
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = cor if i % 2 == 0 else _cores()[0]
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi.material_override = m
		pai.add_child(mi)
		mi.global_position = global_position + Vector3(0, 1.2, 0)
		var dir := Vector3(randf_range(-1, 1), randf_range(0.3, 1.4), randf_range(-1, 1)).normalized()
		var tw := mi.create_tween().set_parallel()
		tw.tween_property(mi, "global_position", mi.global_position + dir * randf_range(2.0, 4.0), 0.6)
		tw.tween_property(m, "albedo_color:a", 0.0, 0.6)
		tw.chain().tween_callback(mi.queue_free)


func _texto(onde: Vector3, texto: String, cor: Color) -> void:
	if DisplayServer.get_name() == "headless" or get_parent() == null:
		return
	var l := Label3D.new()
	l.text = texto
	l.font = FONTE_CORPO
	l.font_size = 40
	l.outline_size = 10
	l.outline_modulate = Color(0.12, 0.06, 0.1)
	l.modulate = cor
	l.pixel_size = 0.012
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	get_parent().add_child(l)
	l.global_position = onde
	var t := l.create_tween()
	t.tween_property(l, "global_position", onde + Vector3(0, 0.9, 0), 0.9)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.4)
	t.tween_callback(l.queue_free)


func _hud_banner(texto: String, cor: Color, segundos: float) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("mostrar_banner"):
		hud.mostrar_banner(texto, cor, segundos)


func _exit_tree() -> void:
	_limpar_orbes()
	_limpar_ondas()
	_limpar_tiros()
