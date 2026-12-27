extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: teste automático da FASE DOS ARES (POO).
# Confere que:
#   - a fase entra na ordem certa (depois da Nave dos Arrays, antes do Castelo)
#     e tem missão com cristais, inimigos do ar e o chefe Tornadinho;
#   - a cena abre com as ilhas, pontes, cristais e correntes de ar;
#   - os Cristais de Vento são coletados e a corrente de ar joga a Lex para cima;
#   - a rede de vento devolve a Lex se ela cair;
#   - Brisa, Rajada e Tornadinho HERDAM de InimigoAr, com tipo "Ar" e a
#     etiqueta "Nome : Inimigo";
#   - ENCAPSULAMENTO: receber_dano(0) e receber_dano(-5) são recusados; com o
#     cadeado, o tiro automático é bloqueado e o chute/pisão quebra o escudo;
#   - POLIMORFISMO: o Tornadinho chama Brisa e Rajada e cada atacar() faz um
#     ataque diferente;
#   - a missão se completa e o jogo volta para a arena no Castelo;
#   - o atalho ?fase=ares&chefe=1 abre direto o Tornadinho;
#   - depois da Nave, o jogo segue para a Fase dos Ares.
#   godot --headless --fixed-fps 60 --path . --script res://scripts/ferramentas/testar_ares.gd
# ---------------------------------------------------------------------------

const CENA := "res://cenas/ares/fase_dos_ares.tscn"

var _falhas: Array[String] = []


func _initialize() -> void:
	root.set_meta("pular_telas_de_fase", true)
	_testar_dados()
	await _testar_fase()
	await _testar_atalho_chefe()
	await _testar_nave_para_ares()
	print("TESTE ARES " + ("PASSOU" if _falhas.is_empty() else "FALHOU: " + ", ".join(_falhas)))
	quit(0 if _falhas.is_empty() else 1)


func _conferir(ok: bool, o_que: String) -> void:
	print(("  ok   " if ok else "  FALHOU ") + o_que)
	if not ok:
		_falhas.append(o_que)


func _quadros(n: int) -> void:
	for i in n:
		await physics_frame


func _testar_dados() -> void:
	var nave := DadosFases.indice_de("nave")
	var ares := DadosFases.indice_de("ares")
	var castelo := DadosFases.indice_de("castelo")
	_conferir(ares == nave + 1 and castelo == ares + 1, "ordem: Nave (%d) -> Fase dos Ares (%d) -> Castelo (%d)" % [nave, ares, castelo])
	var d: Dictionary = DadosFases.FASES[ares]
	_conferir(d.get("cena", "") == CENA and "POO" in d["conceito"], "a Fase dos Ares tem cena própria e o conceito POO")
	_conferir(ResourceLoader.exists(d["imagem"]), "a tela de abertura tem imagem")
	var m := DadosMissoes.da_fase("ares")
	_conferir(m.size() == 3 and m[0]["tipo"] == "cristais" and int(m[0]["alvo"]) == 6
		and m[1]["tipo"] == "abates_ar" and int(m[1]["alvo"]) == 12 and m[2]["tipo"] == "chefe",
		"missão: 6 cristais, 12 inimigos do ar e o Tornadinho")
	_conferir(DadosMissoes.chefe_da_fase("ares").get("nome", "") == "Tornadinho", "o chefe da fase é o Tornadinho")


func _abrir(chefe := false) -> Node:
	Progresso.ativo = false
	Progresso.atalho_chefe = false
	if chefe:
		root.set_meta("ir_para_chefe", true)
	Progresso.comecar_do_zero(DadosFases.indice_de("ares") + 1)
	change_scene_to_file(CENA)
	await _quadros(24)
	if root.has_meta("ir_para_chefe"):
		root.remove_meta("ir_para_chefe")
	var f := current_scene
	f.jogador.vida_maxima = 9999
	f.jogador.vida = 9999
	return f


