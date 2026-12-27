extends Node3D
# ---------------------------------------------------------------------------
# FASE DOS ARES (POO: Classe, Encapsulamento, Herança e Polimorfismo).
# Arena 3D livre em terceira pessoa (a mesma Lex, câmera e controles da Vila),
# em ilhas flutuantes ligadas por pontes de corda, num céu de pôr do sol.
#
#   - Cristais de Vento ciano para coletar (objetivo 1: 6 cristais).
#   - Inimigos do ar: Brisa e Rajada, que HERDAM de InimigoAr (objetivo 2: 12).
#   - Correntes de ar ascendentes (espirais brancas) que jogam a Lex para cima.
#   - Rajadas de vento de vez em quando, com riscos de vento na tela.
#   - Se a Lex cair de uma ilha, uma rede de vento sobe ela de volta.
#   - Depois dos objetivos, aparece o chefe TORNADINHO (encapsulamento e
#     polimorfismo). Derrotado, o Portal de Vento abre e leva ao Castelo.
#
# É uma cena própria, como a Trilha e a Nave: o gerenciador de fases guarda
# vida/XP/tempo no Progresso antes de entrar e devolve ao voltar.
# Atalhos: ?fase=ares / --fase=ares e ?fase=ares&chefe=1 / -- --fase=ares --chefe
# ---------------------------------------------------------------------------

const CENA_PRINCIPAL := "res://cenas/mundo/principal.tscn"
const CENA_JOGADOR := preload("res://cenas/jogador/jogador.tscn")
const CENA_HUD := preload("res://cenas/ui/hud.tscn")
const CENA_JOYSTICK := preload("res://cenas/ui/joystick_virtual.tscn")
const TEX_CHUTAR := preload("res://assets/sprites/ui/botao_chutar.png")
const TEX_PULAR := preload("res://assets/sprites/ui/botao_pular.png")
const FONTE := preload("res://assets/fontes/PressStart2P-Regular.ttf")
const FONTE_TEXTO := preload("res://assets/fontes/PixelOperator.ttf")

const PASTA_PINTURA := "res://assets/cenarios/handpainted/"
const CRISTAIS_META := 6
const INIMIGOS_META := 12
const MAX_INIMIGOS := 5

# Ilhas: centro (x, altura do topo, z) e raio.
const ILHAS := [
	{"nome": "central", "c": Vector3(0, 0, 0), "r": 15.0},
	{"nome": "norte", "c": Vector3(0, 1.5, -33), "r": 9.5},
	{"nome": "leste", "c": Vector3(33, 0.5, 3), "r": 9.5},
	{"nome": "oeste", "c": Vector3(-33, 1.0, -2), "r": 9.5},
	{"nome": "sul", "c": Vector3(4, 2.5, 33), "r": 9.0},
]
# Pontes: de ilha -> para ilha (índices em ILHAS)
const PONTES := [[0, 1], [0, 2], [0, 3], [0, 4]]
const LARGURA_PONTE := 3.4

var jogador: CharacterBody3D
var hud: CanvasLayer
var tutorial: CanvasLayer

var cristais: Array[Node3D] = []
var cristais_coletados: int = 0
var abates_ar: int = 0
var inimigos: Array[Node] = []
var chefe: Node = null
var chefe_derrotado: bool = false
var portal: Node3D
var portal_aberto: bool = false

var _missao: Array[Dictionary] = []
var _completa: bool = false
var _espera_saida: float = -1.0
var _morreu: bool = false
var _tempo_spawn: float = 1.0
var _tempo_rajada_vento: float = 6.0
var _vento_ativo: float = 0.0
var _vento_dir := Vector3.RIGHT
var _tempo: float = 0.0
var _riscos: Array[MeshInstance3D] = []
var _nuvens: Array[Node3D] = []
var _moinhos: Array[Node3D] = []
var _correntes: Array[Dictionary] = []   # {pos, raio, recarga}
var _ultimo_chao := Vector3(0, 0, 4)
var _infinito: Node3D
var _sorteio := RandomNumberGenerator.new()
var _camada_textos: CanvasLayer
var _aviso_queda: float = 0.0
var _subindo_corrente: float = 0.0   # segundos restantes sendo levada pela corrente de ar


func id_da_fase() -> String:
	return "ares"


func nome_da_fase() -> String:
	return "Fase 5: Fase dos Ares"


func ocupado() -> bool:
	return _completa or _morreu


func esta_morto() -> bool:
	return _morreu


func _ready() -> void:
	process_physics_priority = 10   # depois da Lex: vento, correntes e rede de vento
	add_to_group("contadores_de_abates")
	get_tree().paused = false
	_sorteio.seed = 2026
	if not Progresso.ativo:
		Progresso.comecar_do_zero(DadosFases.indice_de(id_da_fase()) + 1)
	_criar_ceu()
	_criar_ilhas()
	_criar_pontes()
	_criar_enfeites()
	_criar_jogador()
	_criar_interface()
	_criar_cristais()
	_criar_correntes()
	_criar_portal()
	_montar_missao()
	_atualizar_hud()
	if Progresso.atalho_chefe or get_tree().root.has_meta("ir_para_chefe"):
		Progresso.atalho_chefe = false
		cristais_coletados = CRISTAIS_META
		abates_ar = INIMIGOS_META
		for c in cristais:
			c.visible = false
		call_deferred("_atualizar_missao")
	hud.mostrar_banner("FASE DOS ARES: POO!", Color("bff4ff"), 2.2)


# ======================= CÉU E LUZ =======================

