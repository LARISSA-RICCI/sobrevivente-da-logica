extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: foto de um quadro da CENA DE HISTÓRIA (para o README / chat).
#   godot --path . --script res://scripts/ferramentas/capturar_historia.gd -- \
#         caminho/foto.png [qual] [quadro]
# qual = lago_inicio | lago_fim | pausa_castelo  (padrão: lago_inicio)
# quadro = número a partir de 1 (padrão: 1)
# (Em servidor sem tela, use xvfb-run.)
# ---------------------------------------------------------------------------

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var arquivo: String = args[0] if args.size() > 0 else "docs/imagens/historia-lago-loop.png"
	var qual: String = args[1] if args.size() > 1 else "lago_inicio"
	var quadro: int = int(args[2]) if args.size() > 2 else 1
	var dados := {
		"lago_inicio": DadosHistorias.LAGO_INICIO,
		"lago_fim": DadosHistorias.LAGO_FIM,
		"pausa_castelo": DadosHistorias.PAUSA_CASTELO,
	}
	var quadros: Array = dados.get(qual, DadosHistorias.LAGO_INICIO)
	change_scene_to_file("res://cenas/ui/cena_historia.tscn")
	for i in 6:
		await process_frame
	var cena: CanvasLayer = current_scene
	# Não grava "já vi" no arquivo de verdade.
	load("res://scripts/ui/cena_historia.gd").caminho_config = "user://foto_historia.cfg"
	# Mostra direto o quadro pedido, sem esperar a jogadora.
	var recorte: Array = [quadros[clampi(quadro - 1, 0, quadros.size() - 1)]]
	cena.mostrar(recorte)
	await create_timer(0.7).timeout
	await process_frame
	var imagem := root.get_texture().get_image()
	# Caminho absoluto ou relativo ao projeto.
	var caminho := arquivo
	if not caminho.begins_with("/") and not caminho.begins_with("res://"):
		caminho = "res://" + caminho
	var erro := imagem.save_png(ProjectSettings.globalize_path(caminho) if caminho.begins_with("res://") else caminho)
	print("Foto salva em ", arquivo, " -> ", error_string(erro))
	quit()
