extends TouchScreenButton
# ---------------------------------------------------------------------------
# BOTÃO "CHUTAR" (só no celular/tablet): aperta a ação "chutar", igual à
# tecla F. Fica no canto de baixo, à direita, e se reposiciona quando o
# tamanho da tela muda (TouchScreenButton não tem "âncoras" como os Control).
# ---------------------------------------------------------------------------

@export var margem: Vector2 = Vector2(40, 40)   # distância até o canto (pixels)


func _ready() -> void:
	# O chute usa este grupo para escurecer o botão durante a recarga.
	if action == "chutar":
		add_to_group("botao_chutar")
	_posicionar()
	get_viewport().size_changed.connect(_posicionar)


func _posicionar() -> void:
	var tela := get_viewport().get_visible_rect().size
	var tamanho := texture_normal.get_size() * scale
	position = tela - tamanho - margem
