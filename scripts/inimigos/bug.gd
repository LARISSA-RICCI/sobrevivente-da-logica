extends CharacterBody3D
# ---------------------------------------------------------------------------
# BUG: o inimigo básico. Ele persegue a jogadora e causa dano ao encostar.
# (Todo programador conhece esse inimigo. 🐛)
#
# Mesma lógica da versão 2D, agora em 3D: anda no chão (X e Z), olha para
# a jogadora com look_at e dá uns pulinhos enquanto anda.
# ---------------------------------------------------------------------------

@export var velocidade: float = 2.6           # metros por segundo
@export var vida: int = 3
@export var dano: int = 8                     # dano causado ao encostar
@export var intervalo_dano: float = 0.8       # tempo entre um golpe e outro
@export var distancia_ataque: float = 1.1     # a que distância ele "encosta"
@export var cena_gema: PackedScene            # gema de XP que ele solta ao morrer

var _jogador: Node3D
var _recarga: float = 0.0
var _morrendo: bool = false
var _tempo: float = 0.0

@onready var modelo: Node3D = $Modelo
# Material branco transparente que aparece por cima do bug quando leva dano.
var _material_piscar := StandardMaterial3D.new()


func _ready() -> void:
	# Etiqueta para a jogadora (e o ataque automático) encontrarem os inimigos.
	add_to_group("inimigos")
	# Procura quem tem a etiqueta "jogador".
	_jogador = get_tree().get_first_node_in_group("jogador")
	# Cada bug anda numa velocidade um pouquinho diferente, para não virarem um bolo só.
	velocidade *= randf_range(0.85, 1.15)
	_tempo = randf() * TAU   # cada um pula num ritmo diferente

	_material_piscar.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material_piscar.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material_piscar.albedo_color = Color(1, 1, 1, 0.0)


func _physics_process(delta: float) -> void:
	# is_instance_valid evita erro caso a jogadora não exista mais.
	if _morrendo or not is_instance_valid(_jogador):
		return

	# Vetor que aponta de mim até a jogadora (ignorando a altura).
	var ate_jogador: Vector3 = _jogador.global_position - global_position
	ate_jogador.y = 0.0
	var distancia := ate_jogador.length()

	# normalized() deixa o vetor com tamanho 1: só a direção.
	var direcao := ate_jogador.normalized()
	velocity = direcao * velocidade
	move_and_slide()

	# Olha para a jogadora (look_at faz a frente, -Z, apontar para o alvo).
	if distancia > 0.1:
		var alvo := global_position + direcao
		modelo.look_at(alvo, Vector3.UP)

	# Pulinhos enquanto anda.
	_tempo += delta * 10.0
	modelo.position.y = absf(sin(_tempo)) * 0.12

	# Contagem regressiva do tempo de recarga do golpe.
	_recarga -= delta
	if distancia < distancia_ataque and _recarga <= 0.0:
		_jogador.receber_dano(dano)
		_recarga = intervalo_dano


# Chamada pelo projétil quando ele acerta este inimigo.
func receber_dano(quantidade: int) -> void:
	if _morrendo:
		return
	vida -= quantidade
	_piscar()
	if vida <= 0:
		_morrer()


# Pisca em branco rapidinho e "amassa" para mostrar que levou dano.
func _piscar() -> void:
	for peca in modelo.find_children("*", "MeshInstance3D"):
		peca.material_overlay = _material_piscar
	_material_piscar.albedo_color.a = 0.8
	var tween := create_tween()
	tween.tween_property(_material_piscar, "albedo_color:a", 0.0, 0.12)
	modelo.scale = Vector3(1.25, 0.75, 1.25)
	create_tween().tween_property(modelo, "scale", Vector3.ONE, 0.15)


func _morrer() -> void:
	_morrendo = true
	# Solta a gema de XP (se a cena da gema foi configurada).
	if cena_gema != null:
		var gema := cena_gema.instantiate()
		gema.position = global_position + Vector3(0, 0.5, 0)
		# call_deferred = "faça isso no fim do quadro". Necessário porque
		# estamos no meio de um cálculo de física e o Godot não deixa criar
		# objetos físicos nesse instante.
		get_parent().call_deferred("add_child", gema)
	queue_free()   # remove o inimigo do jogo