func _criar_ceu() -> void:
	var ambiente := WorldEnvironment.new()
	var env := Environment.new()
	var ceu := Sky.new()
	var mat := PanoramaSkyMaterial.new()
	# Céu pintado à mão (Hand-Painted 2D): panorama 360° da pintura da fase.
	var ceu_pintado: Texture2D = load(PASTA_PINTURA + "ares_ceu.png")
	mat.panorama = ceu_pintado if ceu_pintado else _textura_ceu()
	ceu.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.86, 0.8)
	env.ambient_light_energy = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(1.0, 0.7, 0.62)
	env.fog_density = 0.0025
	env.fog_sky_affect = 0.0
	ambiente.environment = env
	add_child(ambiente)

	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-32, 140, 0)
	sol.light_color = Color(1.0, 0.86, 0.7)
	sol.light_energy = 1.25
	sol.shadow_enabled = true
	add_child(sol)

	# sol grande no horizonte
	var disco := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 14.0
	s.height = 28.0
	disco.mesh = s
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.albedo_color = Color(1.0, 0.82, 0.45)
	dm.emission_enabled = true
	dm.emission = Color(1.0, 0.7, 0.35)
	dm.emission_energy_multiplier = 1.6
	disco.material_override = dm
	disco.position = Vector3(-70, 6, -150)
	add_child(disco)

	# mar de nuvens lá embaixo
	var mar := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(600, 600)
	mar.mesh = plano
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = Color(1.0, 0.9, 0.92)
	var nuvens_pintadas: Texture2D = load(PASTA_PINTURA + "ares_chao.png")
	if nuvens_pintadas:
		mm.albedo_texture = nuvens_pintadas
		mm.albedo_color = Color(1.0, 0.86, 0.84)
		mm.uv1_scale = Vector3(14, 14, 14)
		mm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mar.material_override = mm
	mar.position = Vector3(0, -26, 0)
	add_child(mar)
	for i in 46:
		var n := _nuvem(randf_range(3.0, 7.0))
		var ang := _sorteio.randf() * TAU
		var dist := _sorteio.randf_range(18.0, 150.0)
		n.position = Vector3(cos(ang) * dist, _sorteio.randf_range(-24.0, -9.0), sin(ang) * dist)
		add_child(n)
		n.visible = false   # as nuvens agora estão pintadas no céu e no mar de nuvens
		_nuvens.append(n)
	# nuvens altas passando
	for i in 10:
		var n := _nuvem(randf_range(2.0, 4.0))
		n.position = Vector3(_sorteio.randf_range(-90, 90), _sorteio.randf_range(14, 26), _sorteio.randf_range(-120, 40))
		add_child(n)
		n.visible = false   # as nuvens agora estão pintadas no céu e no mar de nuvens
		_nuvens.append(n)


func _textura_ceu() -> ImageTexture:
	var img := Image.create(8, 256, false, Image.FORMAT_RGB8)
	var alto := Color(0.16, 0.36, 0.86)
	var meio := Color(0.62, 0.55, 0.92)
	var baixo := Color(1.0, 0.58, 0.36)
	var horizonte := Color(1.0, 0.78, 0.5)
	for y in 256:
		var t := float(y) / 255.0
		var cor: Color
		if t < 0.42:
			cor = alto.lerp(meio, t / 0.42)
		elif t < 0.62:
			cor = meio.lerp(baixo, (t - 0.42) / 0.2)
		else:
			cor = baixo.lerp(horizonte, clampf((t - 0.62) / 0.25, 0.0, 1.0))
		for x in 8:
			img.set_pixel(x, y, cor)
	return ImageTexture.create_from_image(img)


func _nuvem(tam: float) -> Node3D:
	var n := Node3D.new()
	var m := InimigoAr.material(Color(1.0, 0.96, 0.97))
	var qtd := 4 + _sorteio.randi() % 3
	for i in qtd:
		var r := tam * _sorteio.randf_range(0.35, 0.6)
		InimigoAr.peca(n, InimigoAr.esfera(r, 8, 5), m,
			Vector3((i - qtd / 2.0) * tam * 0.45, _sorteio.randf_range(-0.2, 0.4) * tam * 0.3, _sorteio.randf_range(-0.4, 0.4) * tam),
			Vector3(1.2, 0.7, 1.0))
	n.set_meta("vel", _sorteio.randf_range(0.6, 1.6))
	return n


# ======================= ILHAS E PONTES =======================

func _mat(cor: Color, brilho := Color(0, 0, 0), energia := 0.0, alfa := 1.0) -> StandardMaterial3D:
	return InimigoAr.material(cor, brilho, energia, alfa)


# Material com textura de pintura digital (Hand-Painted 2D). Se a imagem
# faltar, volta para a cor lisa antiga.
func _pintado(arquivo: String, cor_reserva: Color, escala: float, tom := Color.WHITE) -> StandardMaterial3D:
	var tex: Texture2D = load(PASTA_PINTURA + arquivo)
	if tex == null:
		return _mat(cor_reserva)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = tom
	m.roughness = 0.9
	# sem sombreamento: a luz alaranjada do pôr do sol deixava a grama pintada amarela
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE / escala
	return m


