extends Node3D
# ---------------------------------------------------------------------------
# CENÁRIOS HAND-PAINTED 2D (pedido da Larissa em 26/12/2026):
# "Cenários com aparência de pintura digital, texturas artesanais e
# atmosfera de conto de fadas".
#
# A jogabilidade continua a mesma (arena 3D em terceira pessoa, missões,
# chefes, lago/ilha segura da Vila). O que muda é o VISUAL:
#   - o céu vira um panorama 360° pintado à mão (assets/cenarios/handpainted/*_ceu.png),
#     montado a partir da pintura de cada fase;
#   - o chão recebe a textura pintada da fase (shader chao_pintado.gdshader);
#   - Lago Loop, Laços e Castelo ganham cenário próprio: a Vila (casas,
#     barracas, laguinho, montanhas pixel) é escondida e entram enfeites
#     pintados em pé (árvores, lampiões, colunas, tochas...);
#   - a Vila mantém tudo o que é jogável e ganha o céu e o chão pintados.
#
# Este nó é filho da Arena e acompanha a fase atual pelo GerenciadorFases.
# ---------------------------------------------------------------------------

const PASTA := "res://assets/cenarios/handpainted/"

const CENARIOS := {
	"vila": {
		"ceu": "vila_ceu.png", "chao": "vila_chao.png", "metros": 7.0,
		"luz": Color(1.0, 0.98, 0.94), "nevoa": Color(0.98, 0.72, 0.62), "nevoa_longe": 0.55,
		"ambiente": Color(1.0, 0.86, 0.76), "sol": Color(1.0, 0.8, 0.62),
		"esconde_vila": false, "giro_ceu": 90.0,
	},
	"lago": {
		"ceu": "lago_ceu.png", "chao": "lago_chao.png", "metros": 6.0,
		"luz": Color(1.0, 0.96, 0.9), "nevoa": Color(1.0, 0.62, 0.3), "nevoa_longe": 0.6,
		"ambiente": Color(1.0, 0.8, 0.62), "sol": Color(1.0, 0.7, 0.42),
		"esconde_vila": true, "giro_ceu": 90.0, "fade": Vector2(16.0, 34.0),
	},
	"lacos": {
		"ceu": "lacos_ceu.png", "chao": "lacos_chao.png", "metros": 8.0,
		"luz": Color(0.95, 1.0, 0.96), "nevoa": Color(0.36, 0.62, 0.58), "nevoa_longe": 0.6,
		"ambiente": Color(0.7, 0.9, 0.85), "sol": Color(0.7, 0.85, 1.0),
		"esconde_vila": true, "giro_ceu": 90.0, "fade": Vector2(16.0, 34.0),
	},
	"castelo": {
		"ceu": "castelo_ceu.png", "chao": "castelo_chao.png", "metros": 7.0,
		"luz": Color(0.98, 0.96, 1.0), "nevoa": Color(0.16, 0.2, 0.42), "nevoa_longe": 0.6,
		"ambiente": Color(0.62, 0.68, 0.95), "sol": Color(0.62, 0.7, 1.0),
		"esconde_vila": true, "giro_ceu": 90.0, "fade": Vector2(16.0, 34.0),
	},
}

var cenario_atual: String = ""
var _enfeites: Node3D
var _gerenciador: Node
var _chao_original: Material
var _ceu_original: Material


func _ready() -> void:
	_enfeites = Node3D.new()
	_enfeites.name = "EnfeitesPintados"
	add_child(_enfeites)
	var arena := get_parent()
	var visual := arena.get_node_or_null("Chao/Visual") as MeshInstance3D
	if visual:
		_chao_original = visual.get_active_material(0)
	var ambiente := arena.get_node_or_null("Ambiente") as WorldEnvironment
	if ambiente and ambiente.environment and ambiente.environment.sky:
		_ceu_original = ambiente.environment.sky.sky_material
	_gerenciador = arena.get_parent().get_node_or_null("GerenciadorFases")
	if _gerenciador:
		_gerenciador.fase_mudou.connect(_ao_mudar_fase)
	aplicar("vila")


func _process(_delta: float) -> void:
	# Rede de segurança: se a fase mudou sem aviso, acompanha.
	if _gerenciador and _gerenciador.fase_atual >= 0:
		var id: String = DadosFases.FASES[_gerenciador.fase_atual].get("id", "vila")
		if CENARIOS.has(id) and id != cenario_atual:
			aplicar(id)


func _ao_mudar_fase(indice: int, dados: Dictionary) -> void:
	var id: String = dados.get("id", "vila")
	if CENARIOS.has(id):
		aplicar(id)


