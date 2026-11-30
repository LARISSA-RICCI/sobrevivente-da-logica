class_name FaseNave
extends Node2D
# ---------------------------------------------------------------------------
# FASE "NAVE DOS ARRAYS": um Space Invaders em pixel art, visto de frente,
# no estilo dos fliperamas / Atari. Ensina ARRAYS e MATRIZES de um jeito
# leve: a grade de bugs é uma matriz, cada um com o índice [linha][coluna].
#
# A Lex está numa navezinha embaixo (ela aparece no cockpit). Anda para
# os lados e atira nos bugs que descem em formação. Tem barreiras feitas
# de blocos { }, um "bug bônus" que atravessa o céu de vez em quando, e
# 3 ondas que ficam mais rápidas.
#
# Como a fase entra no jogo: igual à Trilha. O gerenciador troca de cena
# (guarda vida/XP/tempo no Progresso). Ao limpar as 3 ondas, volta para a
# arena já na fase seguinte (o Castelo). Se a vida chegar a 0, aparece a
# tela de Fim de jogo (e "Jogar de novo" recomeça a partida do início).
# ---------------------------------------------------------------------------

const PASTA := "res://assets/sprites/nave/"
const ONDAS := 3
const COLUNAS := 8
const LINHAS := 5
const DANO_DO_TIRO := 34
const ESCALA := 4                 # 1 pixel da arte = 4 pixels na tela
const ESCALA_NAVE := 3            # a nave é um pouco maior (a Lex aparece)
const PASSO_X := 10.0
const PASSO_Y := 16.0
const VELOCIDADE_NAVE := 280.0
const VELOCIDADE_TIRO := 420.0
const VELOCIDADE_TIRO_BUG := 220.0
const VELOCIDADE_UFO := 90.0
const INVULNERAVEL := 1.5
const CENA_PRINCIPAL := "res://cenas/mundo/principal.tscn"

# Pontos (e XP) de cada tipo de invasor, por linha da matriz.
const PONTOS_LINHA := [30, 30, 20, 20, 10]
const XP_INVASOR := 1
const PONTOS_UFO := 100
const XP_UFO := 5
const PONTOS_ONDA := 50
const XP_ONDA := 3

var nave: Area2D
var hud: CanvasLayer
var tutorial: CanvasLayer
var onda_atual: int = 1
var ondas_completadas: int = 0
var pontos: int = 0
var _terminou: bool = false
var _morreu: bool = false
var _em_intro: bool = false
var _invulneravel: float = 0.0
var _invasores: Array[Area2D] = []
var _formacao_dir: float = 1.0
var _passo_timer: float = 0.0
var _tiro_jogador: Area2D = null
var _tiros_bugs: Array[Area2D] = []
var _tiro_bug_timer: float = 1.2
var _ufo: Area2D = null
var _ufo_timer: float = 10.0
var _barreiras: Array[Node2D] = []
var _rotulo_pontos: Label
var _rotulo_onda: Label
var _aviso: Label
var _carta: CanvasLayer
var _estrelas: Node2D
var _arrasto_x: float = -1.0          # < 0 = sem arrasto
var _quadro_nave: int = 0
var _relogio_recuo: float = 0.0
var _sorteio := RandomNumberGenerator.new()
var _total_da_onda: int = 0
var _camada_textos: CanvasLayer
var _espera_onda: float = 0.0      # troca de onda (evita await em sinal)
var _espera_saida: float = 0.0     # vitória ou fim de jogo
var _formacao_congelada: bool = false
var _borda_esq: float = 40.0
var _borda_dir: float = 1240.0
var _y_nave: float = 620.0
var _y_topo: float = 100.0


func id_da_fase() -> String:
	return "nave"


func nome_da_fase() -> String:
	return "Fase 4: Nave dos Arrays"


func ocupado() -> bool:
	# O menu de pausa pergunta isso para não abrir por cima da carta,
	# da vitória ou do fim de jogo.
	return _em_intro or _terminou or _morreu or _espera_onda > 0.0


func esta_morto() -> bool:
	return _morreu


func quantidade_invasores() -> int:
	var n := 0
	for inv in _invasores:
		if is_instance_valid(inv):
			n += 1
	return n


# ======== MONTAGEM ========

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	_sorteio.seed = 77
	if not Progresso.ativo:
		Progresso.comecar_do_zero(DadosFases.indice_de(id_da_fase()) + 1)
	_atualizar_medidas()
	get_viewport().size_changed.connect(_atualizar_medidas)
	_criar_fundo()
	_criar_interface()
	_criar_nave()
	_criar_barreiras()
	_criar_controles_de_toque()
	_criar_pausa_e_tutorial()
	_criar_scanlines()
	_atualizar_hud()
	if get_tree().root.has_meta("pular_telas_de_fase"):
		_comecar_onda(1)
	else:
		_mostrar_carta_intro()


