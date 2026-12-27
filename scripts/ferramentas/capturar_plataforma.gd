extends SceneTree
# Foto da fase de plataforma 3D vista de lado (HUD + cenário). Precisa de
# tela (em servidor use xvfb-run). Uso:
#   godot --path . --script res://scripts/ferramentas/capturar_plataforma.gd -- \
#         docs/imagens/plataforma-3d.png [x_da_jogadora]
# x_da_jogadora (opcional, em blocos): coloca a Lex nesse ponto da trilha.
func _initialize() -> void:
	root.set_meta("pular_telas_de_fase", true)
	var arquivo := "docs/imagens/plataforma-3d.png"
	var x := -1.0
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		arquivo = args[0]
	if args.size() > 1:
		x = float(args[1])
	change_scene_to_file("res://cenas/plataforma/trilha_ate_o_lago.tscn")
	_capturar(arquivo, x)

func _capturar(arquivo: String, x: float) -> void:
	# Espera o mapa, a HUD e o aviso inicial ("Chegue ao portal") aparecerem.
	for i in 8:
		await process_frame
	if x >= 0.0:
		var fase: Node = current_scene
		fase.jogadora.global_position = Vector3(x, fase.altura, 0)
		Input.action_press("mover_direita")
		await create_timer(0.35).timeout
		Input.action_release("mover_direita")
		await create_timer(2.6).timeout     # espera o aviso do começo sumir
	await create_timer(1.2).timeout
	await process_frame
	var imagem := root.get_texture().get_image()
	var caminho := ProjectSettings.globalize_path("res://" + arquivo)
	print("Screenshot salvo em ", caminho, " -> ", error_string(imagem.save_png(caminho)))
	quit()
