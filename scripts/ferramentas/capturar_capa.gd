extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: foto da TELA DE TÍTULO com o vídeo de apresentação.
# Espera alguns segundos para o vídeo sair do primeiro quadro.
#   godot --path . --resolution 1280x720 --script \
#         res://scripts/ferramentas/capturar_capa.gd -- \
#         docs/imagens/capa-video.png 15
# O 1º valor é o arquivo; o 2º, os segundos de vídeo antes da foto
# (padrão 15, no trecho dos blocos INT / "Oi" / visto).
# Para o enquadramento de celular 20:9:
#   godot --path . --resolution 1600x720 --script ... -- \
#         docs/imagens/capa-video-celular.png 15
# (Em servidor sem tela, use xvfb-run.)
# ---------------------------------------------------------------------------

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var arquivo: String = args[0] if args.size() > 0 else "docs/imagens/capa-video.png"
	var espera: float = float(args[1]) if args.size() > 1 else 15.0
	# NÃO pula a tela de título: é ela que queremos fotografar.
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	# fade 0,45 s + um pouco do vídeo
	await create_timer(maxf(1.2, espera)).timeout
	await process_frame
	var tela: Node = current_scene.get_node_or_null("TelaDeFase")
	if tela == null or not tela.visible:
		print("AVISO: a tela de título não está visível")
	var imagem := root.get_texture().get_image()
	var caminho := arquivo
	if not caminho.begins_with("/"):
		caminho = ProjectSettings.globalize_path("res://" + arquivo)
	var erro := imagem.save_png(caminho)
	print("Foto da capa salva em ", caminho, " ", imagem.get_width(), "x", imagem.get_height(), " -> ", error_string(erro))
	quit()