func _atualizar_medidas() -> void:
	var tela := get_viewport().get_visible_rect().size
	_borda_esq = 48.0
	_borda_dir = tela.x - 48.0
	var reserva_toque := 150.0 if _eh_toque() else 36.0
	_y_nave = tela.y - reserva_toque - 20.0
	_y_topo = 96.0
	if is_instance_valid(nave):
		nave.position.y = _y_nave
		nave.position.x = clampf(nave.position.x, _borda_esq + 40.0, _borda_dir - 40.0)


func _eh_toque() -> bool:
	return DisplayServer.is_touchscreen_available() or get_tree().root.has_meta("simular_toque")


# ---- fundo: céu + campo de estrelas em 3 camadas (parallax) ----

func _criar_fundo() -> void:
	var ceu := ColorRect.new()
	ceu.name = "Ceu"
	ceu.color = Color("0A0618")
	ceu.set_anchors_preset(Control.PRESET_FULL_RECT)
	ceu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ceu.z_index = -20
	# ColorRect precisa de um CanvasLayer ou de tamanho manual (é Control).
	var camada := CanvasLayer.new()
	camada.layer = -10
	add_child(camada)
	camada.add_child(ceu)
	# degradê roxo no rodapé (horizonte)
	var horizonte := ColorRect.new()
	horizonte.color = Color("1C1040")
	horizonte.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	horizonte.anchor_top = 0.72
	horizonte.offset_top = 0
	horizonte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(horizonte)
	_estrelas = Node2D.new()
	_estrelas.name = "Estrelas"
	_estrelas.z_index = -10
	add_child(_estrelas)
	_estrelas.set_script(load("res://scripts/nave/estrelas.gd"))


func _criar_scanlines() -> void:
	var camada := CanvasLayer.new()
	camada.name = "Scanlines"
	camada.layer = 8
	add_child(camada)
	var rec := ColorRect.new()
	rec.set_anchors_preset(Control.PRESET_FULL_RECT)
	rec.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/scanlines_nave.gdshader")
	rec.material = mat
	camada.add_child(rec)


# ---- HUD, pontos, carta de arrays ----

func _criar_interface() -> void:
	hud = load("res://cenas/ui/hud.tscn").instantiate()
	add_child(hud)
	hud.atualizar_fase(nome_da_fase())
	var dica := "A/D ou setas: mover  ·  Espaço ou clique: atirar  ·  Esc ou P: pausa e Tutorial"
	if _eh_toque():
		dica = "Arraste ou use as setas  ·  botão Atirar  ·  II: pausa e Tutorial"
	hud.rotulo_dica.text = dica
	# "Jogar de novo" volta para o começo da partida (a arena), não só esta cena.
	if hud.botao_reiniciar.pressed.is_connected(hud._reiniciar):
		hud.botao_reiniciar.pressed.disconnect(hud._reiniciar)
	hud.botao_reiniciar.pressed.connect(_reiniciar_partida)

	_camada_textos = CanvasLayer.new()
	_camada_textos.layer = 11
	add_child(_camada_textos)

	_rotulo_pontos = Label.new()
	_rotulo_pontos.name = "RotuloPontos"
	_rotulo_pontos.anchor_left = 1.0
	_rotulo_pontos.anchor_right = 1.0
	_rotulo_pontos.offset_left = -360
	_rotulo_pontos.offset_right = -16
	_rotulo_pontos.offset_top = 10
	_rotulo_pontos.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_camada_textos.add_child(_rotulo_pontos)

	_rotulo_onda = Label.new()
	_rotulo_onda.name = "RotuloOnda"
	_rotulo_onda.anchor_left = 1.0
	_rotulo_onda.anchor_right = 1.0
	_rotulo_onda.offset_left = -360
	_rotulo_onda.offset_right = -16
	_rotulo_onda.offset_top = 32
	_rotulo_onda.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_camada_textos.add_child(_rotulo_onda)

	_aviso = Label.new()
	_aviso.theme_type_variation = &"TituloGrande"
	_aviso.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_aviso.offset_left = -500
	_aviso.offset_right = 500
	_aviso.offset_top = 150
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.add_theme_color_override("font_color", Color("FFC83C"))
	_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camada_textos.add_child(_aviso)


func _criar_pausa_e_tutorial() -> void:
	tutorial = CanvasLayer.new()
	tutorial.name = "Tutorial"
	tutorial.set_script(load("res://scripts/ui/tutorial.gd"))
	add_child(tutorial)
	var pausa := CanvasLayer.new()
	pausa.name = "MenuPausa"
	pausa.set_script(load("res://scripts/ui/menu_pausa.gd"))
	add_child(pausa)


