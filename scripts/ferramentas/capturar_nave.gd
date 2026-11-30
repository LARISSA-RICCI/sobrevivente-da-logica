extends SceneTree
# Foto da fase Nave dos Arrays (HUD + grade de bugs + nave da Lex).
# Precisa de tela (em servidor use xvfb-run). Uso:
#   godot --path . --script res://scripts/ferramentas/capturar_nave.gd -- \
#         docs/imagens/nave-arrays.png
# Para simular o celular (botões de toque):
#   godot --path . --script res://scripts/ferramentas/capturar_nave.gd -- \
#         docs/imagens/nave-arrays-celular.png toque
func _initialize() -> void:
	root.set_meta("pular_telas_de_fase", true)
	var arquivo := "docs/imagens/nave-arrays.png"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		arquivo = args[0]
	var toque := args.size() > 1 and args[1] == "toque"
	if toque:
		root.set_meta("simular_toque", true)
		# 20:9 com altura 720, igual ao jogo no celular deitado (stretch expand)
		DisplayServer.window_set_size(Vector2i(1600, 720))
	else:
		DisplayServer.window_set_size(Vector2i(1280, 720))
	change_scene_to_file("res://cenas/nave/nave_dos_arrays.tscn")
	_capturar(arquivo)

func _capturar(arquivo: String) -> void:
	for i in 12:
		await process_frame
	var fase0: Node = current_scene
	if fase0:
		fase0._tiro_bug_timer = 9999.0   # a foto fica com a vida cheia
	# espera o aviso inicial sumir, a formação andar um pouco, aí a Lex atira
	await create_timer(2.8).timeout
	var fase: Node = current_scene
	if fase and fase.nave:
		var alvo: Area3D = null
		for inv in fase._invasores:
			if is_instance_valid(inv) and int(inv.get_meta("linha")) == 4 and int(inv.get_meta("coluna")) == 3:
				alvo = inv
				break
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