func _sprite_pintado(pai: Node3D, arquivo: String, pos: Vector3, altura_m: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = load(PASTA_PINTURA + arquivo)
	if s.texture == null:
		return null
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.alpha_scissor_threshold = 0.4
	s.shaded = false
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.pixel_size = altura_m / float(s.texture.get_height())
	s.position = pos + Vector3(0, altura_m / 2.0, 0)
	pai.add_child(s)
	return s


func _criar_ilhas() -> void:
	var grama := _pintado("ares_chao.png", Color(0.36, 0.78, 0.36), 3.0)
	var grama_clara := _pintado("ares_chao.png", Color(0.5, 0.88, 0.42), 3.0, Color(1.0, 0.95, 0.85))
	var terra := _pintado("ares_rocha.png", Color(0.62, 0.42, 0.3), 2.5)
	var pedra := _pintado("ares_rocha.png", Color(0.5, 0.38, 0.36), 2.5, Color(0.86, 0.8, 0.84))
	for i in ILHAS.size():
		var ilha: Dictionary = ILHAS[i]
		var c: Vector3 = ilha["c"]
		var r: float = ilha["r"]
		var corpo := StaticBody3D.new()
		corpo.name = "Ilha_" + ilha["nome"]
		corpo.collision_layer = 1
		corpo.collision_mask = 0
		add_child(corpo)
		# topo de grama
		var topo := CylinderMesh.new()
		topo.top_radius = r
		topo.bottom_radius = r * 0.96
		topo.height = 1.2
		topo.radial_segments = 18
		InimigoAr.peca(corpo, topo, grama, Vector3(c.x, c.y - 0.6, c.z))
		var borda := TorusMesh.new()
		borda.inner_radius = r * 0.9
		borda.outer_radius = r * 1.01
		InimigoAr.peca(corpo, borda, grama_clara, Vector3(c.x, c.y - 0.05, c.z), Vector3(1, 0.35, 1))
		# barriga de terra e pedra, afinando para baixo (ilha flutuante)
		var meio := CylinderMesh.new()
		meio.top_radius = r * 0.95
		meio.bottom_radius = r * 0.55
		meio.height = 3.2
		meio.radial_segments = 14
		InimigoAr.peca(corpo, meio, terra, Vector3(c.x, c.y - 2.8, c.z))
		var ponta := CylinderMesh.new()
		ponta.top_radius = r * 0.55
		ponta.bottom_radius = r * 0.08
		ponta.height = 5.0 + r * 0.2
		ponta.radial_segments = 10
		InimigoAr.peca(corpo, ponta, pedra, Vector3(c.x, c.y - 6.9 - r * 0.1, c.z))
		var col := CollisionShape3D.new()
		var forma := CylinderShape3D.new()
		forma.radius = r
		forma.height = 1.2
		col.shape = forma
		col.position = Vector3(c.x, c.y - 0.6, c.z)
		corpo.add_child(col)
		# mureta invisível na beirada (sem quedas frustrantes), com aberturas nas pontes
		_mureta_da_ilha(i)


func _angulos_das_pontes(i: int) -> Array[float]:
	var lista: Array[float] = []
	for p in PONTES:
		var outro := -1
		if p[0] == i:
			outro = p[1]
		elif p[1] == i:
			outro = p[0]
		if outro >= 0:
			var d: Vector3 = ILHAS[outro]["c"] - ILHAS[i]["c"]
			lista.append(atan2(d.z, d.x))
	return lista


func _mureta_da_ilha(i: int) -> void:
	var c: Vector3 = ILHAS[i]["c"]
	var r: float = ILHAS[i]["r"]
	var aberturas := _angulos_das_pontes(i)
	var passos := 48
	for k in passos:
		var a := TAU * float(k) / passos
		var aberto := false
		for ab in aberturas:
			if absf(wrapf(a - ab, -PI, PI)) < 0.2:
				aberto = true
		if aberto:
			continue
		var corpo := StaticBody3D.new()
		corpo.collision_layer = 1
		var col := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		var comp := TAU * r / passos + 0.3
		caixa.size = Vector3(comp, 3.0, 0.5)
		col.shape = caixa
		corpo.add_child(col)
		corpo.position = Vector3(c.x + cos(a) * (r - 0.1), c.y + 1.5, c.z + sin(a) * (r - 0.1))
		corpo.rotation.y = -a + PI / 2.0
		add_child(corpo)


func _pontas_da_ponte(p: Array) -> Array:
	var a: Dictionary = ILHAS[p[0]]
	var b: Dictionary = ILHAS[p[1]]
	var ca: Vector3 = a["c"]
	var cb: Vector3 = b["c"]
	var dir: Vector3 = cb - ca
	dir.y = 0.0
	dir = dir.normalized()
	var ini := ca + dir * (float(a["r"]) - 0.6)
	var fim := cb - dir * (float(b["r"]) - 0.6)
	ini.y = ca.y
	fim.y = cb.y
	return [ini, fim]


func _criar_pontes() -> void:
	var madeira := _pintado("lago_chao.png", Color(0.72, 0.48, 0.26), 1.0)
	var madeira_escura := _pintado("lago_chao.png", Color(0.55, 0.35, 0.2), 1.0, Color(0.8, 0.68, 0.6))
	var corda := _pintado("lago_chao.png", Color(0.92, 0.82, 0.55), 1.0, Color(1.0, 0.9, 0.7))
	for p in PONTES:
		var pontas := _pontas_da_ponte(p)
		var ini: Vector3 = pontas[0]
		var fim: Vector3 = pontas[1]
		var meio := (ini + fim) * 0.5
		var comprimento := ini.distance_to(fim)
		var corpo := StaticBody3D.new()
		corpo.collision_layer = 1
		add_child(corpo)
		corpo.position = meio
		corpo.look_at(fim, Vector3.UP) if not (fim - meio).normalized().is_equal_approx(Vector3.UP) else null
		# look_at alinha -Z com o fim; a ponte sobe/desce junto
		var col := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = Vector3(LARGURA_PONTE, 0.4, comprimento + 0.4)
		col.shape = caixa
		col.position = Vector3(0, -0.2, 0)
		corpo.add_child(col)
		# tábuas
		var tabuas := int(comprimento / 0.9)
		for k in tabuas:
			var t := (float(k) + 0.5) / tabuas
			var tabua := BoxMesh.new()
			tabua.size = Vector3(LARGURA_PONTE, 0.18, 0.72)
			InimigoAr.peca(corpo, tabua, madeira if k % 2 == 0 else madeira_escura, Vector3(0, -0.09, -comprimento * 0.5 + t * comprimento))
		# cordas e postes
		for lado in [-1.0, 1.0]:
			var corrimao := BoxMesh.new()
			corrimao.size = Vector3(0.1, 0.1, comprimento)
			InimigoAr.peca(corpo, corrimao, corda, Vector3(lado * LARGURA_PONTE * 0.5, 1.05, 0))
			var baixo := BoxMesh.new()
			baixo.size = Vector3(0.08, 0.08, comprimento)
			InimigoAr.peca(corpo, baixo, corda, Vector3(lado * LARGURA_PONTE * 0.5, 0.45, 0))
			var postes := int(comprimento / 2.2) + 1
			for k in postes:
				var z := -comprimento * 0.5 + comprimento * float(k) / maxf(1.0, float(postes - 1))
				var poste := BoxMesh.new()
				poste.size = Vector3(0.18, 1.25, 0.18)
				InimigoAr.peca(corpo, poste, madeira_escura, Vector3(lado * LARGURA_PONTE * 0.5, 0.55, z))
			# corrimão invisível (não deixa cair da ponte)
			var rc := CollisionShape3D.new()
			var rb := BoxShape3D.new()
			rb.size = Vector3(0.3, 3.0, comprimento)
			rc.shape = rb
			rc.position = Vector3(lado * (LARGURA_PONTE * 0.5 + 0.1), 1.3, 0)
			corpo.add_child(rc)


# Altura do chão (ilha ou ponte) em x,z. Devolve -999 se não há chão.
func altura_do_chao(x: float, z: float) -> float:
	for ilha in ILHAS:
		var c: Vector3 = ilha["c"]
		if Vector2(x - c.x, z - c.z).length() <= float(ilha["r"]):
			return c.y
	for p in PONTES:
		var pontas := _pontas_da_ponte(p)
		var a: Vector3 = pontas[0]
		var b: Vector3 = pontas[1]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var ap := Vector2(x - a.x, z - a.z)
		var t := clampf(ap.dot(ab) / ab.length_squared(), 0.0, 1.0)
		var perto := Vector2(a.x, a.z) + ab * t
		if perto.distance_to(Vector2(x, z)) <= LARGURA_PONTE * 0.5 + 0.2:
			return lerpf(a.y, b.y, t)
	return -999.0


func ponto_seguro_mais_perto(p: Vector3) -> Vector3:
	var melhor: Vector3 = ILHAS[0]["c"]
	var dist := INF
	for ilha in ILHAS:
		var c: Vector3 = ilha["c"]
		var d := Vector2(p.x - c.x, p.z - c.z).length() - float(ilha["r"])
		if d < dist:
			dist = d
			melhor = c
	var dir := Vector3(p.x - melhor.x, 0, p.z - melhor.z)
	var r := 0.0
	for ilha in ILHAS:
		if ilha["c"] == melhor:
			r = ilha["r"]
	if dir.length() > 0.01:
		return melhor + dir.normalized() * (r * 0.6) + Vector3(0, 0.2, 0)
	return melhor + Vector3(0, 0.2, 0)


# ======================= ENFEITES =======================

func _criar_enfeites() -> void:
	# moinhos de vento
	_criar_moinho(Vector3(-8, 0, -8), 1.0)
	_criar_moinho(Vector3(5, 1.5, -36), 0.8)
	_criar_moinho(Vector3(-37, 1.0, -6), 0.8)
	_criar_moinho(Vector3(37, 0.5, 7), 0.8)
	# árvores e pedras
	for pos in [Vector3(9, 0, -6), Vector3(-11, 0, 4), Vector3(3, 0.5, 8), Vector3(-4, 1.5, -30),
			Vector3(31, 0.5, -2), Vector3(-31, 1.0, 3), Vector3(8, 2.5, 36), Vector3(0, 2.5, 30)]:
		_criar_arvore(pos, _sorteio.randf_range(0.9, 1.3))
	# símbolo do infinito brilhando no céu, atrás da ilha norte
	_infinito = Node3D.new()
	_infinito.position = Vector3(0, 13, -50)
	add_child(_infinito)
	var cores := [Color(0.3, 0.95, 1.0), Color(1.0, 0.45, 0.8)]
	for lado in [-1.0, 1.0]:
		var anel := TorusMesh.new()
		anel.inner_radius = 2.0
		anel.outer_radius = 2.6
		anel.rings = 24
		var cor: Color = cores[0] if lado < 0 else cores[1]
		InimigoAr.peca(_infinito, anel, _mat(cor, cor, 1.8), Vector3(lado * 2.35, 0, 0), Vector3.ONE, Vector3(PI / 2.0, 0, 0))


func _criar_moinho(pos: Vector3, escala: float) -> void:
	var m := Node3D.new()
	m.position = pos
	m.scale = Vector3.ONE * escala
	add_child(m)
	var torre := CylinderMesh.new()
	torre.top_radius = 0.9
	torre.bottom_radius = 1.5
	torre.height = 6.0
	torre.radial_segments = 8
	InimigoAr.peca(m, torre, _mat(Color(0.96, 0.93, 0.86)), Vector3(0, 3.0, 0))
	var telhado := CylinderMesh.new()
	telhado.top_radius = 0.0
	telhado.bottom_radius = 1.4
	telhado.height = 1.8
	telhado.radial_segments = 8
	InimigoAr.peca(m, telhado, _mat(Color(0.85, 0.3, 0.35)), Vector3(0, 6.8, 0))
	InimigoAr.peca(m, BoxMesh.new(), _mat(Color(0.45, 0.28, 0.18)), Vector3(0, 0.9, 1.35), Vector3(0.8, 1.6, 0.1))
	var helice := Node3D.new()
	helice.position = Vector3(0, 5.4, 1.1)
	m.add_child(helice)
	InimigoAr.peca(helice, InimigoAr.esfera(0.25), _mat(Color(0.4, 0.3, 0.25)), Vector3.ZERO)
	for k in 4:
		var pa := Node3D.new()
		pa.rotation.z = TAU * k / 4.0
		helice.add_child(pa)
		InimigoAr.peca(pa, BoxMesh.new(), _mat(Color(0.98, 0.98, 1.0)), Vector3(0, 1.8, 0), Vector3(0.55, 3.0, 0.08))
		InimigoAr.peca(pa, BoxMesh.new(), _mat(Color(0.55, 0.36, 0.22)), Vector3(0.32, 1.8, 0), Vector3(0.08, 3.0, 0.1))
	_moinhos.append(helice)
	var pintura_moinho := _sprite_pintado(m, "prop_moinho.png", Vector3.ZERO, 8.2)
	if pintura_moinho:
		for filho in m.get_children():
			if filho != pintura_moinho and filho is MeshInstance3D:
				filho.visible = false
		helice.visible = false
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	var col := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = 1.5 * escala
	forma.height = 6.0
	col.shape = forma
	corpo.add_child(col)
	corpo.position = pos + Vector3(0, 3.0, 0)
	add_child(corpo)


func _criar_arvore(pos: Vector3, escala: float) -> void:
	var a := Node3D.new()
	a.position = pos
	a.scale = Vector3.ONE * escala
	add_child(a)
	var tronco := CylinderMesh.new()
	tronco.top_radius = 0.22
	tronco.bottom_radius = 0.32
	tronco.height = 2.0
	tronco.radial_segments = 6
	InimigoAr.peca(a, tronco, _mat(Color(0.5, 0.32, 0.2)), Vector3(0, 1.0, 0))
	var copa := _mat(Color(0.3, 0.72, 0.38))
	InimigoAr.peca(a, InimigoAr.esfera(1.3, 8, 5), copa, Vector3(0, 2.7, 0), Vector3(1, 0.85, 1))
	InimigoAr.peca(a, InimigoAr.esfera(0.9, 8, 5), _mat(Color(0.42, 0.82, 0.45)), Vector3(0.6, 2.3, 0.3))
	InimigoAr.peca(a, InimigoAr.esfera(0.8, 8, 5), copa, Vector3(-0.6, 2.4, -0.2))
	var pintura_arvore := _sprite_pintado(a, "prop_arvore_ceu.png", Vector3.ZERO, 4.2)
	if pintura_arvore:
		for filho in a.get_children():
			if filho != pintura_arvore and filho is MeshInstance3D:
				filho.visible = false


# ======================= JOGADOR E INTERFACE =======================

func _criar_jogador() -> void:
	jogador = CENA_JOGADOR.instantiate()
	jogador.name = "Jogador"
	jogador.position = Vector3(0, 0.3, 6)
	add_child(jogador)
	Progresso.aplicar(jogador)
	jogador.vida_mudou.connect(func(v, vm): hud.atualizar_vida(v, vm) if hud else null)
	jogador.xp_mudou.connect(func(x, xn, n): hud.atualizar_xp(x, xn, n) if hud else null)
	jogador.morreu.connect(_ao_morrer)


func _eh_toque() -> bool:
	return DisplayServer.is_touchscreen_available() or get_tree().root.has_meta("simular_toque")


func _criar_interface() -> void:
	hud = CENA_HUD.instantiate()
	hud.name = "Hud"
	add_child(hud)
	hud.atualizar_fase(nome_da_fase())
	var dica := "WASD: andar  ·  Espaço: pular/pisar  ·  F ou botão direito: chutar  ·  Esc ou P: pausa e Tutorial"
	if _eh_toque():
		dica = "Joystick: andar  ·  Pular (pisão)  ·  Chutar  ·  II: pausa e Tutorial"
	hud.rotulo_dica.text = dica
	if hud.botao_reiniciar.pressed.is_connected(hud._reiniciar):
		hud.botao_reiniciar.pressed.disconnect(hud._reiniciar)
	hud.botao_reiniciar.pressed.connect(_reiniciar_partida)

	var camada := CanvasLayer.new()
	camada.name = "CamadaControles"
	camada.layer = 9
	add_child(camada)
	var joy := CENA_JOYSTICK.instantiate()
	joy.name = "JoystickVirtual"
	camada.add_child(joy)
	var chutar := TouchScreenButton.new()
	chutar.name = "BotaoChutar"
	chutar.texture_normal = TEX_CHUTAR
	chutar.action = "chutar"
	chutar.scale = Vector2(2, 2)
	chutar.modulate = Color(1, 1, 1, 0.85)
	chutar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	chutar.visibility_mode = TouchScreenButton.VISIBILITY_TOUCHSCREEN_ONLY
	chutar.set_script(load("res://scripts/ui/botao_chutar.gd"))
	camada.add_child(chutar)
	var pular := TouchScreenButton.new()
	pular.name = "BotaoPular"
	pular.texture_normal = TEX_PULAR
	pular.action = "pular_arena"
	pular.scale = Vector2(2, 2)
	pular.modulate = Color(1, 1, 1, 0.85)
	pular.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pular.visibility_mode = TouchScreenButton.VISIBILITY_TOUCHSCREEN_ONLY
	pular.set_script(load("res://scripts/ui/botao_chutar.gd"))
	camada.add_child(pular)
	pular.set("margem", Vector2(188, 40))

	tutorial = CanvasLayer.new()
	tutorial.name = "Tutorial"
	tutorial.set_script(load("res://scripts/ui/tutorial.gd"))
	add_child(tutorial)
	var pausa := CanvasLayer.new()
	pausa.name = "MenuPausa"
	pausa.set_script(load("res://scripts/ui/menu_pausa.gd"))
	add_child(pausa)

	_camada_textos = CanvasLayer.new()
	_camada_textos.layer = 11
	add_child(_camada_textos)


func _atualizar_hud() -> void:
	if hud == null or jogador == null:
		return
	hud.atualizar_vida(jogador.vida, jogador.vida_maxima)
	hud.atualizar_xp(jogador.xp, jogador.xp_necessario, jogador.nivel)
	hud.atualizar_tempo(Progresso.tempo)


# ======================= CRISTAIS, CORRENTES, PORTAL =======================

func _criar_cristais() -> void:
	var pontos := [Vector3(7, 0, 3), Vector3(-6, 0, -3), Vector3(0, 1.5, -33), Vector3(33, 0.5, 3),
		Vector3(-33, 1.0, -2), Vector3(4, 2.5, 33), Vector3(-2, 0.9, -17), Vector3(17, 0.3, 2)]
	for i in pontos.size():
		var p: Vector3 = pontos[i]
		p.y = altura_do_chao(p.x, p.z)
		var c := Node3D.new()
		c.name = "CristalDeVento"
		c.position = p
		add_child(c)
		var cristal := CylinderMesh.new()
		cristal.top_radius = 0.0
		cristal.bottom_radius = 0.32
		cristal.height = 0.7
		cristal.radial_segments = 6
		var baixo := CylinderMesh.new()
		baixo.top_radius = 0.32
		baixo.bottom_radius = 0.0
		baixo.height = 0.35
		baixo.radial_segments = 6
		var mat := _mat(Color(0.35, 0.95, 1.0), Color(0.3, 0.9, 1.0), 2.2, 0.9)
		InimigoAr.peca(c, cristal, mat, Vector3(0, 1.25, 0))
		InimigoAr.peca(c, baixo, mat, Vector3(0, 0.72, 0))
		var anel := TorusMesh.new()
		anel.inner_radius = 0.55
		anel.outer_radius = 0.65
		InimigoAr.peca(c, anel, _mat(Color(0.7, 1.0, 1.0), Color(0.6, 1.0, 1.0), 1.2, 0.7), Vector3(0, 0.08, 0))
		c.set_meta("fase", randf() * TAU)
		cristais.append(c)


func coletar_cristal(c: Node3D) -> void:
	if not c.visible:
		return
	c.visible = false
	cristais_coletados += 1
	texto_flutuante("Cristal de Vento! (%d/%d)" % [mini(cristais_coletados, CRISTAIS_META), CRISTAIS_META],
		c.global_position + Vector3(0, 2.0, 0), Color("7ff4ff"))
	jogador.ganhar_xp(2)
	_atualizar_missao()


func _criar_correntes() -> void:
	var pontos := [Vector3(-9, 0, 8), Vector3(10, 0, 7), Vector3(3, 1.5, -30), Vector3(-30, 1.0, -6)]
	for p in pontos:
		p.y = altura_do_chao(p.x, p.z)
		var no := Node3D.new()
		no.position = p
		add_child(no)
		var aneis: Array[MeshInstance3D] = []
		for k in 7:
			var anel := TorusMesh.new()
			var r := 0.7 + k * 0.12
			anel.inner_radius = r
			anel.outer_radius = r + 0.09
			var m := InimigoAr.peca(no, anel, _mat(Color(1, 1, 1), Color(0.9, 0.98, 1.0), 1.4, 0.75), Vector3(0, 0.3 + k * 0.75, 0))
			aneis.append(m)
		var base := CylinderMesh.new()
		base.top_radius = 1.3
		base.bottom_radius = 1.3
		base.height = 0.05
		InimigoAr.peca(no, base, _mat(Color(0.85, 0.98, 1.0), Color(0.8, 0.95, 1.0), 0.8, 0.55), Vector3(0, 0.04, 0))
		_correntes.append({"pos": p, "raio": 1.4, "aneis": aneis, "recarga": 0.0})


func _criar_portal() -> void:
	portal = Node3D.new()
	portal.name = "PortalDeVento"
	portal.position = Vector3(4, 2.5, 36)
	add_child(portal)
	var anel := TorusMesh.new()
	anel.inner_radius = 1.8
	anel.outer_radius = 2.3
	anel.rings = 24
	InimigoAr.peca(portal, anel, _mat(Color(0.9, 0.95, 1.0), Color(0.7, 0.95, 1.0), 0.6), Vector3(0, 2.6, 0), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	var dentro := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 1.8
	cil.bottom_radius = 1.8
	cil.height = 0.15
	dentro.mesh = cil
	dentro.material_override = _mat(Color(0.5, 0.9, 1.0), Color(0.5, 0.9, 1.0), 1.5, 0.45)
	dentro.rotation.x = PI / 2.0
	dentro.position = Vector3(0, 2.6, 0)
	dentro.name = "Dentro"
	portal.add_child(dentro)
	for lado in [-1.0, 1.0]:
		var coluna := BoxMesh.new()
		coluna.size = Vector3(0.6, 1.2, 0.6)
		InimigoAr.peca(portal, coluna, _mat(Color(0.85, 0.85, 0.95)), Vector3(lado * 2.2, 0.6, 0))
	var rotulo := Label3D.new()
	rotulo.name = "Rotulo"
	rotulo.text = "Portal de Vento\n(fecha até vencer o Tornadinho)"
	rotulo.font = FONTE_TEXTO
	rotulo.font_size = 44
	rotulo.pixel_size = 0.012
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.outline_size = 10
	rotulo.position = Vector3(0, 5.6, 0)
	portal.add_child(rotulo)
	portal.scale = Vector3.ONE * 0.9


func abrir_portal() -> void:
	portal_aberto = true
	var dentro: MeshInstance3D = portal.get_node("Dentro")
	dentro.material_override = _mat(Color(0.6, 1.0, 0.9), Color(0.5, 1.0, 0.85), 3.0, 0.8)
	var rotulo: Label3D = portal.get_node("Rotulo")
	rotulo.text = "Portal de Vento ABERTO!\nSiga para o Castelo"
	rotulo.modulate = Color(0.7, 1.0, 0.8)


# ======================= INIMIGOS =======================

func _ponto_de_spawn() -> Vector3:
	var ilha: Dictionary = ILHAS[_sorteio.randi() % ILHAS.size()]
	var c: Vector3 = ilha["c"]
	var a := _sorteio.randf() * TAU
	var r := float(ilha["r"]) * _sorteio.randf_range(0.3, 0.75)
	return Vector3(c.x + cos(a) * r, c.y, c.z + sin(a) * r)


func criar_inimigo(tipo_inimigo: String, onde: Vector3) -> Node:
	var e: CharacterBody3D
	if tipo_inimigo == "brisa":
		e = Brisa.new()
	else:
		e = Rajada.new()
	e.fase = self
	e.position = onde
	add_child(e)
	inimigos.append(e)
	return e


func invocar_ajudante(tipo_inimigo: String, onde: Vector3) -> Node:
	var chao := altura_do_chao(onde.x, onde.z)
	if chao < -100.0:
		onde = ponto_seguro_mais_perto(onde)
	else:
		onde.y = chao
	var e := criar_inimigo(tipo_inimigo, onde + Vector3(0, 0.5, 0))
	e.conta_para_missao = true
	texto_flutuante("new %s()" % e.nome, onde + Vector3(0, 2.6, 0), Color("ffe08a"))
	return e


func ao_abate(quem: Node) -> void:
	if quem != null and quem.is_in_group("inimigos_do_ar") and quem.get("conta_para_missao") == true and not (quem is Tornadinho):
		abates_ar += 1


func _chamar_chefe() -> void:
	if chefe != null or chefe_derrotado:
		return
	var t := Tornadinho.new()
	t.fase = self
	t.name = "Tornadinho"
	t.position = Vector3(0, 0, -5)
	add_child(t)
	chefe = t
	t.derrotado.connect(_ao_derrotar_chefe)
	hud.mostrar_chefe("Tornadinho", t.vida_maxima)
	hud.mostrar_banner("CHEFE: Tornadinho\n" + DadosMissoes.chefe_da_fase("ares").get("dica", ""), Color("ff7a9a"), 3.2)


func _ao_derrotar_chefe() -> void:
	chefe_derrotado = true
	chefe = null
	hud.esconder_chefe()
	abrir_portal()
	_completa = true
	_espera_saida = 4.0
	hud.mostrar_banner("MISSÃO COMPLETA! Portal aberto!", Color("ffe08a"), 3.0)
	_atualizar_missao()


# ======================= MISSÃO =======================

func _montar_missao() -> void:
	_missao.clear()
	for obj in DadosMissoes.da_fase(id_da_fase()):
		_missao.append({"dados": obj, "feito": false})
	hud.mostrar_missao(_itens_missao())


func _progresso_missao(d: Dictionary) -> int:
	match str(d["tipo"]):
		"cristais":
			return cristais_coletados
		"abates_ar":
			return abates_ar
		"chefe":
			return 1 if chefe_derrotado else 0
	return 0


func _itens_missao() -> Array:
	var itens: Array = []
	for m in _missao:
		var d: Dictionary = m["dados"]
		var t := DadosMissoes.texto(d)
		var alvo := int(d.get("alvo", 1))
		if not m["feito"]:
			if d["tipo"] in ["cristais", "abates_ar"]:
				t += " (%d/%d)" % [mini(_progresso_missao(d), alvo), alvo]
			elif d["tipo"] == "chefe":
				t += "  <- AGORA!" if chefe != null else "  (depois dos outros)"
		itens.append({"texto": t, "feito": m["feito"], "opcional": d.get("opcional", false)})
	return itens


func _atualizar_missao() -> void:
	if _missao.is_empty() or hud == null:
		return
	var outros_feitos := true
	for m in _missao:
		var d: Dictionary = m["dados"]
		if not m["feito"] and d["tipo"] != "chefe" and _progresso_missao(d) >= int(d.get("alvo", 1)):
			m["feito"] = true
			hud.mostrar_banner("Objetivo cumprido!\n" + DadosMissoes.texto(d), Color("7af07a"), 1.6)
		if d["tipo"] != "chefe" and not m["feito"]:
			outros_feitos = false
		if d["tipo"] == "chefe" and chefe_derrotado:
			m["feito"] = true
	if outros_feitos and chefe == null and not chefe_derrotado:
		_chamar_chefe()
	hud.atualizar_missao(_itens_missao())


func missao_feita(id: String) -> bool:
	for m in _missao:
		if m["dados"]["id"] == id:
			return m["feito"]
	return false


# ======================= EFEITOS QUE OS INIMIGOS PEDEM =======================

func banner(texto: String, cor: Color, segundos: float) -> void:
	if hud:
		hud.mostrar_banner(texto, cor, segundos)


func texto_flutuante(texto: String, onde: Vector3, cor: Color, tamanho := 40) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font = FONTE
	l.font_size = tamanho
	l.pixel_size = 0.012
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = cor
	l.outline_size = 12
	l.outline_modulate = Color(0.1, 0.05, 0.15)
	l.no_depth_test = true
	add_child(l)
	l.global_position = onde
	var tw := l.create_tween()
	tw.tween_property(l, "global_position:y", onde.y + 1.0, 1.1)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.1).set_delay(0.3)
	tw.tween_callback(l.queue_free)


# Sopro da Brisa: bolotas de vento que voam e empurram a Lex.
func criar_sopro(origem: Vector3, dir: Vector3, _quem: Node) -> void:
	var s := Node3D.new()
	add_child(s)
	s.global_position = origem
	for k in 3:
		var bola := InimigoAr.peca(s, InimigoAr.esfera(0.22 + k * 0.05, 7, 4), _mat(Color(0.9, 0.98, 1.0), Color(0.8, 0.95, 1.0), 0.8, 0.7),
			Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.2), 0) - dir * k * 0.35)
		bola.scale = Vector3(1, 0.7, 1.4)
	s.set_meta("dir", dir)
	s.set_meta("vida", 1.4)
	s.set_meta("tipo", "sopro")
	s.add_to_group("projeteis_do_ar")


