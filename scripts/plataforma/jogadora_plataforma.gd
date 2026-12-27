extends CharacterBody3D
# ---------------------------------------------------------------------------
# JOGADORA NA FASE DE PLATAFORMA 3D VISTA DE LADO.
#
# O mundo é 3D, mas ela só anda no plano X/Y (o eixo z fica travado em 0),
# como num jogo de plataforma clássico. A Lex é um Sprite3D (a mesma folha
# de pixel art do 2D: parada, andando, pulando, caindo) que vira para o
# lado em que ela anda.
#
# Controles: ←/→ ou A/D andam · Espaço, W ou ↑ pulam (ação "pular").
# No celular, os botões de toque "apertam" essas mesmas ações.
#
# Truques de "pulo gostoso" (os MESMOS números do 2D, só que em metros:
# 32 pixels do 2D = 1 metro aqui, então a sensação do pulo é igual):
#   - ALTURA VARIÁVEL: soltou o botão no meio do pulo = pulo mais baixo.
#   - COYOTE TIME: ainda dá para pular uns instantes depois de sair da beirada
#     (igual ao coiote do desenho, que só cai quando percebe).
#   - BUFFER DE PULO: apertou um pouquinho ANTES de encostar no chão? O pulo
#     sai assim que ela pisa.
#
# A origem do nó (posição) fica nos PÉS dela. y = para cima.
# ---------------------------------------------------------------------------

signal pulou

const PX := 1.0 / 32.0

@export var velocidade: float = 190.0 * PX      # metros por segundo
@export var aceleracao: float = 1500.0 * PX
@export var atrito: float = 1900.0 * PX
@export var gravidade: float = 1400.0 * PX
@export var forca_pulo: float = 560.0 * PX
@export var corte_do_pulo: float = 0.45     # soltou o botão: a subida cai para 45%
@export var tempo_coyote: float = 0.1
@export var tempo_buffer: float = 0.12
@export var queda_maxima: float = 720.0 * PX

var fase: Node                   # a fase (para saber onde estão as plataformas finas)
var travada: bool = false        # true = não aceita controles (fim da fase)
var _coyote: float = 0.0
var _buffer: float = 0.0
var _invulneravel: float = 0.0
var _relogio: float = 0.0
var _estava_no_chao: bool = true
var _caixa_corpo := Vector3(20.0 * PX, 60.0 * PX, 0.5)

var pivo: Node3D                 # gira/estica a partir dos pés
var sprite: Sprite3D
var _sombra: MeshInstance3D


func _ready() -> void:
	add_to_group("jogadora_plataforma")
	collision_layer = 2
	collision_mask = 1
	axis_lock_linear_z = true          # nada de sair do "trilho" da fase
	floor_snap_length = 6.0 * PX
	floor_stop_on_slope = true
	pivo = Node3D.new()
	add_child(pivo)
	sprite = Sprite3D.new()
	sprite.texture = load("res://assets/sprites/plataforma/jogadora.png")
	sprite.hframes = 8
	sprite.pixel_size = PX
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = false
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.position = Vector3(0, 38.0 * PX, 0.05)       # desenho para cima: pés na origem
	# Igual ao 2D (onde ela ficava "por cima" dos tiles): o desenho é mais
	# largo/alto que a caixa de colisão, então sem isto o cabelo "entraria"
	# nos blocos { } quando ela bate a cabeça neles.
	sprite.no_depth_test = true
	sprite.render_priority = 10
	pivo.add_child(sprite)
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = _caixa_corpo
	forma.shape = caixa
	forma.position = Vector3(0, 31.0 * PX, 0)
	add_child(forma)
	_criar_sombra()


# Sombra "bolha" (a mesma da arena) que fica no chão embaixo dela,
# mesmo quando está pulando: ajuda MUITO a mirar o pouso em 3D.
func _criar_sombra() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/sprites/sombra.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var plano := PlaneMesh.new()
	plano.size = Vector2(0.9, 0.45)
	plano.material = mat
	_sombra = MeshInstance3D.new()
	_sombra.mesh = plano
	_sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sombra.top_level = true
	add_child(_sombra)


