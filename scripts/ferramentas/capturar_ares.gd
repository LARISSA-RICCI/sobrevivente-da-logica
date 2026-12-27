extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: fotos da FASE DOS ARES (precisa de tela; em servidor use xvfb-run).
#   godot --path . --script res://scripts/ferramentas/capturar_ares.gd -- docs/imagens/fase-ares.png arena
#   godot --path . --script res://scripts/ferramentas/capturar_ares.gd -- docs/imagens/chefe-ares.png chefe
#   modo "tela": a tela de abertura da fase.
# ---------------------------------------------------------------------------

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var arquivo: String = args[0] if args.size() > 0 else "docs/imagens/fase-ares.png"
	var modo: String = args[1] if args.size() > 1 else "arena"
	DisplayServer.window_set_size(Vector2i(1280, 720))
	root.set_meta("pular_telas_de_fase", true)
	if modo == "tela":
		Progresso.atalho_usado = true
		change_scene_to_file("res://cenas/mundo/principal.tscn")
		await _quadros(10)
		var tela: CanvasLayer = current_scene.get_node("TelaDeFase")
		tela.preencher(DadosFases.FASES[DadosFases.indice_de("ares")])
		tela.visible = true
		tela.raiz.modulate.a = 1.0
		await create_timer(0.6).timeout
	else:
		if modo == "chefe":
			root.set_meta("ir_para_chefe", true)
		Progresso.comecar_do_zero(DadosFases.indice_de("ares") + 1)
		Progresso.nivel = 10
		change_scene_to_file("res://cenas/ares/fase_dos_ares.tscn")
		await create_timer(1.0).timeout
		var f = current_scene
		f.jogador.vida_maxima = 9999
		f.jogador.vida = 9999
		if modo == "chefe":
			await create_timer(2.7).timeout
			# Lex de ladinho, para o Tornadinho aparecer inteiro ao lado dela
			if is_instance_valid(f.chefe):
				var c: Vector3 = f.chefe.global_position
				f.jogador.global_position = c + Vector3(3.4, 0.1, 2.6)
				f.chefe.set_physics_process(false)
				f.chefe.escudo = true
				f.chefe._escudo_no.visible = true
			for e in f.inimigos:
				if is_instance_valid(e):
					e.set_physics_process(false)
			await create_timer(0.5).timeout
			var cam := Camera3D.new()
			f.add_child(cam)
			var alvo: Vector3 = f.chefe.global_position if is_instance_valid(f.chefe) else Vector3.ZERO
			cam.global_position = alvo + Vector3(-2.2, 3.6, 9.0)
			cam.look_at(alvo + Vector3(0.8, 1.9, 0))
			cam.fov = 58
			cam.current = true
			var b = f.hud.get_node_or_null("Banner")
			if b:
				b.modulate.a = 0.0
			for l in f.find_children("*", "Label3D", true, false):
				if not (l.text.ends_with(": Inimigo")):
					l.visible = false
		else:
			await create_timer(2.5).timeout
			var cam := Camera3D.new()
			f.add_child(cam)
			cam.global_position = Vector3(24, 15, 30)
			cam.look_at(Vector3(0, 0.5, -7))
			cam.fov = 60
			cam.current = true
			f.hud.visible = false
			var pausa = f.get_node_or_null("MenuPausa")
			if pausa:
				pausa.visible = false
	await process_frame
	await process_frame
	var imagem := root.get_texture().get_image()
	var caminho := ProjectSettings.globalize_path("res://" + arquivo)
	print("Foto salva em ", caminho, " -> ", error_string(imagem.save_png(caminho)))
	quit()


func _quadros(n: int) -> void:
	for i in n:
		await process_frame
