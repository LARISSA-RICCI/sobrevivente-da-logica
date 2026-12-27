extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: teste automático do MAPA DA JORNADA.
# Confere que:
#   - o mapa abre limpo e mostra as 7 paradas;
#   - no começo só a Vila está liberada; as outras têm cadeado;
#   - concluir uma fase grava o progresso (user://teste_mapa.cfg) e libera a próxima;
#   - depois de concluir a Vila, a Lex anda pela trilha até a Trilha e o
#     aviso "Nova fase desbloqueada" aparece;
#   - fases trancadas não podem ser escolhidas; setas/A/D passeiam só pelas liberadas;
#   - "Jogar Fase" começa a fase escolhida (arena, Trilha e Nave);
#   - terminar a Vila de verdade leva ao mapa (e não direto para a Trilha);
#   - o botão Mapa existe no título; ?fase= continua funcionando.
#   godot --headless --path . --script res://scripts/ferramentas/testar_mapa.gd
# ---------------------------------------------------------------------------

const MAPA := "res://cenas/ui/mapa_jornada.tscn"
const ARQUIVO_TESTE := "user://teste_mapa.cfg"

var _falhas: Array[String] = []


func _initialize() -> void:
	ProgressoJornada.caminho_config = ARQUIVO_TESTE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO_TESTE))
	_testar_progresso()
	await _testar_mapa_inicio()
	await _testar_avanco()
	await _testar_jogar()
	await _testar_vila_termina_no_mapa()
	await _testar_titulo_e_atalhos()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO_TESTE))
	print("TESTE MAPA " + ("PASSOU" if _falhas.is_empty() else "FALHOU: " + ", ".join(_falhas)))
	quit(0 if _falhas.is_empty() else 1)


func _testar_progresso() -> void:
	_conferir(ProgressoJornada.desbloqueadas() == 1, "começo: só a Vila liberada (%d)" % ProgressoJornada.desbloqueadas())
	ProgressoJornada.marcar_concluida(0)
	_conferir(ProgressoJornada.esta_concluida(0), "concluir a Vila fica gravado")
	_conferir(ProgressoJornada.desbloqueadas() == 2, "concluir a Vila libera a Trilha (%d)" % ProgressoJornada.desbloqueadas())
	_conferir(ProgressoJornada.fase_da_vez() == 1, "a fase da vez passa a ser a Trilha")
	# Lê de novo do arquivo (como se o jogo tivesse fechado e aberto).
	var cfg := ConfigFile.new()
	_conferir(cfg.load(ARQUIVO_TESTE) == OK and cfg.has_section_key("jornada", "concluidas"), "o progresso foi salvo em arquivo")
	ProgressoJornada.marcar_concluida(0)
	_conferir(ProgressoJornada.concluidas().count("vila") == 1, "concluir de novo não duplica")
	# volta ao começo para os testes do mapa
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO_TESTE))


func _abrir_mapa() -> Node:
	Progresso.ativo = false
	change_scene_to_file(MAPA)
	await _quadros(8)
	return current_scene


func _testar_mapa_inicio() -> void:
	ProgressoJornada.avanco_de = -1
	var mapa := await _abrir_mapa()
	_conferir(mapa != null and mapa.name == "MapaJornada", "o mapa abre")
	var marcos := 0
	for i in mapa.MARCOS.size():
		if mapa.find_child("Marco_" + mapa.MARCOS[i], true, false) != null:
			marcos += 1
	_conferir(marcos == 7, "o mapa mostra as 7 paradas (%d)" % marcos)
	var titulo: Label = mapa.find_child("Titulo", true, false)
	_conferir(titulo != null and titulo.text == "MAPA DA LÓGICA DE PROGRAMAÇÃO", "o título do mapa aparece")
	_conferir(mapa.estado_da_fase(0) == "liberada", "a Vila começa liberada")
	var trancadas := 0
	for i in range(1, mapa.MARCOS.size()):
		if mapa.estado_da_fase(i) == "trancada":
			trancadas += 1
	_conferir(trancadas == 6, "as outras 6 fases começam trancadas (%d)" % trancadas)
	var cadeado: TextureRect = mapa.find_child("Selo_castelo", true, false)
	_conferir(cadeado != null and cadeado.texture != null, "fase trancada mostra cadeado")
	_conferir(mapa.find_child("BotaoJogarFase", true, false) != null and mapa.find_child("BotaoMenu", true, false) != null,
		"o cartão tem os botões Jogar Fase e Voltar ao Menu")
	mapa.selecionar(3)
	_conferir(mapa.selecionada == 0, "não dá para escolher uma fase trancada")
	mapa._mover(1)
	_conferir(mapa.selecionada == 0, "a seta não passa para fase trancada")
	var caminho: PackedVector2Array = mapa.pontos_do_caminho(0, 1)
	_conferir(caminho.size() > 5 and caminho[0].distance_to(mapa.PARADAS[0]) < 12.0
		and caminho[-1].distance_to(mapa.PARADAS[1]) < 12.0, "a trilha liga a Vila à Trilha (%d pontos)" % caminho.size())


