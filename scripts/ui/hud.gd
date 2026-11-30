extends CanvasLayer
# ---------------------------------------------------------------------------
# HUD: a interface do jogo (barra de vida, XP, nível, tempo e tela de fim).
# "CanvasLayer" desenha por cima do jogo e não se mexe com a câmera.
#
# Este script NÃO sabe nada da jogadora. Quem liga os dois é a cena
# principal, chamando estas funções quando algo muda.
# ---------------------------------------------------------------------------

@onready var rotulo_vida: Label = $RotuloVida
@onready var barra_vida: ProgressBar = $BarraVida
@onready var rotulo_nivel: Label = $RotuloNivel
@onready var barra_xp: ProgressBar = $BarraXP
@onready var rotulo_tempo: Label = $RotuloTempo
@onready var rotulo_fase: Label = $RotuloFase
@onready var rotulo_dica: Label = $RotuloDica
@onready var fim_de_jogo: Control = $FimDeJogo
@onready var rotulo_resumo: Label = $FimDeJogo/Centro/Caixa/RotuloResumo
@onready var botao_reiniciar: Button = $FimDeJogo/Centro/Caixa/BotaoReiniciar

var _tween_dica: Tween
var _rotulo_pergaminhos: Label
var _icone_pergaminho: TextureRect
var _seta_pergaminho: TextureRect


func _ready() -> void:
	# Pinta as barras: vermelha para a vida e azul/ciano para o XP.
	_pintar_barra(barra_vida, Color("e04a4a"))
	_pintar_barra(barra_xp, Color("3de0d0"))
	botao_reiniciar.pressed.connect(_reiniciar)
	# No celular/tablet, mostra a dica dos controles de toque.
	if DisplayServer.is_touchscreen_available():
		rotulo_dica.text = "Esquerda: andar  ·  Direita: girar a câmera  ·  Botões: Pular e Chutar  ·  II: pausa e Tutorial"
	# A dica some devagarinho depois de 10 segundos.
	_agendar_sumico_da_dica(10.0)
	_montar_pergaminhos()
	# A HUD não pode "comer" o botão direito (chute) nem o clique da câmera:
	# labels e barras ignoram o mouse; só a tela de fim de jogo captura cliques.
	_ignorar_mouse_na_hud()


# Barra no estilo pixel art: quadradona (sem cantos redondos) e com
# contorno escuro grosso, igual ao contorno dos sprites.
const COR_CONTORNO := Color("26161f")

func _pintar_barra(barra: ProgressBar, cor: Color) -> void:
	var preenchimento := StyleBoxFlat.new()
	preenchimento.bg_color = cor
	preenchimento.border_color = COR_CONTORNO
	preenchimento.set_border_width_all(3)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color("3a2238")
	fundo.border_color = COR_CONTORNO
	fundo.set_border_width_all(3)
	barra.add_theme_stylebox_override("fill", preenchimento)
	barra.add_theme_stylebox_override("background", fundo)



# Troca o texto da dica (ex.: aviso da zona segura) e some depois de um tempo.
func mostrar_aviso(texto: String, duracao := 8.0) -> void:
	rotulo_dica.text = texto
	rotulo_dica.modulate.a = 1.0
	_agendar_sumico_da_dica(duracao)


func _agendar_sumico_da_dica(duracao: float) -> void:
	if _tween_dica:
		_tween_dica.kill()
	_tween_dica = create_tween()
	_tween_dica.tween_interval(duracao)
	_tween_dica.tween_property(rotulo_dica, "modulate:a", 0.0, 1.5)


func atualizar_vida(atual: int, maxima: int) -> void:
	barra_vida.max_value = maxima
	barra_vida.value = atual
	rotulo_vida.text = "Vida %d/%d" % [atual, maxima]   # % troca os %d pelos valores


func atualizar_xp(atual: int, necessario: int, nivel: int) -> void:
	barra_xp.max_value = necessario
	barra_xp.value = atual
	rotulo_nivel.text = "Nível %d" % nivel


func atualizar_tempo(segundos: float) -> void:
	var minutos := int(segundos) / 60
	var resto := int(segundos) % 60
	rotulo_tempo.text = "%02d:%02d" % [minutos, resto]   # %02d = 2 dígitos, com zero à esquerda


# Mostra o nome da fase atual embaixo do relógio.
func atualizar_fase(nome: String) -> void:
	rotulo_fase.text = nome


# Mostra a tela de "Fim de jogo" com o resumo da partida.
func mostrar_fim_de_jogo(segundos: float, nivel: int) -> void:
	var minutos := int(segundos) / 60
	var resto := int(segundos) % 60
	rotulo_resumo.text = "Você sobreviveu %02d:%02d\nNível alcançado: %d" % [minutos, resto, nivel]
	fim_de_jogo.visible = true
	botao_reiniciar.grab_focus()   # Enter/Espaço também reinicia


