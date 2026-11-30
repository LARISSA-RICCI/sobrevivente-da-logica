extends Node2D
# ---------------------------------------------------------------------------
# FASE DE PLATAFORMA 2D (vista de lado). Este script é GENÉRICO: ele monta
# qualquer fase a partir de um MAPA DE TEXTO. Cada fase de plataforma é um
# script pequeno que "estende" este e só troca o mapa e o nome
# (veja trilha_ate_o_lago.gd).
#
# LEGENDA DO MAPA (cada letra = 1 quadradinho de 32x32 pixels):
#   .  vazio (céu)              #  chão (grama em cima, terra embaixo)
#   =  plataforma flutuante (dá para subir por baixo)
#   T  tijolo de bits (sólido)  B  bloco de código { } (bata por baixo: XP)
#   G  gema (1 XP)              K  chave de código (5 XP)
#   J  joaninha (inimigo)       C  checkpoint (bandeirinha)
#   P  onde a jogadora começa   F  portal do fim ("return;")
#   decoração (não encosta): a arbusto, f flores, t tufo, o pedra,
#   r árvore, p pinheiro, c cogumelos, s placa "Lago"
#
# Como a fase termina: encostou no portal -> volta para a arena 3D, na
# próxima fase (o gerenciador de fases cuida disso, com o Progresso).
# ---------------------------------------------------------------------------

const T := 32                                   # tamanho do tile
const PASTA := "res://assets/sprites/plataforma/"
const DANO_DO_BURACO := 15

# Coordenadas no atlas tiles.png (coluna, linha).
const GRAMA := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)]
const TERRA := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)]
const PLATAFORMA := [Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]
const TIJOLO := Vector2i(3, 2)

var jogadora: CharacterBody2D
var camera: Camera2D
var hud: CanvasLayer
var ponto_de_volta: Vector2
var largura_px: int = 0
var altura_px: int = 0

var _mapa: PackedStringArray
var _sorteio := RandomNumberGenerator.new()
var _tiles: TileMapLayer
var _rotulo_contagem: Label
var _aviso: Label
var _terminou: bool = false
var _chaves_total: int = 0


# ======== O QUE CADA FASE TROCA (sobrescreva no script da fase) ========

func id_da_fase() -> String:
	return "plataforma"


func nome_da_fase() -> String:
	return "Fase de plataforma"


func mapa() -> PackedStringArray:
	return PackedStringArray(["P......F", "########"])


# ======== MONTAGEM ========

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST     # pixels nítidos
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	_sorteio.seed = 77
	if not Progresso.ativo:
		# abriu esta cena direto (F6 no editor): começa do zero
		Progresso.comecar_do_zero(DadosFases.indice_de(id_da_fase()) + 1)
	_mapa = mapa()
	altura_px = _mapa.size() * T
	largura_px = _mapa[0].length() * T
	_criar_fundo()
	_criar_tiles()
	_criar_objetos()
	_criar_paredes()
	_criar_camera()
	_criar_interface()
	_atualizar_hud()


func _letra(x: int, y: int) -> String:
	if y < 0:
		return "."
	if y >= _mapa.size() or x < 0 or x >= largura_px / T:
		return "#"        # fora do mapa conta como chão (sem bordinha)
	return _mapa[y][x]


func _solido(x: int, y: int) -> bool:
	return _letra(x, y) in ["#", "T"]


