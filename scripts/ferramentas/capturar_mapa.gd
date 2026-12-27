extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: prints do MAPA DA JORNADA.
#   godot --path . --write-movie /tmp/mapa/f.png --fixed-fps 10 \
#       --script res://scripts/ferramentas/capturar_mapa.gd -- <modo>
#   modo: avanco (Lex andando da Vila para a Trilha), meio (3 fases feitas),
#         completo (tudo concluído), titulo (tela de título com o botão Mapa)
# Usa user://foto_mapa.cfg para não mexer no progresso de verdade.
# ---------------------------------------------------------------------------

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var modo := args[0] if args.size() > 0 else "avanco"
	ProgressoJornada.caminho_config = "user://foto_mapa.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://foto_mapa.cfg"))
	if modo == "titulo":
		change_scene_to_file("res://cenas/mundo/principal.tscn")
		return
	match modo:
		"avanco":
			ProgressoJornada.marcar_concluida(0)
			ProgressoJornada.avanco_de = 0
		"meio":
			for i in 3:
				ProgressoJornada.marcar_concluida(i)
		"completo":
			for i in 6:
				ProgressoJornada.marcar_concluida(i)
	change_scene_to_file("res://cenas/ui/mapa_jornada.tscn")
