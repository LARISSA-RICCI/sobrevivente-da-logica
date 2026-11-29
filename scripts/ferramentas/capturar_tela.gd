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
# ---------------------------------------------------------------------------

var _arquivo := "docs/imagens/prototipo-3d.png"
var _espera := 6.0
var _acao := "mover_cima"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()   # valores depois do "--"
	if args.size() > 0:
		_arquivo = args[0]
	if args.size() > 1:
		_espera = float(args[1])
	if args.size() > 2:
		_acao = args[2]
	# Pula a tela de título e as telas de fase (senão a foto sairia delas).
	root.set_meta("pular_telas_de_fase", true)
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	_capturar()


func _capturar() -> void:
	# Espera os bugs chegarem perto...
	await create_timer(maxf(0.0, _espera - 0.6)).timeout
	# ...e segura uma tecla no finalzinho (padrão: "W", para a foto mostrar
	# ela andando de costas).
	Input.action_press(_acao)
	await create_timer(0.6).timeout
	await process_frame
	var imagem := root.get_texture().get_image()
	var caminho := ProjectSettings.globalize_path("res://" + _arquivo)
	var erro := imagem.save_png(caminho)
	print("Screenshot salvo em ", caminho, " -> ", error_string(erro))
	quit()