func _mostrar_carta_intro() -> void:
	_em_intro = true
	_carta = CanvasLayer.new()
	_carta.name = "CartaArrays"
	_carta.layer = 18
	_carta.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_carta)
	var fundo := ColorRect.new()
	fundo.color = Color(0.05, 0.02, 0.08, 0.72)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_carta.add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_carta.add_child(centro)
	var caixa := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.23, 0.13, 0.22, 0.97)
	estilo.border_color = Color(0.15, 0.086, 0.12, 1)
	estilo.set_border_width_all(4)
	estilo.border_width_bottom = 8
	estilo.set_content_margin_all(28)
	caixa.add_theme_stylebox_override("panel", estilo)
	caixa.custom_minimum_size = Vector2(620, 0)
	centro.add_child(caixa)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 14)
	caixa.add_child(coluna)
	var titulo := Label.new()
	titulo.text = "ARRAYS"
	titulo.theme_type_variation = &"TituloGrande"
	titulo.add_theme_color_override("font_color", Color("FFC83C"))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(titulo)
	var texto := Label.new()
	texto.text = "Um array guarda vários valores em fila.\nCada um tem um índice:  bugs[0], bugs[1], bugs[2]...\n\nOs bugs estão em uma MATRIZ (um array de arrays):\nbugs[linha][coluna]\n\nO da ponta esquerda, em cima, é o bugs[0][0].\nDerrube as 3 ondas para seguir em frente!"
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(560, 0)
	coluna.add_child(texto)
	var botao := Button.new()
	botao.name = "BotaoEntendi"
	botao.text = "Entendi!  (Enter)"
	botao.focus_mode = Control.FOCUS_ALL
	botao.pressed.connect(_fechar_carta_intro)
	coluna.add_child(botao)
	botao.grab_focus()
	# teclado: Enter / espaço / toque no fundo também fecham
	fundo.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			_fechar_carta_intro()
		elif ev is InputEventScreenTouch and ev.pressed:
			_fechar_carta_intro()
	)


func _fechar_carta_intro() -> void:
	if not _em_intro:
		return
	_em_intro = false
	if is_instance_valid(_carta):
		_carta.queue_free()
		_carta = null
	_comecar_onda(1)


func _unhandled_input(evento: InputEvent) -> void:
	if _em_intro and evento.is_pressed() and not evento.is_echo():
		if evento.is_action_pressed("ui_accept") or evento.is_action_pressed("ui_cancel") \
				or (evento is InputEventKey and evento.keycode == KEY_SPACE):
			get_viewport().set_input_as_handled()
			_fechar_carta_intro()


# ---- a nave da Lex ----

func _criar_nave() -> void:
	nave = Area2D.new()
	nave.name = "Nave"
	nave.collision_layer = 1
	nave.collision_mask = 8          # tiros dos bugs (camada 4 = bit 8)
	nave.monitoring = true
	nave.monitorable = true
	var spr := Sprite2D.new()
	spr.name = "Sprite"
	spr.texture = load(PASTA + "nave_lex.png")
	spr.hframes = 2
	spr.frame = 0
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(ESCALA_NAVE, ESCALA_NAVE)
	nave.add_child(spr)
	var col := CollisionShape2D.new()
	var forma := RectangleShape2D.new()
	var tw: float = spr.texture.get_width() / 2.0 * ESCALA_NAVE
	var th: float = spr.texture.get_height() * ESCALA_NAVE
	forma.size = Vector2(tw - 16, th - 20)
	col.shape = forma
	nave.add_child(col)
	nave.position = Vector2((_borda_esq + _borda_dir) * 0.5, _y_nave)
	nave.z_index = 5
	nave.area_entered.connect(_nave_atingida)
	add_child(nave)


func _criar_barreiras() -> void:
	for b in _barreiras:
		if is_instance_valid(b):
			b.queue_free()
	_barreiras.clear()
	var tela := get_viewport().get_visible_rect().size
	var ys := _y_nave - 110.0
	var xs := [0.20, 0.40, 0.60, 0.80]
	for i in xs.size():
		var b := _montar_barreira(Vector2(tela.x * xs[i], ys), i % 2 == 0)
		_barreiras.append(b)
		add_child(b)


func _montar_barreira(centro: Vector2, abre: bool) -> Node2D:
	# Grade 10 x 6 de tijolinhos 8x8 * 2, no formato de { ou }.
	var raiz := Node2D.new()
	raiz.name = "Barreira"
	raiz.z_index = 3
	raiz.position = centro
	var cel := 8 * 2
	var cols := 10
	var lins := 6
	var ox := -cols * cel * 0.5
	var oy := -lins * cel * 0.5
	var tex: Texture2D = load(PASTA + "bloco_barreira.png")
	for ly in lins:
		for lx in cols:
			# recorte no formato de chave: boca no meio de baixo,
			# canto de fora arredondado (do lado da abertura)
			var lado_aberto := (lx < 3) if abre else (lx > 6)
			var canto_externo := (lx == 0 or lx == cols - 1) and ly == 0
			var boca := ly >= 4 and lx >= 3 and lx <= 6
			if canto_externo or boca:
				continue
			if ly == 0 and lado_aberto and (lx == 1 or lx == cols - 2):
				continue
			var celula := Area2D.new()
			celula.collision_layer = 16      # camada 5
			celula.collision_mask = 0
			celula.monitoring = false
			celula.monitorable = true
			celula.position = Vector2(ox + lx * cel + cel * 0.5, oy + ly * cel + cel * 0.5)
			var s := Sprite2D.new()
			s.texture = tex
			s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			s.scale = Vector2(2, 2)
			celula.add_child(s)
			var c := CollisionShape2D.new()
			var f := RectangleShape2D.new()
			f.size = Vector2(cel - 1, cel - 1)
			c.shape = f
			celula.add_child(c)
			celula.set_meta("barreira", true)
			raiz.add_child(celula)
	return raiz