# Pena cortante da Rajada.
func criar_pena(origem: Vector3, dir: Vector3) -> void:
	var s := Node3D.new()
	add_child(s)
	s.global_position = origem
	var pena := InimigoAr.peca(s, InimigoAr.esfera(0.18, 6, 4), _mat(Color(1.0, 0.95, 0.6), Color(1.0, 0.85, 0.3), 2.0), Vector3.ZERO, Vector3(0.5, 0.25, 2.2))
	pena.look_at(origem + dir, Vector3.UP) if absf(dir.dot(Vector3.UP)) < 0.99 else null
	s.set_meta("dir", dir)
	s.set_meta("vida", 2.2)
	s.set_meta("tipo", "pena")
	s.add_to_group("projeteis_do_ar")


func _mover_projeteis(delta: float) -> void:
	for s in get_tree().get_nodes_in_group("projeteis_do_ar"):
		if not is_instance_valid(s):
			continue
		var dir: Vector3 = s.get_meta("dir")
		var tipo_p: String = s.get_meta("tipo")
		s.global_position += dir * (9.0 if tipo_p == "sopro" else 13.0) * delta
		var vida_p: float = s.get_meta("vida") - delta
		s.set_meta("vida", vida_p)
		var alvo: Vector3 = jogador.global_position + Vector3(0, 0.9, 0)
		if s.global_position.distance_to(alvo) < 0.9 and not jogador.esta_morto():
			if tipo_p == "sopro":
				var empurrao := dir
				empurrao.y = 0.0
				jogador.global_position += Vector3.ZERO
				_empurrar_jogador(empurrao.normalized() * 2.2)
				jogador.receber_dano(3)
				texto_flutuante("Fiuuu!", jogador.global_position + Vector3(0, 2.2, 0), Color("bff4ff"))
			else:
				jogador.receber_dano(7)
			s.queue_free()
			continue
		if vida_p <= 0.0:
			s.queue_free()


