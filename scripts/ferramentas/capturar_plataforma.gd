extends SceneTree
# Foto da fase de plataforma (HUD + cenário). Uso:
#   godot --path . --script res://scripts/ferramentas/capturar_plataforma.gd -- \
#         docs/imagens/tipografia-antes-plataforma.png
func _initialize() -> void:
	root.set_meta("pular_telas_de_fase", true)
	var arquivo := "docs/imagens/fase-plataforma.png"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		arquivo = args[0]
	change_scene_to_file("res://cenas/plataforma/trilha_ate_o_lago.tscn")
	_capturar(arquivo)

func _capturar(arquivo: String) -> void:
	# Espera o mapa, a HUD e o aviso inicial ("Chegue ao portal") aparecerem.
	for i in 8:
		await process_frame
	await create_timer(1.2).timeout
	await process_frame
	var imagem := root.get_texture().get_image()
	var caminho := ProjectSettings.globalize_path("res://" + arquivo)
	print("Screenshot salvo em ", caminho, " -> ", error_string(imagem.save_png(caminho)))
	quit()