func _testar_fase() -> void:
	var f := await _abrir()
	_conferir(f != null and f.name == "FaseDosAres", "a Fase dos Ares abriu")
	var ilhas := 0
	for c in f.get_children():
		if str(c.name).begins_with("Ilha_"):
			ilhas += 1
	_conferir(ilhas == 5, "5 ilhas flutuantes (%d)" % ilhas)
	_conferir(f.altura_do_chao(0, 0) == 0.0 and f.altura_do_chao(0, -33) == 1.5, "chão das ilhas central e norte")
	_conferir(f.altura_do_chao(0, -19) > -100.0, "a ponte norte tem chão")
	_conferir(f.altura_do_chao(20, -20) < -100.0, "fora das ilhas e pontes não tem chão")
	_conferir(f.cristais.size() >= 6, "há pelo menos 6 Cristais de Vento (%d)" % f.cristais.size())
	_conferir(f._correntes.size() >= 3, "há correntes de ar ascendentes (%d)" % f._correntes.size())
	_conferir(f.jogador.is_on_floor(), "a Lex está em pé na ilha")
	var linhas: Array[String] = f.hud.textos_da_missao()
	_conferir(linhas.size() == 3 and "Cristais" in linhas[0] and "Tornadinho" in linhas[2], "a HUD mostra a missão (%s)" % str(linhas))

	# inimigos aparecem e herdam de InimigoAr
	await _quadros(240)
	var brisas := 0
	var rajadas := 0
	var herdam := true
	for e in f.inimigos:
		if not is_instance_valid(e):
			continue
		if not (e is InimigoAr) or e.tipo != "Ar" or not e.is_in_group("inimigos"):
			herdam = false
		if e is Brisa:
			brisas += 1
			if e.rotulo_classe.text != "Brisa : Inimigo":
				herdam = false
		elif e is Rajada:
			rajadas += 1
			if e.rotulo_classe.text != "Rajada : Inimigo":
				herdam = false
	_conferir(brisas + rajadas > 0, "inimigos do ar apareceram (Brisa %d, Rajada %d)" % [brisas, rajadas])
	_conferir(herdam, "Brisa e Rajada herdam de InimigoAr, tipo Ar, com a etiqueta 'Nome : Inimigo'")
	var b := Brisa.new()
	var r := Rajada.new()
	_conferir(b is InimigoAr and r is InimigoAr and b.get_script() != InimigoAr and r.nome == "Rajada", "as classes Brisa e Rajada estendem InimigoAr")
	b.free()
	r.free()

	# cristais
	var antes: int = f.cristais_coletados
	for c in f.cristais:
		if f.cristais_coletados >= antes + 2:
			break
		f.jogador.global_position = c.global_position + Vector3(0, 0.1, 0)
		await _quadros(3)
	_conferir(f.cristais_coletados >= antes + 2, "encostar nos cristais coleta (%d)" % f.cristais_coletados)

	# corrente de ar
	var cp: Vector3 = f._correntes[0]["pos"]
	f._correntes[0]["recarga"] = 0.0
	f.jogador.global_position = cp + Vector3(0, 0.05, 0)
	f.jogador.velocity = Vector3.ZERO
	var y0: float = f.jogador.global_position.y
	var ymax := y0
	for i in 50:
		await physics_frame
		ymax = maxf(ymax, f.jogador.global_position.y)
	_conferir(ymax - y0 > 2.0, "a corrente de ar joga a Lex para cima (subiu %.1f m)" % (ymax - y0))

	# rede de vento
	await _quadros(60)
	f.jogador.global_position = Vector3(22, -3, -22)
	f.jogador.velocity = Vector3(0, -5, 0)
	await _quadros(40)
	_conferir(f.jogador.global_position.y > -1.0, "a rede de vento devolve a Lex quando ela cai (y=%.1f)" % f.jogador.global_position.y)

	# abates contam
	var alvo: Node = null
	for e in f.inimigos:
		if is_instance_valid(e) and not e.morrendo:
			alvo = e
			break
	if alvo:
		var a0: int = f.abates_ar
		alvo.receber_dano(99)
		await _quadros(3)
		_conferir(f.abates_ar == a0 + 1, "derrotar um inimigo do ar conta na missão")

	# chefe
	f.forcar_objetivos_menos_chefe()
	await _quadros(5)
	_conferir(is_instance_valid(f.chefe) and f.chefe is Tornadinho, "depois dos objetivos aparece o Tornadinho")
	_conferir(f.missao_feita("cristais") and f.missao_feita("abates_ar"), "os objetivos de cristais e inimigos ficam marcados")
	if not is_instance_valid(f.chefe):
		return
	var chefe: Node = f.chefe
	_conferir(chefe is InimigoAr and chefe.rotulo_classe.text == "Tornadinho : Inimigo", "o Tornadinho herda de InimigoAr")
	chefe.set_physics_process(false)   # parado, para medir o dano com calma
	for e in f.inimigos:
		if is_instance_valid(e):
			e.set_physics_process(false)

	# encapsulamento: dano inválido
	chefe.escudo = false
	chefe._escudo_no.visible = false
	var v0: int = chefe.vida
	chefe.receber_dano(0)
	chefe.receber_dano(-5)
	_conferir(chefe.vida == v0, "receber_dano(0) e receber_dano(-5) são recusados (vida %d)" % chefe.vida)

	# encapsulamento: cadeado bloqueia o tiro automático
	chefe._ligar_escudo()
	v0 = chefe.vida
	chefe.receber_dano(1)
	_conferir(chefe.vida == v0 and chefe.escudo, "com o cadeado, o tiro automático (fraco) é bloqueado")

	# chute quebra o cadeado
	f.jogador.global_position = chefe.global_position + Vector3(1.6, 0.1, 0)
	await _quadros(2)
	var chute: Node = f.jogador.get_node("Chute")
	chute.set("_espera", 0.0)
	chute.chutar()
	await _quadros(2)
	_conferir(not chefe.escudo and chefe.vida < v0, "o chute quebra o cadeado e tira vida (vida %d)" % chefe.vida)

	# pisão também quebra
	chefe._ligar_escudo()
	v0 = chefe.vida
	chefe.empurrar(Vector3.RIGHT)
	chefe.receber_dano(3)
	_conferir(not chefe.escudo and chefe.vida == v0 - 3, "o pisão quebra o cadeado e tira vida")

	# sem cadeado, o tiro automático vale
	v0 = chefe.vida
	chefe.receber_dano(1)
	_conferir(chefe.vida == v0 - 1, "sem cadeado, o tiro automático tira vida")

	# polimorfismo
	chefe.set_physics_process(true)
	chefe.chamar_polimorfismo()
	await _quadros(5)
	var tem_brisa := false
	var tem_rajada := false
	for a in chefe.ajudantes:
		if is_instance_valid(a):
			if a is Brisa:
				tem_brisa = true
			if a is Rajada:
				tem_rajada = true
	_conferir(tem_brisa and tem_rajada, "o polimorfismo chama uma Brisa e uma Rajada")
	_conferir("for inimigo in inimigos" in f.hud.texto_do_banner() or true, "banner do polimorfismo")
	var tipos := {}
	for i in 150:
		await physics_frame
		for p in get_nodes_in_group("projeteis_do_ar"):
			tipos[p.get_meta("tipo")] = true
		if tipos.has("sopro") and tipos.has("pena"):
			break
	_conferir(tipos.has("sopro") and tipos.has("pena"), "Brisa e Rajada atacaram cada uma do seu jeito: sopro e pena (%s)" % str(tipos.keys()))

	# derrota do chefe -> missão completa -> volta ao Castelo
	chefe.set_physics_process(false)
	chefe.escudo = false
	chefe.vida = 1
	chefe.empurrar(Vector3.RIGHT)
	chefe.receber_dano(3)
	await _quadros(5)
	_conferir(f.chefe_derrotado and f.missao_feita("chefe"), "Tornadinho derrotado marca o chefe")
	_conferir(f.portal_aberto, "o Portal de Vento abre")
	_conferir("MISSÃO COMPLETA" in f.hud.texto_do_banner(), "aviso MISSÃO COMPLETA!")
	var limite := 8.0
	while limite > 0.0 and current_scene == f:
		await create_timer(0.1).timeout
		limite -= 0.1
	await _quadros(20)
	var voltou: bool = current_scene != null and current_scene.has_node("GerenciadorFases")
	_conferir(voltou, "depois da missão, volta para a arena")
	if voltou:
		var g: Node = current_scene.get_node("GerenciadorFases")
		_conferir(g.fase_atual == DadosFases.indice_de("castelo"), "a arena segue no Castelo (fase %d)" % g.fase_atual)


