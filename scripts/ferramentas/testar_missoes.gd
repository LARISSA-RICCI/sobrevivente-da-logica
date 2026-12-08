extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: teste automático das MISSÕES de cada fase.
# Confere que:
#   - toda fase tem 2 a 4 objetivos; as arenas e a Nave terminam no chefe;
#     a Trilha termina no portal return; (sem chefe);
#   - a lista aparece na HUD e na tela de abertura da fase;
#   - os objetivos se marcam sozinhos (nível, pergaminhos, tempo, bugs);
#   - o chefe só aparece DEPOIS dos outros objetivos, com o aviso "CHEFE:";
#   - a fase só termina com a missão completa (Vila -> Trilha, Lago ->
#     Laços) e o Castelo termina com a tela de vitória;
#   - a Trilha marca gemas e o portal;
#   - o atalho ?fase=lago&chefe=1 (-- --fase=lago --chefe) abre direto o
#     chefe, com a Lex no nível da fase.
#   godot --headless --path . --script res://scripts/ferramentas/testar_missoes.gd
# ---------------------------------------------------------------------------

var _falhas: Array[String] = []


func _initialize() -> void:
	_testar_dados()
	root.set_meta("pular_telas_de_fase", true)
	await _testar_tela_de_fase()
	await _testar_arenas()
	await _testar_trilha()
	await _testar_atalho()
	print("TESTE MISSÕES " + ("PASSOU" if _falhas.is_empty() else "FALHOU: " + ", ".join(_falhas)))
	quit(0 if _falhas.is_empty() else 1)


func _testar_dados() -> void:
	for fase in DadosFases.FASES:
		var id: String = fase["id"]
		var lista := DadosMissoes.da_fase(id)
		_conferir(lista.size() >= 2 and lista.size() <= 4, "%s tem 2 a 4 objetivos (%d)" % [id, lista.size()])
		var chefes := 0
		for o in lista:
			if o["tipo"] == "chefe":
				chefes += 1
			_conferir(DadosMissoes.texto(o) != "" and not "%d" in DadosMissoes.texto(o), "texto pronto: " + DadosMissoes.texto(o))
		if id == "trilha":
			_conferir(chefes == 0, "a Trilha não tem chefe")
			_conferir(lista[-1]["tipo"] == "portal", "a Trilha termina no portal return;")
		else:
			_conferir(chefes == 1 and lista[-1]["tipo"] == "chefe", "%s termina com 1 chefe" % id)
			_conferir(not DadosMissoes.chefe_da_fase(id).is_empty(), "%s tem dados de chefe" % id)


func _testar_tela_de_fase() -> void:
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	await _quadros(10)
	var tela: CanvasLayer = current_scene.get_node("TelaDeFase")
	tela.preencher(DadosFases.FASES[DadosFases.indice_de("lago")])
	_conferir(tela.rotulo_objetivos != null and tela.rotulo_objetivos.visible
		and "Condicional" in tela.rotulo_objetivos.text and "MISSÃO" in tela.rotulo_objetivos.text,
		"a tela de abertura do Lago lista a missão (%s)" % (tela.rotulo_objetivos.text if tela.rotulo_objetivos else "?"))
	tela.preencher(DadosFases.TITULO)
	_conferir(not tela.rotulo_objetivos.visible, "a capa não mostra missão")


func _preparar(cena: Node) -> void:
	cena.get_node("Spawner").process_mode = Node.PROCESS_MODE_DISABLED
	var j: Node = cena.get_node("Jogador")
	j.get_node("AtaqueAutomatico").process_mode = Node.PROCESS_MODE_DISABLED
	j.vida_maxima = 99999
	j.vida = 99999
	for b in get_nodes_in_group("inimigos"):
		b.queue_free()