func _reiniciar() -> void:
	get_tree().paused = false         # despausa o jogo
	get_tree().reload_current_scene() # recarrega a cena: começa tudo de novo


# ---------- pergaminhos da Vila ----------

func _montar_pergaminhos() -> void:
	_icone_pergaminho = TextureRect.new()
	_icone_pergaminho.name = "IconePergaminho"
	_icone_pergaminho.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icone_pergaminho.texture = load("res://assets/sprites/itens/icone_pergaminho.png")
	_icone_pergaminho.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icone_pergaminho.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icone_pergaminho.offset_left = 1280.0 - 270.0
	_icone_pergaminho.offset_top = 10.0
	_icone_pergaminho.offset_right = 1280.0 - 244.0
	_icone_pergaminho.offset_bottom = 36.0
	# Canto superior direito, acompanhando o tamanho da janela.
	_icone_pergaminho.anchor_left = 1.0
	_icone_pergaminho.anchor_right = 1.0
	_icone_pergaminho.offset_left = -270.0
	_icone_pergaminho.offset_right = -244.0
	_icone_pergaminho.visible = false
	add_child(_icone_pergaminho)

	_rotulo_pergaminhos = Label.new()
	_rotulo_pergaminhos.name = "RotuloPergaminhos"
	_rotulo_pergaminhos.anchor_left = 1.0
	_rotulo_pergaminhos.anchor_right = 1.0
	_rotulo_pergaminhos.offset_left = -238.0
	_rotulo_pergaminhos.offset_right = -16.0
	_rotulo_pergaminhos.offset_top = 10.0
	_rotulo_pergaminhos.offset_bottom = 36.0
	_rotulo_pergaminhos.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rotulo_pergaminhos.text = "Pergaminhos 0/4"
	_rotulo_pergaminhos.visible = false
	add_child(_rotulo_pergaminhos)

	_seta_pergaminho = TextureRect.new()
	_seta_pergaminho.name = "SetaPergaminho"
	_seta_pergaminho.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_seta_pergaminho.texture = load("res://assets/sprites/ui/seta_pergaminho.png")
	_seta_pergaminho.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_seta_pergaminho.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_seta_pergaminho.custom_minimum_size = Vector2(32, 32)
	_seta_pergaminho.size = Vector2(32, 32)
	_seta_pergaminho.pivot_offset = Vector2(16, 16)
	_seta_pergaminho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seta_pergaminho.visible = false
	_seta_pergaminho.modulate = Color(1, 1, 1, 0.9)
	add_child(_seta_pergaminho)


func mostrar_pergaminhos(mostrar: bool) -> void:
	if _rotulo_pergaminhos:
		_rotulo_pergaminhos.visible = mostrar
	if _icone_pergaminho:
		_icone_pergaminho.visible = mostrar
	if not mostrar and _seta_pergaminho:
		_seta_pergaminho.visible = false


func atualizar_pergaminhos(coletados: int, total: int) -> void:
	if _rotulo_pergaminhos:
		_rotulo_pergaminhos.text = "Pergaminhos %d/%d" % [coletados, total]


# A seta é um indicador discreto na borda da tela, apontando para o
# pergaminho mais próximo (a textura aponta para CIMA; giramos em radianos).
func atualizar_seta_pergaminho(ponto_tela: Vector2, mostrar: bool) -> void:
	if _seta_pergaminho == null:
		return
	_seta_pergaminho.visible = mostrar
	if not mostrar:
		return
	var rect := get_viewport().get_visible_rect()
	var margem := 48.0
	var area := rect.grow(-margem)
	var alvo := ponto_tela
	var no_centro := area.has_point(alvo)
	if no_centro:
		# No meio da tela: a seta fica um pouco acima do pergaminho.
		_seta_pergaminho.rotation = 0.0
		_seta_pergaminho.position = alvo - Vector2(16, 52)
	else:
		alvo.x = clampf(alvo.x, area.position.x, area.end.x)
		alvo.y = clampf(alvo.y, area.position.y, area.end.y)
		var dir := (ponto_tela - alvo)
		if dir.length() < 0.01:
			dir = ponto_tela - rect.size * 0.5
		_seta_pergaminho.rotation = dir.angle() + PI / 2.0   # textura aponta para cima
		_seta_pergaminho.position = alvo - Vector2(16, 16)

# Labels, barras e ícones da HUD não devem bloquear o clique (o chute é o
# botão direito do mouse; a dica embaixo da tela cobria quase a largura toda).
func _ignorar_mouse_na_hud() -> void:
	for n in get_children():
		if n == fim_de_jogo:
			continue
		_ignorar_mouse(n)


func _ignorar_mouse(n: Node) -> void:
	if n is Control:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_ignorar_mouse(c)

