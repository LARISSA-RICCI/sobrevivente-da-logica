extends Area3D
# ---------------------------------------------------------------------------
# PERGAMINHO COLETÁVEL (arena 3D): um Sprite3D em pixel art que flutua,
# gira devagar e pulsa um brilho. Quando a Lex encosta, avisa o gerenciador.
# Só a fase da Vila cria estes nós (ver gerenciador_pergaminhos.gd).
# ---------------------------------------------------------------------------

signal coletado(pergaminho: Area3D)

const PIXEL := 0.022
const ALTURA := 1.15          # metros acima do chão (centro do sprite)
const RAIO := 1.25            # metros para pegar

var dados: Dictionary = {}
var pego: bool = false
var coletavel: bool = false   # o gerenciador liga depois do tutorial

var _relogio: float = 0.0
var _visual: Sprite3D
var _brilho: Sprite3D
var _pista: Node3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2          # só detecta a jogadora
	monitoring = true
	monitorable = false
	add_to_group("pergaminhos")
	_relogio = randf() * TAU
	_montar_visual()
	_montar_colisao()
	body_entered.connect(_ao_encostar)


func _montar_visual() -> void:
	var id: String = str(dados.get("id", "int"))
	var textura: Texture2D = load("res://assets/sprites/itens/pergaminho_mundo_%s.png" % id)
	_visual = Sprite3D.new()
	_visual.name = "Visual"
	_visual.texture = textura
	_visual.pixel_size = PIXEL
	_visual.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_visual.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_visual.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_visual.shaded = false
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.position = Vector3(0, ALTURA, 0)
	add_child(_visual)

	_brilho = Sprite3D.new()
	_brilho.name = "Brilho"
	_brilho.texture = load("res://assets/sprites/itens/brilho_pergaminho.png")
	_brilho.pixel_size = PIXEL * 2.0
	_brilho.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_brilho.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_brilho.shaded = false
	_brilho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Somado à cor de fundo: o halo "acende" sem tampar o pergaminho.
	_brilho.modulate = Color(1, 0.9, 0.4, 0.55)
	_brilho.position = Vector3(0, ALTURA, 0)
	_brilho.render_priority = -1
	add_child(_brilho)
	# O brilho precisa ficar atrás; no Compatibility o additive é no material.
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = _brilho.texture
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_color = Color(1, 0.92, 0.45, 0.7)
	_brilho.material_override = mat

	if dados.get("escondido", false) and dados.has("pista"):
		_criar_pista()


func _montar_colisao() -> void:
	var forma := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = RAIO
	forma.shape = esfera
	forma.position = Vector3(0, ALTURA, 0)
	add_child(forma)


# Pista do pergaminho ESCONDIDO: um brilho e faíscas na borda da barraca,
# para ela desconfiar que tem coisa atrás.
func _criar_pista() -> void:
	_pista = Node3D.new()
	_pista.name = "Pista"
	_pista.top_level = true   # não herda o movimento do pergaminho
	add_child(_pista)
	# A pista fica num ponto do mundo (borda da barraca), não em cima do pergaminho.
	_pista.global_position = dados["pista"]

	var halo := Sprite3D.new()
	halo.texture = load("res://assets/sprites/itens/brilho_pergaminho.png")
	halo.pixel_size = PIXEL * 2.4
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	halo.shaded = false
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.position = Vector3(0, 1.3, 0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = halo.texture
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_color = Color(1, 0.85, 0.3, 0.85)
	halo.material_override = mat
	halo.name = "HaloPista"
	_pista.add_child(halo)

	for i in 4:
		var f := Sprite3D.new()
		f.texture = load("res://assets/sprites/itens/faisca_pergaminho.png")
		f.pixel_size = PIXEL * 0.9
		f.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		f.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		f.shaded = false
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.set_meta("fase", i * 0.4)
		f.set_meta("raio", 0.25 + i * 0.08)
		f.name = "Faisca%d" % i
		_pista.add_child(f)


func _process(delta: float) -> void:
	if pego:
		return
	_relogio += delta
	# Flutua e gira devagar (FIXED_Y deixa ver a "folha" virando um pouco).
	var base := ALTURA + sin(_relogio * 2.2) * 0.12
	_visual.position.y = base
	_visual.rotation.y = sin(_relogio * 0.7) * 0.35
	_brilho.position.y = base
	var pulso := 0.45 + 0.25 * (0.5 + 0.5 * sin(_relogio * 3.0))
	if _brilho.material_override:
		_brilho.material_override.albedo_color.a = pulso
	if _pista:
		_animar_pista()


func _animar_pista() -> void:
	var halo := _pista.get_node_or_null("HaloPista")
	if halo and halo is Sprite3D and halo.material_override:
		halo.material_override.albedo_color.a = 0.5 + 0.4 * (0.5 + 0.5 * sin(_relogio * 3.4))
	for f in _pista.get_children():
		if not f is Sprite3D or not f.name.begins_with("Faisca"):
			continue
		var fase: float = f.get_meta("fase")
		var raio: float = f.get_meta("raio")
		var t := fmod(_relogio * 1.3 + fase, 1.0)
		var ang := _relogio * 2.0 + fase * 5.0
		f.position = Vector3(cos(ang) * raio, 0.9 + t * 1.1, sin(ang) * raio)
		f.modulate.a = 1.0 - t
		f.pixel_size = PIXEL * (0.7 + (1.0 - t) * 0.5)


func _ao_encostar(corpo: Node3D) -> void:
	if pego or not coletavel:
		return
	if not corpo.is_in_group("jogador"):
		return
	pego = true
	set_deferred("monitoring", false)
	coletado.emit(self)
	if _pista:
		_pista.visible = false
	var t := create_tween().set_parallel()
	t.tween_property(self, "position:y", position.y + 1.2, 0.3)
	t.tween_property(_visual, "modulate:a", 0.0, 0.3)
	t.tween_property(_brilho, "modulate:a", 0.0, 0.3)
	t.chain().tween_callback(queue_free)


func id_tipo() -> String:
	return str(dados.get("id", ""))


func eh_obrigatorio() -> bool:
	return bool(dados.get("obrigatorio", true))


func eh_escondido() -> bool:
	return bool(dados.get("escondido", false))
