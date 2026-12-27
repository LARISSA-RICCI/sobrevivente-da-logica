class_name FaseNave
extends Node3D
# ---------------------------------------------------------------------------
# FASE "NAVE DOS ARRAYS": um Space Invaders em 3D, no mesmo visual do resto
# do jogo (Vila e Trilha). A GEOMETRIA é a do fliperama (nave embaixo, bugs
# em formação que andam para o lado e avançam, barreiras { } no meio), mas
# o cenário é um mundo 3D de verdade: câmera em perspectiva atrás/acima da
# nave, modelo low-poly esculpido da nave com a Lex sentada no cockpit,
# bugs como no arena (Sprite3D),
# tiros brilhantes, barreiras de cubos e um céu com estrelas, planetas e
# nebulosa em profundidade.
#
# Ensina ARRAYS e MATRIZES: a grade de bugs é uma matriz, cada um com o
# índice [linha][coluna] em um Label3D.
#
# MISSÃO (06/12/2026): limpe as 3 ondas e, depois, destrua o CHEFE: a
# nave-mãe com 5 segmentos chefe[0]..chefe[4]. A HUD pede um índice
# ("Destrua chefe[3]") e SÓ esse segmento leva dano; acertar outro mostra
# "Índice errado!". Destruiu o pedido? Ele vira null e a HUD pede outro.
# Atalho: ?fase=nave&chefe=1 (ou -- --fase=nave --chefe) começa no chefe.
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
const LARGURA := 18.0                 # pista jogável no eixo X (metros)
const Z_NAVE := 8.0
const Z_BARREIRA := 4.2
const Z_INV_FRENTE := -0.3            # linha 4 (a mais perto da nave)
const ESP_X := 2.0
const ESP_Z := 1.55
const PASSO_X := 0.40
const PASSO_Z := 0.55                 # avança em direção à nave (+Z)
const VELOCIDADE_NAVE := 12.0
const VELOCIDADE_TIRO := 22.0
const VELOCIDADE_TIRO_BUG := 11.0
const VELOCIDADE_UFO := 5.0
const INVULNERAVEL := 1.5
const CENA_PRINCIPAL := "res://cenas/mundo/principal.tscn"
const FONTE := "res://assets/fontes/PixelOperator.ttf"

# Pontos (e XP) de cada tipo de invasor, por linha da matriz.
const PONTOS_LINHA := [30, 30, 20, 20, 10]
const XP_INVASOR := 1
const PONTOS_UFO := 100
const XP_UFO := 5
const PONTOS_ONDA := 50
const XP_ONDA := 3

var nave: Area3D
var hud: CanvasLayer
var tutorial: CanvasLayer
var onda_atual: int = 1
var ondas_completadas: int = 0
var pontos: int = 0
var _terminou: bool = false
var _morreu: bool = false
var _em_intro: bool = false
var _invulneravel: float = 0.0
var _invasores: Array[Area3D] = []
var _formacao_dir: float = 1.0
var _passo_timer: float = 0.0
var _tiro_jogador: Area3D = null
var _tiros_bugs: Array[Area3D] = []
var _tiro_bug_timer: float = 1.2
var _ufo: Area3D = null
var _ufo_timer: float = 10.0
var _barreiras: Array[Node3D] = []
var _rotulo_pontos: Label
var _rotulo_onda: Label
var _aviso: Label
var _carta: CanvasLayer
var _estrelas: Node3D
var _arrasto_x: float = -10000.0       # sentinela: sem arrasto
var _relogio_recuo: float = 0.0
var _sorteio := RandomNumberGenerator.new()
var _total_da_onda: int = 0
var _camada_textos: CanvasLayer
var _espera_onda: float = 0.0      # troca de onda (evita await em sinal)
var _espera_saida: float = 0.0     # vitória ou fim de jogo
var _formacao_congelada: bool = false
var _borda_esq: float = -9.0
var _borda_dir: float = 9.0
var _camera: Camera3D
var _rig_camera: Node3D
var _planetas: Array[Node3D] = []
var _motores: Array[MeshInstance3D] = []
var _chamas: Array[Node3D] = []
var _inclinacao_alvo: float = 0.0
var _tempo_nave: float = 0.0

# ---- chefe: nave-mãe dos arrays ----
const SEGMENTOS_CHEFE := 5
const VIDA_SEGMENTO := 3
const Z_CHEFE := -5.0
const VELOCIDADE_CHEFE := 2.2
var chefe_ativo: bool = false
var chefe_destruido: bool = false
var indice_alvo: int = 0
var acertou_bonus: bool = false
var _nave_mae: Node3D = null
var _segmentos: Array[Area3D] = []
var _chefe_dir: float = 1.0
var _chefe_tiro_timer: float = 2.0
var _chefe_aviso: float = 0.0
var _segmento_atirando: Area3D = null
var _espera_chefe: float = 0.0
var _marcador_alvo: MeshInstance3D = null
var _relogio_chefe: float = 0.0

const LEX_LOCAL := Vector3(0.0, 0.40, 0.00)
const CANHAO_LOCAL := Vector3(0.0, 0.15, -1.40)
const MOTORES_LOCAL := [Vector3(-0.28, 0.10, 1.24), Vector3(0.28, 0.10, 1.24)]


func id_da_fase() -> String:
	return "nave"


func nome_da_fase() -> String:
	return "Fase 4: Nave dos Arrays"


func ocupado() -> bool:
	# O menu de pausa pergunta isso para não abrir por cima da carta,
	# da vitória ou do fim de jogo.
	return _em_intro or _terminou or _morreu or _espera_onda > 0.0 or _espera_chefe > 0.0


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
	_borda_esq = -LARGURA * 0.5
	_borda_dir = LARGURA * 0.5
	_criar_mundo()
	_criar_interface()
	_criar_nave()
	_criar_barreiras()
	_criar_controles_de_toque()
	_criar_pausa_e_tutorial()
	_montar_missao()
	_atualizar_hud()
	if get_tree().root.has_meta("pular_telas_de_fase"):
		_iniciar_jogo()
	else:
		_mostrar_carta_intro()


# Começa a onda 1 (ou, com o atalho ?chefe=1, direto a nave-mãe).
func _iniciar_jogo() -> void:
	if Progresso.atalho_chefe or get_tree().root.has_meta("ir_para_chefe"):
		Progresso.atalho_chefe = false
		ondas_completadas = ONDAS
		onda_atual = ONDAS
		_criar_barreiras()
		_comecar_chefe()
	else:
		_comecar_onda(1)


func _eh_toque() -> bool:
	return DisplayServer.is_touchscreen_available() or get_tree().root.has_meta("simular_toque")


# ---- mundo 3D: céu, luz, estrelas, planetas, nebulosa, piso da pista ----

