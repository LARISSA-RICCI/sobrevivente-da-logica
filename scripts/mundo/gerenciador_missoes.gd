extends Node
# ---------------------------------------------------------------------------
# GERENCIADOR DE MISSÕES (arenas 3D: Vila, Lago Loop, Laços e Castelo).
#
#   - Quando uma fase começa, lê a lista de objetivos em dados_missoes.gd e
#     mostra o painel "MISSÃO" no canto da HUD.
#   - A cada quadro confere cada objetivo (pergaminhos, nível, tempo NESTA
#     fase, bugs derrotados NESTA fase) e marca o "certo" quando cumpre,
#     com o aviso "Objetivo cumprido!".
#   - Quando todos os objetivos obrigatórios (menos o chefe) estão feitos,
#     o CHEFE da fase aparece (aviso "CHEFE: ..." e barra de vida no alto).
#   - Chefe derrotado = MISSÃO COMPLETA. Aí missao_completa() fica true e o
#     gerenciador de fases abre a próxima fase. No Castelo (última fase),
#     aparece a tela de vitória.
#
# Atalho de teste: ?chefe=1 (navegador) ou -- --chefe (computador), junto
# com ?fase=...: os outros objetivos já começam feitos e o chefe aparece
# logo (ver gerenciador_fases.gd).
# ---------------------------------------------------------------------------

signal objetivo_cumprido(id: String)
signal chefe_apareceu(chefe: Node)
signal missao_terminou

const ChefeScript := preload("res://scripts/chefes/chefe_arena.gd")
const ESPERA_DEPOIS_DO_CHEFE := 2.4   # segundos de comemoração antes da próxima fase

var id_fase: String = ""
var objetivos: Array[Dictionary] = []   # {dados, progresso, feito}
var abates: int = 0
var tempo_na_fase: float = 0.0
var chefe: Node3D = null
var chefe_derrotado: bool = false
var _completa: bool = false
var _espera_fim: float = -1.0
var _vitoria_mostrada: bool = false

@onready var principal: Node = get_parent()
@onready var jogador: Node3D = get_parent().get_node("Jogador")
@onready var hud: CanvasLayer = get_parent().get_node("Hud")
@onready var tutorial: CanvasLayer = get_parent().get_node("Tutorial")
@onready var gerenciador_fases: Node = get_parent().get_node("GerenciadorFases")


func _ready() -> void:
	add_to_group("contadores_de_abates")
	gerenciador_fases.fase_mudou.connect(_ao_fase)
	call_deferred("_conferir_fase_inicial")


func _conferir_fase_inicial() -> void:
	if id_fase == "" and gerenciador_fases.fase_atual >= 0:
		_ao_fase(gerenciador_fases.fase_atual, DadosFases.FASES[gerenciador_fases.fase_atual])


func _ao_fase(indice: int, dados: Dictionary) -> void:
	var novo: String = str(dados.get("id", ""))
	if indice >= 0 and indice < DadosFases.FASES.size():
		novo = str(DadosFases.FASES[indice].get("id", ""))
	_remover_chefe()
	id_fase = novo
	abates = 0
	tempo_na_fase = 0.0
	chefe_derrotado = false
	_completa = false
	_espera_fim = -1.0
	objetivos.clear()
	var tipo := str(dados.get("tipo", "arena"))
	if tipo != "arena" and tipo != "":
		# Trilha e Nave têm cena própria (a missão delas fica lá).
		hud.esconder_missao()
		return
	for obj in DadosMissoes.da_fase(id_fase):
		objetivos.append({"dados": obj, "progresso": 0, "feito": false})
	if Progresso.atalho_chefe:
		Progresso.atalho_chefe = false
		for o in objetivos:
			if o["dados"]["tipo"] != "chefe":
				o["feito"] = true
				o["progresso"] = int(o["dados"].get("alvo", 1))
	hud.mostrar_missao(_itens_para_hud())


# ---------- perguntas (gerenciador de fases e testes) ----------

func tem_missao() -> bool:
	return not objetivos.is_empty()


func missao_completa() -> bool:
	return _completa and _espera_fim <= 0.0


func objetivo_feito(id: String) -> bool:
	for o in objetivos:
		if o["dados"]["id"] == id:
			return o["feito"]
	return false