func _empurrar_jogador(v: Vector3) -> void:
	# empurra respeitando as paredes (muretas e corrimãos)
	jogador.move_and_collide(v)


func puxar_jogador(centro: Vector3, forca: float) -> void:
	if jogador.esta_morto() or _completa:
		return
	var d := centro - jogador.global_position
	d.y = 0.0
	if d.length() > 1.8:
		_empurrar_jogador(d.normalized() * forca * 1.6)


# Redemoinho do Tornadinho: machuca e joga para cima quem estiver no círculo
# SEM estar pulando. Pular na hora certa escapa!
func redemoinho(centro: Vector3, raio: float) -> void:
	var giro := Node3D.new()
	add_child(giro)
	giro.global_position = centro
	for k in 5:
		var anel := TorusMesh.new()
		anel.inner_radius = 0.4 + k * 0.6
		anel.outer_radius = 0.6 + k * 0.6
		InimigoAr.peca(giro, anel, _mat(Color(1.0, 0.8, 0.5), Color(1.0, 0.7, 0.4), 1.2, 0.7), Vector3(0, 0.2 + k * 0.5, 0))
	var tw := giro.create_tween()
	tw.tween_property(giro, "scale", Vector3(1.3, 1.6, 1.3), 0.5)
	tw.parallel().tween_property(giro, "rotation:y", TAU * 2.0, 0.6)
	tw.tween_callback(giro.queue_free)
	if jogador.esta_morto():
		return
	var d := jogador.global_position - centro
	var horizontal := Vector2(d.x, d.z).length()
	var no_ar := jogador.global_position.y - centro.y > 1.1
	if horizontal < raio and not no_ar:
		jogador.receber_dano(10)
		jogador.velocity.y = 6.0
		texto_flutuante("REDEMOINHO!", jogador.global_position + Vector3(0, 2.4, 0), Color("ff9a3c"))
	elif horizontal < raio:
		texto_flutuante("Desviou!", jogador.global_position + Vector3(0, 2.4, 0), Color("7af07a"))