func _criar_mundo() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("070414")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.36, 0.62)
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color(0.06, 0.05, 0.14)
	env.fog_density = 0.007
	env.fog_sky_affect = 0.0
	var ambiente := WorldEnvironment.new()
	ambiente.name = "Ambiente"
	ambiente.environment = env
	add_child(ambiente)

	var sol := DirectionalLight3D.new()
	sol.name = "LuzPrincipal"
	sol.light_color = Color(0.78, 0.86, 1.0)
	sol.light_energy = 1.15
	sol.shadow_enabled = false
	sol.rotation_degrees = Vector3(-50.0, 28.0, 0.0)
	add_child(sol)

	var fill := DirectionalLight3D.new()
	fill.name = "LuzPreenchimento"
	fill.light_color = Color(0.55, 0.38, 0.85)
	fill.light_energy = 0.28
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-18.0, -130.0, 0.0)
	add_child(fill)

	_rig_camera = Node3D.new()
	_rig_camera.name = "RigCamera"
	add_child(_rig_camera)
	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.fov = 50.0
	_camera.near = 0.1
	_camera.far = 250.0
	_camera.current = true
	# Atrás e um pouco acima da nave, com inclinação suave: a nave fica
	# visível embaixo e a formação recua na profundidade.
	_camera.position = Vector3(0.0, 5.05, 14.9)
	_rig_camera.add_child(_camera)
	_camera.look_at(Vector3(0.0, 0.55, -0.4))

	_estrelas = Node3D.new()
	_estrelas.name = "Estrelas"
	_estrelas.set_script(load("res://scripts/nave/estrelas.gd"))
	add_child(_estrelas)

	_criar_piso()
	_criar_ceu_pintado()
	# Hand-Painted 2D: planetas e nebulosas agora fazem parte do céu pintado.
	# _criar_planetas()
	# _criar_nebulosas()


# Céu espacial pintado à mão (nebulosa, estrelas e planetas de conto de fadas),
# grudado na câmera, bem atrás de tudo.
func _criar_ceu_pintado() -> void:
	var tex: Texture2D = load("res://assets/cenarios/handpainted/nave_ceu.png")
	if tex == null:
		return
	var dist := 200.0
	var alt := 2.0 * dist * tan(deg_to_rad(_camera.fov / 2.0)) * 1.15
	var larg := alt * float(tex.get_width()) / float(tex.get_height())
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.albedo_color = Color(0.92, 0.92, 1.0)
	mat.disable_fog = true
	var q := QuadMesh.new()
	q.size = Vector2(larg, alt)
	q.material = mat
	var mi := MeshInstance3D.new()
	mi.name = "CeuPintado"
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0.0, 0.0, -dist)
	_camera.add_child(mi)


func _criar_piso() -> void:
	# Piso em grade, um pouco abaixo da ação, para a profundidade aparecer.
	var piso := MeshInstance3D.new()
	piso.name = "Piso"
	var plano := PlaneMesh.new()
	plano.size = Vector2(36.0, 32.0)
	piso.mesh = plano
	piso.position = Vector3(0.0, 0.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = _tex_grade()
	mat.albedo_color = Color(1, 1, 1, 0.38)   # grade mais suave sobre o céu pintado
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_scale = Vector3(18.0, 16.0, 1.0)
	piso.material_override = mat
	piso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piso)
	# trilhos laterais (guias visuais da pista)
	var trilha_mat := _mat(Color("2A1848"), Color("5C3A9A"), 0.25)
	for sinal in [-1.0, 1.0]:
		_caixa(Vector3(0.18, 0.12, 22.0), trilha_mat, Vector3(sinal * (LARGURA * 0.5 + 0.4), 0.08, 0.0), self)


func _tex_grade() -> ImageTexture:
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.06, 0.05, 0.14, 0.72))
	var linha := Color(0.30, 0.85, 0.92, 0.55)
	var borda := Color(0.18, 0.45, 0.55, 0.4)
	for i in n:
		img.set_pixel(i, 0, linha)
		img.set_pixel(0, i, linha)
		img.set_pixel(i, 1, borda)
		img.set_pixel(1, i, borda)
	return ImageTexture.create_from_image(img)


func _criar_planetas() -> void:
	var dados := [
		{"pos": Vector3(-22.0, 10.0, -38.0), "raio": 6.5, "cor1": Color("C45A3A"), "cor2": Color("6A2030"), "anel": true, "spin": 0.04},
		{"pos": Vector3(28.0, 7.0, -52.0), "raio": 4.2, "cor1": Color("4A7AC8"), "cor2": Color("1A3058"), "anel": false, "spin": -0.025},
		{"pos": Vector3(8.0, 14.0, -70.0), "raio": 2.4, "cor1": Color("C8B878"), "cor2": Color("6A5040"), "anel": false, "spin": 0.06},
	]
	for d in dados:
		var p := Node3D.new()
		p.position = d["pos"]
		var esfera := SphereMesh.new()
		esfera.radius = d["raio"]
		esfera.height = d["raio"] * 2.0
		esfera.radial_segments = 16
		esfera.rings = 10
		var mi := MeshInstance3D.new()
		mi.mesh = esfera
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = _tex_planeta(d["cor1"], d["cor2"])
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.roughness = 0.7
		mat.metallic = 0.05
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(mi)
		if d["anel"]:
			var anel := TorusMesh.new()
			anel.inner_radius = d["raio"] * 1.15
			anel.outer_radius = d["raio"] * 1.85
			anel.rings = 24
			anel.ring_segments = 8
			var ma := MeshInstance3D.new()
			ma.mesh = anel
			ma.rotation_degrees = Vector3(72.0, 18.0, 0.0)
			var mat_anel := _mat(Color("E8C878CC"), Color("E8C878"), 0.15)
			mat_anel.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ma.material_override = mat_anel
			ma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			p.add_child(ma)
		add_child(p)
		p.set_meta("spin", d["spin"])
		_planetas.append(p)


func _tex_planeta(cor1: Color, cor2: Color) -> ImageTexture:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cor1.r * 900 + cor1.g * 80 + cor2.b * 40)
	for y in n:
		for x in n:
			var nx := (float(x) / n) * 2.0 - 1.0
			var ny := (float(y) / n) * 2.0 - 1.0
			var mancha := sin(nx * 6.3 + ny * 3.1) * 0.5 + 0.5
			mancha += rng.randf() * 0.25
			var t := clampf(mancha * 0.65 + (ny * 0.25 + 0.5) * 0.35, 0.0, 1.0)
			var c := cor1.lerp(cor2, t)
			# sombreamento simples (luz vinda da esquerda/cima)
			var luz := clampf(0.55 + (-nx * 0.25 - ny * 0.2), 0.25, 1.15)
			c = Color(c.r * luz, c.g * luz, c.b * luz, 1.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _criar_nebulosas() -> void:
	var lugares := [
		{"pos": Vector3(-30.0, 8.0, -48.0), "tam": Vector2(42.0, 22.0), "cor": Color(0.55, 0.2, 0.7, 0.35)},
		{"pos": Vector3(24.0, 12.0, -60.0), "tam": Vector2(36.0, 18.0), "cor": Color(0.15, 0.35, 0.7, 0.3)},
		{"pos": Vector3(0.0, 16.0, -80.0), "tam": Vector2(50.0, 24.0), "cor": Color(0.35, 0.12, 0.4, 0.22)},
	]
	for d in lugares:
		var q := QuadMesh.new()
		q.size = d["tam"]
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.position = d["pos"]
		mi.rotation_degrees = Vector3(-8.0, 12.0, 0.0)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_texture = _tex_nebulosa(d["cor"])
		mat.albedo_color = Color(1, 1, 1, 1)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _tex_nebulosa(cor: Color) -> ImageTexture:
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var cx := (n - 1) * 0.5
	var cy := (n - 1) * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cor.r * 200 + cor.g * 80 + cor.b * 40 + cor.a * 100)
	for y in n:
		for x in n:
			var dx := (float(x) - cx) / cx
			var dy := (float(y) - cy) / cy
			var r := sqrt(dx * dx + dy * dy * 1.4)
			var nuvem := 0.0
			nuvem += maxf(0.0, 1.0 - r) * 0.7
			nuvem += sin((x * 0.18) + (y * 0.11)) * 0.15
			nuvem += rng.randf() * 0.12
			nuvem = clampf(nuvem, 0.0, 1.0)
			nuvem *= nuvem
			var a: float = cor.a * nuvem
			img.set_pixel(x, y, Color(cor.r, cor.g, cor.b, a))
	return ImageTexture.create_from_image(img)