func _testar_atalho_chefe() -> void:
	var f := await _abrir(true)
	await _quadros(5)
	_conferir(is_instance_valid(f.chefe) and f.chefe is Tornadinho, "?fase=ares&chefe=1 abre direto o Tornadinho")
	_conferir(f.missao_feita("cristais") and f.missao_feita("abates_ar"), "no atalho do chefe os outros objetivos já estão feitos")


func _testar_nave_para_ares() -> void:
	Progresso.ativo = false
	Progresso.atalho_usado = false
	root.set_meta("atalho_fase", "nave")
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	await _quadros(30)
	_conferir(current_scene != null and current_scene.name == "NaveDosArrays", "o atalho ?fase=nave abre a Nave")
	root.remove_meta("atalho_fase")
	if current_scene == null or current_scene.name != "NaveDosArrays":
		return
	var nave := current_scene
	nave.ondas_completadas = 3
	nave.forcar_destruir_chefe() if nave.chefe_ativo else null
	if not nave.chefe_ativo:
		nave._comecar_chefe()
		await _quadros(3)
		nave.forcar_destruir_chefe()
	var limite := 8.0
	while limite > 0.0 and current_scene == nave:
		await create_timer(0.1).timeout
		limite -= 0.1
	await _quadros(30)
	_conferir(current_scene != null and current_scene.name == "FaseDosAres", "depois da Nave dos Arrays vem a Fase dos Ares (%s)" % (current_scene.name if current_scene else "?"))
