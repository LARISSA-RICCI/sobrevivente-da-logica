extends Node
# ---------------------------------------------------------------------------
# GERENCIADOR DOS PERGAMINHOS: só na fase da Vila das Variáveis.
#
#   - Cria os pergaminhos no mundo quando a Vila começa.
#   - Não deixa coletar enquanto o tutorial está rodando.
#   - Mostra o card didático (pausa o jogo) ao pegar cada um.
#   - Atualiza o contador "Pergaminhos 0/4" e a setinha da HUD.
#   - A seta NÃO aponta para o pergaminho escondido até os outros 3
#     serem pegos, ou ela chegar a 10 m dele.
#   - O bônus (CONSTANTE) não entra na conta e não termina a fase.
#   - Nas outras arenas (Lago, Laços, Castelo), que reaproveitam o
#     cenário da Vila, os pergaminhos NÃO aparecem.
# ---------------------------------------------------------------------------

signal todos_obrigatorios_coletados

const PergaminhoScript := preload("res://scripts/mundo/pergaminho.gd")
const CardScript := preload("res://scripts/ui/card_pergaminho.gd")

var coletados_obrigatorios: int = 0
var coletados_ids: Array[String] = []

var _ativos: Array[Node] = []
var _card: CanvasLayer
var _na_vila: bool = false
var _hud_ligada: bool = false

@onready var principal: Node = get_parent()
@onready var jogador: Node3D = get_parent().get_node("Jogador")
@onready var hud: CanvasLayer = get_parent().get_node("Hud")
@onready var tutorial: CanvasLayer = get_parent().get_node("Tutorial")
@onready var gerenciador_fases: Node = get_parent().get_node("GerenciadorFases")


func _ready() -> void:
	_card = CanvasLayer.new()
	_card.name = "CardPergaminho"
	_card.set_script(CardScript)
	principal.add_child.call_deferred(_card)
	gerenciador_fases.fase_mudou.connect(_ao_fase)
	# Se a fase 1 já começou neste mesmo quadro (atalhos / telas puladas),
	# o sinal pode ter disparado antes de nos conectarmos. Conferimos
	# a fase ATUAL (não a de quando este _ready rodou, que ainda era -1).
	call_deferred("_conferir_fase_inicial")


func _conferir_fase_inicial() -> void:
	_ao_fase(gerenciador_fases.fase_atual, {})


func _ao_fase(indice: int, _dados: Dictionary) -> void:
	var id_fase := ""
	if indice >= 0 and indice < DadosFases.FASES.size():
		id_fase = str(DadosFases.FASES[indice].get("id", ""))
	if id_fase == "vila":
		_iniciar_vila()
	else:
		_encerrar_vila()


func _iniciar_vila() -> void:
	if _na_vila and not _ativos.is_empty():
		return
	_limpar()
	_na_vila = true
	coletados_obrigatorios = 0
	coletados_ids.clear()
	for dados in DadosPergaminhos.LISTA:
		var p: Area3D = PergaminhoScript.new()
		p.name = "Pergaminho_%s" % dados["id"]
		p.dados = dados
		principal.add_child(p)
		p.global_position = dados["posicao"]
		p.coletado.connect(_ao_coletar)
		_ativos.append(p)
	_atualizar_hud()


func _encerrar_vila() -> void:
	_na_vila = false
	_limpar()
	if hud and hud.has_method("mostrar_pergaminhos"):
		hud.mostrar_pergaminhos(false)


func _limpar() -> void:
	for p in _ativos:
		if is_instance_valid(p):
			p.queue_free()
	_ativos.clear()


func _process(_delta: float) -> void:
	if not _na_vila:
		return
	var tut_rodando: bool = tutorial != null and tutorial.rodando
	# Só conta (e pode pegar) depois do tutorial, para não atrapalhar os 5 passos.
	for p in _ativos:
		if is_instance_valid(p):
			p.coletavel = not tut_rodando
	_hud_ligada = not tut_rodando
	_atualizar_hud()
	_atualizar_seta()