func obrigatorios_menos_chefe_feitos() -> bool:
	for o in objetivos:
		var d: Dictionary = o["dados"]
		if d["tipo"] == "chefe" or d.get("opcional", false):
			continue
		if not o["feito"]:
			return false
	return true


# Chamado por bug.gd quando um bug é derrotado (call_group).
func ao_abate(_bug: Node) -> void:
	if tutorial != null and tutorial.rodando:
		return
	abates += 1


# ---------- a cada quadro ----------

func _process(delta: float) -> void:
	if objetivos.is_empty() or jogador.esta_morto():
		return
	if tutorial != null and tutorial.rodando:
		return
	if gerenciador_fases.has_method("ocupado") and gerenciador_fases.ocupado() and not _completa:
		return
	tempo_na_fase += delta
	var mudou := false
	for o in objetivos:
		if o["feito"]:
			continue
		var d: Dictionary = o["dados"]
		var antes: int = o["progresso"]
		o["progresso"] = _medir(d)
		if o["progresso"] != antes:
			mudou = true
		if d["tipo"] != "chefe" and o["progresso"] >= int(d.get("alvo", 1)) and _pode_marcar(d):
			o["feito"] = true
			mudou = true
			objetivo_cumprido.emit(d["id"])
			hud.mostrar_banner("Objetivo cumprido!\n" + DadosMissoes.texto(d), Color("7af07a"), 1.6)
	# Chefe: aparece depois dos outros objetivos.
	if chefe == null and not chefe_derrotado and _tem_chefe() and obrigatorios_menos_chefe_feitos() and _pode_chamar_chefe():
		_chamar_chefe()
		mudou = true
	if is_instance_valid(chefe):
		hud.atualizar_chefe(chefe.vida, chefe.vida_maxima, chefe.texto_estado(), chefe.texto_codigo(), chefe.vulneravel())
	# Sem chefe (fase sem chefe): completa quando os obrigatórios acabam.
	if not _completa and not _tem_chefe() and obrigatorios_menos_chefe_feitos():
		_completar()
	if _espera_fim > 0.0:
		_espera_fim -= delta
		if _espera_fim <= 0.0:
			_ao_fim_da_comemoracao()
	if mudou:
		hud.atualizar_missao(_itens_para_hud())


func _medir(d: Dictionary) -> int:
	match str(d["tipo"]):
		"pergaminhos":
			var g := principal.get_node_or_null("GerenciadorPergaminhos")
			return g.coletados_obrigatorios if g else 0
		"nivel":
			return jogador.nivel
		"tempo":
			return int(tempo_na_fase)
		"abates":
			return abates
		"chefe":
			return 1 if chefe_derrotado else 0
	return 0


func _pode_marcar(d: Dictionary) -> bool:
	# O pergaminho só conta depois que o card dele fecha.
	if d["tipo"] == "pergaminhos":
		var g := principal.get_node_or_null("GerenciadorPergaminhos")
		return g == null or not g.card_aberto()
	return true


func _pode_chamar_chefe() -> bool:
	var g := principal.get_node_or_null("GerenciadorPergaminhos")
	if g and g.has_method("card_aberto") and g.card_aberto():
		return false
	return not get_tree().paused


func _tem_chefe() -> bool:
	for o in objetivos:
		if o["dados"]["tipo"] == "chefe":
			return true
	return false


func _itens_para_hud() -> Array:
	var itens: Array = []
	for o in objetivos:
		var d: Dictionary = o["dados"]
		var t := DadosMissoes.texto(d)
		var alvo := int(d.get("alvo", 1))
		if not o["feito"]:
			match str(d["tipo"]):
				"pergaminhos", "abates":
					t += " (%d/%d)" % [mini(o["progresso"], alvo), alvo]
				"tempo":
					t += " (%d/%d)" % [mini(o["progresso"], alvo), alvo]
				"nivel":
					t += " (agora: %d)" % o["progresso"]
				"chefe":
					if is_instance_valid(chefe):
						t += "  <- AGORA!"
					else:
						t += "  (depois dos outros)"
		itens.append({"texto": t, "feito": o["feito"], "opcional": d.get("opcional", false)})
	return itens