func aplicar(id: String) -> void:
	if not CENARIOS.has(id):
		return
	cenario_atual = id
	var c: Dictionary = CENARIOS[id]
	var arena := get_parent()

	# --- céu pintado ---
	var ambiente := arena.get_node_or_null("Ambiente") as WorldEnvironment
	if ambiente and ambiente.environment:
		var env: Environment = ambiente.environment
		var ceu_mat := PanoramaSkyMaterial.new()
		ceu_mat.panorama = load(PASTA + c["ceu"])
		ceu_mat.filter = true
		if env.sky == null:
			env.sky = Sky.new()
		env.sky.sky_material = ceu_mat
		env.background_mode = Environment.BG_SKY
		# gira o panorama para o ponto principal da pintura (castelo, pôr do sol,
		# templo) ficar bem na frente da câmera inicial.
		env.sky_rotation = Vector3(0, deg_to_rad(float(c.get("giro_ceu", 0.0))), 0)
		env.ambient_light_color = c["ambiente"]
		env.fog_light_color = c["nevoa"]
		env.fog_density = 0.004
		env.fog_sky_affect = 0.0
	var sol := arena.get_node_or_null("SolPorDoSol") as DirectionalLight3D
	if sol:
		sol.light_color = c["sol"]

	# --- chão pintado ---
	var visual := arena.get_node_or_null("Chao/Visual") as MeshInstance3D
	if visual:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://assets/shaders/chao_pintado.gdshader")
		mat.set_shader_parameter("pintura", load(PASTA + c["chao"]))
		mat.set_shader_parameter("metros_por_tile", c["metros"])
		mat.set_shader_parameter("luz", c["luz"])
		mat.set_shader_parameter("cor_nevoa", c["nevoa"])
		mat.set_shader_parameter("nevoa_longe", c["nevoa_longe"])
		mat.set_shader_parameter("distancia_nevoa", 95.0)
		var fade: Vector2 = c.get("fade", Vector2.ZERO)
		mat.set_shader_parameter("fade_inicio", fade.x)
		mat.set_shader_parameter("fade_fim", fade.y)
		visual.material_override = mat

	# --- Vila escondida nas outras fases ---
	var decoracao := arena.get_node_or_null("Decoracao")
	var esconder: bool = c["esconde_vila"]
	if decoracao:
		decoracao.visible = not esconder
		_ligar_colisoes(decoracao, not esconder)
		# Na Vila, as montanhas e nuvens em pixel tapavam o céu pintado.
		for filho in decoracao.get_children():
			if filho is MeshInstance3D and filho.get_child_count() == 0 and filho.name.begins_with("@"):
				filho.visible = false
	ZonaSegura.lago_da_vila_ativo = not esconder

	_montar_enfeites(id)


func _ligar_colisoes(no: Node, ligar: bool) -> void:
	if no is CollisionShape3D:
		(no as CollisionShape3D).disabled = not ligar
	for filho in no.get_children():
		_ligar_colisoes(filho, ligar)


# ===================== ENFEITES PINTADOS =====================

# Painel curvo com a pintura inteira da fase, em pé atrás da arena.
# O panorama sozinho deixava o castelo pequeno demais, colado no horizonte
# e cortado pela borda de cima da tela; o painel mostra a pintura grande.
func _painel_pintado(id: String, raio: float, altura: float, base: float, arco_graus: float, giro_graus := 0.0, escala := 1.0) -> void:
	var tex: Texture2D = load(PASTA + id + "_fundo.png")
	if tex == null:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados := 48
	var arco := deg_to_rad(arco_graus)
	if altura <= 0.0:
		altura = raio * arco * float(tex.get_height()) / float(tex.get_width())
	altura *= escala
	arco *= escala
	# centro do arco na frente (-Z): ângulo -PI/2
	var inicio := -PI / 2.0 - arco / 2.0 + deg_to_rad(giro_graus)
	for i in lados:
		var a0 := inicio + arco * i / lados
		var a1 := inicio + arco * (i + 1) / lados
		var p0 := Vector3(cos(a0) * raio, 0, sin(a0) * raio)
		var p1 := Vector3(cos(a1) * raio, 0, sin(a1) * raio)
		var u0 := float(i) / lados
		var u1 := float(i + 1) / lados
		var cima := Vector3(0, altura, 0)
		for v in [[p0 + cima, Vector2(u0, 0)], [p0, Vector2(u0, 1)], [p1 + cima, Vector2(u1, 0)],
				[p1 + cima, Vector2(u1, 0)], [p0, Vector2(u0, 1)], [p1, Vector2(u1, 1)]]:
			st.set_uv(v[1])
			st.add_vertex(v[0])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tex
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	st.set_material(m)
	var no := MeshInstance3D.new()
	no.name = "PainelPintado"
	no.mesh = st.commit()
	no.position.y = base
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_enfeites.add_child(no)