func _testar_avanco() -> void:
	# Como se a Vila tivesse acabado de ser concluída.
	ProgressoJornada.marcar_concluida(0)
	ProgressoJornada.avanco_de = 0
	ProgressoJornada.viagem = true
	Progresso.ativo = true
	var mapa := await _abrir_mapa()
	_conferir(mapa.estado_da_fase(0) == "concluida", "a Vila aparece como concluída")
	var estrela: TextureRect = mapa.find_child("Selo_vila", true, false)
	_conferir(estrela != null and estrela.texture != null, "fase concluída mostra a estrelinha")
	_conferir(mapa.estado_da_fase(1) == "liberada" and mapa.estado_da_fase(2) == "trancada", "a Trilha foi liberada e o Lago continua trancado")
	_conferir(mapa.animando, "a Lex começa andando pela trilha")
	var inicio: Vector2 = mapa._lex.position
	await create_timer(1.4).timeout
	var meio: Vector2 = mapa._lex.position
	_conferir(inicio.distance_to(meio) > 30.0, "a Lex se mexeu pela trilha (%.0f px)" % inicio.distance_to(meio))
	var limite := 4.0
	while mapa.animando and limite > 0.0:
		await create_timer(0.1).timeout
		limite -= 0.1
	_conferir(not mapa.animando, "a caminhada termina")
	_conferir(mapa.selecionada == 1, "no fim a Trilha fica escolhida (%d)" % mapa.selecionada)
	var destino: Vector2 = mapa._pos_lex(1)
	_conferir(mapa._lex.position.distance_to(destino) < 3.0, "a Lex parou na Trilha")
	var banner: PanelContainer = mapa.find_child("Banner", true, false)
	var texto := ""
	for l in banner.find_children("*", "Label", true, false):
		texto += l.text
	_conferir(banner.visible and "Nova fase desbloqueada" in texto and "Trilha até o Lago" in texto,
		"aparece 'Nova fase desbloqueada: Trilha até o Lago!' (%s)" % texto)
	mapa._mover(1)
	_conferir(mapa.selecionada == 1, "depois não passa para o Lago trancado")
	mapa._mover(-1)
	_conferir(mapa.selecionada == 0, "dá para voltar para a Vila concluída")


func _testar_jogar() -> void:
	# Jogar a Trilha escolhida no mapa, continuando a partida.
	var mapa := current_scene
	mapa.selecionar(1)
	ProgressoJornada.viagem = true
	Progresso.ativo = true
	Progresso.nivel = 3
	mapa.jogar_selecionada()
	var limite := 3.0
	while limite > 0.0 and (current_scene == null or "trilha" not in str(current_scene.scene_file_path)):
		await create_timer(0.1).timeout
		limite -= 0.1
	_conferir(current_scene != null and "trilha" in str(current_scene.scene_file_path),
		"Jogar Fase na Trilha abre a Trilha (%s)" % (current_scene.scene_file_path if current_scene else "?"))
	_conferir(Progresso.ativo and Progresso.nivel == 3, "continuar pelo mapa mantém o nível da partida")
	_conferir(Progresso.proxima_fase == 2, "depois da Trilha a próxima é o Lago")

	# Jogar o Lago (arena) a partir do menu do mapa, com tudo liberado.
	ProgressoJornada.marcar_concluida(1)
	ProgressoJornada.marcar_concluida(2)
	mapa = await _abrir_mapa()
	_conferir(mapa.estado_da_fase(3) == "liberada", "concluir o Lago libera os Laços")
	mapa.selecionar(2)
	_conferir(mapa.selecionada == 2, "dá para escolher o Lago concluído")
	mapa.jogar_selecionada()
	limite = 3.0
	while limite > 0.0 and (current_scene == null or not current_scene.has_node("GerenciadorFases")):
		await create_timer(0.1).timeout
		limite -= 0.1
	await _quadros(10)
	var fases: Node = current_scene.get_node_or_null("GerenciadorFases") if current_scene else null
	_conferir(fases != null and fases.fase_atual == DadosFases.indice_de("lago"),
		"Jogar Fase no Lago abre a arena no Lago (fase %s)" % (str(fases.fase_atual) if fases else "?"))

	# Nave pelo mapa.
	ProgressoJornada.marcar_concluida(3)
	mapa = await _abrir_mapa()
	mapa.selecionar(4)
	_conferir(mapa.selecionada == 4, "a Nave está liberada")
	mapa.jogar_selecionada()
	limite = 3.0
	while limite > 0.0 and (current_scene == null or "nave" not in str(current_scene.scene_file_path)):
		await create_timer(0.1).timeout
		limite -= 0.1
	_conferir(current_scene != null and "nave" in str(current_scene.scene_file_path), "Jogar Fase na Nave abre a Nave dos Arrays")

	# Voltar ao Menu mostra o título de novo.
	mapa = await _abrir_mapa()
	mapa.voltar_ao_menu()
	limite = 3.0
	while limite > 0.0 and (current_scene == null or not current_scene.has_node("TelaDeFase")):
		await create_timer(0.1).timeout
		limite -= 0.1
	await create_timer(1.2).timeout
	var tela: CanvasLayer = current_scene.get_node_or_null("TelaDeFase") if current_scene else null
	_conferir(tela != null and tela.visible, "Voltar ao Menu mostra a tela de título")