func _testar_arenas() -> void:
	Progresso.ativo = false
	Progresso.atalho_usado = true
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	await _quadros(12)
	var cena := current_scene
	_preparar(cena)
	var fases: Node = cena.get_node("GerenciadorFases")
	var missoes: Node = cena.get_node("GerenciadorMissoes")
	var hud: CanvasLayer = cena.get_node("Hud")
	var jogadora: Node = cena.get_node("Jogador")
	var gestor: Node = cena.get_node("GerenciadorPergaminhos")
	await _quadros(3)

	# ---- Vila ----
	_conferir(fases.fase_atual == 0 and missoes.id_fase == "vila", "a missão da Vila começou")
	var painel: Control = hud.get_node_or_null("PainelMissao")
	_conferir(painel != null and painel.visible, "o painel MISSÃO aparece na HUD")
	var linhas: Array[String] = hud.textos_da_missao()
	_conferir(linhas.size() == 3 and "pergaminhos" in linhas[0] and "nível" in linhas[1] and "Bug Sem Tipo" in linhas[2],
		"a lista da Vila tem pergaminhos, nível e chefe (%s)" % str(linhas))
	_conferir(not is_instance_valid(missoes.chefe), "o chefe ainda não apareceu")
	# Nível 3: o objetivo se marca sozinho, com o aviso.
	while jogadora.nivel < 3:
		jogadora.ganhar_xp(jogadora.xp_necessario)
	await _quadros(3)
	_conferir(missoes.objetivo_feito("nivel"), "chegar ao nível 3 marca o objetivo")
	_conferir("Objetivo cumprido" in hud.texto_do_banner(), "aparece o aviso 'Objetivo cumprido!'")
	_conferir(not is_instance_valid(missoes.chefe), "com os pergaminhos faltando, o chefe não aparece")
	# Pergaminhos 4/4 (sem abrir os cards).
	gestor.coletados_obrigatorios = 4
	await _quadros(3)
	_conferir(missoes.objetivo_feito("pergaminhos"), "4/4 pergaminhos marca o objetivo")
	_conferir(is_instance_valid(missoes.chefe) and missoes.chefe.modo == "tipo", "o chefe Bug Sem Tipo apareceu")
	_conferir("CHEFE: Bug Sem Tipo" in hud.texto_do_banner(), "aviso 'CHEFE: Bug Sem Tipo' (%s)" % hud.texto_do_banner())
	_conferir(hud.chefe_visivel(), "a barra de vida do chefe aparece")
	var nome_chefe: Label = hud.get_node("PainelChefe/NomeChefe")
	_conferir("Bug Sem Tipo" in nome_chefe.text, "a barra mostra o nome do chefe")
	_conferir(fases.fase_atual == 0, "a Vila não termina antes do chefe")
	missoes.forcar_derrota_do_chefe()
	await _quadros(3)
	_conferir(missoes.objetivo_feito("chefe") and "MISSÃO COMPLETA" in hud.texto_do_banner(), "chefe derrotado: MISSÃO COMPLETA!")
	_conferir(not hud.chefe_visivel(), "a barra do chefe some")
	var linha_chefe: Array[String] = hud.textos_da_missao()
	# A Vila vai para a Trilha (cena própria) depois da comemoração.
	var limite := 6.0
	while limite > 0.0 and current_scene == cena:
		await create_timer(0.1).timeout
		limite -= 0.1
	_conferir(current_scene != cena and current_scene != null and "trilha" in str(current_scene.scene_file_path),
		"a Vila completa abre a Trilha")

	# ---- Lago -> Laços (abre a arena já no Lago) ----
	Progresso.ativo = false
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	await _quadros(12)
	cena = current_scene
	_preparar(cena)
	fases = cena.get_node("GerenciadorFases")
	missoes = cena.get_node("GerenciadorMissoes")
	hud = cena.get_node("Hud")
	await fases._ir_para_fase(DadosFases.indice_de("lago"))
	await _quadros(3)
	_conferir(missoes.id_fase == "lago" and missoes.objetivos.size() == 3, "a missão do Lago começou")
	_conferir("Condicional" in hud.textos_da_missao()[2], "o Lago lista o chefe Condicional")
	# Bugs derrotados contam (bug.gd chama ao_abate).
	var bug: Node3D = cena.get_node("Spawner").cena_inimigo.instantiate()
	bug.position = Vector3(5, 0, 5)
	cena.add_child(bug)
	await _quadros(2)
	bug.receber_dano(99)
	await _quadros(2)
	_conferir(missoes.abates == 1, "derrotar um bug conta para 'Derrote 15 bugs' (%d)" % missoes.abates)
	missoes.abates = 15
	await _quadros(3)
	_conferir(missoes.objetivo_feito("abates"), "15 bugs marca o objetivo")
	_conferir(not is_instance_valid(missoes.chefe), "faltando o tempo, o chefe não aparece")
	missoes.tempo_na_fase = 46.0
	await _quadros(3)
	_conferir(missoes.objetivo_feito("tempo"), "45 s no Lago marca o objetivo")
	_conferir(is_instance_valid(missoes.chefe) and missoes.chefe.modo == "if", "o chefe Condicional apareceu")
	missoes.forcar_derrota_do_chefe()
	limite = 5.0
	while limite > 0.0 and fases.fase_atual == DadosFases.indice_de("lago"):
		await create_timer(0.1).timeout
		limite -= 0.1
	_conferir(fases.fase_atual == DadosFases.indice_de("lacos"), "o Lago completo abre os Laços")
	_conferir(missoes.id_fase == "lacos" and not missoes.objetivo_feito("chefe"), "a missão dos Laços começa do zero")

	# ---- Castelo: missão completa = vitória ----
	await fases._ir_para_fase(DadosFases.indice_de("castelo"))
	await _quadros(3)
	_conferir(missoes.id_fase == "castelo", "a missão do Castelo começou")
	missoes.forcar_objetivos_menos_chefe()
	await _quadros(3)
	_conferir(is_instance_valid(missoes.chefe) and missoes.chefe.modo == "revisao", "o chefe final O Algoritmo apareceu")
	missoes.forcar_derrota_do_chefe()
	limite = 5.0
	while limite > 0.0 and not hud.fim_de_jogo.visible:
		await create_timer(0.1).timeout
		limite -= 0.1
	var titulo: Label = hud.get_node("FimDeJogo/Centro/Caixa/RotuloTitulo")
	_conferir(hud.fim_de_jogo.visible and "venceu" in titulo.text, "o Castelo completo mostra a vitória")
	paused = false