func _ao_coletar(pergaminho: Area3D) -> void:
	if not is_instance_valid(pergaminho):
		return
	var dados: Dictionary = pergaminho.dados
	var id: String = pergaminho.id_tipo()
	if id in coletados_ids:
		return
	coletados_ids.append(id)
	_ativos.erase(pergaminho)
	if pergaminho.eh_obrigatorio():
		coletados_obrigatorios += 1
	var xp: int = int(dados.get("xp", 0))
	if xp > 0 and is_instance_valid(jogador):
		jogador.ganhar_xp(xp)
	_atualizar_hud()
	if is_instance_valid(_card) and _card.has_method("mostrar"):
		await _card.mostrar(dados)
	if todos_coletados():
		todos_obrigatorios_coletados.emit()


func todos_coletados() -> bool:
	return coletados_obrigatorios >= DadosPergaminhos.total_obrigatorios()


func card_aberto() -> bool:
	return is_instance_valid(_card) and _card.has_method("esta_aberto") and _card.esta_aberto()


func _atualizar_hud() -> void:
	if hud == null or not hud.has_method("atualizar_pergaminhos"):
		return
	var mostrar := _na_vila and _hud_ligada
	hud.mostrar_pergaminhos(mostrar)
	if mostrar:
		hud.atualizar_pergaminhos(coletados_obrigatorios, DadosPergaminhos.total_obrigatorios())


func _atualizar_seta() -> void:
	if hud == null or not hud.has_method("atualizar_seta_pergaminho"):
		return
	if not _na_vila or not _hud_ligada or card_aberto() or todos_coletados():
		hud.atualizar_seta_pergaminho(Vector2.ZERO, false)
		return
	var alvo := _pergaminho_alvo_da_seta()
	if alvo == null:
		hud.atualizar_seta_pergaminho(Vector2.ZERO, false)
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var mundo: Vector3 = alvo.global_position + Vector3(0, 1.3, 0)
	var atras := camera.is_position_behind(mundo)
	var tela: Vector2 = camera.unproject_position(mundo)
	if atras:
		# Se está atrás da câmera, empurra o ponto para a borda oposta.
		var centro := get_viewport().get_visible_rect().size * 0.5
		tela = centro - (tela - centro)
	hud.atualizar_seta_pergaminho(tela, true)


# Qual pergaminho a seta aponta: o obrigatório mais perto, pulando o
# escondido até ela pegar os outros ou chegar perto dele.
func _pergaminho_alvo_da_seta() -> Node3D:
	var melhor: Node3D = null
	var melhor_d := INF
	var restantes_visiveis := 0
	for p in _ativos:
		if not is_instance_valid(p) or not p.eh_obrigatorio():
			continue
		if p.eh_escondido() and not _pode_apontar_escondido(p):
			continue
		restantes_visiveis += 1
		var d: float = jogador.global_position.distance_to(p.global_position)
		if d < melhor_d:
			melhor_d = d
			melhor = p
	# Se só resta o escondido, aponta para ele (mesmo de longe).
	if melhor == null:
		for p in _ativos:
			if is_instance_valid(p) and p.eh_obrigatorio() and p.eh_escondido():
				return p
	# Perto o bastante (a gente já vê o brilho): some a seta.
	if melhor != null and melhor_d < 8.0:
		var camera := get_viewport().get_camera_3d()
		if camera and not camera.is_position_behind(melhor.global_position):
			var tela: Vector2 = camera.unproject_position(melhor.global_position)
			var r := get_viewport().get_visible_rect().grow(-80)
			if r.has_point(tela):
				return null
	return melhor


func _pode_apontar_escondido(p: Node3D) -> bool:
	# Já pegou os outros obrigatórios? Aí a seta guia até o último.
	var faltam_visiveis := 0
	for q in _ativos:
		if is_instance_valid(q) and q.eh_obrigatorio() and not q.eh_escondido():
			faltam_visiveis += 1
	if faltam_visiveis == 0:
		return true
	return jogador.global_position.distance_to(p.global_position) <= DadosPergaminhos.DISTANCIA_REVELA_ESCONDIDO
