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
# Missão da fase (lista de objetivos), aviso grande e barra do chefe.
var _painel_missao: PanelContainer
var _lista_missao: VBoxContainer
var _titulo_missao: Label
var _itens_missao: Array = []       # [{caixa, rotulo}] na ordem da lista
var _banner: Label
var _tween_banner: Tween
var _painel_chefe: Control
var _painel_regra: Control      # estado + código do chefe (embaixo, no meio)
var _nome_chefe: Label
var _barra_chefe: ProgressBar
var _estado_chefe: Label
var _codigo_chefe: Label
var _preenchimento_chefe: StyleBoxFlat


func _ready() -> void:
	add_to_group("hud")
	# Pinta as barras: vermelha para a vida e azul/ciano para o XP.
	_pintar_barra(barra_vida, Color("e04a4a"))
	_pintar_barra(barra_xp, Color("3de0d0"))
	botao_reiniciar.pressed.connect(_reiniciar)
	# No celular/tablet, mostra a dica dos controles de toque.
	if DisplayServer.is_touchscreen_available():
		rotulo_dica.text = "Esquerda: andar  ·  Direita: girar a câmera  ·  Botões: Pular e Chutar  ·  II: pausa e Tutorial"
	# A dica some devagarinho depois de 10 segundos.
	_agendar_sumico_da_dica(10.0)
	_montar_painel_status()
	_montar_pergaminhos()
	_montar_missao()
	_montar_banner()
	_montar_chefe()
	# A HUD não pode "comer" o botão direito (chute) nem o clique da câmera:
	# labels e barras ignoram o mouse; só a tela de fim de jogo captura cliques.
	_ignorar_mouse_na_hud()


# Barra no estilo pixel art: quadradona (sem cantos redondos) e com
# contorno escuro grosso, igual ao contorno dos sprites.
const COR_CONTORNO := Color("26161f")
# Visual Hand-Painted 2D: painéis arredondados, azul-noite translúcido e borda dourada suave.
const COR_DOURADA := Color(0.95, 0.78, 0.40, 0.95)
const COR_PAINEL := Color(0.10, 0.08, 0.22, 0.70)


func _estilo_pintado(fundo: Color = COR_PAINEL, raio: int = 12, borda: int = 2) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = fundo
	e.border_color = COR_DOURADA
	e.set_border_width_all(borda)
	e.set_corner_radius_all(raio)
	e.shadow_color = Color(0.03, 0.02, 0.06, 0.35)
	e.shadow_size = 6
	e.shadow_offset = Vector2(0, 2)
	return e


# Painel atrás das barras de vida e XP, para elas se lerem bem sobre a pintura.
func _montar_painel_status() -> void:
	var painel := Panel.new()
	painel.name = "PainelStatus"
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var e := _estilo_pintado(Color(0.10, 0.08, 0.22, 0.55), 16, 2)
	painel.add_theme_stylebox_override("panel", e)
	painel.position = Vector2(6, 4)
	painel.size = Vector2(318, 110)
	add_child(painel)
	move_child(painel, 0)

func _pintar_barra(barra: ProgressBar, cor: Color) -> StyleBoxFlat:
	var preenchimento := StyleBoxFlat.new()
	preenchimento.bg_color = cor
	preenchimento.border_color = Color(1, 0.92, 0.7, 0.35)
	preenchimento.set_border_width_all(1)
	preenchimento.set_corner_radius_all(7)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.16, 0.12, 0.26, 0.9)
	fundo.border_color = COR_DOURADA
	fundo.set_border_width_all(2)
	fundo.set_corner_radius_all(8)
	barra.add_theme_stylebox_override("fill", preenchimento)
	barra.add_theme_stylebox_override("background", fundo)
	return preenchimento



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


# Tela final do jogo (chefe do Castelo derrotado): reaproveita o painel de
# fim de jogo, com outro título.
func mostrar_vitoria(segundos: float, nivel: int) -> void:
	var minutos := int(segundos) / 60
	var resto := int(segundos) % 60
	var titulo: Label = fim_de_jogo.get_node_or_null("Centro/Caixa/RotuloTitulo")
	if titulo:
		titulo.text = "Você venceu!"
	rotulo_resumo.text = "O Algoritmo foi derrotado!\nTempo %02d:%02d  ·  Nível %d" % [minutos, resto, nivel]
	fim_de_jogo.visible = true
	botao_reiniciar.grab_focus()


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



# ---------- MISSÃO DA FASE (lista de objetivos no canto) ----------
# Fica embaixo das barras de vida e XP, no canto de cima à esquerda.
# Cada linha tem uma caixinha que ganha um "certo" desenhado quando o
# objetivo é cumprido (as fontes pixel não têm o símbolo ✓).