# ======================= LAÇO PRINCIPAL =======================

func _process(delta: float) -> void:
	_tempo += delta
	if not _morreu and not jogador.esta_morto():
		Progresso.tempo += delta
		hud.atualizar_tempo(Progresso.tempo)
	# enfeites em movimento
	for n in _nuvens:
		n.position.x += float(n.get_meta("vel")) * delta
		if n.position.x > 170.0:
			n.position.x = -170.0
	for h in _moinhos:
		h.rotation.z += delta * 1.2
	if _infinito:
		_infinito.rotation.y = sin(_tempo * 0.4) * 0.35
		_infinito.position.y = 13.0 + sin(_tempo * 0.8) * 0.4
	for c in cristais:
		if c.visible:
			c.rotation.y += delta * 1.8
			c.position.y = altura_do_chao(c.position.x, c.position.z) + sin(_tempo * 2.0 + float(c.get_meta("fase"))) * 0.15
	for cor in _correntes:
		var aneis: Array = cor["aneis"]
		for k in aneis.size():
			var m: MeshInstance3D = aneis[k]
			m.rotation.y += delta * (2.0 + k * 0.3)
			var a := _tempo * 2.5 + k
			m.position.x = cos(a) * 0.25
			m.position.z = sin(a) * 0.25
	if portal:
		portal.rotation.y += delta * 0.0
		var dentro: Node3D = portal.get_node("Dentro")
		dentro.rotation.y += delta * (3.0 if portal_aberto else 0.6)
	_animar_riscos(delta)

	if _espera_saida > 0.0:
		_espera_saida -= delta
		if portal_aberto and jogador.global_position.distance_to(portal.global_position) < 2.6:
			_espera_saida = 0.0
		if _espera_saida <= 0.0:
			_voltar_para_arena()
	elif _morreu and _espera_saida <= -0.5:
		pass

	if is_instance_valid(chefe):
		hud.atualizar_chefe(chefe.vida, chefe.vida_maxima, chefe.texto_estado(), chefe.texto_codigo(), chefe.vulneravel())


