extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: teste automático dos PERGAMINHOS da Vila das Variáveis.
# Confere que:
#   - existem 4 obrigatórios (INT, FLOAT, STRING, BOOLEAN) e 1 bônus;
#   - nenhum obrigatório nasceu na água funda;
#   - o BOOLEAN está escondido e a seta não aponta para ele no começo;
#   - o contador vai de 0/4 a 4/4; o bônus não entra na conta;
#   - o card abre e fecha; os 4 marcam o objetivo da missão da Vila
#     (e a Vila NÃO termina só por tempo/nível — nesse caso aparece o aviso);
#   - desde as missões (06/12/2026), a Vila termina depois do CHEFE
#     (os 4 pergaminhos + nível + Bug Sem Tipo);
#   - nas outras fases os pergaminhos não aparecem.
#   godot --headless --path . --script res://scripts/ferramentas/testar_pergaminhos.gd
# ---------------------------------------------------------------------------

var _falhas: Array[String] = []


func _initialize() -> void:
	_testar_dados()

	root.set_meta("pular_telas_de_fase", true)
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	await _quadros(10)
	var cena := current_scene
	var jogadora: Node3D = cena.get_node("Jogador")
	var fases: Node = cena.get_node("GerenciadorFases")
	var gestor: Node = cena.get_node("GerenciadorPergaminhos")
	var hud: CanvasLayer = cena.get_node("Hud")
	cena.get_node("Spawner").process_mode = Node.PROCESS_MODE_DISABLED
	jogadora.get_node("AtaqueAutomatico").process_mode = Node.PROCESS_MODE_DISABLED
	for b in get_nodes_in_group("inimigos"):
		b.queue_free()
	await process_frame

	_conferir(fases.fase_atual == 0, "começou na Vila")
	_conferir(_contar() == DadosPergaminhos.LISTA.size(),
		"nasceram todos os pergaminhos (%d, achados %d)" % [DadosPergaminhos.LISTA.size(), _contar()])
	_conferir(_achar("boolean") != null, "o BOOLEAN nasceu")
	_conferir(_achar("constante") != null, "o bônus CONSTANTE nasceu")
	# Nenhum obrigatório na água funda (o FLOAT pode estar no deck, que é seco).
	for p in get_nodes_in_group("pergaminhos"):
		if p.eh_obrigatorio():
			_conferir(not ZonaSegura.na_agua(p.global_position),
				"%s não nasceu na água funda" % p.id_tipo())

	# A seta, no começo (longe do escondido), não aponta para o BOOLEAN.
	var alvo0: Node = gestor._pergaminho_alvo_da_seta()
	_conferir(alvo0 != null and alvo0.id_tipo() != "boolean",
		"a seta inicial não aponta para o BOOLEAN escondido (apontou para %s)" % (alvo0.id_tipo() if alvo0 else "nada"))

	# HUD: 0/4 visível (tutorial não está rodando).
	await _quadros(3)
	_conferir(gestor.coletados_obrigatorios == 0, "contador começa em 0")
	var rotulo: Label = hud.get_node_or_null("RotuloPergaminhos")
	_conferir(rotulo != null and rotulo.visible and rotulo.text == "Pergaminhos 0/4",
		"HUD mostra 'Pergaminhos 0/4'")

	# Nas outras fases (o cenário da Vila é reaproveitado) eles somem.
	gestor._ao_fase(2, DadosFases.FASES[2])   # Lago
	await _quadros(4)
	_conferir(_contar() == 0, "no Lago os pergaminhos não aparecem")
	_conferir(rotulo == null or not rotulo.visible, "no Lago o contador some")
	# Volta para a Vila (como se a fase 1 tivesse recomeçado).
	fases.fase_atual = 0
	gestor._ao_fase(0, DadosFases.FASES[0])
	await _quadros(4)
	_conferir(_contar() == DadosPergaminhos.LISTA.size(), "os pergaminhos voltam na Vila")
	rotulo = hud.get_node_or_null("RotuloPergaminhos")

	# Tempo/nível da Trilha chegam ANTES de coletar: só avisa, não troca de fase.
	cena.tempo_decorrido = 61.0
	jogadora.nivel = 4
	await _quadros(4)
	_conferir(fases.fase_atual == 0, "tempo/nível não encerram a Vila sem os pergaminhos")
	_conferir(fases._avisou_pergaminhos, "apareceu o aviso de coletar os que faltam")
	# Devolve o nível para o bônus não atrapalhar contas (o tempo pode ficar).
	jogadora.nivel = 1
	cena.tempo_decorrido = 5.0

	# Coleta o bônus primeiro: o contador continua 0/4 e a fase não acaba.
	await _coletar(jogadora, "constante")
	_conferir(gestor.coletados_obrigatorios == 0, "o bônus não entra no 0/4")
	_conferir(fases.fase_atual == 0, "o bônus não termina a Vila")
	_conferir(jogadora.xp > 0 or jogadora.nivel > 1, "o bônus deu XP")

	# Os 4 obrigatórios, nesta ordem (os visíveis antes do escondido).
	var ordem := ["int", "string", "float", "boolean"]
	for i in ordem.size():
		await _coletar(jogadora, ordem[i])
		_conferir(gestor.coletados_obrigatorios == i + 1,
			"depois de %s o contador é %d/4" % [ordem[i], i + 1])
		rotulo = hud.get_node_or_null("RotuloPergaminhos")
		if rotulo and i < ordem.size() - 1:
			_conferir(rotulo.text == "Pergaminhos %d/4" % (i + 1),
				"HUD atualizou para %d/4" % (i + 1))

	_conferir(gestor.todos_coletados(), "os 4 obrigatórios foram coletados")
	# Missões: o objetivo "pergaminhos" fica marcado, mas a Vila só termina
	# depois do chefe. Completa o resto (nível) e derrota o chefe.
	var missoes: Node = cena.get_node("GerenciadorMissoes")
	var espera_card := 2.0
	while espera_card > 0.0 and (paused or not missoes.objetivo_feito("pergaminhos")):
		await create_timer(0.05).timeout
		espera_card -= 0.05
	_conferir(missoes.objetivo_feito("pergaminhos"), "a missão marcou os 4 pergaminhos")
	_conferir(fases.fase_atual == 0, "só os pergaminhos não terminam a Vila (falta o chefe)")
	missoes.forcar_objetivos_menos_chefe()
	var espera_chefe := 3.0
	while espera_chefe > 0.0 and not is_instance_valid(missoes.chefe):
		await process_frame
		espera_chefe -= 1.0 / 60.0
	_conferir(is_instance_valid(missoes.chefe), "o chefe da Vila apareceu depois dos objetivos")
	missoes.forcar_derrota_do_chefe()

	# Depois do último card, a Vila deve avançar para a Trilha (plataforma).
	var limite := 6.0
	while limite > 0.0 and current_scene != null and current_scene == cena:
		await create_timer(0.1).timeout
		limite -= 0.1
	var caminho := ""
	if current_scene:
		caminho = str(current_scene.scene_file_path)
	_conferir("trilha" in caminho.to_lower() or (current_scene != cena and current_scene != null),
		"a Vila terminou e abriu a Trilha (cena: %s)" % caminho)

	print("TESTE PERGAMINHOS " + ("PASSOU" if _falhas.is_empty() else "FALHOU: " + ", ".join(_falhas)))
	quit(0 if _falhas.is_empty() else 1)


