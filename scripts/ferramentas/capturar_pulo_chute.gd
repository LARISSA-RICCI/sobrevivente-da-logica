extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: tira foto do pulo ou do chute da Lex na arena 3D.
#
#   xvfb-run godot --path . --script res://scripts/ferramentas/capturar_pulo_chute.gd -- \
#         pulo docs/imagens/pulo-lex.png
#   xvfb-run godot --path . --script res://scripts/ferramentas/capturar_pulo_chute.gd -- \
#         chute docs/imagens/chute-lex.png
# ---------------------------------------------------------------------------

var _modo := "pulo"
var _arquivo := "docs/imagens/pulo-lex.png"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_modo = args[0]
	if args.size() > 1:
		_arquivo = args[1]
	elif _modo == "chute":
		_arquivo = "docs/imagens/chute-lex.png"
	root.set_meta("pular_telas_de_fase", true)
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	_capturar()


func _capturar() -> void:
	await process_frame
	await process_frame
	var cena := current_scene
	cena.get_node("Spawner").process_mode = Node.PROCESS_MODE_DISABLED
	for b in get_nodes_in_group("inimigos"):
		b.queue_free()
	await process_frame
	var jogadora: CharacterBody3D = cena.get_node("Jogador")
	jogadora.get_node("AtaqueAutomatico").process_mode = Node.PROCESS_MODE_DISABLED
	# Um cantinho aberto da vila. Uma câmera nova, independente do
	# SpringArm, fica parada do lado: no pulo dá para ver o espaço entre
	# os pés e o chão (a câmera de jogo seguiria ela e esconderia o pulo).
	jogadora.global_position = Vector3(2, 0, 8)
	jogadora.get_node("CameraOmbro").set_process(false)
	var cam3d := Camera3D.new()
	cam3d.fov = 50.0
	cam3d.far = 200.0
	cena.add_child(cam3d)
	cam3d.global_position = Vector3(6.8, 2.3, 13.0)
	cam3d.look_at(Vector3(2.0, 1.15, 8.0), Vector3.UP)
	cam3d.current = true
	for i in 16:
		await physics_frame

	if _modo == "chute":
		await _foto_chute(cena, jogadora)
	else:
		await _foto_pulo(cena, jogadora)

	await process_frame
	var imagem := root.get_texture().get_image()
	var caminho := ProjectSettings.globalize_path("res://" + _arquivo)
	var erro := imagem.save_png(caminho)
	print("Screenshot salvo em ", caminho, " -> ", error_string(erro))
	quit()


func _foto_pulo(cena: Node, jogadora: CharacterBody3D) -> void:
	var bug: Node3D = load("res://cenas/inimigos/bug.tscn").instantiate()
	bug.cena_gema = null
	bug.dano = 0
	bug.velocidade = 0.0
	cena.add_child(bug)
	bug.global_position = jogadora.global_position + Vector3(0.4, 0, -1.1)
	await physics_frame
	Input.action_press("pular_arena")
	await physics_frame
	Input.action_release("pular_arena")
	# Espera chegar perto do ápice (velocidade vertical cruza o zero).
	for i in 60:
		await physics_frame
		if jogadora.velocity.y <= 0.15 and jogadora.global_position.y > 0.8:
			break


func _foto_chute(cena: Node, jogadora: CharacterBody3D) -> void:
	# Vira a Lex para o bug (à frente da câmera um pouco à direita).
	var frente: Vector3 = -jogadora.camera.global_transform.basis.z
	frente.y = 0.0
	frente = frente.normalized()
	var bug: Node3D = load("res://cenas/inimigos/bug.tscn").instantiate()
	bug.cena_gema = null
	bug.dano = 0
	bug.vida = 8
	bug.velocidade = 0.0
	cena.add_child(bug)
	bug.global_position = jogadora.global_position + frente * 1.4 + Vector3(0.3, 0, 0)
	jogadora.modelo.look_at(bug.global_position, Vector3.UP)
	await physics_frame
	Input.action_press("chutar")
	await process_frame
	Input.action_release("chutar")
	# Poucos quadros: o tranco, o arco e o "CHUTE!" ainda estão no auge.
	for i in 4:
		await process_frame
