extends SceneTree
# Fotos dos cenários Hand-Painted 2D (use xvfb-run).
#   godot --path . --script res://scripts/ferramentas/capturar_pintado.gd -- <fase> <arquivo.png> [giro_graus] [altura_camera]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var fase: String = args[0] if args.size() > 0 else "vila"
	var arquivo: String = args[1] if args.size() > 1 else "docs/imagens/hp-" + fase + ".png"
	var giro: float = float(args[2]) if args.size() > 2 else 0.0
	DisplayServer.window_set_size(Vector2i(1280, 720))
	root.set_meta("pular_telas_de_fase", true)
	root.set_meta("atalho_fase", fase)
	if fase == "ares":
		Progresso.comecar_do_zero(DadosFases.indice_de("ares") + 1)
		Progresso.nivel = 10
		change_scene_to_file("res://cenas/ares/fase_dos_ares.tscn")
	else:
		change_scene_to_file("res://cenas/mundo/principal.tscn")
	await create_timer(3.0).timeout
	var cena := current_scene
	var sp := cena.get_node_or_null("Spawner")
	if sp:
		sp.process_mode = Node.PROCESS_MODE_DISABLED
	for b in get_nodes_in_group("inimigos"):
		b.queue_free()
	var jogador: Node3D = cena.get_node_or_null("Jogador")
	if jogador and giro != 0.0:
		jogador.get_node("CameraOmbro").rotation.y = deg_to_rad(giro)
	await create_timer(1.2).timeout
	for b in get_nodes_in_group("inimigos"):
		b.queue_free()
	var cam := root.get_camera_3d()
	if cam:
		print("CAMINFO pos=", cam.global_position, " rot=", cam.global_rotation_degrees, " fov=", cam.fov)
	var imagem := root.get_texture().get_image()
	var caminho := arquivo if arquivo.begins_with("/") else ProjectSettings.globalize_path("res://" + arquivo)
	var cen := cena.get_node_or_null("Arena/CenarioPintado")
	print("Foto salva em ", caminho, " -> ", error_string(imagem.save_png(caminho)), " cena=", cena.name, " cenario=", cen.cenario_atual if cen else "-")
	quit()
