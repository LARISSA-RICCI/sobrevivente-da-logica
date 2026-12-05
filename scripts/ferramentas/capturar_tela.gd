extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: abre o jogo, espera alguns segundos e salva uma foto da tela
# (usada para o screenshot do README / Pull Request).
#
# Como rodar (precisa de uma tela; em servidor sem tela use xvfb-run):
#   godot --path . --script res://scripts/ferramentas/capturar_tela.gd -- \
#         docs/imagens/prototipo-3d.png 6
# O primeiro valor é o arquivo de saída, o segundo, quantos segundos esperar,
# e o terceiro (opcional) é a ação segurada no fim (padrão "mover_cima").
# Exemplo, para tirar foto dela andando para o lado:
#   ... -- docs/imagens/prototipo-pixel-lado.png 6 mover_direita
# O quarto valor (opcional) gira a câmera em graus, para fotografar o
# cenário de outro ângulo. Use "nada" na ação para não segurar tecla:
#   ... -- docs/imagens/cenario-lado.png 4 nada 120
# O quinto valor (opcional) coloca a jogadora em outro lugar ("x,z"):
#   ... -- docs/imagens/lago.png 4 nada 0 10,40
# ---------------------------------------------------------------------------

var _arquivo := "docs/imagens/prototipo-3d.png"
var _espera := 6.0
var _acao := "mover_cima"
var _giro := 0.0
var _lugar := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()   # valores depois do "--"
	if args.size() > 0:
		_arquivo = args[0]
	if args.size() > 1:
		_espera = float(args[1])
	if args.size() > 2:
		_acao = args[2]
	if args.size() > 3:
		_giro = float(args[3])
	if args.size() > 4:
		_lugar = args[4]
	# Pula a tela de título e as telas de fase (senão a foto sairia delas).
	root.set_meta("pular_telas_de_fase", true)
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	_capturar()


func _capturar() -> void:
	if _giro != 0.0 or _lugar != "":
		await process_frame
		await process_frame
		if _lugar != "":
			var xz := _lugar.split(",")
			var jogador: Node3D = current_scene.get_node("Jogador")
			jogador.global_position = Vector3(float(xz[0]), jogador.global_position.y, float(xz[1]))
		var camera: Node3D = current_scene.get_node("Jogador/CameraOmbro")
		camera.rotation.y += deg_to_rad(_giro)
	# Espera os bugs chegarem perto...
	await create_timer(maxf(0.0, _espera - 0.6)).timeout
	# ...e segura uma tecla no finalzinho (padrão: "W", para a foto mostrar
	# ela andando de costas).
	if _acao != "nada":
		Input.action_press(_acao)
	await create_timer(0.6).timeout
	await process_frame
	var imagem := root.get_texture().get_image()
	var caminho := ProjectSettings.globalize_path("res://" + _arquivo)
	var erro := imagem.save_png(caminho)
	print("Screenshot salvo em ", caminho, " -> ", error_string(erro))
	quit()