func _physics_process(delta: float) -> void:
	_relogio += delta
	var direcao := 0.0 if travada else Input.get_axis("mover_esquerda", "mover_direita")

	# 1) andar (acelera e freia aos pouquinhos)
	if direcao != 0.0:
		velocity.x = move_toward(velocity.x, direcao * velocidade, aceleracao * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, atrito * delta)

	# 2) coyote time e buffer de pulo
	if is_on_floor():
		_coyote = tempo_coyote
	else:
		_coyote -= delta
	if not travada and Input.is_action_just_pressed("pular"):
		_buffer = tempo_buffer
	else:
		_buffer -= delta
	if _buffer > 0.0 and _coyote > 0.0:
		velocity.y = forca_pulo
		_buffer = 0.0
		_coyote = 0.0
		_esticar(Vector3(0.8, 1.2, 1.0))
		pulou.emit()
	# altura variável: soltou o botão subindo = corta o pulo
	if Input.is_action_just_released("pular") and velocity.y > 0.0:
		velocity.y *= corte_do_pulo

	# 3) gravidade (um pouco mais forte caindo: o pulo fica mais "firme")
	var g := gravidade * (1.25 if velocity.y < 0.0 else 1.0)
	velocity.y = maxf(velocity.y - g * delta, -queda_maxima)
	velocity.z = 0.0
	_atualizar_plataformas_finas()
	move_and_slide()
	position.z = 0.0

	# 4) bateu a cabeça em algo? Se for um bloco de código, ele "acorda"
	if is_on_ceiling():
		for i in get_slide_collision_count():
			var c := get_slide_collision(i)
			if c.get_normal().y < -0.5 and c.get_collider() and c.get_collider().has_method("bater"):
				c.get_collider().bater()

	# 5) pousou: "amassadinha" de leve
	if is_on_floor() and not _estava_no_chao:
		_esticar(Vector3(1.2, 0.82, 1.0))
	_estava_no_chao = is_on_floor()
	pivo.scale = pivo.scale.lerp(Vector3.ONE, minf(1.0, 12.0 * delta))

	_animar(direcao)
	_mover_sombra()
	if _invulneravel > 0.0:
		_invulneravel -= delta
		sprite.visible = int(_invulneravel * 16.0) % 2 == 0
	else:
		sprite.visible = true


# PLATAFORMAS FINAS ("="): no 3D do Godot não existe colisão "de mão única"
# como no 2D, então a gente faz na mão: ela só "enxerga" essas plataformas
# quando está caindo E não está dentro de nenhuma (veio de cima).
func _atualizar_plataformas_finas() -> void:
	var segura := velocity.y <= 0.0
	if segura and fase:
		# (a caixa de colisão começa 1 px acima dos pés; a folga evita
		#  "soltar" a plataforma quando ela está em pé em cima dela)
		var corpo := AABB(global_position + Vector3(-_caixa_corpo.x / 2.0, 0.08, -0.2), Vector3(_caixa_corpo.x, _caixa_corpo.y - 0.08, 0.4))
		for caixa: AABB in fase.plataformas_finas:
			if caixa.intersects(corpo):
				segura = false
				break
	set_collision_mask_value(4, segura)


# Quadros da folha jogadora.png: 0 parada, 1-4 andando, 5 pulo, 6 queda, 7 de frente
func _animar(direcao: float) -> void:
	if travada:
		sprite.frame = 7
		return
	if direcao != 0.0:
		sprite.flip_h = direcao < 0.0
	if not is_on_floor():
		sprite.frame = 5 if velocity.y > 0.0 else 6
	elif absf(velocity.x) > 20.0 * PX:
		sprite.frame = 1 + int(_relogio * 10.0) % 4
	else:
		sprite.frame = 0


# A sombra desce até o chão que estiver embaixo (raio para baixo).
func _mover_sombra() -> void:
	var espaco := get_world_3d().direct_space_state
	var de := global_position + Vector3(0, 0.3, 0)
	var consulta := PhysicsRayQueryParameters3D.create(de, de + Vector3(0, -12, 0), collision_mask)
	var acerto := espaco.intersect_ray(consulta)
	if acerto.is_empty():
		_sombra.visible = false
		return
	_sombra.visible = true
	var queda: float = de.y - acerto.position.y
	_sombra.global_position = Vector3(global_position.x, acerto.position.y + 0.02, 0.0)
	var s := clampf(1.0 - queda * 0.08, 0.45, 1.0)       # mais alto = sombra menor
	_sombra.scale = Vector3(s, 1, s)


func _esticar(escala: Vector3) -> void:
	pivo.scale = escala


# Pisou numa joaninha: quica (mais alto se estiver segurando o pulo).
func quicar() -> void:
	velocity.y = forca_pulo * (0.95 if Input.is_action_pressed("pular") else 0.6)
	_esticar(Vector3(0.85, 1.15, 1.0))


# Encostou de lado num inimigo: é empurrada e fica piscando um pouco.
func levar_golpe(de_onde_x: float) -> bool:
	if _invulneravel > 0.0:
		return false
	_invulneravel = 1.2
	velocity = Vector3(signf(global_position.x - de_onde_x) * 260.0 * PX, 280.0 * PX, 0.0)
	return true


func esta_invulneravel() -> bool:
	return _invulneravel > 0.0


func reaparecer(ponto: Vector3) -> void:
	global_position = ponto
	velocity = Vector3.ZERO
	_invulneravel = 1.2
