extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: teste automático do TUTORIAL. Um "robô" faz cada passo:
#   anda -> gira a câmera -> espera o tiro automático derrubar o bug de
#   treino -> chuta o 2º bug quando ele chega perto -> pega a gema.
# Confere que cada passo avança sozinho, que ninguém tira vida dela, que o
# relógio não anda e que, no fim, o aviso "visto" foi gravado. Depois abre
# de novo, aperta Esc e confere que PULAR também grava o aviso.
# Depois, com o arquivo dizendo visto=true (e também com ele estragado):
#   - Esc / P abrem e fecham o MENU DE PAUSA (o jogo para de verdade);
#   - "Tutorial" na pausa abre os cartões, Enter avança, Esc fecha e o
#     jogo volta;
#   - o botão "Tutorial" da tela de título roda o tutorial guiado.
# Usa um arquivo de teste (user://teste_tutorial.cfg), não o de verdade.
#   godot --headless --path . --script res://scripts/ferramentas/testar_tutorial.gd
# ---------------------------------------------------------------------------

const Tutorial := preload("res://scripts/ui/tutorial.gd")
const ARQUIVO_TESTE := "user://teste_tutorial.cfg"

var _falhas: Array[String] = []


func _initialize() -> void:
	Tutorial.caminho_config = ARQUIVO_TESTE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO_TESTE))
	_conferir(Tutorial.deve_mostrar(), "primeira vez: o tutorial deve aparecer")

	root.set_meta("pular_telas_de_fase", true)   # sem tela de título/fase
	root.set_meta("forcar_tutorial", true)       # ...mas com o tutorial
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	await _quadros(5)
	var cena := current_scene
	var tut: Node = cena.get_node("Tutorial")
	var jogadora: Node3D = cena.get_node("Jogador")
	_conferir(tut.rodando and tut.passo == 0, "tutorial começou no passo 1")
	_conferir(cena.get_node("Spawner").process_mode == Node.PROCESS_MODE_DISABLED, "spawner pausado")

	# 1) andar
	Input.action_press("mover_cima")
	await _esperar_passo(tut, 1, 3.0)
	Input.action_release("mover_cima")
	print("passo 1 (andar) ok? ", tut.passo == 1)
	# 2) girar a câmera (o mesmo que mexer o mouse: muda a rotação)
	for i in 20:
		jogadora.camera.rotation.y += 0.07
		await process_frame
	await _esperar_passo(tut, 2, 1.0)
	print("passo 2 (câmera) ok? ", tut.passo == 2)
	# 3) ataque automático: só esperar o bug de treino cair
	await _esperar_passo(tut, 3, 10.0)
	print("passo 3 (ataque) ok? ", tut.passo == 3)
	# 4) chute: espera o bug chegar perto e aperta "chutar" (tecla F)
	var limite := 8.0
	while tut.passo == 3 and limite > 0.0:
		for bug in get_nodes_in_group("inimigos"):
			var d: Vector3 = bug.global_position - jogadora.global_position
			if Vector2(d.x, d.z).length() < 1.3:
				# aperta logo no começo de um quadro (como uma tecla de verdade);
				# apertar depois de um timer cairia "no fim" do quadro e o
				# is_action_just_pressed do chute não veria.
				await process_frame
				Input.action_press("chutar")
				await _quadros(2)
				Input.action_release("chutar")
		await create_timer(0.1).timeout
		limite -= 0.1
	print("passo 4 (chute) ok? ", tut.passo == 4)
	# 5) gemas: anda para a frente até pegar uma
	Input.action_press("mover_cima")
	limite = 6.0
	while tut.rodando and limite > 0.0:
		await create_timer(0.1).timeout
		limite -= 0.1
	Input.action_release("mover_cima")
	print("passo 5 (gemas) ok? ", not tut.rodando)

	_conferir(not tut.rodando, "o tutorial terminou fazendo os 5 passos")
	_conferir(_lido("como") == "concluido", "gravou 'visto' (concluido) no arquivo")
	_conferir(not Tutorial.deve_mostrar(), "depois de concluído, não aparece de novo")
	_conferir(jogadora.vida == jogadora.vida_maxima, "os bugs de treino não tiraram vida")
	_conferir(cena.tempo_decorrido < 0.5, "o relógio não andou durante o tutorial (%.2f s)" % cena.tempo_decorrido)
	_conferir(cena.get_node("Spawner").process_mode == Node.PROCESS_MODE_INHERIT, "spawner voltou")

	# Agora o PULAR: apaga o arquivo, começa de novo e aperta Esc.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO_TESTE))
	tut.comecar()
	await _quadros(3)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	await _quadros(3)
	_conferir(not tut.rodando, "Esc pulou o tutorial")
	_conferir(_lido("como") == "pulado", "pular gravou 'visto' (pulado) no arquivo")
	_conferir(not Tutorial.deve_mostrar(), "depois de pulado, não aparece de novo")

	var pausa: Node = cena.get_node("MenuPausa")
	_conferir(not pausa.aberto and not paused, "o Esc que pulou NÃO abriu a pausa")

	# ---------- MENU DE PAUSA, com o arquivo dizendo visto=true ----------
	_conferir(_lido("como") == "pulado" and not Tutorial.deve_mostrar(), "arquivo diz visto=true")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _quadros(5)   # o "Pronto!"/pular já passou
	var tempo_antes: float = cena.tempo_decorrido
	_tecla(KEY_ESCAPE)
	await _quadros(3)
	_conferir(pausa.aberto and paused, "Esc abriu a pausa (jogo pausado)")
	await create_timer(0.5).timeout
	_conferir(absf(cena.tempo_decorrido - tempo_antes) < 0.05, "com a pausa, o relógio parou")
	_tecla(KEY_ESCAPE)
	await _quadros(3)
	_conferir(not pausa.aberto and not paused, "Esc de novo continuou o jogo")
	_tecla(KEY_P)
	await _quadros(3)
	_conferir(pausa.aberto and paused, "P abriu a pausa")
	# Botão "Tutorial" da pausa -> cartões (o jogo continua pausado)
	pausa.find_child("BotaoTutorial", true, false).pressed.emit()
	await _quadros(3)
	_conferir(tut.em_cartoes and tut.visible and tut.passo == 0 and paused, "Tutorial (pausa) abriu os cartões com visto=true")
	_tecla(KEY_ENTER)
	await _quadros(3)
	_conferir(tut.passo == 1, "Enter passou para o cartão 2")
	_tecla(KEY_P)   # P nos cartões não fecha nada
	await _quadros(3)
	_conferir(tut.em_cartoes, "P com os cartões abertos não atrapalha")
	_tecla(KEY_ESCAPE)
	await _quadros(3)
	_conferir(not tut.em_cartoes and not pausa.aberto and not paused, "Esc fechou os cartões e voltou para o jogo")
	# Arquivo estragado: o botão continua funcionando.
	var f := FileAccess.open(ARQUIVO_TESTE, FileAccess.WRITE)
	f.store_string("isto [não é ] um = config ===\n[[[")
	f.close()
	_conferir(Tutorial.deve_mostrar(), "arquivo estragado = conta como 'não viu' (abre sozinho)")
	pausa.abrir()
	await _quadros(2)
	pausa.abrir_tutorial()
	await _quadros(3)
	_conferir(tut.em_cartoes, "com o arquivo estragado, Tutorial (pausa) abre do mesmo jeito")
	tut.pular()
	await _quadros(3)
	_conferir(not paused, "fechar os cartões despausou")

	# ---------- botão "Tutorial" da TELA DE TÍTULO, com visto=true ----------
	Tutorial.marcar_visto("pulado")
	_conferir(not Tutorial.deve_mostrar(), "arquivo consertado: visto=true de novo")
	root.remove_meta("pular_telas_de_fase")
	root.remove_meta("forcar_tutorial")
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	await create_timer(1.6).timeout
	var tela: Node = current_scene.get_node("TelaDeFase")
	var botao: Button = tela.find_child("BotaoTutorial", true, false)
	var jogar: Button = tela.find_child("BotaoJogar", true, false)
	_conferir(tela.visible and botao.visible, "a tela de título mostra o botão Tutorial")
	_conferir(jogar != null and jogar.visible, "a tela de título mostra o botão Jogar")
	botao.pressed.emit()
	await create_timer(2.5).timeout   # título some, tela da Fase 1 aparece
	_tecla(KEY_SPACE)                 # fecha a tela da Fase 1
	await create_timer(1.5).timeout
	var tut2: Node = current_scene.get_node("Tutorial")
	_conferir(tut2.rodando and tut2.passo == 0, "Tutorial no título -> tutorial guiado depois da Fase 1 (mesmo com visto=true)")
	_tecla(KEY_ESCAPE)
	await _quadros(3)
	_conferir(not tut2.rodando and not current_scene.get_node("MenuPausa").aberto, "Esc no tutorial pulou (e não abriu a pausa)")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO_TESTE))
	print("TESTE TUTORIAL " + ("PASSOU" if _falhas.is_empty() else "FALHOU: " + ", ".join(_falhas)))
	quit(0 if _falhas.is_empty() else 1)


func _conferir(ok: bool, o_que: String) -> void:
	if o_que == "":
		return
	print(("  ok   " if ok else "  FALHOU ") + o_que)
	if not ok:
		_falhas.append(o_que)


func _tecla(codigo: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = codigo
	e.physical_keycode = codigo
	e.pressed = true
	Input.parse_input_event(e)
	var solta := e.duplicate()
	solta.pressed = false
	Input.parse_input_event(solta)


func _lido(chave: String) -> String:
	var cfg := ConfigFile.new()
	cfg.load(ARQUIVO_TESTE)
	return str(cfg.get_value("tutorial", chave, ""))


func _esperar_passo(tut: Node, alvo: int, segundos: float) -> void:
	while tut.passo < alvo and tut.rodando and segundos > 0.0:
		await create_timer(0.1).timeout
		segundos -= 0.1


func _quadros(n: int) -> void:
	for i in n:
		await process_frame
