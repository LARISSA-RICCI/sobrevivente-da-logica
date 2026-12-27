extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: fotos das MISSÕES e dos CHEFES (precisa de tela; em servidor
# use xvfb-run). Uma foto por execução:
#   godot --path . --script res://scripts/ferramentas/capturar_missoes.gd -- \
#         docs/imagens/missoes.png missoes
# Modos: missoes | tela | chefe-vila | chefe-lago | chefe-lacos |
#        chefe-castelo | chefe-nave   (3º argumento "toque" = celular 20:9)
# ---------------------------------------------------------------------------

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var arquivo: String = args[0] if args.size() > 0 else "docs/imagens/missoes.png"
	var modo: String = args[1] if args.size() > 1 else "missoes"
	if args.size() > 2 and args[2] == "toque":
		root.set_meta("simular_toque", true)
		DisplayServer.window_set_size(Vector2i(1600, 720))
	else:
		DisplayServer.window_set_size(Vector2i(1280, 720))
	root.set_meta("pular_telas_de_fase", true)
	Progresso.ativo = false
	if modo == "chefe-nave":
		root.set_meta("ir_para_chefe", true)
		Progresso.comecar_do_zero(DadosFases.indice_de("castelo"))
		Progresso.nivel = 10
		change_scene_to_file("res://cenas/nave/nave_dos_arrays.tscn")
		await _nave()
	elif modo.begins_with("chefe-"):
		Progresso.atalho_usado = false
		root.set_meta("atalho_fase", modo.trim_prefix("chefe-"))
		root.set_meta("atalho_chefe", true)
		change_scene_to_file("res://cenas/mundo/principal.tscn")
		await _arena_chefe(modo.trim_prefix("chefe-"))
	elif modo == "tela":
		Progresso.atalho_usado = true
		change_scene_to_file("res://cenas/mundo/principal.tscn")
		await _quadros(10)
		var tela: CanvasLayer = current_scene.get_node("TelaDeFase")
		tela.preencher(DadosFases.FASES[DadosFases.indice_de("lago")])
		tela.visible = true
		tela.raiz.modulate.a = 1.0
		await create_timer(0.6).timeout
	else:
		Progresso.atalho_usado = true
		change_scene_to_file("res://cenas/mundo/principal.tscn")
		await _missoes()
	await process_frame
	var imagem := root.get_texture().get_image()
	var caminho := ProjectSettings.globalize_path("res://" + arquivo)
	print("Foto salva em ", caminho, " -> ", error_string(imagem.save_png(caminho)))
	quit()


func _quadros(n: int) -> void:
	for i in n:
		await process_frame


func _invulneravel(j: Node) -> void:
	# vida cheia (a foto não pode pegar a Lex caindo)
	j.vida = j.vida_maxima
	j.emitir_estado()


func _missoes() -> void:
	await _quadros(12)
	var cena := current_scene
	var j: Node = cena.get_node("Jogador")
	_invulneravel(j)
	await create_timer(2.5).timeout
	# nível 3 feito, 2 de 4 pergaminhos
	while j.nivel < 3:
		j.ganhar_xp(j.xp_necessario)
	cena.get_node("GerenciadorPergaminhos").coletados_obrigatorios = 2
	await create_timer(0.5).timeout


func _arena_chefe(id: String) -> void:
	await _quadros(14)
	var cena := current_scene
	cena.get_node("Spawner").process_mode = Node.PROCESS_MODE_DISABLED
	for b in get_nodes_in_group("inimigos"):
		if not b.is_in_group("chefes"):
			b.queue_free()
	var j: Node = cena.get_node("Jogador")
	_invulneravel(j)
	var missoes: Node = cena.get_node("GerenciadorMissoes")
	var c: Node = missoes.chefe
	if c == null:
		push_error("chefe não apareceu")
		return
	# Põe o chefe ~8 m à frente da câmera e as bolinhas em volta da Lex.
	await create_timer(0.6).timeout
	var cam: Node3D = j.get_node("CameraOmbro")
	var frente := -cam.global_transform.basis.z
	frente.y = 0.0
	frente = frente.normalized()
	c.global_position = Vector3(j.global_position.x, 0, j.global_position.z) + frente.rotated(Vector3.UP, deg_to_rad(-22.0)) * 8.0
	if c.etapa == "tipo":
		c._novo_tipo()
	elif c.etapa == "indice":
		c._novo_indice()
	c._estado = "andar"
	c._tempo_estado = 99.0
	c.velocidade = 0.0
	match id:
		"vila":
			await create_timer(3.4).timeout
		"lago":
			c.definir_condicao(false)
			await create_timer(2.8).timeout
			c._tempo_onda = 0.01
			await create_timer(0.6).timeout
		"lacos":
			await create_timer(3.2).timeout
		"castelo":
			c._etapa_revisao = 3
			c.vida = 25
			c._iniciar_etapa("indice")
			await create_timer(3.4).timeout
	c._estado = "andar"
	c._tempo_estado = 99.0
	await create_timer(0.3).timeout


func _nave() -> void:
	await _quadros(16)
	var f: Node = current_scene
	f._tiro_bug_timer = 9999.0
	await create_timer(2.0).timeout
	# um índice errado já tirado e um tiro subindo para o alvo
	var alvo: int = f.indice_alvo
	f.acertar_segmento_de_teste(alvo)
	f.acertar_segmento_de_teste(alvo)
	f.acertar_segmento_de_teste(alvo)
	await create_timer(1.0).timeout
	var seg: Area3D = f._segmento(f.indice_alvo)
	if seg:
		f.nave.position.x = clampf(seg.global_position.x, -7.0, 7.0)
	f.forcar_tiro()
	f._chefe_aviso = 0.0
	f._chefe_tiro_timer = 0.01
	await create_timer(0.75).timeout