func _testar_vila_termina_no_mapa() -> void:
	Progresso.ativo = false
	Progresso.atalho_usado = true
	ProgressoJornada.avanco_de = -1
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	await create_timer(1.4).timeout
	_tecla(KEY_ENTER)   # fecha o título
	await create_timer(1.4).timeout
	_tecla(KEY_ENTER)   # fecha a tela da Vila
	await create_timer(1.2).timeout
	var cena := current_scene
	var tut: Node = cena.get_node("Tutorial")
	if tut.rodando:
		tut.pular()
		await _quadros(3)
	cena.get_node("Spawner").process_mode = Node.PROCESS_MODE_DISABLED
	var fases: Node = cena.get_node("GerenciadorFases")
	var missoes: Node = cena.get_node("GerenciadorMissoes")
	var jogadora: Node = cena.get_node("Jogador")
	_conferir(fases.fase_atual == 0 and not paused, "a Vila está rodando, com as telas ligadas")
	missoes.forcar_objetivos_menos_chefe()
	var espera := 3.0
	while espera > 0.0 and not is_instance_valid(missoes.chefe):
		await process_frame
		espera -= 1.0 / 60.0
	jogadora.vida = 77
	missoes.forcar_derrota_do_chefe()
	var limite := 6.0
	while limite > 0.0 and current_scene == cena:
		await create_timer(0.1).timeout
		limite -= 0.1
	await _quadros(6)
	_conferir(current_scene != null and current_scene.name == "MapaJornada",
		"terminar a Vila abre o Mapa da Jornada (%s)" % (current_scene.name if current_scene else "?"))
	_conferir(Progresso.ativo and Progresso.vida == 77, "a vida da partida fica guardada para a próxima fase")
	_conferir(ProgressoJornada.esta_concluida(0), "a Vila ficou gravada como concluída")


func _testar_titulo_e_atalhos() -> void:
	# Botão Mapa no título.
	Progresso.ativo = false
	ProgressoJornada.pedido_mapa = false
	load("res://scripts/mundo/gerenciador_fases.gd").titulo_ja_mostrado = false
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	await create_timer(1.4).timeout
	var tela: Node = current_scene.get_node("TelaDeFase")
	var botao: Button = tela.find_child("BotaoMapa", true, false)
	_conferir(botao != null and botao.visible and tela.visible, "a tela de título mostra o botão Mapa")
	if botao:
		botao.pressed.emit()
	await create_timer(1.2).timeout
	_conferir(current_scene != null and current_scene.name == "MapaJornada", "o botão Mapa abre o Mapa da Jornada")

	# Atalho ?mapa=1&desbloqueadas=4
	ProgressoJornada.pedido_mapa = false
	ProgressoJornada._atalho_lido = false
	root.set_meta("atalho_mapa", true)
	root.set_meta("atalho_desbloqueadas", 4)
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	await _quadros(12)
	_conferir(current_scene != null and current_scene.name == "MapaJornada", "o atalho ?mapa=1 abre o mapa")
	_conferir(ProgressoJornada.desbloqueadas() == 4, "?desbloqueadas=4 libera 4 fases (%d)" % ProgressoJornada.desbloqueadas())
	root.remove_meta("atalho_mapa")
	root.remove_meta("atalho_desbloqueadas")
	ProgressoJornada.desbloqueadas_teste = -1

	# ?fase=lago continua abrindo o Lago direto.
	Progresso.atalho_usado = false
	root.set_meta("atalho_fase", "lago")
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	await _quadros(14)
	var fases: Node = current_scene.get_node_or_null("GerenciadorFases") if current_scene else null
	_conferir(fases != null and fases.fase_atual == DadosFases.indice_de("lago"), "?fase=lago continua abrindo o Lago direto")
	root.remove_meta("atalho_fase")


func _tecla(codigo: Key) -> void:
	for apertada in [true, false]:
		var e := InputEventKey.new()
		e.keycode = codigo
		e.pressed = apertada
		Input.parse_input_event(e)


func _conferir(ok: bool, o_que: String) -> void:
	print(("  ok   " if ok else "  FALHOU ") + o_que)
	if not ok:
		_falhas.append(o_que)


func _quadros(n: int) -> void:
	for i in n:
		await process_frame