func _criar_controles_de_toque() -> void:
	var camada := CanvasLayer.new()
	camada.name = "ControlesDeToque"
	camada.layer = 12
	add_child(camada)
	var vis := TouchScreenButton.VISIBILITY_TOUCHSCREEN_ONLY
	if get_tree().root.has_meta("simular_toque"):
		vis = TouchScreenButton.VISIBILITY_ALWAYS
	var botoes := {}
	for acao in [
		["mover_esquerda", "res://assets/sprites/plataforma/botao_esquerda.png"],
		["mover_direita", "res://assets/sprites/plataforma/botao_direita.png"],
		["atirar", PASTA + "botao_atirar.png"],
	]:
		var b := TouchScreenButton.new()
		b.texture_normal = load(acao[1])
		b.action = acao[0]
		b.passby_press = acao[0] != "atirar"
		b.visibility_mode = vis
		b.scale = Vector2(2, 2)
		b.modulate = Color(1, 1, 1, 0.85)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		camada.add_child(b)
		botoes[acao[0]] = b
	var posicionar := func() -> void:
		var tela := get_viewport().get_visible_rect().size
		botoes["mover_esquerda"].position = Vector2(30, tela.y - 160)
		botoes["mover_direita"].position = Vector2(190, tela.y - 160)
		botoes["atirar"].position = Vector2(tela.x - 170, tela.y - 170)
	posicionar.call()
	get_viewport().size_changed.connect(posicionar)


# ======== ONDAS E INVASORES ========

func _comecar_onda(numero: int) -> void:
	onda_atual = numero
	_formacao_dir = 1.0
	_passo_timer = 0.0
	_tiro_bug_timer = _intervalo_tiro_bug()
	_ufo_timer = 8.0 + float(numero)
	_limpar_tiros()
	if is_instance_valid(_ufo):
		_ufo.queue_free()
		_ufo = null
	for inv in _invasores:
		if is_instance_valid(inv):
			inv.queue_free()
	_invasores.clear()
	_criar_barreiras()
	var tela := get_viewport().get_visible_rect().size
	var tipo_tex := [
		load(PASTA + "invasor_a.png"),
		load(PASTA + "invasor_a.png"),
		load(PASTA + "invasor_b.png"),
		load(PASTA + "invasor_b.png"),
		load(PASTA + "invasor_c.png"),
	]
	var esp_x := 72.0
	# O espaço vertical cabe entre o topo e as barreiras, em telas baixas também.
	var origem_y := _y_topo + 16.0
	var chao_grade := _y_nave - 130.0
	var livre: float = maxf(chao_grade - origem_y, 200.0)
	var esp_y: float = clampf(livre / (LINHAS - 0.15), 56.0, 86.0)
	var largura := (COLUNAS - 1) * esp_x
	var origem_x := (tela.x - largura) * 0.5
	for linha in LINHAS:
		var tex: Texture2D = tipo_tex[linha]
		var qw := tex.get_width() / 2.0
		var qh := float(tex.get_height())
		for col in COLUNAS:
			var a := Area2D.new()
			a.name = "Invasor_%d_%d" % [linha, col]
			a.collision_layer = 4        # camada 3
			a.collision_mask = 0
			a.monitoring = false
			a.monitorable = true
			var spr := Sprite2D.new()
			spr.name = "Sprite"
			spr.texture = tex
			spr.hframes = 2
			spr.frame = (linha + col) % 2
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			spr.scale = Vector2(ESCALA, ESCALA)
			a.add_child(spr)
			var colis := CollisionShape2D.new()
			var forma := RectangleShape2D.new()
			forma.size = Vector2(qw * ESCALA - 4, qh * ESCALA - 4)
			colis.shape = forma
			a.add_child(colis)
			var rotulo := Label.new()
			rotulo.text = "[%d][%d]" % [linha, col]
			rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			rotulo.add_theme_font_size_override("font_size", 16)
			rotulo.add_theme_color_override("font_color", Color("FFC83C"))
			rotulo.position = Vector2(-30, qh * ESCALA * 0.5 - 4)
			rotulo.size = Vector2(60, 18)
			rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
			a.add_child(rotulo)
			a.position = Vector2(origem_x + col * esp_x, origem_y + linha * esp_y)
			a.z_index = 2
			a.set_meta("linha", linha)
			a.set_meta("coluna", col)
			a.set_meta("pontos", PONTOS_LINHA[linha])
			add_child(a)
			_invasores.append(a)
	_total_da_onda = _invasores.size()
	_atualizar_hud()
	if numero == 1:
		_mostrar_aviso("Onda 1/%d  —  atire nos bugs[linha][coluna]!" % ONDAS, 2.4)
	else:
		_mostrar_aviso("Onda %d/%d  —  a matriz voltou, agora mais rápida!" % [numero, ONDAS], 2.2)