func _prop(nome: String, pos: Vector3, altura_m: float, tom := Color.WHITE) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = load(PASTA + "prop_" + nome + ".png")
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.alpha_scissor_threshold = 0.4
	s.shaded = false
	s.modulate = tom
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var px := altura_m / float(s.texture.get_height())
	s.pixel_size = px
	s.position = pos + Vector3(0, altura_m / 2.0, 0)
	_enfeites.add_child(s)
	return s


func _solido(pos: Vector3, raio: float, altura: float) -> void:
	var corpo := StaticBody3D.new()
	corpo.position = pos + Vector3(0, altura / 2.0, 0)
	var forma := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = raio
	cil.height = altura
	forma.shape = cil
	corpo.add_child(forma)
	_enfeites.add_child(corpo)


func _anel_de_enfeites(nome: String, quantidade: int, raio_min: float, raio_max: float,
		altura_min: float, altura_max: float, semente: int, solido := 0.0, tom := Color.WHITE,
		abrir_frente := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	for i in quantidade:
		var a := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / float(quantidade)
		var r := rng.randf_range(raio_min, raio_max)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		# Deixa livre a frente (-Z), onde a pintura mostra o castelo.
		if abrir_frente and p.z < 0.0 and absf(p.x) < 34.0:
			continue
		var alt := rng.randf_range(altura_min, altura_max)
		var s := _prop(nome, p, alt, tom)
		if rng.randf() < 0.5:
			s.flip_h = true
		if solido > 0.0:
			_solido(p, solido * alt / altura_max, alt * 0.6)


func _montar_enfeites(id: String) -> void:
	for f in _enfeites.get_children():
		f.queue_free()
	_enfeites.visible = true
	match id:
		"lago":
			# a pintura do lago (água dourada, píeres, barco, castelo no horizonte)
			# fica em pé atrás da arena, para a água aparecer além do píer
			_painel_pintado("lago", 95.0, 100.0, -76.0, 162.0, 0.0)
			# píer de madeira: lampiões e juncos na beirada, longe do meio da luta
			_anel_de_enfeites("lampiao", 10, 30.0, 46.0, 4.2, 5.2, 11)
			_anel_de_enfeites("junco", 26, 34.0, 62.0, 1.6, 2.6, 12)
			_anel_de_enfeites("lampiao", 6, 56.0, 66.0, 5.0, 6.0, 13)
		"lacos":
			_painel_pintado("lacos", 95.0, 108.0, -84.0, 120.0, 0.0)
			_anel_de_enfeites("arvore_lacos", 22, 36.0, 64.0, 9.0, 14.0, 21, 0.9)
			_anel_de_enfeites("coluna", 8, 26.0, 34.0, 5.5, 7.0, 22, 0.7)
			_anel_de_enfeites("arvore_lacos", 10, 64.0, 80.0, 14.0, 18.0, 23)
			_vagalumes(Color(0.75, 1.0, 0.45))
		"castelo":
			_painel_pintado("castelo", 95.0, 112.0, -88.0, 155.0, -18.0)
			_anel_de_enfeites("tocha", 10, 24.0, 40.0, 2.4, 3.0, 31)
			_anel_de_enfeites("pinheiro_noite", 24, 42.0, 66.0, 8.0, 12.0, 32, 0.6, Color.WHITE, true)
			_anel_de_enfeites("pinheiro_noite", 14, 66.0, 84.0, 12.0, 16.0, 33, 0.0, Color.WHITE, true)
		"vila":
			pass


func _vagalumes(cor: Color) -> void:
	var p := GPUParticles3D.new()
	p.amount = 90
	p.lifetime = 7.0
	p.visibility_aabb = AABB(Vector3(-70, -2, -70), Vector3(140, 14, 140))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(55, 2.5, 55)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.5
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.22)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = cor
	var brilho: Texture2D = load("res://assets/sprites/cenario/brilho_verde.png")
	if brilho:
		m.albedo_texture = brilho
	q.material = m
	p.draw_pass_1 = q
	p.position = Vector3(0, 1.6, 0)
	_enfeites.add_child(p)
