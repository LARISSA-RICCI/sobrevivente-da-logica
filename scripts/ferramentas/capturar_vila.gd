extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: foto da Vila de um ponto de vista livre (câmera "de fotógrafo",
# mais alta que a do jogo), para comparar com a imagem de referência.
#
#   godot --path . --script res://scripts/ferramentas/capturar_vila.gd -- \
#         docs/imagens/vila-nova.png  0,7.5,9  0,0,-20  58  0,-1
# Valores: arquivo, posição da câmera "x,y,z", ponto para onde ela olha
# "x,y,z", campo de visão (graus) e onde a Lex fica "x,z" (opcional).
# Os bugs ficam desligados e a HUD escondida (a foto é só do cenário).
# ---------------------------------------------------------------------------

func _vec3(texto: String) -> Vector3:
	var p := texto.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var arquivo: String = args[0] if args.size() > 0 else "docs/imagens/vila-nova.png"
	var pos := _vec3(args[1]) if args.size() > 1 else Vector3(0, 7.5, 9)
	var alvo := _vec3(args[2]) if args.size() > 2 else Vector3(0, 0, -20)
	var fov := float(args[3]) if args.size() > 3 else 58.0
	root.set_meta("pular_telas_de_fase", true)
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	await process_frame
	await process_frame
	var cena := current_scene
	cena.get_node("Spawner").process_mode = Node.PROCESS_MODE_DISABLED
	for b in get_nodes_in_group("inimigos"):
		b.queue_free()
	var jogador: Node3D = cena.get_node("Jogador")
	jogador.get_node("AtaqueAutomatico").process_mode = Node.PROCESS_MODE_DISABLED
	if args.size() > 4:
		var xz := args[4].split(",")
		jogador.global_position = Vector3(float(xz[0]), jogador.global_position.y, float(xz[1]))
	for no in ["Hud", "CamadaControles"]:
		var n := cena.get_node_or_null(no)
		if n:
			n.visible = false
	var camera := Camera3D.new()
	camera.fov = fov
	camera.far = 600.0
	cena.add_child(camera)
	camera.global_position = pos
	camera.look_at(alvo)
	camera.make_current()
	await create_timer(1.5).timeout
	for b in get_nodes_in_group("inimigos"):
		b.queue_free()
	await process_frame
	await process_frame
	var imagem := root.get_texture().get_image()
	var caminho := ProjectSettings.globalize_path("res://" + arquivo)
	print("Foto salva em ", caminho, " -> ", error_string(imagem.save_png(caminho)))
	quit()