func _intervalo_passo() -> float:
	var vivos := float(max(quantidade_invasores(), 1))
	var total := float(max(_total_da_onda, 1))
	var base: float = [0.58, 0.42, 0.30][clampi(onda_atual - 1, 0, 2)]
	return maxf(0.07, base * (0.30 + 0.70 * (vivos / total)))


func _intervalo_tiro_bug() -> float:
	return [1.35, 1.05, 0.80][clampi(onda_atual - 1, 0, 2)]


# ======== JOGO RODANDO ========

func _process(delta: float) -> void:
	if _relogio_recuo > 0.0:
		_relogio_recuo -= delta
		if _relogio_recuo <= 0.0 and is_instance_valid(nave):
			nave.get_node("Sprite").frame = 0
	if _invulneravel > 0.0 and is_instance_valid(nave):
		nave.modulate.a = 0.4 if fmod(_invulneravel * 10.0, 2.0) < 1.0 else 1.0
	elif is_instance_valid(nave):
		nave.modulate.a = 1.0


func _physics_process(delta: float) -> void:
	if _em_intro:
		return
	# Timers de troca de onda / vitória / fim de jogo (sem await em sinal).
	if _espera_onda > 0.0:
		_espera_onda -= delta
		if _espera_onda <= 0.0 and not _terminou and not _morreu:
			_comecar_onda(onda_atual + 1)
		return
	if _espera_saida > 0.0:
		_espera_saida -= delta
		if _espera_saida <= 0.0:
			if _terminou:
				Progresso.ativo = true
				get_tree().paused = false
				get_tree().change_scene_to_file(CENA_PRINCIPAL)
			elif _morreu:
				get_tree().paused = true
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				hud.mostrar_fim_de_jogo(Progresso.tempo, Progresso.nivel)
		return
	if _terminou or _morreu:
		return
	Progresso.tempo += delta
	hud.atualizar_tempo(Progresso.tempo)
	if _invulneravel > 0.0:
		_invulneravel -= delta
	_mover_nave(delta)
	_mover_tiros(delta)
	if not _formacao_congelada:
		_passo_timer += delta
		if _passo_timer >= _intervalo_passo():
			_passo_timer = 0.0
			_andar_formacao()
	_tiro_bug_timer -= delta
	if _tiro_bug_timer <= 0.0:
		_tiro_bug_timer = _intervalo_tiro_bug()
		_bug_atira()
	_ufo_timer -= delta
	if _ufo_timer <= 0.0 and not is_instance_valid(_ufo):
		_aparecer_ufo()
	_mover_ufo(delta)
	if Input.is_action_just_pressed("atirar"):
		_atirar()


func _mover_nave(delta: float) -> void:
	if not is_instance_valid(nave):
		return
	var dir := 0.0
	if Input.is_action_pressed("mover_esquerda"):
		dir -= 1.0
	if Input.is_action_pressed("mover_direita"):
		dir += 1.0
	if _arrasto_x >= 0.0:
		var alvo := _arrasto_x
		var dx := alvo - nave.position.x
		if absf(dx) > 4.0:
			dir = signf(dx)
		else:
			nave.position.x = alvo
			dir = 0.0
	nave.position.x += dir * VELOCIDADE_NAVE * delta
	nave.position.x = clampf(nave.position.x, _borda_esq + 50.0, _borda_dir - 50.0)
	nave.position.y = _y_nave


func _atirar() -> void:
	if _em_intro or _terminou or _morreu:
		return
	if is_instance_valid(_tiro_jogador):
		return   # um tiro por vez, estilo Atari
	if not is_instance_valid(nave):
		return
	_tiro_jogador = _criar_tiro(true, nave.position + Vector2(0, -44))
	_relogio_recuo = 0.12
	nave.get_node("Sprite").frame = 1


func _criar_tiro(da_jogadora: bool, onde: Vector2) -> Area2D:
	var a := Area2D.new()
	a.z_index = 4
	if da_jogadora:
		a.name = "TiroNave"
		a.collision_layer = 2
		a.collision_mask = 4 + 16 + 8   # invasores, barreiras, tiros inimigos
	else:
		a.name = "TiroBug"
		a.collision_layer = 8
		a.collision_mask = 1 + 16 + 2   # nave, barreiras, tiro da Lex
	a.monitoring = true
	a.monitorable = true
	var spr := Sprite2D.new()
	spr.texture = load(PASTA + ("tiro_nave.png" if da_jogadora else "tiro_bug.png"))
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(ESCALA, ESCALA)
	a.add_child(spr)
	var col := CollisionShape2D.new()
	var forma := RectangleShape2D.new()
	forma.size = Vector2(6, 20) if da_jogadora else Vector2(8, 18)
	col.shape = forma
	a.add_child(col)
	a.position = onde
	a.set_meta("da_jogadora", da_jogadora)
	a.area_entered.connect(func(alvo: Area2D) -> void: _tiro_acertou(alvo, a))
	add_child(a)
	return a