const COR_FEITO := Color("7af07a")
const COR_PENDENTE := Color(1, 1, 1, 0.95)
const COR_OPCIONAL := Color("ffe08a")


class CaixaMarcar extends Control:
	var marcada: bool = false:
		set(v):
			marcada = v
			queue_redraw()
	var opcional: bool = false

	func _init() -> void:
		custom_minimum_size = Vector2(16, 16)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2(1, 2), Vector2(13, 13))
		draw_rect(r, Color(0.15, 0.086, 0.12, 0.9), true)
		var borda := Color("ffe08a") if opcional else Color(1, 1, 1, 0.9)
		draw_rect(r, borda, false, 2.0)
		if marcada:
			var pts := PackedVector2Array([Vector2(3, 8), Vector2(6.5, 12), Vector2(14, 2)])
			draw_polyline(pts, Color(0.15, 0.086, 0.12), 5.0)
			draw_polyline(pts, Color("7af07a"), 3.0)


func _montar_missao() -> void:
	_painel_missao = PanelContainer.new()
	_painel_missao.name = "PainelMissao"
	var estilo := _estilo_pintado(Color(0.10, 0.08, 0.22, 0.68), 14, 2)
	estilo.set_content_margin_all(10)
	_painel_missao.add_theme_stylebox_override("panel", estilo)
	_painel_missao.position = Vector2(12, 116)
	_painel_missao.custom_minimum_size = Vector2(300, 0)
	_painel_missao.visible = false
	add_child(_painel_missao)
	_lista_missao = VBoxContainer.new()
	_lista_missao.add_theme_constant_override("separation", 4)
	_painel_missao.add_child(_lista_missao)
	_titulo_missao = Label.new()
	_titulo_missao.name = "TituloMissao"
	_titulo_missao.text = "MISSÃO"
	_titulo_missao.theme_type_variation = &"Titulo"
	_titulo_missao.add_theme_color_override("font_color", Color(1, 0.82, 0.4, 1))
	_titulo_missao.add_theme_font_size_override("font_size", 8)
	_lista_missao.add_child(_titulo_missao)


# 'itens' = [{texto, feito, opcional}] (o gerenciador de missões monta).
func mostrar_missao(itens: Array) -> void:
	if _painel_missao == null:
		return
	for item in _itens_missao:
		item["linha"].queue_free()
	_itens_missao.clear()
	for dados in itens:
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 6)
		linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var caixa := CaixaMarcar.new()
		caixa.opcional = bool(dados.get("opcional", false))
		caixa.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		linha.add_child(caixa)
		var rotulo := Label.new()
		rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rotulo.custom_minimum_size = Vector2(262, 0)
		rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.add_child(rotulo)
		_lista_missao.add_child(linha)
		_itens_missao.append({"linha": linha, "caixa": caixa, "rotulo": rotulo})
	_painel_missao.visible = not itens.is_empty()
	atualizar_missao(itens)


func atualizar_missao(itens: Array) -> void:
	for i in mini(itens.size(), _itens_missao.size()):
		var dados: Dictionary = itens[i]
		var item: Dictionary = _itens_missao[i]
		var feito := bool(dados.get("feito", false))
		var opcional := bool(dados.get("opcional", false))
		item["caixa"].marcada = feito
		var rotulo: Label = item["rotulo"]
		rotulo.text = str(dados.get("texto", ""))
		var cor := COR_FEITO if feito else (COR_OPCIONAL if opcional else COR_PENDENTE)
		rotulo.add_theme_color_override("font_color", cor)


func esconder_missao() -> void:
	if _painel_missao:
		_painel_missao.visible = false


# Textos das linhas (para os testes).
func textos_da_missao() -> Array[String]:
	var t: Array[String] = []
	for item in _itens_missao:
		t.append(item["rotulo"].text)
	return t


# ---------- aviso grande no meio da tela ("Objetivo cumprido!", "CHEFE: ...") ----------

func _montar_banner() -> void:
	_banner = Label.new()
	_banner.name = "Banner"
	_banner.theme_type_variation = &"TituloGrande"
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.offset_left = -560
	_banner.offset_right = 560
	_banner.offset_top = 190
	_banner.offset_bottom = 290
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner.pivot_offset = Vector2(560, 30)
	_banner.modulate.a = 0.0
	add_child(_banner)


