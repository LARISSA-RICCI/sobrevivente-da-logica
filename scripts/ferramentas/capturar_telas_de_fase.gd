extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: tira uma foto de CADA tela de fase (título + fases) e salva em
# docs/imagens/telas/. Serve para o README e o Pull Request.
#
# Como rodar (precisa de uma tela; em servidor sem tela use xvfb-run):
#   godot --path . --script res://scripts/ferramentas/capturar_telas_de_fase.gd
# ---------------------------------------------------------------------------

const PASTA_SAIDA := "res://docs/imagens/telas/"


func _initialize() -> void:
	_capturar_todas()


func _capturar_todas() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PASTA_SAIDA))
	var tela: CanvasLayer = load("res://cenas/ui/tela_de_fase.tscn").instantiate()
	root.add_child(tela)
	await process_frame
	var lista := [DadosFases.TITULO] + DadosFases.FASES
	var nomes := ["0_titulo", "1_vila_das_variaveis", "2_lago_das_operacoes", "3_lacos_for_while", "4_castelo_final"]
	for i in lista.size():
		tela.preencher(lista[i])
		tela.visible = true
		# Espera alguns quadros para o Godot montar o layout e desenhar.
		for q in 5:
			await process_frame
		var foto := root.get_texture().get_image()
		var caminho := ProjectSettings.globalize_path(PASTA_SAIDA + nomes[i] + ".png")
		print(caminho, " -> ", error_string(foto.save_png(caminho)))
	quit()