func _physics_process(delta: float) -> void:
	if jogador == null:
		return
	_mover_projeteis(delta)
	if jogador.esta_morto() or _morreu:
		return
	var p := jogador.global_position
	var chao := altura_do_chao(p.x, p.z)
	if chao > -100.0 and jogador.is_on_floor():
		_ultimo_chao = Vector3(p.x, chao + 0.1, p.z)

	# cristais
	for c in cristais:
		if c.visible and c.global_position.distance_to(p + Vector3(0, 0.8, 0)) < 1.5:
			coletar_cristal(c)

	# correntes ascendentes
	for cor in _correntes:
		cor["recarga"] = maxf(0.0, float(cor["recarga"]) - delta)
		var cp: Vector3 = cor["pos"]
		if float(cor["recarga"]) <= 0.0 and Vector2(p.x - cp.x, p.z - cp.z).length() < float(cor["raio"]) and p.y < cp.y + 1.2:
			cor["recarga"] = 1.6
			_subindo_corrente = 0.75
			texto_flutuante("Corrente de ar!", p + Vector3(0, 2.4, 0), Color("ffffff"))

	# rajadas de vento periódicas
	_tempo_rajada_vento -= delta
	if _tempo_rajada_vento <= 0.0 and _vento_ativo <= 0.0:
		_vento_ativo = 2.2
		_tempo_rajada_vento = randf_range(8.0, 12.0)
		var a := randf() * TAU
		_vento_dir = Vector3(cos(a), 0, sin(a))
		_criar_riscos()
		hud.mostrar_aviso("Rajada de vento! Segure firme.", 1.8)
	if _vento_ativo > 0.0:
		_vento_ativo -= delta
		_empurrar_jogador(_vento_dir * 2.4 * delta)

	# corrente de ar: leva a Lex para cima durante um tempinho (mexer direto
	# na posição, porque a Lex zera a velocidade vertical quando está no chão)
	if _subindo_corrente > 0.0:
		_subindo_corrente -= delta
		jogador.global_position.y += 7.5 * delta
		jogador.velocity.y = 0.0
		if _subindo_corrente <= 0.0:
			jogador.velocity.y = 2.0

	# rede de vento: caiu? volta para o último chão
	if p.y < -7.0:
		jogador.global_position = _ultimo_chao + Vector3(0, 1.5, 0)
		jogador.velocity = Vector3(0, 4.0, 0)
		hud.mostrar_aviso("A rede de vento te trouxe de volta!", 1.6)

	# inimigos
	if not _completa:
		inimigos = inimigos.filter(func(e): return is_instance_valid(e))
		var vivos := 0
		for e in inimigos:
			if not e.morrendo:
				vivos += 1
		_tempo_spawn -= delta
		if _tempo_spawn <= 0.0 and vivos < MAX_INIMIGOS and chefe == null or (_tempo_spawn <= 0.0 and vivos < 2 and is_instance_valid(chefe)):
			_tempo_spawn = 3.2
			criar_inimigo("brisa" if _sorteio.randf() < 0.55 else "rajada", _ponto_de_spawn() + Vector3(0, 0.5, 0))
	_atualizar_missao()


