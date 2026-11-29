extends CharacterBody3D
# ---------------------------------------------------------------------------
# JOGADOR: a protagonista do jogo (agora em 3D!).
#
# O que este script faz:
#   1. Move a personagem com WASD, setas ou o joystick virtual (toque).
#      O movimento é RELATIVO À CÂMERA: "para frente" é sempre para onde a
#      câmera está olhando. Assim, segurando W, ela anda "para dentro" da
#      tela e a gente vê as costas dela (estilo terceira pessoa).
#   2. Vira o modelo para a direção em que está andando (o modelo usa esse
#      giro para escolher se mostra as costas, o lado ou a frente dela).
#   3. Guarda a vida (HP) e recebe dano dos inimigos.
#   4. Guarda o XP e o nível, e fica mais forte quando sobe de nível.
#
# "extends CharacterBody3D" = um corpo 3D controlado por código, ótimo
# para personagens que andam e colidem com paredes e chão.
# ---------------------------------------------------------------------------

# "signal" é um aviso que este nó manda para quem quiser ouvir.
# A tela (HUD) escuta esses avisos para atualizar as barras.
signal vida_mudou(vida_atual: int, vida_maxima: int)
signal xp_mudou(xp_atual: int, xp_necessario: int, nivel: int)
signal morreu

# "@export" faz a variável aparecer no painel Inspetor do Godot,
# assim você pode mudar os valores sem mexer no código.
@export var velocidade: float = 5.5          # metros por segundo
@export var velocidade_giro: float = 12.0    # quão rápido ela vira para onde anda
@export var gravidade: float = 20.0
@export var vida_maxima: int = 100
@export var tempo_invulneravel: float = 0.5  # segundos sem levar dano após um golpe

var vida: int = 0
var xp: int = 0
var nivel: int = 1
var xp_necessario: int = 5   # XP para chegar ao nível 2

var _morto: bool = false
var _invulneravel: float = 0.0

# "@onready" pega o nó filho só depois que a cena está pronta.
@onready var modelo: Node3D = $Modelo
@onready var camera: Node3D = $CameraOmbro
@onready var ataque: Node = $AtaqueAutomatico


# _ready roda UMA vez, quando o nó entra no jogo.
func _ready() -> void:
	# Grupos são "etiquetas". Os inimigos procuram quem tem a etiqueta "jogador".
	add_to_group("jogador")
	vida = vida_maxima


# _physics_process roda 60 vezes por segundo.
# "delta" é o tempo (em segundos) desde a última vez.
func _physics_process(delta: float) -> void:
	# 1) Lê as teclas: devolve um Vector2, por exemplo (0, -1) = W (para cima).
	#    O joystick virtual "aperta" essas mesmas ações.
	var entrada := Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")

	# 2) Transforma em direção 3D no chão (X = lados, Z = frente/trás)...
	var direcao := Vector3(entrada.x, 0.0, entrada.y)
	# ...e gira essa direção junto com a câmera (rotação em volta do eixo Y).
	direcao = direcao.rotated(Vector3.UP, camera.rotation.y)

	# 3) Velocidade no chão + gravidade (para ela ficar grudada no chão).
	velocity.x = direcao.x * velocidade
	velocity.z = direcao.z * velocidade
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= gravidade * delta
	move_and_slide()   # move o corpo usando a "velocity" e resolve colisões

	# 4) Vira o modelo para onde ela está andando.
	if direcao.length() > 0.1:
		# atan2 calcula o ângulo da direção. O sinal de menos é porque a
		# frente do modelo aponta para -Z.
		var angulo_alvo := atan2(-direcao.x, -direcao.z)
		# lerp_angle = girar "aos pouquinhos" até o ângulo alvo (fica suave).
		modelo.rotation.y = lerp_angle(modelo.rotation.y, angulo_alvo, velocidade_giro * delta)

	# 5) Animação: troca a imagem (costas/lado/frente) e anima o andar.
	modelo.animar(minf(direcao.length(), 1.0), delta)

	# 6) Pisca enquanto está invulnerável (depois de levar dano).
	if _invulneravel > 0.0:
		_invulneravel -= delta
		modelo.visible = int(_invulneravel * 20.0) % 2 == 1
	else:
		modelo.visible = true


# Chamada pelos inimigos quando encostam na personagem.
func receber_dano(quantidade: int) -> void:
	if _morto or _invulneravel > 0.0:
		return
	vida = maxi(vida - quantidade, 0)
	_invulneravel = tempo_invulneravel
	vida_mudou.emit(vida, vida_maxima)
	if vida <= 0:
		_morrer()


# Chamada pelas gemas de XP quando a personagem as coleta.
func ganhar_xp(quantidade: int) -> void:
	if _morto:
		return
	xp += quantidade
	# "while": repete enquanto a condição for verdadeira.
	# Assim, se ganhar XP suficiente para subir 2 níveis de uma vez, sobe os dois.
	while xp >= xp_necessario:
		xp -= xp_necessario
		_subir_de_nivel()
	xp_mudou.emit(xp, xp_necessario, nivel)


# Cada nível deixa a personagem um pouco mais forte.
# (No futuro, aqui você escolhe um "conceito de programação" como upgrade.)
func _subir_de_nivel() -> void:
	nivel += 1
	xp_necessario = int(xp_necessario * 1.4) + 2   # cada nível pede mais XP
	vida_maxima += 10
	vida = vida_maxima                             # recupera toda a vida
	ataque.acelerar(0.92)                          # ataca ~8% mais rápido
	vida_mudou.emit(vida, vida_maxima)


# Manda o estado atual para a HUD (usado quando o jogo começa).
func emitir_estado() -> void:
	vida_mudou.emit(vida, vida_maxima)
	xp_mudou.emit(xp, xp_necessario, nivel)


# Ponto de onde saem os tiros e para onde as gemas voam (o peito dela).
func ponto_central() -> Vector3:
	return global_position + Vector3(0, 1.1, 0)


func _morrer() -> void:
	_morto = true
	modelo.visible = true
	set_physics_process(false)   # para de processar movimento
	morreu.emit()


func esta_morto() -> bool:
	return _morto