func _mat(albedo: Color, emissao: Color = Color(0, 0, 0, 1), energia: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = 0.55
	m.metallic = 0.18
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if energia > 0.0:
		m.emission_enabled = true
		m.emission = emissao
		m.emission_energy_multiplier = energia
	return m


func _caixa(tam: Vector3, mat: Material, pos: Vector3, pai: Node, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = tam
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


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
	_iniciar_jogo()


func _unhandled_input(evento: InputEvent) -> void:
	if _em_intro and evento.is_pressed() and not evento.is_echo():
		if evento.is_action_pressed("ui_accept") or evento.is_action_pressed("ui_cancel") \
				or (evento is InputEventKey and evento.keycode == KEY_SPACE):
			get_viewport().set_input_as_handled()
			_fechar_carta_intro()


# ---- a nave da Lex (modelo 3D com ela no cockpit) ----

func _criar_nave() -> void:
	nave = Area3D.new()
	nave.name = "Nave"
	nave.collision_layer = 1
	nave.collision_mask = 8          # tiros dos bugs (camada 4 = bit 8)
	nave.monitoring = true
	nave.monitorable = true
	var visual := Node3D.new()
	visual.name = "Visual"
	nave.add_child(visual)

	# Casco esculpido (low-poly gerado em gerar_modelo_nave.py), não mais caixas empilhadas.
	var casco := MeshInstance3D.new()
	casco.name = "Casco"
	casco.mesh = load("res://assets/modelos/nave/nave_lex.obj")
	casco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aplicar_materiais_nave(casco)
	visual.add_child(casco)

	# Assento + Lex sentada no poço do cockpit, de costas para a câmera,
	# coberta em parte pela bolha de vidro (não é mais um sprite flutuando).
	var lex := Sprite3D.new()
	lex.name = "Lex"
	lex.texture = load("res://assets/sprites/nave/lex_piloto.png")
	# mesma densidade do costas.png (108 px de largura); só o busto aparece
	# acima do encosto. pixel_size escolhido para a cabeça caber sob a capota
	# (~0,22 m) e o tronco encostar no assento.
	lex.pixel_size = 0.0025
	lex.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	lex.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	lex.shaded = false
	lex.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	lex.position = LEX_LOCAL
	lex.rotation_degrees = Vector3(-12.0, 0.0, 0.0)
	lex.offset = Vector2(0, 0)
	lex.centered = true
	lex.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(lex)

	var capota := MeshInstance3D.new()
	capota.name = "Capota"
	capota.mesh = load("res://assets/modelos/nave/nave_capota.obj")
	capota.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var vidro := _mat(Color(0.55, 0.88, 1.0, 0.28), Color(0.35, 0.75, 1.0), 0.35)
	vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	vidro.metallic = 0.15
	vidro.roughness = 0.08
	vidro.cull_mode = BaseMaterial3D.CULL_DISABLED
	capota.material_override = vidro
	visual.add_child(capota)

	# Chamas dos motores (cone + clarão) — leves na Web.
	var tex_chama: Texture2D = load("res://assets/modelos/nave/chama_motor.png")
	var mat_chama := StandardMaterial3D.new()
	mat_chama.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_chama.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_chama.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat_chama.albedo_texture = tex_chama
	mat_chama.albedo_color = Color(1, 1, 1, 1)
	mat_chama.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_chama.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	for i in MOTORES_LOCAL.size():
		var pos_m: Vector3 = MOTORES_LOCAL[i]
		var raiz := Node3D.new()
		raiz.name = "Chama"
		raiz.position = pos_m
		visual.add_child(raiz)
		# cone de chama apontando para trás (+Z) + um clarão de frente para a câmera
		var mat_cone := mat_chama.duplicate()
		mat_cone.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		var cone := CylinderMesh.new()
		cone.top_radius = 0.015
		cone.bottom_radius = 0.085
		cone.height = 0.58
		cone.radial_segments = 10
		cone.rings = 1
		var chama_mi := MeshInstance3D.new()
		chama_mi.mesh = cone
		chama_mi.material_override = mat_cone
		chama_mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		chama_mi.position = Vector3(0, 0, 0.30)
		chama_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(chama_mi)
		var mat_clar := mat_chama.duplicate()
		mat_clar.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		var clar := QuadMesh.new()
		clar.size = Vector2(0.20, 0.20)
		var clar_mi := MeshInstance3D.new()
		clar_mi.mesh = clar
		clar_mi.material_override = mat_clar
		clar_mi.position = Vector3(0, 0, 0.06)
		clar_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(clar_mi)
		# núcleo recuado para dentro do bocal
		var nucleo := MeshInstance3D.new()
		var bola := SphereMesh.new()
		bola.radius = 0.048
		bola.height = 0.09
		bola.radial_segments = 10
		bola.rings = 6
		nucleo.mesh = bola
		nucleo.material_override = _mat(Color("FF9A40"), Color("FFE0A0"), 4.5)
		nucleo.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		nucleo.position = Vector3(0, 0, -0.04)
		nucleo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(nucleo)
		_motores.append(nucleo)
		_chamas.append(raiz)

	var luz_motor := OmniLight3D.new()
	luz_motor.name = "LuzMotor"
	luz_motor.light_color = Color(1.0, 0.55, 0.25)
	luz_motor.light_energy = 1.8
	luz_motor.omni_range = 5.0
	luz_motor.position = Vector3(0, 0.25, 1.05)
	nave.add_child(luz_motor)

	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(2.5, 0.85, 2.5)
	col.shape = forma
	col.position = Vector3(0, 0.28, 0)
	nave.add_child(col)

	nave.position = Vector3(0.0, 0.35, Z_NAVE)
	nave.area_entered.connect(_nave_atingida)
	add_child(nave)


func _aplicar_materiais_nave(mi: MeshInstance3D) -> void:
	var mesh := mi.mesh
	if mesh == null:
		return
	var tex: Texture2D = load("res://assets/modelos/nave/nave_casco.png")
	for i in mesh.get_surface_count():
		var nome: String = String(mesh.surface_get_name(i)).to_lower()
		var mat := StandardMaterial3D.new()
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		if "casco" in nome:
			mat.albedo_color = Color(1, 1, 1)
			mat.albedo_texture = tex
			mat.metallic = 0.28
			mat.roughness = 0.42
		elif "escuro" in nome:
			mat.albedo_color = Color("24152E")
			mat.metallic = 0.35
			mat.roughness = 0.50
		elif "dourado" in nome or "arocockpit" in nome:
			mat.albedo_color = Color("E8B84A")
			mat.metallic = 0.72
			mat.roughness = 0.26
			mat.emission_enabled = true
			mat.emission = Color("E8B84A")
			mat.emission_energy_multiplier = 0.18
		elif "ciano" in nome:
			mat.albedo_color = Color("6AD8FF")
			mat.metallic = 0.25
			mat.roughness = 0.22
			mat.emission_enabled = true
			mat.emission = Color("7AE0FF")
			mat.emission_energy_multiplier = 2.2
		elif "glow" in nome or "motorglow" in nome:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color("FFB060")
			mat.emission_enabled = true
			mat.emission = Color("FFC070")
			mat.emission_energy_multiplier = 4.0
		elif "assento" in nome:
			mat.albedo_color = Color("4A1E62")
			mat.roughness = 0.55
			mat.metallic = 0.12
		elif "aro" in nome or "motoraro" in nome:
			mat.albedo_color = Color("1E1828")
			mat.metallic = 0.55
			mat.roughness = 0.35
		else:
			mat.albedo_color = Color("6A3A8C")
			mat.metallic = 0.3
			mat.roughness = 0.45
			if tex:
				mat.albedo_texture = tex
		mi.set_surface_override_material(i, mat)


func _criar_barreiras() -> void:
	for b in _barreiras:
		if is_instance_valid(b):
			b.queue_free()
	_barreiras.clear()
	var xs := [-0.6, -0.2, 0.2, 0.6]
	for i in xs.size():
		var cx: float = xs[i] * LARGURA * 0.5
		var b := _montar_barreira(Vector3(cx, 0.0, Z_BARREIRA), i % 2 == 0)
		_barreiras.append(b)
		add_child(b)


func _montar_barreira(centro: Vector3, abre: bool) -> Node3D:
	# Grade 10 x 6 de cubos, no formato de { ou }.
	var raiz := Node3D.new()
	raiz.name = "Barreira"
	raiz.position = centro
	var cel := 0.26
	var cols := 10
	var lins := 6
	var ox := -cols * cel * 0.5
	var oy := 0.08
	var tex: Texture2D = load(PASTA + "bloco_barreira.png")
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.albedo_color = Color("C8A0E8")
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.55
	mat.metallic = 0.08
	for ly in lins:
		for lx in cols:
			var lado_aberto := (lx < 3) if abre else (lx > 6)
			var canto_externo := (lx == 0 or lx == cols - 1) and ly == 0
			var boca := ly >= 4 and lx >= 3 and lx <= 6
			if canto_externo or boca:
				continue
			if ly == 0 and lado_aberto and (lx == 1 or lx == cols - 2):
				continue
			var celula := Area3D.new()
			celula.collision_layer = 16      # camada 5
			celula.collision_mask = 0
			celula.monitoring = false
			celula.monitorable = true
			celula.position = Vector3(ox + lx * cel + cel * 0.5, oy + ly * cel + cel * 0.5, 0.0)
			var mi := MeshInstance3D.new()
			var cubo := BoxMesh.new()
			cubo.size = Vector3(cel - 0.03, cel - 0.03, cel * 0.9)
			mi.mesh = cubo
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			celula.add_child(mi)
			var c := CollisionShape3D.new()
			var f := BoxShape3D.new()
			f.size = Vector3(cel - 0.02, cel - 0.02, cel * 0.9)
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
	var origem_z := Z_INV_FRENTE
	var largura := (COLUNAS - 1) * ESP_X
	var origem_x := -largura * 0.5
	var tex_bug: Texture2D = load("res://assets/sprites/inimigos/bug.png")
	for linha in LINHAS:
		for col in COLUNAS:
			var a := Area3D.new()
			a.name = "Invasor_%d_%d" % [linha, col]
			a.collision_layer = 4        # camada 3
			a.collision_mask = 0
			a.monitoring = false
			a.monitorable = true
			# corpinho 3D um pouco mais de joaninha (abdomen + cabeçinha)
			var corpo := MeshInstance3D.new()
			var bola := SphereMesh.new()
			bola.radius = 0.32
			bola.height = 0.46
			bola.radial_segments = 10
			bola.rings = 6
			corpo.mesh = bola
			corpo.scale = Vector3(1.0, 0.72, 1.15)
			var mat_corpo := _mat(Color("6A1830"))
			mat_corpo.metallic = 0.08
			corpo.material_override = mat_corpo
			corpo.position = Vector3(0, 0.34, 0.02)
			corpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			a.add_child(corpo)
			var cabeca := MeshInstance3D.new()
			var cab := SphereMesh.new()
			cab.radius = 0.16
			cab.height = 0.22
			cab.radial_segments = 8
			cab.rings = 5
			cabeca.mesh = cab
			cabeca.material_override = mat_corpo
			cabeca.position = Vector3(0, 0.36, -0.28)
			cabeca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			a.add_child(cabeca)
			var spr := Sprite3D.new()
			spr.name = "Sprite"
			spr.texture = tex_bug
			spr.hframes = 4
			spr.frame = (linha + col) % 4
			spr.pixel_size = 0.022
			spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			spr.shaded = false
			spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			spr.position = Vector3(0, 0.55, 0)
			spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			a.add_child(spr)
			var colis := CollisionShape3D.new()
			var forma := SphereShape3D.new()
			forma.radius = 0.48
			colis.shape = forma
			colis.position = Vector3(0, 0.45, 0)
			a.add_child(colis)
			var rotulo := Label3D.new()
			rotulo.text = "[%d][%d]" % [linha, col]
			rotulo.font = load(FONTE)
			rotulo.font_size = 28
			rotulo.outline_size = 8
			rotulo.pixel_size = 0.012
			rotulo.modulate = Color("FFC83C")
			rotulo.outline_modulate = Color(0.12, 0.06, 0.0)
			rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			rotulo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			rotulo.position = Vector3(0, 0.08, 0.15)
			rotulo.no_depth_test = true
			a.add_child(rotulo)
			# linha 0 é a mais longe (z menor); linha 4 é a da frente
			var z_linha: float = origem_z - float(LINHAS - 1 - linha) * ESP_Z
			a.position = Vector3(origem_x + col * ESP_X, 0.0, z_linha)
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
	# planetas giram devagar (vida no fundo)
	for p in _planetas:
		if is_instance_valid(p):
			p.rotate_y(float(p.get_meta("spin")) * delta)
	_tempo_nave += delta
	if is_instance_valid(nave):
		var visual: Node3D = nave.get_node_or_null("Visual")
		if visual:
			# recuo do tiro + levitação suave
			var z_recuo := 0.0
			if _relogio_recuo > 0.0:
				_relogio_recuo -= delta
				z_recuo = 0.14
			else:
				z_recuo = 0.0
			visual.position.z = move_toward(visual.position.z, z_recuo, delta * 2.4)
			visual.position.y = 0.035 * sin(_tempo_nave * 2.3)
			# inclinação (bank) ao ir para os lados
			var roll: float = lerpf(visual.rotation.z, _inclinacao_alvo, 1.0 - exp(-7.0 * delta))
			visual.rotation.z = roll
			if _invulneravel > 0.0:
				visual.visible = fmod(_invulneravel * 10.0, 2.0) < 1.0
			else:
				visual.visible = true
		# pulso dos motores e das chamas
		var pulso := 1.0 + 0.18 * sin(_tempo_nave * 14.0)
		if _relogio_recuo > 0.0:
			pulso = 1.55
		for m in _motores:
			if is_instance_valid(m):
				m.scale = Vector3.ONE * pulso
		for c in _chamas:
			if is_instance_valid(c):
				var fz := 0.85 + 0.30 * pulso
				c.scale = Vector3(0.85 + 0.15 * pulso, 0.85 + 0.15 * pulso, fz)
		# a câmera acompanha um pouco o X da nave, só para a profundidade aparecer
		if is_instance_valid(_rig_camera):
			var alvo := nave.position.x * 0.18
			_rig_camera.position.x = lerpf(_rig_camera.position.x, alvo, 1.0 - exp(-3.0 * delta))


func _physics_process(delta: float) -> void:
	if _em_intro:
		return
	# Timers de troca de onda / vitória / fim de jogo (sem await em sinal).
	if _espera_onda > 0.0:
		_espera_onda -= delta
		if _espera_onda <= 0.0 and not _terminou and not _morreu:
			_comecar_onda(onda_atual + 1)
		return
	if _espera_chefe > 0.0:
		_espera_chefe -= delta
		if _espera_chefe <= 0.0 and not _terminou and not _morreu:
			_comecar_chefe()
		return
	if _espera_saida > 0.0:
		_espera_saida -= delta
		if _espera_saida <= 0.0:
			if _terminou:
				# Mapa da Jornada: mostra a Lex andando da Nave até o Castelo.
				if ProgressoJornada.ir_para_mapa_depois_de(get_tree(), id_da_fase()):
					return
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
	if chefe_ativo:
		_processar_chefe(delta)
	else:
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
	if _arrasto_x > -1000.0:
		var alvo := _arrasto_x
		var dx := alvo - nave.position.x
		if absf(dx) > 0.12:
			dir = signf(dx)
		else:
			nave.position.x = alvo
			dir = 0.0
	nave.position.x += dir * VELOCIDADE_NAVE * delta
	nave.position.x = clampf(nave.position.x, _borda_esq + 1.1, _borda_dir - 1.1)
	nave.position.y = 0.35
	nave.position.z = Z_NAVE
	_inclinacao_alvo = -dir * deg_to_rad(20.0)


func _atirar() -> void:
	if _em_intro or _terminou or _morreu:
		return
	if is_instance_valid(_tiro_jogador):
		return   # um tiro por vez, estilo Space Invaders
	if not is_instance_valid(nave):
		return
	_tiro_jogador = _criar_tiro(true, nave.position + CANHAO_LOCAL)
	_relogio_recuo = 0.12


func _criar_tiro(da_jogadora: bool, onde: Vector3) -> Area3D:
	var a := Area3D.new()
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
	var mesh := CapsuleMesh.new()
	if da_jogadora:
		mesh.radius = 0.10
		mesh.height = 0.70
	else:
		mesh.radius = 0.08
		mesh.height = 0.45
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.rotation_degrees = Vector3(90, 0, 0)
	var cor := Color("7AF0E0") if da_jogadora else Color("FF6A9A")
	var mat := _mat(cor, cor, 4.0)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.add_child(mi)
	var col := CollisionShape3D.new()
	var forma := CapsuleShape3D.new()
	forma.radius = mesh.radius
	forma.height = mesh.height
	col.shape = forma
	col.rotation_degrees = Vector3(90, 0, 0)
	a.add_child(col)
	a.position = onde
	a.set_meta("da_jogadora", da_jogadora)
	a.area_entered.connect(func(alvo: Area3D) -> void: _tiro_acertou(alvo, a))
	add_child(a)
	return a


func _mover_tiros(delta: float) -> void:
	if is_instance_valid(_tiro_jogador):
		_tiro_jogador.position.z -= VELOCIDADE_TIRO * delta
		if _tiro_jogador.position.z < -14.0:
			_tiro_jogador.queue_free()
			_tiro_jogador = null
		else:
			_verificar_tiro(_tiro_jogador)
	var vivos: Array[Area3D] = []
	for t in _tiros_bugs:
		if not is_instance_valid(t):
			continue
		t.position.z += VELOCIDADE_TIRO_BUG * delta
		if t.position.z > Z_NAVE + 3.0:
			t.queue_free()
		else:
			_verificar_tiro(t)
			if is_instance_valid(t):
				vivos.append(t)
	_tiros_bugs = vivos


# Além do sinal area_entered, conferimos as áreas por baixo: em alguns
# casos (mover o Area3D na mão, --headless) o sinal pode falhar.
func _verificar_tiro(tiro: Area3D) -> void:
	if not is_instance_valid(tiro):
		return
	for area in tiro.get_overlapping_areas():
		_tiro_acertou(area, tiro)
		if not is_instance_valid(tiro):
			return


func _tiro_acertou(alvo: Area3D, tiro: Area3D) -> void:
	if not is_instance_valid(tiro) or not is_instance_valid(alvo):
		return
	var da_jogadora: bool = bool(tiro.get_meta("da_jogadora", false))
	# barreira: o cubo some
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
	if da_jogadora and alvo.name.begins_with("ChefeSeg"):
		_acertar_segmento(alvo)
		_sumir_tiro(tiro)
		return
	if da_jogadora and alvo.name == "UfoBonus":
		_matar_ufo()
		_sumir_tiro(tiro)
		return
	# tiro do bug na nave: quem cuida é o sinal area_entered da própria nave


func _sumir_tiro(tiro: Area3D) -> void:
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
	var max_z := -1e9
	for inv in _invasores:
		if not is_instance_valid(inv):
			continue
		min_x = minf(min_x, inv.position.x)
		max_x = maxf(max_x, inv.position.x)
		max_z = maxf(max_z, inv.position.z)
		# anima as "patinhas" (mesmos 4 quadros do bug da arena)
		var spr: Sprite3D = inv.get_node("Sprite")
		spr.frame = (spr.frame + 1) % 4
	var vai_avancar := false
	if _formacao_dir > 0.0 and max_x + PASSO_X > _borda_dir - 0.6:
		vai_avancar = true
	elif _formacao_dir < 0.0 and min_x - PASSO_X < _borda_esq + 0.6:
		vai_avancar = true
	if vai_avancar:
		_formacao_dir *= -1.0
		for inv in _invasores:
			if is_instance_valid(inv):
				inv.position.z += PASSO_Z
		# chegaram na altura da nave? derrota
		max_z += PASSO_Z
		if max_z >= Z_NAVE - 1.3:
			_derrota("Os bugs chegaram na nave!")
		return
	for inv in _invasores:
		if is_instance_valid(inv):
			inv.position.x += PASSO_X * _formacao_dir


func _frente_da_coluna(col: int) -> Area3D:
	# O de maior linha (mais perto da nave) daquela coluna: é quem atira.
	var melhor: Area3D = null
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
	var t := _criar_tiro(false, inv.position + Vector3(0, 0.4, 0.45))
	_tiros_bugs.append(t)


func _aparecer_ufo() -> void:
	var da_esquerda := _sorteio.randf() < 0.5
	_ufo = Area3D.new()
	_ufo.name = "UfoBonus"
	_ufo.collision_layer = 4
	_ufo.collision_mask = 0
	_ufo.monitoring = false
	_ufo.monitorable = true
	# disco 3D (achatado) com emissão
	var disco := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.7
	esfera.height = 0.35
	esfera.radial_segments = 16
	esfera.rings = 8
	disco.mesh = esfera
	disco.material_override = _mat(Color("C060A0"), Color("FF80D0"), 1.1)
	disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ufo.add_child(disco)
	var cúpula := MeshInstance3D.new()
	var cup := SphereMesh.new()
	cup.radius = 0.32
	cup.height = 0.36
	cúpula.mesh = cup
	cúpula.position = Vector3(0, 0.16, 0)
	cúpula.material_override = _mat(Color(0.55, 0.9, 1.0, 0.55), Color(0.6, 0.95, 1.0), 0.8)
	cúpula.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cúpula.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ufo.add_child(cúpula)
	var col := CollisionShape3D.new()
	var forma := SphereShape3D.new()
	forma.radius = 0.7
	col.shape = forma
	_ufo.add_child(col)
	var rotulo := Label3D.new()
	rotulo.text = "BÔNUS"
	rotulo.font = load(FONTE)
	rotulo.font_size = 32
	rotulo.outline_size = 8
	rotulo.pixel_size = 0.014
	rotulo.modulate = Color("FFA0D0")
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	rotulo.position = Vector3(0, 0.7, 0)
	rotulo.no_depth_test = true
	_ufo.add_child(rotulo)
	var z_ufo := Z_INV_FRENTE - float(LINHAS) * ESP_Z - 0.8
	_ufo.position = Vector3(-12.0 if da_esquerda else 12.0, 2.2, z_ufo)
	_ufo.set_meta("dir", 1.0 if da_esquerda else -1.0)
	add_child(_ufo)
	_ufo_timer = 999.0   # só reagenda quando ele sair / morrer


func _mover_ufo(delta: float) -> void:
	if not is_instance_valid(_ufo):
		return
	var dir: float = float(_ufo.get_meta("dir"))
	_ufo.position.x += dir * VELOCIDADE_UFO * delta
	_ufo.rotate_y(delta * 1.6)
	if _ufo.position.x < -13.0 or _ufo.position.x > 13.0:
		_ufo.queue_free()
		_ufo = null
		_ufo_timer = 10.0 + _sorteio.randf() * 8.0


func _matar_invasor(inv: Area3D) -> void:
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
	_texto_flutuante("+%d" % pts, onde + Vector3(0, 0.35, 0), Color("FFC83C"))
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
	acertou_bonus = true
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
		# As 3 ondas acabaram: agora vem o CHEFE (nave-mãe).
		_mostrar_aviso("Matriz zerada!  Algo grande se aproxima...", 1.8)
		_espera_chefe = 1.8
	else:
		_mostrar_aviso("Matriz zerada!  +%d pts" % PONTOS_ONDA, 1.6)
		_espera_onda = 1.4


func _vitoria() -> void:
	if _terminou or _morreu:
		return
	_terminou = true
	_mostrar_aviso("Nave concluída!\nArrays zerados — seguimos para a Fase dos Ares!", 3.0)
	if hud and hud.has_method("mostrar_banner"):
		hud.mostrar_banner("MISSÃO COMPLETA!", Color("ffe08a"), 2.0)
	_espera_saida = 2.2


func _nave_atingida(area: Area3D) -> void:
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
		_rotulo_onda.text = "Onda %d/%d" % [onda_atual, ONDAS] if not chefe_ativo else "CHEFE"
	_atualizar_missao()


func _mostrar_aviso(texto: String, segundos: float) -> void:
	_aviso.text = texto
	_aviso.modulate.a = 1.0
	var t := _aviso.create_tween()
	t.tween_interval(segundos)
	t.tween_property(_aviso, "modulate:a", 0.0, 0.4)


func _texto_flutuante(texto: String, onde: Vector3, cor: Color) -> void:
	var r := Label3D.new()
	r.text = texto
	r.font = load(FONTE)
	r.font_size = 28
	r.outline_size = 8
	r.pixel_size = 0.014
	r.modulate = cor
	r.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	r.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	r.no_depth_test = true
	r.position = onde + Vector3(0, 0.6, 0)
	add_child(r)
	var tw := r.create_tween().set_parallel()
	tw.tween_property(r, "position:y", r.position.y + 0.9, 0.7)
	tw.tween_property(r, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tw.chain().tween_callback(r.queue_free)


# Arrastar o dedo (ou o mouse, no teste de toque) move a nave no eixo X.
# O toque na tela vira um ponto no plano da pista (y = 0,35 m).
# Ignora a área dos botões (setas à esquerda, Atirar à direita).
func _input(evento: InputEvent) -> void:
	if _em_intro or _terminou or _morreu:
		return
	if not (evento is InputEventScreenTouch or evento is InputEventScreenDrag \
			or (evento is InputEventMouseButton and _eh_toque()) \
			or (evento is InputEventMouseMotion and _eh_toque() and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))):
		if evento is InputEventScreenTouch and not evento.pressed:
			_arrasto_x = -10000.0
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
		_arrasto_x = -10000.0
		return
	_arrasto_x = clampf(_x_da_tela(pos), _borda_esq + 1.1, _borda_dir - 1.1)


func _x_da_tela(pos: Vector2) -> float:
	if not is_instance_valid(_camera):
		return 0.0
	var origem := _camera.project_ray_origin(pos)
	var dir := _camera.project_ray_normal(pos)
	if absf(dir.y) < 0.0001:
		return nave.position.x if is_instance_valid(nave) else 0.0
	var t: float = (0.35 - origem.y) / dir.y
	return (origem + dir * t).x


# ---------- ganchos para o teste automático ----------

func forcar_tiro() -> void:
	_atirar()


func forcar_limpar_onda() -> void:
	# Tira todos os invasores de uma vez (o teste da troca de onda).
	var copia: Array[Area3D] = _invasores.duplicate()
	for inv in copia:
		if is_instance_valid(inv):
			_matar_invasor(inv)


func acertar_nave_de_teste() -> void:
	# Inventa um tiro inimigo bem na frente dela, para o teste de perda de vida.
	if not is_instance_valid(nave):
		return
	var t := _criar_tiro(false, nave.position + Vector3(0, 0.2, -0.4))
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


# ======== MISSÃO (lista de objetivos na HUD) ========

var _missao: Array[Dictionary] = []   # {dados, feito}

func _montar_missao() -> void:
	_missao.clear()
	for obj in DadosMissoes.da_fase(id_da_fase()):
		_missao.append({"dados": obj, "feito": false})
	if hud and hud.has_method("mostrar_missao"):
		hud.mostrar_missao(_itens_missao())


func _progresso_missao(d: Dictionary) -> int:
	match str(d["tipo"]):
		"ondas":
			return ondas_completadas
		"bonus":
			return 1 if acertou_bonus else 0
		"chefe":
			return 1 if chefe_destruido else 0
	return 0


func _itens_missao() -> Array:
	var itens: Array = []
	for m in _missao:
		var d: Dictionary = m["dados"]
		var t := DadosMissoes.texto(d)
		if not m["feito"]:
			if d["tipo"] == "ondas":
				t += " (%d/%d)" % [ondas_completadas, int(d["alvo"])]
			elif d["tipo"] == "chefe":
				t += "  <- AGORA!" if chefe_ativo else "  (depois das ondas)"
		itens.append({"texto": t, "feito": m["feito"], "opcional": d.get("opcional", false)})
	return itens


func _atualizar_missao() -> void:
	if _missao.is_empty() or hud == null or not hud.has_method("atualizar_missao"):
		return
	for m in _missao:
		var d: Dictionary = m["dados"]
		if not m["feito"] and _progresso_missao(d) >= int(d.get("alvo", 1)):
			m["feito"] = true
			if d["tipo"] != "chefe":
				hud.mostrar_banner("Objetivo cumprido!\n" + DadosMissoes.texto(d), Color("7af07a"), 1.4)
	hud.atualizar_missao(_itens_missao())


func missao_feita(id: String) -> bool:
	for m in _missao:
		if m["dados"]["id"] == id:
			return m["feito"]
	return false


# ======== CHEFE: NAVE-MÃE DOS ARRAYS ========
# Um casco grande com 5 segmentos chefe[0..4]. Só o índice pedido leva
# dano. Cada segmento aguenta VIDA_SEGMENTO tiros. Ela anda de um lado para
# o outro e um segmento "acende" (aviso) antes de atirar.

func _comecar_chefe() -> void:
	if chefe_ativo or chefe_destruido:
		return
	chefe_ativo = true
	_limpar_tiros()
	for inv in _invasores:
		if is_instance_valid(inv):
			inv.queue_free()
	_invasores.clear()
	if is_instance_valid(_ufo):
		_ufo.queue_free()
		_ufo = null
	_montar_nave_mae()
	_escolher_alvo()
	_chefe_tiro_timer = 2.2
	if hud:
		hud.mostrar_chefe("Nave-mãe dos Arrays", SEGMENTOS_CHEFE * VIDA_SEGMENTO)
		hud.mostrar_banner("CHEFE: Nave-mãe dos Arrays\nSó o índice pedido leva dano: acerte chefe[i]!", Color("ff7a9a"), 3.0)
	_atualizar_chefe_hud()
	_atualizar_hud()


func _montar_nave_mae() -> void:
	_nave_mae = Node3D.new()
	_nave_mae.name = "NaveMae"
	_nave_mae.position = Vector3(0, 1.1, Z_CHEFE)
	add_child(_nave_mae)
	# casco: disco largo achatado + "ponte" em cima + anel brilhante
	var casco := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 1.0
	esfera.height = 2.0
	esfera.radial_segments = 14
	esfera.rings = 6
	casco.mesh = esfera
	casco.scale = Vector3(6.2, 0.55, 1.6)
	casco.position = Vector3(0, 0.55, -0.9)
	casco.material_override = _mat(Color("3a2a5a"), Color("3a2a5a"), 0.0)
	casco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nave_mae.add_child(casco)
	var ponte := MeshInstance3D.new()
	var cup := SphereMesh.new()
	cup.radius = 1.0
	cup.height = 1.4
	cup.radial_segments = 10
	cup.rings = 5
	ponte.mesh = cup
	ponte.scale = Vector3(1.6, 0.9, 1.0)
	ponte.position = Vector3(0, 1.15, -1.0)
	ponte.material_override = _mat(Color("ff4a8a"), Color("ff4a8a"), 1.4)
	ponte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nave_mae.add_child(ponte)
	var anel := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.95
	toro.outer_radius = 1.05
	toro.rings = 28
	toro.ring_segments = 4
	anel.mesh = toro
	anel.scale = Vector3(6.4, 1.0, 1.7)
	anel.position = Vector3(0, 0.5, -0.9)
	var mat_anel := _mat(Color("7af0e0"), Color("7af0e0"), 2.0)
	mat_anel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	anel.material_override = mat_anel
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nave_mae.add_child(anel)
	var rotulo := Label3D.new()
	rotulo.text = "chefe = [ , , , , ]"
	rotulo.font = load(FONTE)
	rotulo.font_size = 40
	rotulo.outline_size = 10
	rotulo.pixel_size = 0.016
	rotulo.modulate = Color("ff9ab0")
	rotulo.outline_modulate = Color(0.1, 0.05, 0.1)
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.no_depth_test = true
	rotulo.position = Vector3(0, 2.4, -1.0)
	rotulo.name = "RotuloArray"
	_nave_mae.add_child(rotulo)
	# 5 segmentos (casulos) na frente do casco
	_segmentos.clear()
	for i in SEGMENTOS_CHEFE:
		var a := Area3D.new()
		a.name = "ChefeSeg_%d" % i
		a.collision_layer = 4
		a.collision_mask = 0
		a.monitoring = false
		a.monitorable = true
		a.set_meta("indice", i)
		a.set_meta("vida", VIDA_SEGMENTO)
		var pod := MeshInstance3D.new()
		pod.name = "Casulo"
		var cil := CylinderMesh.new()
		cil.top_radius = 0.55
		cil.bottom_radius = 0.75
		cil.height = 0.9
		cil.radial_segments = 8
		cil.rings = 1
		pod.mesh = cil
		pod.rotation_degrees = Vector3(90, 0, 0)
		var mat := _mat(Color("8a5cff"), Color("8a5cff"), 0.9)
		pod.material_override = mat
		pod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		a.add_child(pod)
		a.set_meta("mat", mat)
		var olho := MeshInstance3D.new()
		var bola := SphereMesh.new()
		bola.radius = 0.3
		bola.height = 0.6
		bola.radial_segments = 8
		bola.rings = 4
		olho.mesh = bola
		olho.position = Vector3(0, 0, 0.45)
		var mat_olho := _mat(Color("ffd24a"), Color("ffd24a"), 2.0)
		olho.material_override = mat_olho
		olho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		a.add_child(olho)
		a.set_meta("mat_olho", mat_olho)
		var col := CollisionShape3D.new()
		var forma := SphereShape3D.new()
		forma.radius = 0.8
		col.shape = forma
		a.add_child(col)
		var r := Label3D.new()
		r.name = "Rotulo"
		r.text = "chefe[%d]" % i
		r.font = load(FONTE)
		r.font_size = 34
		r.outline_size = 9
		r.pixel_size = 0.014
		r.modulate = Color("FFC83C")
		r.outline_modulate = Color(0.12, 0.06, 0.0)
		r.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		r.no_depth_test = true
		r.position = Vector3(0, -0.85, 0.3)
		a.add_child(r)
		a.position = Vector3(-4.4 + i * 2.2, 0.0, 0.2)
		_nave_mae.add_child(a)
		_segmentos.append(a)
	# marcador do alvo (anel que pulsa em volta do segmento pedido)
	_marcador_alvo = MeshInstance3D.new()
	var t2 := TorusMesh.new()
	t2.inner_radius = 0.9
	t2.outer_radius = 1.08
	t2.rings = 20
	t2.ring_segments = 4
	_marcador_alvo.mesh = t2
	_marcador_alvo.rotation_degrees = Vector3(90, 0, 0)
	var mm := _mat(Color("4dff7a"), Color("4dff7a"), 2.5)
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marcador_alvo.material_override = mm
	_marcador_alvo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nave_mae.add_child(_marcador_alvo)
	_atualizar_rotulo_array()


func segmentos_vivos() -> Array[Area3D]:
	var vivos: Array[Area3D] = []
	for s in _segmentos:
		if is_instance_valid(s) and int(s.get_meta("vida")) > 0:
			vivos.append(s)
	return vivos


func vida_do_chefe() -> int:
	var total := 0
	for s in segmentos_vivos():
		total += int(s.get_meta("vida"))
	return total


func _segmento(i: int) -> Area3D:
	for s in _segmentos:
		if is_instance_valid(s) and int(s.get_meta("indice")) == i:
			return s
	return null


func _escolher_alvo() -> void:
	var vivos := segmentos_vivos()
	if vivos.is_empty():
		return
	var antes := indice_alvo
	var escolhido: Area3D = vivos[_sorteio.randi_range(0, vivos.size() - 1)]
	if vivos.size() > 1 and int(escolhido.get_meta("indice")) == antes and _segmento(antes) != null and int(_segmento(antes).get_meta("vida")) > 0:
		escolhido = vivos[(vivos.find(escolhido) + 1) % vivos.size()]
	indice_alvo = int(escolhido.get_meta("indice"))
	for s in _segmentos:
		if not is_instance_valid(s):
			continue
		var r: Label3D = s.get_node("Rotulo")
		r.modulate = Color("4dff7a") if int(s.get_meta("indice")) == indice_alvo else Color("FFC83C")
	_mostrar_aviso("Destrua chefe[%d]!" % indice_alvo, 1.6)
	_atualizar_chefe_hud()


# Público para o teste: acertar um segmento pelo índice.
func acertar_segmento_de_teste(i: int) -> void:
	var s := _segmento(i)
	if s:
		_acertar_segmento(s)


func _acertar_segmento(seg: Area3D) -> void:
	if not chefe_ativo or not is_instance_valid(seg) or int(seg.get_meta("vida")) <= 0:
		return
	var i := int(seg.get_meta("indice"))
	var onde := seg.global_position
	var mat: StandardMaterial3D = seg.get_meta("mat")
	if i != indice_alvo:
		_texto_flutuante("Índice errado! chefe[%d]" % i, onde, Color("FF6A6A"))
		_mostrar_aviso("Índice errado!  O alvo é chefe[%d]" % indice_alvo, 1.2)
		if hud and hud.has_method("mostrar_banner"):
			hud.mostrar_banner("ÍNDICE ERRADO!", Color("ff3a4a"), 0.8)
		mat.albedo_color = Color("ff3a4a")
		mat.emission = Color("ff3a4a")
		var tw := create_tween()
		tw.tween_interval(0.25)
		tw.tween_callback(_cor_normal_segmento.bind(mat))
		return
	var vida := int(seg.get_meta("vida")) - 1
	seg.set_meta("vida", vida)
	mat.albedo_color = Color(3, 3, 3)
	var tw2 := create_tween()
	tw2.tween_property(mat, "albedo_color", Color("8a5cff"), 0.15)
	_texto_flutuante("chefe[%d].vida = %d" % [i, vida], onde, Color("7AF0E0"))
	pontos += 20
	if vida <= 0:
		_destruir_segmento(seg)
	_atualizar_chefe_hud()
	_atualizar_hud()


func _cor_normal_segmento(mat: StandardMaterial3D) -> void:
	mat.albedo_color = Color("8a5cff")
	mat.emission = Color("8a5cff")


func _destruir_segmento(seg: Area3D) -> void:
	var i := int(seg.get_meta("indice"))
	_texto_flutuante("chefe[%d] = null" % i, seg.global_position + Vector3(0, 0.6, 0), Color("ffd24a"))
	pontos += 100
	Progresso.ganhar_xp(3)
	seg.collision_layer = 0
	seg.visible = false
	_atualizar_rotulo_array()
	if segmentos_vivos().is_empty():
		_chefe_destruido()
	else:
		_escolher_alvo()


func _atualizar_rotulo_array() -> void:
	if not is_instance_valid(_nave_mae):
		return
	var partes: Array[String] = []
	for s in _segmentos:
		partes.append("seg" if is_instance_valid(s) and int(s.get_meta("vida")) > 0 else "null")
	var r: Label3D = _nave_mae.get_node_or_null("RotuloArray")
	if r:
		r.text = "chefe = [" + ", ".join(partes) + "]"


func _chefe_destruido() -> void:
	chefe_ativo = false
	chefe_destruido = true
	if hud:
		hud.esconder_chefe()
	if is_instance_valid(_nave_mae):
		var onde := _nave_mae.global_position
		_texto_flutuante("NAVE-MÃE DERROTADA!", onde + Vector3(0, 1.4, 0), Color("ffe08a"))
		var tw := create_tween()
		tw.tween_property(_nave_mae, "scale", Vector3(1.3, 0.1, 1.3), 0.5)
		tw.tween_callback(_nave_mae.queue_free)
	pontos += 300
	Progresso.ganhar_xp(8)
	_limpar_tiros()
	_atualizar_hud()
	_vitoria()


func forcar_destruir_chefe() -> void:
	for s in segmentos_vivos():
		indice_alvo = int(s.get_meta("indice"))
		while is_instance_valid(s) and int(s.get_meta("vida")) > 0:
			_acertar_segmento(s)


func _atualizar_chefe_hud() -> void:
	if hud == null or not hud.has_method("atualizar_chefe") or not chefe_ativo:
		return
	hud.atualizar_chefe(vida_do_chefe(), SEGMENTOS_CHEFE * VIDA_SEGMENTO,
		"Destrua chefe[%d]!  (só esse índice leva dano)" % indice_alvo,
		"chefe[%d].vida--;   // restam %d segmentos" % [indice_alvo, segmentos_vivos().size()], true)


func _processar_chefe(delta: float) -> void:
	if not is_instance_valid(_nave_mae):
		return
	_relogio_chefe += delta
	if _formacao_congelada:
		return   # (teste: chefe parado)
	# anda de um lado para o outro
	_nave_mae.position.x += _chefe_dir * VELOCIDADE_CHEFE * delta
	if _nave_mae.position.x > 3.2:
		_chefe_dir = -1.0
	elif _nave_mae.position.x < -3.2:
		_chefe_dir = 1.0
	_nave_mae.position.y = 1.1 + 0.15 * sin(_relogio_chefe * 1.7)
	# marcador do alvo pulsa
	var alvo := _segmento(indice_alvo)
	if is_instance_valid(_marcador_alvo):
		_marcador_alvo.visible = alvo != null and int(alvo.get_meta("vida")) > 0
		if alvo:
			_marcador_alvo.position = alvo.position + Vector3(0, 0, 0.1)
			var p := 1.0 + 0.12 * sin(_relogio_chefe * 8.0)
			_marcador_alvo.scale = Vector3(p, p, p)
	# ataque: um segmento acende (aviso) e depois atira 3 tiros em leque
	if _chefe_aviso > 0.0:
		_chefe_aviso -= delta
		if is_instance_valid(_segmento_atirando):
			var mo: StandardMaterial3D = _segmento_atirando.get_meta("mat_olho")
			mo.emission_energy_multiplier = 2.0 + 6.0 * absf(sin(_relogio_chefe * 20.0))
		if _chefe_aviso <= 0.0:
			_chefe_atira()
		return
	_chefe_tiro_timer -= delta
	if _chefe_tiro_timer <= 0.0:
		var vivos := segmentos_vivos()
		if vivos.is_empty():
			return
		_segmento_atirando = vivos[_sorteio.randi_range(0, vivos.size() - 1)]
		_chefe_aviso = 0.6
		_chefe_tiro_timer = 1.9 if vivos.size() > 2 else 1.5


func _chefe_atira() -> void:
	if not is_instance_valid(_segmento_atirando):
		return
	var mo: StandardMaterial3D = _segmento_atirando.get_meta("mat_olho")
	mo.emission_energy_multiplier = 2.0
	var origem := _segmento_atirando.global_position + Vector3(0, -0.4, 0.8)
	origem.y = 0.55
	for dx in [-1.2, 0.0, 1.2]:
		var t := _criar_tiro(false, origem + Vector3(dx, 0, 0))
		_tiros_bugs.append(t)