func _mover_tiros(delta: float) -> void:
	if is_instance_valid(_tiro_jogador):
		_tiro_jogador.position.y -= VELOCIDADE_TIRO * delta
		if _tiro_jogador.position.y < -20.0:
			_tiro_jogador.queue_free()
			_tiro_jogador = null
		else:
			_verificar_tiro(_tiro_jogador)
	var vivos: Array[Area2D] = []
	for t in _tiros_bugs:
		if not is_instance_valid(t):
			continue
		t.position.y += VELOCIDADE_TIRO_BUG * delta
		if t.position.y > get_viewport().get_visible_rect().size.y + 20.0:
			t.queue_free()
		else:
			_verificar_tiro(t)
			if is_instance_valid(t):
				vivos.append(t)
	_tiros_bugs = vivos


# Além do sinal area_entered, conferimos as áreas por baixo: em alguns
# casos (mover o Area2D na mão, --headless) o sinal pode falhar.
func _verificar_tiro(tiro: Area2D) -> void:
	if not is_instance_valid(tiro):
		return
	for area in tiro.get_overlapping_areas():
		_tiro_acertou(area, tiro)
		if not is_instance_valid(tiro):
			return


func _tiro_acertou(alvo: Area2D, tiro: Area2D) -> void:
	if not is_instance_valid(tiro) or not is_instance_valid(alvo):
		return
	var da_jogadora: bool = bool(tiro.get_meta("da_jogadora", false))
	# barreira: o tijolinho some
	if alvo.has_meta("barreira"):
		alvo.queue_free()
		_sumir_tiro(tiro)
		return
	# tiro contra tiro
	if alvo.name.begins_with("Tiro"):
		_sumir_tiro(alvo)
		_sumir_tiro(tiro)
		return
	if da_jogadora and alvo.name.begins_with("Invasor"):
		_matar_invasor(alvo)
		_sumir_tiro(tiro)
		return
	if da_jogadora and alvo.name == "UfoBonus":
		_matar_ufo()
		_sumir_tiro(tiro)
		return
	# tiro do bug na nave: quem cuida é o sinal area_entered da própria nave


func _sumir_tiro(tiro: Area2D) -> void:
	if not is_instance_valid(tiro):
		return
	if tiro == _tiro_jogador:
		_tiro_jogador = null
	_tiros_bugs.erase(tiro)
	tiro.queue_free()


func _andar_formacao() -> void:
	if quantidade_invasores() == 0:
		return
	var min_x := 1e9
	var max_x := -1e9
	var max_y := -1e9
	for inv in _invasores:
		if not is_instance_valid(inv):
			continue
		min_x = minf(min_x, inv.position.x)
		max_x = maxf(max_x, inv.position.x)
		max_y = maxf(max_y, inv.position.y)
		# anima as "patinhas"
		var spr: Sprite2D = inv.get_node("Sprite")
		spr.frame = 1 - spr.frame
	var vai_descer := false
	if _formacao_dir > 0.0 and max_x + PASSO_X > _borda_dir - 20.0:
		vai_descer = true
	elif _formacao_dir < 0.0 and min_x - PASSO_X < _borda_esq + 20.0:
		vai_descer = true
	if vai_descer:
		_formacao_dir *= -1.0
		for inv in _invasores:
			if is_instance_valid(inv):
				inv.position.y += PASSO_Y
		# chegaram na altura da nave? derrota
		max_y += PASSO_Y
		if max_y >= _y_nave - 50.0:
			_derrota("Os bugs chegaram na nave!")
		return
	for inv in _invasores:
		if is_instance_valid(inv):
			inv.position.x += PASSO_X * _formacao_dir


func _frente_da_coluna(col: int) -> Area2D:
	# O de maior linha (mais embaixo) daquela coluna: é quem atira.
	var melhor: Area2D = null
	var melhor_linha := -1
	for inv in _invasores:
		if not is_instance_valid(inv):
			continue
		if int(inv.get_meta("coluna")) == col:
			var lin: int = int(inv.get_meta("linha"))
			if lin > melhor_linha:
				melhor_linha = lin
				melhor = inv
	return melhor


func _bug_atira() -> void:
	var colunas: Array[int] = []
	for c in COLUNAS:
		if _frente_da_coluna(c) != null:
			colunas.append(c)
	if colunas.is_empty():
		return
	var inv := _frente_da_coluna(colunas[_sorteio.randi_range(0, colunas.size() - 1)])
	if inv == null:
		return
	var t := _criar_tiro(false, inv.position + Vector2(0, 24))
	_tiros_bugs.append(t)