# Parallax: camadas que andam mais devagar quanto mais "longe" estão.
func _criar_fundo() -> void:
	# [imagem, scroll de lado (0 = parado, 1 = junto com o chão), onde fica a
	#  BASE da imagem no mundo (y), cor de baixo, anda sozinho]
	# Na vertical as camadas acompanham o mundo (a câmera quase não sobe).
	var chao_y := altura_px - 3 * T
	var camadas := [
		["ceu", 0.0, chao_y + 16, Color(0, 0, 0, 0), 0.0, Color.WHITE],
		["nuvens", 0.08, chao_y - 190, Color(0, 0, 0, 0), -7.0, Color.WHITE],
		["montanhas", 0.15, chao_y - 40, Color("6262a8"), 0.0, Color(0.92, 0.94, 1.0)],
		["colinas", 0.3, chao_y - 16, Color("3fa050"), 0.0, Color(0.9, 0.95, 1.0)],
		["arvores", 0.5, chao_y + 6, Color("173f2c"), 0.0, Color(0.84, 0.9, 1.0)],
	]
	# (a última cor "apaga" um pouco as camadas de trás: dá profundidade e
	#  deixa a jogadora, as gemas e os inimigos mais fáceis de ver)
	for c in camadas:
		var p := Parallax2D.new()
		p.name = "Fundo_" + c[0]
		p.scroll_scale = Vector2(c[1], 1.0)
		p.repeat_size = Vector2(640, 0)
		p.repeat_times = 4
		p.autoscroll = Vector2(c[4], 0)
		p.z_index = -10
		p.modulate = c[5]
		var tex: Texture2D = load(PASTA + c[0] + ".png")
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.position = Vector2(0, c[2] - tex.get_height())
		p.add_child(s)
		if c[3].a > 0.0:
			var fundo := ColorRect.new()      # pinta embaixo (sem "buraco" de céu)
			fundo.color = c[3]
			fundo.position = Vector2(0, c[2])
			fundo.size = Vector2(640, 260)
			p.add_child(fundo)
		add_child(p)


func _criar_tiles() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	var fonte := TileSetAtlasSource.new()
	fonte.texture = load(PASTA + "tiles.png")
	fonte.texture_region_size = Vector2i(T, T)
	ts.add_source(fonte, 0)
	var cheio := PackedVector2Array([Vector2(-16, -16), Vector2(16, -16), Vector2(16, 16), Vector2(-16, 16)])
	var fino := PackedVector2Array([Vector2(-16, -15), Vector2(16, -15), Vector2(16, -4), Vector2(-16, -4)])
	for coord in GRAMA + TERRA + PLATAFORMA + [TIJOLO]:
		fonte.create_tile(coord)
		var dados := fonte.get_tile_data(coord, 0)
		dados.add_collision_polygon(0)
		if coord in PLATAFORMA:
			dados.set_collision_polygon_points(0, 0, fino)
			dados.set_collision_polygon_one_way(0, 0, true)   # atravessa por baixo
		else:
			dados.set_collision_polygon_points(0, 0, cheio)
	_tiles = TileMapLayer.new()
	_tiles.name = "Tiles"
	_tiles.tile_set = ts
	add_child(_tiles)
	for y in _mapa.size():
		for x in _mapa[y].length():
			var l := _mapa[y][x]
			var celula := Vector2i(x, y)
			if l == "T":
				_tiles.set_cell(celula, 0, TIJOLO)
			elif l == "#":
				var esq := not _solido(x - 1, y)
				var dir := not _solido(x + 1, y)
				var i := 4 if (esq and dir) else 0 if esq else 3 if dir else 1 + (x * 7 + y * 3) % 2
				var lista: Array = TERRA if _solido(x, y - 1) else GRAMA
				_tiles.set_cell(celula, 0, lista[i])
			elif l == "=":
				var e := _letra(x - 1, y) != "="
				var d := _letra(x + 1, y) != "="
				_tiles.set_cell(celula, 0, PLATAFORMA[1 if e == d else 0 if e else 2])