func _testar_trilha() -> void:
	Progresso.comecar_do_zero(DadosFases.indice_de("lago"))
	change_scene_to_file("res://cenas/plataforma/trilha_ate_o_lago.tscn")
	await _quadros(12)
	var fase := current_scene
	var linhas: Array[String] = fase.hud.textos_da_missao()
	_conferir(linhas.size() == 3 and "portal" in linhas[2], "a Trilha lista gemas, chaves e o portal (%s)" % str(linhas))
	Progresso.gemas = 9
	fase.coletar("gema", Vector3.ZERO)
	_conferir(fase.missao_feita("gemas"), "10 gemas marca o bônus")
	_conferir(not fase.missao_feita("portal"), "o portal ainda não")
	fase.terminar()
	await _quadros(2)
	_conferir(fase.missao_feita("portal"), "chegar ao portal marca o objetivo")
	await create_timer(2.6).timeout


func _testar_atalho() -> void:
	Progresso.ativo = false
	Progresso.atalho_usado = false
	root.set_meta("atalho_fase", "lago")
	root.set_meta("atalho_chefe", true)
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	await _quadros(14)
	var cena := current_scene
	var missoes: Node = cena.get_node("GerenciadorMissoes")
	var jogadora: Node = cena.get_node("Jogador")
	_conferir(missoes.id_fase == "lago", "o atalho abriu o Lago")
	_conferir(is_instance_valid(missoes.chefe) and missoes.chefe.modo == "if", "?chefe=1 abre direto o chefe")
	_conferir(jogadora.nivel >= 4, "no atalho do chefe a Lex fica no nível da fase (%d)" % jogadora.nivel)
	root.remove_meta("atalho_fase")
	root.remove_meta("atalho_chefe")


func _conferir(ok: bool, o_que: String) -> void:
	print(("  ok   " if ok else "  FALHOU ") + o_que)
	if not ok:
		_falhas.append(o_que)


func _quadros(n: int) -> void:
	for i in n:
		await process_frame