func mostrar_banner(texto: String, cor := Color(1, 0.82, 0.4), segundos := 2.2) -> void:
	if _banner == null:
		return
	_banner.text = texto
	_banner.add_theme_color_override("font_color", cor)
	if _tween_banner:
		_tween_banner.kill()
	_banner.modulate.a = 1.0
	_banner.scale = Vector2(1.25, 1.25)
	_tween_banner = create_tween()
	_tween_banner.tween_property(_banner, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	_tween_banner.tween_interval(segundos)
	_tween_banner.tween_property(_banner, "modulate:a", 0.0, 0.5)


func texto_do_banner() -> String:
	return _banner.text if _banner and _banner.modulate.a > 0.01 else ""


# ---------- barra do CHEFE (nome, vida, estado e a linha de código) ----------
# Fica no alto, no meio, embaixo do relógio e do nome da fase.

func _montar_chefe() -> void:
	_painel_chefe = VBoxContainer.new()
	# (nome + barra no alto; a regra fica embaixo)
	_painel_chefe.name = "PainelChefe"
	_painel_chefe.anchor_left = 0.5
	_painel_chefe.anchor_right = 0.5
	_painel_chefe.offset_left = -300
	_painel_chefe.offset_right = 300
	_painel_chefe.offset_top = 76
	_painel_chefe.add_theme_constant_override("separation", 3)
	_painel_chefe.visible = false
	add_child(_painel_chefe)
	_nome_chefe = Label.new()
	_nome_chefe.name = "NomeChefe"
	_nome_chefe.theme_type_variation = &"Titulo"
	_nome_chefe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome_chefe.add_theme_color_override("font_color", Color("ff7a9a"))
	_painel_chefe.add_child(_nome_chefe)
	_barra_chefe = ProgressBar.new()
	_barra_chefe.name = "BarraChefe"
	_barra_chefe.show_percentage = false
	_barra_chefe.custom_minimum_size = Vector2(600, 18)
	_preenchimento_chefe = _pintar_barra(_barra_chefe, Color("8a5cff"))
	_painel_chefe.add_child(_barra_chefe)
	# A regra (estado + código) fica EMBAIXO, no meio, para não tampar o
	# chefe no alto da tela.
	_painel_regra = VBoxContainer.new()
	_painel_regra.name = "RegraChefe"
	_painel_regra.anchor_left = 0.5
	_painel_regra.anchor_right = 0.5
	_painel_regra.anchor_top = 1.0
	_painel_regra.anchor_bottom = 1.0
	_painel_regra.offset_left = -330
	_painel_regra.offset_right = 330
	_painel_regra.offset_top = -150
	_painel_regra.offset_bottom = -48
	_painel_regra.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_painel_regra.alignment = BoxContainer.ALIGNMENT_END
	_painel_regra.add_theme_constant_override("separation", 2)
	_painel_regra.visible = false
	add_child(_painel_regra)
	_estado_chefe = Label.new()
	_estado_chefe.name = "EstadoChefe"
	_estado_chefe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_estado_chefe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_painel_regra.add_child(_estado_chefe)
	_codigo_chefe = Label.new()
	_codigo_chefe.name = "CodigoChefe"
	_codigo_chefe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_codigo_chefe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var estilo := _estilo_pintado(Color(0.06, 0.05, 0.14, 0.80), 12, 2)
	estilo.set_content_margin_all(6)
	_codigo_chefe.add_theme_stylebox_override("normal", estilo)
	_codigo_chefe.add_theme_color_override("font_color", Color("7af0e0"))
	_painel_regra.add_child(_codigo_chefe)


func mostrar_chefe(nome: String, vida_max: int) -> void:
	if _painel_chefe == null:
		return
	_nome_chefe.text = "CHEFE: " + nome
	_barra_chefe.max_value = vida_max
	_barra_chefe.value = vida_max
	_estado_chefe.text = ""
	_codigo_chefe.text = ""
	_codigo_chefe.visible = false
	_painel_chefe.visible = true
	_painel_regra.visible = true
	_ignorar_mouse(_painel_chefe)
	_ignorar_mouse(_painel_regra)
	# a dica dos controles some para a regra do chefe aparecer
	rotulo_dica.modulate.a = 0.0


# 'vulneravel' pinta a barra: roxa com escudo, vermelha quando leva dano.
func atualizar_chefe(vida: int, vida_max: int, estado: String, codigo: String, vulneravel: bool) -> void:
	if _painel_chefe == null:
		return
	_barra_chefe.max_value = vida_max
	_barra_chefe.value = vida
	_estado_chefe.text = estado
	_estado_chefe.add_theme_color_override("font_color", Color("7af07a") if vulneravel else Color("ffd27a"))
	_codigo_chefe.text = codigo
	_codigo_chefe.visible = codigo != ""
	if _preenchimento_chefe:
		_preenchimento_chefe.bg_color = Color("ff4a5a") if vulneravel else Color("8a5cff")


func esconder_chefe() -> void:
	if _painel_chefe:
		_painel_chefe.visible = false
	if _painel_regra:
		_painel_regra.visible = false


func chefe_visivel() -> bool:
	return _painel_chefe != null and _painel_chefe.visible
