extends CharacterBody3D
# ---------------------------------------------------------------------------
# BUG: o inimigo básico. Ele persegue a jogadora e causa dano ao encostar.
# (Todo programador conhece esse inimigo. 🐛)
#
# Anda no chão (X e Z) atrás da jogadora e dá uns pulinhos enquanto anda.
# O visual é um sprite pixel art de 4 quadros (assets/sprites/inimigos/bug.png,
# gerado por scripts/ferramentas/gerar_pixel_art.py) que sempre olha para a
# câmera, como a personagem.
#
# Se entrar na água do laguinho, afunda e some SEM soltar gema (zona segura).
# Bugs de treino (dano 0) não afundam.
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
var _empurrao: Vector3 = Vector3.ZERO         # velocidade extra de um chute (vai diminuindo)
var _afogando: bool = false

@onready var modelo: Node3D = $Modelo
@onready var sprite: Sprite3D = $Modelo/Sprite


func _ready() -> void:
	# Etiqueta para a jogadora (e o ataque automático) encontrarem os inimigos.
	add_to_group("inimigos")
	# Procura quem tem a etiqueta "jogador".
	_jogador = get_tree().get_first_node_in_group("jogador")
	# Cada bug anda numa velocidade um pouquinho diferente, para não virarem um bolo só.
	velocidade *= randf_range(0.85, 1.15)
	_tempo = randf() * TAU   # cada um pula num ritmo diferente


func _physics_process(delta: float) -> void:
	# is_instance_valid evita erro caso a jogadora não exista mais.
	if _morrendo or _afogando or not is_instance_valid(_jogador):
		return

	# Bugs de treino (dano 0) não afundam, para o tutorial não quebrar.
	if dano > 0 and ZonaSegura.na_agua(global_position):
		_afogar()
		return

	# Vetor que aponta de mim até a jogadora (ignorando a altura).
	var ate_jogador: Vector3 = _jogador.global_position - global_position
	ate_jogador.y = 0.0
	var distancia := ate_jogador.length()

	# normalized() deixa o vetor com tamanho 1: só a direção.
	var direcao := ate_jogador.normalized()
	velocity = direcao * velocidade + _empurrao
	move_and_slide()
	# O empurrão do chute vai "freando" até sumir (move_toward = chegar perto aos poucos).
	_empurrao = _empurrao.move_toward(Vector3.ZERO, 28.0 * delta)

	# Pulinhos enquanto anda e troca de quadro (perninhas mexendo).
	_tempo += delta * 10.0
	modelo.position.y = absf(sin(_tempo)) * 0.12
	sprite.frame = int(_tempo * 0.8) % sprite.hframes

	# Contagem regressiva do tempo de recarga do golpe.
	_recarga -= delta
	# (dano 0 = bug de treino do tutorial: encosta, mas não machuca)
	if distancia < distancia_ataque and _recarga <= 0.0 and dano > 0:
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


# Pisca bem claro rapidinho e "amassa" para mostrar que levou dano.
# (modulate multiplica as cores do sprite: valores acima de 1 clareiam.)
func _piscar() -> void:
	sprite.modulate = Color(4, 4, 4)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.12)
	modelo.scale = Vector3(1.25, 0.75, 1.25)
	create_tween().tween_property(modelo, "scale", Vector3.ONE, 0.15)


# Chamada pelo chute da jogadora: joga o bug para longe dela.
# 'impulso' é uma velocidade (metros por segundo) que diminui sozinha.
func empurrar(impulso: Vector3) -> void:
	impulso.y = 0.0
	_empurrao = impulso



func esta_afogando() -> bool:
	return _afogando


# Caiu na água: afunda e some, SEM soltar gema de XP (não vira farm).
func _afogar() -> void:
	if _afogando or _morrendo:
		return
	_afogando = true
	_morrendo = true
	collision_layer = 0
	collision_mask = 0
	# Recorte alfa do sprite pulava o fade; aqui ele some aos poucos.
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_respingo()
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "global_position:y", global_position.y - 1.3, 0.7)
	tween.tween_property(modelo, "scale", Vector3(0.25, 0.15, 0.25), 0.7)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.7)
	tween.chain().tween_callback(queue_free)


# Respingo baratinho: 6 gotinhas brancas que pulam e somem.
func _respingo() -> void:
	# No modo headless não tem renderer de verdade: pular o respingo evita um erro
	# inofensivo do servidor dummy e deixa o teste mais limpo.
	if DisplayServer.get_name() == "headless":
		return
	var pai := get_parent()
	if pai == null:
		return
	var origem := global_position
	origem.y = 0.12
	for i in 6:
		var gota := MeshInstance3D.new()
		var malha := QuadMesh.new()
		malha.size = Vector2(0.16, 0.16)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.88, 0.97, 1.0, 0.95)
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		malha.material = mat
		gota.mesh = malha
		gota.position = origem
		gota.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pai.add_child(gota)
		var dir := Vector3(cos(TAU * i / 6.0), 0.8, sin(TAU * i / 6.0)) * 0.65
		var tw := gota.create_tween()
		tw.tween_property(gota, "position", origem + dir, 0.35)
		tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.35)
		tw.tween_callback(gota.queue_free)


func _morrer() -> void:
	_morrendo = true
	# Avisa quem conta os bugs derrotados (missões: "Derrote 15 bugs").
	# Bugs de treino do tutorial (dano 0) não contam.
	if dano > 0 and is_inside_tree():
		get_tree().call_group("contadores_de_abates", "ao_abate", self)
	# Solta a gema de XP (se a cena da gema foi configurada).
	if cena_gema != null:
		var gema := cena_gema.instantiate()
		gema.position = global_position + Vector3(0, 0.5, 0)
		# call_deferred = "faça isso no fim do quadro". Necessário porque
		# estamos no meio de um cálculo de física e o Godot não deixa criar
		# objetos físicos nesse instante.
		get_parent().call_deferred("add_child", gema)
	queue_free()   # remove o inimigo do jogo