func _aparecer_ufo() -> void:
	var tela := get_viewport().get_visible_rect().size
	var da_esquerda := _sorteio.randf() < 0.5
	_ufo = Area2D.new()
	_ufo.name = "UfoBonus"
	_ufo.collision_layer = 4
	_ufo.collision_mask = 0
	_ufo.monitoring = false
	_ufo.monitorable = true
	var spr := Sprite2D.new()
	spr.texture = load(PASTA + "ufo_bonus.png")
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(ESCALA, ESCALA)
	_ufo.add_child(spr)
	var col := CollisionShape2D.new()
	var forma := RectangleShape2D.new()
	forma.size = Vector2(28 * ESCALA - 4, 14 * ESCALA - 4)
	col.shape = forma
	_ufo.add_child(col)
	var rotulo := Label.new()
	rotulo.text = "BÔNUS"
	rotulo.add_theme_font_size_override("font_size", 16)
	rotulo.add_theme_color_override("font_color", Color("FFA0D0"))
	rotulo.position = Vector2(-28, -14 * ESCALA * 0.5 - 16)
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ufo.add_child(rotulo)
	_ufo.position = Vector2(-40.0 if da_esquerda else tela.x + 40.0, _y_topo - 8.0)
	_ufo.set_meta("dir", 1.0 if da_esquerda else -1.0)
	_ufo.z_index = 2
	add_child(_ufo)
	_ufo_timer = 999.0   # só reagenda quando ele sair / morrer


func _mover_ufo(delta: float) -> void:
	if not is_instance_valid(_ufo):
		return
	var dir: float = float(_ufo.get_meta("dir"))
	_ufo.position.x += dir * VELOCIDADE_UFO * delta
	var tela := get_viewport().get_visible_rect().size
	if _ufo.position.x < -60.0 or _ufo.position.x > tela.x + 60.0:
		_ufo.queue_free()
		_ufo = null
		_ufo_timer = 10.0 + _sorteio.randf() * 8.0


func _matar_invasor(inv: Area2D) -> void:
	if not is_instance_valid(inv):
		return
	var linha: int = int(inv.get_meta("linha"))
	var coluna: int = int(inv.get_meta("coluna"))
	var pts: int = int(inv.get_meta("pontos"))
	var onde := inv.global_position
	_invasores.erase(inv)
	inv.queue_free()
	pontos += pts
	var subiu := Progresso.ganhar_xp(XP_INVASOR)
	_texto_flutuante("bugs[%d][%d] = null" % [linha, coluna], onde, Color("7AF0E0"))
	_texto_flutuante("+%d" % pts, onde + Vector2(0, -18), Color("FFC83C"))
	if subiu > 0:
		_mostrar_aviso("Subiu para o nível %d!" % Progresso.nivel, 1.4)
	_atualizar_hud()
	if quantidade_invasores() == 0:
		_onda_limpa()


func _matar_ufo() -> void:
	if not is_instance_valid(_ufo):
		return
	var onde := _ufo.global_position
	_ufo.queue_free()
	_ufo = null
	_ufo_timer = 10.0 + _sorteio.randf() * 8.0
	pontos += PONTOS_UFO
	var subiu := Progresso.ganhar_xp(XP_UFO)
	_texto_flutuante("BUG BÔNUS! +%d" % PONTOS_UFO, onde, Color("FFA0D0"))
	if subiu > 0:
		_mostrar_aviso("Subiu para o nível %d!" % Progresso.nivel, 1.4)
	_atualizar_hud()


func _onda_limpa() -> void:
	ondas_completadas += 1
	pontos += PONTOS_ONDA
	Progresso.ganhar_xp(XP_ONDA)
	_atualizar_hud()
	_limpar_tiros()
	if ondas_completadas >= ONDAS:
		_vitoria()
	else:
		_mostrar_aviso("Matriz zerada!  +%d pts" % PONTOS_ONDA, 1.6)
		_espera_onda = 1.4


func _vitoria() -> void:
	if _terminou or _morreu:
		return
	_terminou = true
	_mostrar_aviso("Nave concluída!\nArrays zerados — seguimos para o Castelo!", 3.0)
	_espera_saida = 2.2


func _nave_atingida(area: Area2D) -> void:
	if _terminou or _morreu or _em_intro:
		return
	if _invulneravel > 0.0:
		return
	# só tiros dos bugs (ou um invasor encostando)
	if is_instance_valid(area) and area.get_meta("da_jogadora", false) == true:
		return
	if is_instance_valid(area) and area.has_meta("barreira"):
		return
	_invulneravel = INVULNERAVEL
	if is_instance_valid(area) and area.name.begins_with("Tiro"):
		_sumir_tiro(area)
	Progresso.vida = maxi(Progresso.vida - DANO_DO_TIRO, 0)
	_mostrar_aviso("A nave foi atingida!", 1.2)
	_atualizar_hud()
	if Progresso.vida <= 0:
		_derrota("A nave foi destruída...")