func _testar_dados() -> void:
	_conferir(DadosPergaminhos.total_obrigatorios() == 4, "são 4 pergaminhos obrigatórios")
	var ids: Array[String] = []
	var escondidos := 0
	var bonus := 0
	for d in DadosPergaminhos.LISTA:
		ids.append(str(d["id"]))
		if d.get("escondido", false):
			escondidos += 1
			_conferir(d.get("obrigatorio", true), "o escondido é obrigatório")
			_conferir(d.has("pista"), "o escondido tem uma pista visível")
			_conferir("Explorar" in str(d.get("texto", "")), "o card do escondido fala de explorar")
		if not d.get("obrigatorio", true):
			bonus += 1
		if d.get("obrigatorio", true):
			_conferir(not ZonaSegura.na_agua(d["posicao"]),
				"%s (dados) não está na água funda" % d["id"])
	_conferir("int" in ids and "float" in ids and "string" in ids and "boolean" in ids,
		"os 4 tipos estão na lista")
	_conferir(escondidos == 1, "há exatamente 1 pergaminho escondido")
	_conferir(bonus == 1, "há 1 pergaminho bônus")
	for d in DadosPergaminhos.LISTA:
		if d["id"] == "float":
			_conferir(ZonaSegura.no_deck(d["posicao"]), "o FLOAT fica no deck da ilha segura")
		# Vila nova (30/11/2026): nenhum pergaminho dentro de casa, barraca ou poço.
		_conferir(not MapaVila.dentro_de_construcao(d["posicao"], 0.3),
			"%s não ficou dentro de uma construção" % d["id"])
		var p: Vector3 = d["posicao"]
		_conferir(absf(p.x) < MapaVila.LIMITE_SPAWN and absf(p.z) < MapaVila.LIMITE_SPAWN,
			"%s está dentro da arena" % d["id"])
	# O BOOLEAN continua escondido ATRÁS da barraca BOOLEAN (mais ao norte).
	for b in MapaVila.BARRACAS:
		if b[0] == "barraca_boolean":
			for d in DadosPergaminhos.LISTA:
				if d["id"] == "boolean":
					_conferir(absf(d["posicao"].x - b[1]) < 2.0 and d["posicao"].z < b[2] - 1.0,
						"o BOOLEAN está atrás da barraca BOOLEAN")
	print("dados dos pergaminhos ok? ", _falhas.is_empty())


