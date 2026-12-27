extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: foto de um passo do TUTORIAL (para o README / Pull Request).
#   godot --path . --script res://scripts/ferramentas/capturar_tutorial.gd -- \
#         docs/imagens/tutorial-andar.png 1 [segundos] [toque]
# 1º valor = arquivo; 2º = passo (1 a 5); 3º = segundos de espera no passo
# (padrão 1,5); "toque" no fim = mostra os textos e botões do celular.
# (Em servidor sem tela, use xvfb-run.)
# ---------------------------------------------------------------------------

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var arquivo: String = args[0] if args.size() > 0 else "docs/imagens/tutorial.png"
	var passo: int = int(args[1]) if args.size() > 1 else 1
	var espera: float = float(args[2]) if args.size() > 2 else 1.5
	root.set_meta("pular_telas_de_fase", true)
	root.set_meta("forcar_tutorial", true)
	if "toque" in args:
		root.set_meta("simular_toque", true)
	# Arquivo de teste: a foto não grava "já vi o tutorial" no de verdade.
	load("res://scripts/ui/tutorial.gd").caminho_config = "user://foto_tutorial.cfg"
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	for i in 5:
		await process_frame
	var tut: Node = current_scene.get_node("Tutorial")
	if "toque" in args:
		# Fora do celular os botões de toque ficam escondidos: mostra para a foto.
		current_scene.get_node("CamadaControles/BotaoChutar").visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
	if passo > 1:
		tut._ir_para(passo - 1)
		# O bug de treino nasce bem na frente (atrás dela, na foto): leva ele
		# um pouco para o lado para aparecer.
		await process_frame
		for bug in get_nodes_in_group("inimigos"):
			bug.global_position.x += 2.2
	await create_timer(espera).timeout
	await process_frame
	var imagem := root.get_texture().get_image()
	var erro := imagem.save_png(ProjectSettings.globalize_path("res://" + arquivo))
	print("Foto salva em ", arquivo, " -> ", error_string(erro))
	quit()