func _derrota(mensagem: String) -> void:
	if _morreu or _terminou:
		return
	_morreu = true
	Progresso.vida = 0
	_atualizar_hud()
	_mostrar_aviso(mensagem, 2.0)
	_espera_saida = 0.8


func _reiniciar_partida() -> void:
	get_tree().paused = false
	Progresso.ativo = false
	Progresso.atalho_usado = false
	get_tree().change_scene_to_file(CENA_PRINCIPAL)


func _limpar_tiros() -> void:
	if is_instance_valid(_tiro_jogador):
		_tiro_jogador.queue_free()
		_tiro_jogador = null
	for t in _tiros_bugs:
		if is_instance_valid(t):
			t.queue_free()
	_tiros_bugs.clear()


func _atualizar_hud() -> void:
	if hud == null:
		return
	hud.atualizar_vida(Progresso.vida, Progresso.vida_maxima)
	hud.atualizar_xp(Progresso.xp, Progresso.xp_necessario, Progresso.nivel)
	hud.atualizar_tempo(Progresso.tempo)
	if _rotulo_pontos:
		_rotulo_pontos.text = "Pontos %04d" % pontos
	if _rotulo_onda:
		_rotulo_onda.text = "Onda %d/%d" % [onda_atual, ONDAS]


func _mostrar_aviso(texto: String, segundos: float) -> void:
	_aviso.text = texto
	_aviso.modulate.a = 1.0
	var t := _aviso.create_tween()
	t.tween_interval(segundos)
	t.tween_property(_aviso, "modulate:a", 0.0, 0.4)


func _texto_flutuante(texto: String, onde: Vector2, cor: Color) -> void:
	var r := Label.new()
	r.text = texto
	r.add_theme_font_size_override("font_size", 16)
	r.add_theme_color_override("font_color", cor)
	r.position = onde - Vector2(60, 10)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camada_textos.add_child(r)
	var tw := r.create_tween().set_parallel()
	tw.tween_property(r, "position:y", r.position.y - 36.0, 0.7)
	tw.tween_property(r, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tw.chain().tween_callback(r.queue_free)


# Arrastar o dedo (ou o mouse, no teste de toque) move a nave no eixo X.
# Ignora a área dos botões (setas à esquerda, Atirar à direita).
func _input(evento: InputEvent) -> void:
	if _em_intro or _terminou or _morreu:
		return
	if not (evento is InputEventScreenTouch or evento is InputEventScreenDrag \
			or (evento is InputEventMouseButton and _eh_toque()) \
			or (evento is InputEventMouseMotion and _eh_toque() and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))):
		if evento is InputEventScreenTouch and not evento.pressed:
			_arrasto_x = -1.0
		return
	var pos := Vector2.ZERO
	var pressionando := true
	if evento is InputEventScreenTouch:
		pos = evento.position
		pressionando = evento.pressed
	elif evento is InputEventScreenDrag:
		pos = evento.position
	elif evento is InputEventMouseButton:
		pos = evento.position
		pressionando = evento.pressed
	elif evento is InputEventMouseMotion:
		pos = evento.position
	var tela := get_viewport().get_visible_rect().size
	# não rouba o botão Atirar nem as setas
	if pos.y > tela.y - 190.0 and (pos.x < 330.0 or pos.x > tela.x - 200.0):
		return
	if not pressionando:
		_arrasto_x = -1.0
		return
	_arrasto_x = clampf(pos.x, _borda_esq + 50.0, _borda_dir - 50.0)


# ---------- ganchos para o teste automático ----------

func forcar_tiro() -> void:
	_atirar()


func forcar_limpar_onda() -> void:
	# Tira todos os invasores de uma vez (o teste da troca de onda).
	var copia: Array[Area2D] = _invasores.duplicate()
	for inv in copia:
		if is_instance_valid(inv):
			_matar_invasor(inv)


func acertar_nave_de_teste() -> void:
	# Inventa um tiro inimigo em cima dela, para o teste de perda de vida.
	if not is_instance_valid(nave):
		return
	var t := _criar_tiro(false, nave.position)
	_tiros_bugs.append(t)


func pausar_formacao(v: bool) -> void:
	_formacao_congelada = v
	# também para os tiros dos bugs e o UFO, para o teste do tiro da Lex
	# não ser cancelado no caminho.
	if v:
		_tiro_bug_timer = 9999.0
		_ufo_timer = 9999.0
		if is_instance_valid(_ufo):
			_ufo.queue_free()
			_ufo = null
		for t in _tiros_bugs:
			if is_instance_valid(t):
				t.queue_free()
		_tiros_bugs.clear()


func remover_barreiras() -> void:
	for b in _barreiras:
		if is_instance_valid(b):
			b.queue_free()
	_barreiras.clear()
