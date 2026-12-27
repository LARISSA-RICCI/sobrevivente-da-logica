extends SceneTree
# Fotos da fase Nave dos Arrays. Precisa de tela (em servidor use xvfb-run).
#   godot --path . --script res://scripts/ferramentas/capturar_nave.gd -- \
#         docs/imagens/nave-arrays.png
# Celular (botões de toque):
#   ... -- docs/imagens/nave-arrays-celular.png toque
# Close-up do modelo da nave:
#   ... -- docs/imagens/nave-modelo.png modelo
# Arte da TelaDeFase (render 3D, sem HUD):
#   ... -- assets/telas_de_fase/fase_nave_dos_arrays.png tela
func _initialize() -> void:
	root.set_meta("pular_telas_de_fase", true)
	var arquivo := "docs/imagens/nave-arrays.png"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		arquivo = args[0]
	var modo := ""
	if args.size() > 1:
		modo = args[1]
	if modo == "toque":
		root.set_meta("simular_toque", true)
		DisplayServer.window_set_size(Vector2i(1600, 720))
	else:
		DisplayServer.window_set_size(Vector2i(1280, 720))
	root.set_meta("captura_modo", modo)
	change_scene_to_file("res://cenas/nave/nave_dos_arrays.tscn")
	_capturar(arquivo, modo)

func _esconder_ui(fase: Node) -> void:
	for c in fase.get_children():
		if c is CanvasLayer:
			c.visible = false

func _capturar(arquivo: String, modo: String) -> void:
	for i in 16:
		await process_frame
	var fase0: Node = current_scene
	if fase0:
		fase0._tiro_bug_timer = 9999.0   # a foto fica com a vida cheia
		if modo == "modelo" or modo == "tela":
			fase0.pausar_formacao(true)
			fase0._ufo_timer = 9999.0
	if modo == "modelo":
		await create_timer(0.8).timeout
		var fase: Node = current_scene
		if fase and fase.nave and fase._camera:
			_esconder_ui(fase)
			fase.nave.position.x = 0.0
			fase.remover_barreiras()
			for inv in fase._invasores:
				if is_instance_valid(inv):
					inv.visible = false
			# um leve bank para a foto do modelo ficar viva
			var visual: Node3D = fase.nave.get_node_or_null("Visual")
			if visual:
				visual.rotation.z = deg_to_rad(-14.0)
			fase._rig_camera.position = Vector3.ZERO
			var alvo: Vector3 = fase.nave.global_position + Vector3(0.0, 0.28, -0.2)
			fase._camera.global_position = fase.nave.global_position + Vector3(1.85, 0.95, 2.55)
			fase._camera.look_at(alvo, Vector3.UP)
		await create_timer(0.35).timeout
	elif modo == "tela":
		await create_timer(1.2).timeout
		var fase: Node = current_scene
		if fase and fase.nave and fase._camera:
			_esconder_ui(fase)
			fase.nave.position.x = -0.6
			var visual: Node3D = fase.nave.get_node_or_null("Visual")
			if visual:
				visual.rotation.z = deg_to_rad(-8.0)
			fase._rig_camera.position = Vector3.ZERO
			fase._camera.fov = 46.0
			fase._camera.global_position = fase.nave.global_position + Vector3(2.8, 1.55, 3.8)
			fase._camera.look_at(Vector3(0.4, 0.7, -1.5), Vector3.UP)
			# um tiro no vão, para o cartaz ter ação
			fase.nave.position.x = 0.0
			fase.forcar_tiro()
			await create_timer(0.18).timeout
	else:
		# espera o aviso inicial sumir, a formação andar um pouco, aí a Lex atira
		await create_timer(2.8).timeout
		var fase: Node = current_scene
		if fase and fase.nave:
			# Alinha no vão do meio das barreiras { }, para o raio aparecer na foto.
			fase.nave.position.x = 0.0
			Input.action_press("atirar")
			await create_timer(0.05).timeout
			Input.action_release("atirar")
			await create_timer(0.20).timeout
	await process_frame
	var imagem := root.get_texture().get_image()
	var caminho := ProjectSettings.globalize_path("res://" + arquivo)
	print("Screenshot salvo em ", caminho, " -> ", error_string(imagem.save_png(caminho)))
	quit()