func _criar_objetos() -> void:
	var decoracao_fundo := Node2D.new()
	decoracao_fundo.name = "DecoracaoFundo"
	decoracao_fundo.z_index = -1
	add_child(decoracao_fundo)
	var decoracao_frente := Node2D.new()
	decoracao_frente.name = "DecoracaoFrente"
	decoracao_frente.z_index = 2
	add_child(decoracao_frente)
	for y in _mapa.size():
		for x in _mapa[y].length():
			var l := _mapa[y][x]
			var chao := Vector2(x * T + T / 2.0, (y + 1) * T)      # embaixo da célula
			var meio := Vector2(x * T + T / 2.0, y * T + T / 2.0)
			match l:
				"P":
					_criar_jogadora(chao)
				"B":
					var b := StaticBody2D.new()
					b.set_script(load("res://scripts/plataforma/bloco_codigo.gd"))
					b.position = meio
					b.fase = self
					add_child(b)
				"G", "K":
					var c := Area2D.new()
					c.set_script(load("res://scripts/plataforma/coletavel.gd"))
					c.tipo = "chave" if l == "K" else "gema"
					c.position = meio
					c.fase = self
					add_child(c)
					if l == "K":
						_chaves_total += 1
				"J":
					var j := CharacterBody2D.new()
					j.set_script(load("res://scripts/plataforma/joaninha.gd"))
					j.position = chao
					j.fase = self
					add_child(j)
				"C", "F":
					var m := Area2D.new()
					m.set_script(load("res://scripts/plataforma/marco.gd"))
					m.tipo = "portal" if l == "F" else "checkpoint"
					m.position = chao
					m.fase = self
					add_child(m)
				"a":
					_enfeite(decoracao_fundo, ["arbusto", "arbusto_flores"], chao)
				"f":
					_enfeite(decoracao_fundo, ["flores_1", "flores_2"], chao)
				"t":
					_enfeite(decoracao_frente, ["tufo"], chao)
				"o":
					_enfeite(decoracao_fundo, ["pedra"], chao)
				"r":
					_enfeite(decoracao_fundo, ["arvore_verde", "arvore_rosa", "arvore_outono"], chao)
				"p":
					_enfeite(decoracao_fundo, ["pinheiro"], chao)
				"c":
					_enfeite(decoracao_fundo, ["../cenario/cogumelos_azuis", "../cenario/cogumelos_roxos"], chao)
				"s":
					_enfeite(decoracao_fundo, ["placa_lago"], chao)
			# Enche o chão sozinho: tufos e florzinhas em cima da grama.
			if l == "#" and not _solido(x, y - 1) and _letra(x, y - 1) == ".":
				var sorteio := _sorteio.randf()
				var em_cima := Vector2(x * T + _sorteio.randf_range(4, 28), y * T)
				if sorteio < 0.25:
					_enfeite(decoracao_frente, ["tufo"], em_cima)
				elif sorteio < 0.42:
					_enfeite(decoracao_fundo, ["flores_1", "flores_2"], em_cima)
				elif sorteio < 0.47:
					_enfeite(decoracao_fundo, ["arbusto", "arbusto_flores"], em_cima)
	if jogadora == null:
		_criar_jogadora(Vector2(64, 0))