func _criar_riscos() -> void:
	for r in _riscos:
		if is_instance_valid(r):
			r.queue_free()
	_riscos.clear()
	for i in 14:
		var risco := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.06, 0.06, randf_range(1.5, 3.5))
		risco.mesh = caixa
		risco.material_override = _mat(Color(1, 1, 1), Color(1, 1, 1), 0.8, 0.7)
		add_child(risco)
		risco.global_position = jogador.global_position + Vector3(randf_range(-10, 10), randf_range(0.5, 4), randf_range(-10, 10)) - _vento_dir * 8.0
		risco.look_at(risco.global_position + _vento_dir, Vector3.UP) if absf(_vento_dir.dot(Vector3.UP)) < 0.99 else null
		_riscos.append(risco)


func _animar_riscos(delta: float) -> void:
	for r in _riscos:
		if is_instance_valid(r):
			r.global_position += _vento_dir * 16.0 * delta
			if _vento_ativo <= 0.0:
				r.queue_free()
	if _vento_ativo <= 0.0 and not _riscos.is_empty():
		_riscos.clear()


# ======================= FIM =======================

func _voltar_para_arena() -> void:
	_espera_saida = -1.0
	# Mapa da Jornada: mostra a Lex andando da Fase dos Ares até o Castelo.
	if ProgressoJornada.ir_para_mapa_depois_de(get_tree(), id_da_fase()):
		return
	Progresso.guardar(jogador, Progresso.tempo, DadosFases.indice_de(id_da_fase()) + 1)
	get_tree().change_scene_to_file(CENA_PRINCIPAL)


func _ao_morrer() -> void:
	if _morreu:
		return
	_morreu = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.mostrar_fim_de_jogo(Progresso.tempo, jogador.nivel)


func _reiniciar_partida() -> void:
	get_tree().paused = false
	Progresso.ativo = false
	Progresso.atalho_usado = false
	get_tree().change_scene_to_file(CENA_PRINCIPAL)


# ---------- ganchos de teste ----------

func forcar_objetivos_menos_chefe() -> void:
	cristais_coletados = CRISTAIS_META
	abates_ar = INIMIGOS_META
	_atualizar_missao()


func forcar_derrota_do_chefe() -> void:
	if is_instance_valid(chefe):
		chefe._morrer()