func _contar() -> int:
	return get_nodes_in_group("pergaminhos").size()


func _achar(id: String) -> Node:
	for p in get_nodes_in_group("pergaminhos"):
		if p.id_tipo() == id:
			return p
	return null


func _coletar(jogadora: Node3D, id: String) -> void:
	var p := _achar(id)
	_conferir(p != null, "achou o pergaminho %s para coletar" % id)
	if p == null:
		return
	# Pousa no pergaminho (um pouco acima do chão, como a cápsula dela).
	jogadora.global_position = p.global_position + Vector3(0, jogadora.global_position.y, 0)
	# Espera a área detectar e o card abrir (espera mínima ~0,35 s).
	var limite := 2.0
	var card: CanvasLayer = current_scene.get_node_or_null("CardPergaminho")
	while limite > 0.0 and (card == null or not card.esta_aberto()):
		await process_frame
		limite -= 1.0 / 60.0
		if current_scene:
			card = current_scene.get_node_or_null("CardPergaminho")
	_conferir(card != null and card.esta_aberto(), "o card de %s abriu" % id)
	# Espera poder fechar e aperta Enter.
	await create_timer(0.45).timeout
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_ENTER
	tecla.pressed = true
	Input.parse_input_event(tecla)
	await _quadros(2)
	tecla = InputEventKey.new()
	tecla.keycode = KEY_ENTER
	tecla.pressed = false
	Input.parse_input_event(tecla)
	limite = 2.0
	while limite > 0.0 and card != null and card.esta_aberto():
		await process_frame
		limite -= 1.0 / 60.0
	_conferir(card == null or not card.esta_aberto(), "o card de %s fechou" % id)
	await _quadros(4)


func _conferir(ok: bool, o_que: String) -> void:
	print(("  ok   " if ok else "  FALHOU ") + o_que)
	if not ok:
		_falhas.append(o_que)


func _quadros(n: int) -> void:
	for i in n:
		await process_frame