func _enfeite(pai: Node2D, nomes: Array, pe: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = load(PASTA + nomes[_sorteio.randi() % nomes.size()] + ".png")
	s.offset = Vector2(0, -s.texture.get_height() / 2.0 + 1)
	s.position = pe
	s.flip_h = _sorteio.randf() < 0.5 and not nomes[0].begins_with("placa")   # placa com texto não espelha
	pai.add_child(s)


func _criar_jogadora(pe: Vector2) -> void:
	jogadora = CharacterBody2D.new()
	jogadora.set_script(load("res://scripts/plataforma/jogadora_plataforma.gd"))
	jogadora.name = "Jogadora"
	jogadora.position = pe
	jogadora.z_index = 1
	add_child(jogadora)
	ponto_de_volta = pe


# Paredes invisíveis nas pontas do mapa.
func _criar_paredes() -> void:
	for x in [-16.0, largura_px + 16.0]:
		var corpo := StaticBody2D.new()
		var forma := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(32, altura_px * 3)
		forma.shape = r
		corpo.position = Vector2(x, altura_px / 2.0)
		corpo.add_child(forma)
		add_child(corpo)


func _criar_camera() -> void:
	camera = Camera2D.new()
	camera.zoom = Vector2(2, 2)                 # cada pixel da arte = 2x2 na tela
	camera.position = Vector2(0, -40)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = largura_px
	camera.limit_bottom = altura_px
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	camera.drag_vertical_enabled = true
	camera.drag_top_margin = 0.35
	camera.drag_bottom_margin = 0.1
	jogadora.add_child(camera)
	camera.make_current()


func _criar_interface() -> void:
	hud = load("res://cenas/ui/hud.tscn").instantiate()
	add_child(hud)
	hud.atualizar_fase(nome_da_fase())
	# (sem setinhas ← ▶: a fonte pixel não tem esses símbolos)
	var dica := "Setas ou A/D: andar  ·  Espaço, W ou seta para cima: pular  ·  pise nas joaninhas!"
	if DisplayServer.is_touchscreen_available():
		dica = "Botões da esquerda: andar  ·  botão da direita: pular  ·  pise nas joaninhas!"
	hud.rotulo_dica.text = dica
	# contador de gemas e chaves (canto de cima, à direita)
	var camada := CanvasLayer.new()
	camada.layer = 11
	add_child(camada)
	_rotulo_contagem = Label.new()
	_rotulo_contagem.anchor_left = 1.0
	_rotulo_contagem.anchor_right = 1.0
	_rotulo_contagem.offset_left = -330
	_rotulo_contagem.offset_right = -16
	_rotulo_contagem.offset_top = 10
	_rotulo_contagem.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rotulo_contagem.add_theme_font_size_override("font_size", 22)
	_rotulo_contagem.add_theme_color_override("font_outline_color", Color("26161f"))
	_rotulo_contagem.add_theme_constant_override("outline_size", 6)
	camada.add_child(_rotulo_contagem)
	# aviso no meio da tela ("Checkpoint!", "Trilha concluída!")
	_aviso = Label.new()
	_aviso.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_aviso.offset_left = -400
	_aviso.offset_right = 400
	_aviso.offset_top = 150
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.add_theme_font_size_override("font_size", 40)
	_aviso.add_theme_color_override("font_color", Color("ffe08a"))
	_aviso.add_theme_color_override("font_outline_color", Color("26161f"))
	_aviso.add_theme_constant_override("outline_size", 10)
	camada.add_child(_aviso)
	_mostrar_aviso(nome_da_fase() + "\nChegue ao portal  return;", 3.0)
	_criar_botoes_de_toque()


# Botões de toque (só aparecem em celular/tablet).
func _criar_botoes_de_toque() -> void:
	var camada := CanvasLayer.new()
	camada.name = "ControlesDeToque"
	camada.layer = 12
	add_child(camada)
	var botoes := {}
	for acao in [["mover_esquerda", "botao_esquerda"], ["mover_direita", "botao_direita"], ["pular", "botao_pular"]]:
		var b := TouchScreenButton.new()
		b.texture_normal = load(PASTA + acao[1] + ".png")
		b.action = acao[0]
		b.passby_press = acao[0] != "pular"        # dá para arrastar o dedo de um para o outro
		b.visibility_mode = TouchScreenButton.VISIBILITY_TOUCHSCREEN_ONLY
		b.scale = Vector2(2, 2)
		b.modulate = Color(1, 1, 1, 0.8)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		camada.add_child(b)
		botoes[acao[0]] = b
	var posicionar := func() -> void:
		var tela := get_viewport().get_visible_rect().size
		botoes["mover_esquerda"].position = Vector2(30, tela.y - 160)
		botoes["mover_direita"].position = Vector2(190, tela.y - 160)
		botoes["pular"].position = Vector2(tela.x - 170, tela.y - 170)
	posicionar.call()
	get_viewport().size_changed.connect(posicionar)


# ======== DURANTE A FASE ========

func _process(delta: float) -> void:
	if _terminou:
		return
	Progresso.tempo += delta
	hud.atualizar_tempo(Progresso.tempo)
	# caiu num buraco?
	if jogadora.global_position.y > altura_px + 40:
		perder_vida(DANO_DO_BURACO)
		jogadora.reaparecer(ponto_de_volta)


func _atualizar_hud() -> void:
	hud.atualizar_vida(Progresso.vida, Progresso.vida_maxima)
	hud.atualizar_xp(Progresso.xp, Progresso.xp_necessario, Progresso.nivel)
	hud.atualizar_tempo(Progresso.tempo)
	_rotulo_contagem.text = "Gemas %d   Chaves %d/%d" % [Progresso.gemas, Progresso.chaves, _chaves_total]


func ganhar_xp(quantidade: int, onde: Vector2) -> void:
	var subiu := Progresso.ganhar_xp(quantidade)
	_texto_flutuante("+%d XP" % quantidade, onde, Color("7af0e0"))
	if subiu > 0:
		_mostrar_aviso("Subiu para o nível %d!" % Progresso.nivel, 1.6)
	_atualizar_hud()


func perder_vida(quantidade: int) -> void:
	Progresso.vida = maxi(Progresso.vida - quantidade, 0)
	if Progresso.vida <= 0:
		# Nesta fase ninguém perde a partida: volta para o checkpoint com meia vida.
		Progresso.vida = Progresso.vida_maxima / 2
		jogadora.reaparecer(ponto_de_volta)
		_mostrar_aviso("Ops! Tente de novo do checkpoint", 2.0)
	_atualizar_hud()


func coletar(tipo: String, onde: Vector2) -> void:
	if tipo == "chave":
		Progresso.chaves += 1
		ganhar_xp(5, onde)
		_mostrar_aviso("Chave de código! %d/%d" % [Progresso.chaves, _chaves_total], 1.4)
	else:
		Progresso.gemas += 1
		ganhar_xp(1, onde)


# Gema que pula de dentro do bloco de código (só enfeite: o XP já contou).
func soltar_gema_animada(onde: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/itens/gema_xp.png")
	s.hframes = 4
	s.position = onde
	add_child(s)
	var t := create_tween()
	t.tween_property(s, "position:y", onde.y - 34.0, 0.25).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(s, "frame", 3, 0.25)
	t.tween_property(s, "modulate:a", 0.0, 0.2)
	t.tween_callback(s.queue_free)


func salvar_checkpoint(ponto: Vector2) -> void:
	ponto_de_volta = ponto
	_mostrar_aviso("Checkpoint!", 1.2)


# Encostou no portal: comemora e volta para a arena 3D.
func terminar() -> void:
	if _terminou:
		return
	_terminou = true
	jogadora.travada = true
	_mostrar_aviso("Trilha concluída!\nGemas: %d   Chaves: %d/%d" % [Progresso.gemas, Progresso.chaves, _chaves_total], 3.0)
	await get_tree().create_timer(2.2).timeout
	Progresso.ativo = true
	get_tree().change_scene_to_file("res://cenas/mundo/principal.tscn")


func _mostrar_aviso(texto: String, segundos: float) -> void:
	_aviso.text = texto
	_aviso.modulate.a = 1.0
	var t := _aviso.create_tween()
	t.tween_interval(segundos)
	t.tween_property(_aviso, "modulate:a", 0.0, 0.4)


func _texto_flutuante(texto: String, onde: Vector2, cor: Color) -> void:
	var r := Label.new()
	r.text = texto
	r.add_theme_font_size_override("font_size", 10)
	r.add_theme_color_override("font_color", cor)
	r.add_theme_color_override("font_outline_color", Color("26161f"))
	r.add_theme_constant_override("outline_size", 3)
	r.position = onde - Vector2(20, 10)
	r.z_index = 5
	add_child(r)
	var t := r.create_tween().set_parallel()
	t.tween_property(r, "position:y", r.position.y - 22.0, 0.7)
	t.tween_property(r, "modulate:a", 0.0, 0.7).set_delay(0.3)
	t.chain().tween_callback(r.queue_free)