# ---------- o chefe ----------

func _chamar_chefe() -> void:
	var c: CharacterBody3D = CharacterBody3D.new()
	c.set_script(ChefeScript)
	var spawner := principal.get_node_or_null("Spawner")
	var cena_bug: PackedScene = spawner.cena_inimigo if spawner else null
	c.configurar(id_fase, cena_bug)
	c.name = "Chefe"
	c.position = _ponto_do_chefe()
	principal.add_child(c)
	chefe = c
	c.derrotado.connect(_ao_derrotar_chefe)
	if spawner:
		spawner.set("modo_chefe", true)
	hud.mostrar_chefe(c.nome, c.vida_maxima)
	var dica: String = DadosMissoes.chefe_da_fase(id_fase).get("dica", "")
	hud.mostrar_banner("CHEFE: " + c.nome + "\n" + dica, Color("ff7a9a"), 3.0)
	chefe_apareceu.emit(c)


func _ponto_do_chefe() -> Vector3:
	var base := jogador.global_position
	base.y = 0.0
	var frente := Vector3.FORWARD
	var cam := jogador.get_node_or_null("CameraOmbro") as Node3D
	if cam:
		frente = -cam.global_transform.basis.z
		frente.y = 0.0
		frente = frente.normalized() if frente.length() > 0.1 else Vector3.FORWARD
	for tentativa in 12:
		var ang := tentativa * 0.6 * (1 if tentativa % 2 == 0 else -1)
		var p := base + frente.rotated(Vector3.UP, ang) * 11.0
		p.x = clampf(p.x, -MapaVila.LIMITE_SPAWN + 4, MapaVila.LIMITE_SPAWN - 4)
		p.z = clampf(p.z, -MapaVila.LIMITE_SPAWN + 4, MapaVila.LIMITE_SPAWN - 4)
		if not ZonaSegura.no_lago(p) and not MapaVila.dentro_de_construcao(p, 2.0):
			return p
	return Vector3(0, 0, 6)


func _ao_derrotar_chefe() -> void:
	chefe_derrotado = true
	for o in objetivos:
		if o["dados"]["tipo"] == "chefe":
			o["feito"] = true
			o["progresso"] = 1
			objetivo_cumprido.emit(o["dados"]["id"])
	chefe = null
	hud.esconder_chefe()
	var spawner := principal.get_node_or_null("Spawner")
	if spawner:
		spawner.set("modo_chefe", false)
	hud.atualizar_missao(_itens_para_hud())
	_completar()


func _completar() -> void:
	if _completa:
		return
	_completa = true
	_espera_fim = ESPERA_DEPOIS_DO_CHEFE
	var ultima: bool = gerenciador_fases.fase_atual >= DadosFases.FASES.size() - 1
	hud.mostrar_banner("MISSÃO COMPLETA!" if not ultima else "VOCÊ VENCEU O ALGORITMO!", Color("ffe08a"), 2.0)


func _ao_fim_da_comemoracao() -> void:
	missao_terminou.emit()
	# Última fase (Castelo): tela de vitória.
	if gerenciador_fases.fase_atual >= DadosFases.FASES.size() - 1 and not _vitoria_mostrada:
		_vitoria_mostrada = true
		ProgressoJornada.marcar_concluida(gerenciador_fases.fase_atual)
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.mostrar_vitoria(principal.tempo_decorrido, jogador.nivel)


func _remover_chefe() -> void:
	if is_instance_valid(chefe):
		chefe.queue_free()
	chefe = null
	if hud:
		hud.esconder_chefe()
	var spawner := principal.get_node_or_null("Spawner") if principal else null
	if spawner:
		spawner.set("modo_chefe", false)


# ---------- ganchos de teste ----------

# Marca todos os objetivos menos o chefe (como o atalho ?chefe=1).
func forcar_objetivos_menos_chefe() -> void:
	for o in objetivos:
		if o["dados"]["tipo"] != "chefe":
			o["feito"] = true
			o["progresso"] = int(o["dados"].get("alvo", 1))
	hud.atualizar_missao(_itens_para_hud())


func forcar_derrota_do_chefe() -> void:
	if is_instance_valid(chefe):
		chefe._morrer()
