extends CharacterBody2D
# ---------------------------------------------------------------------------
# JOGADOR: a protagonista do jogo.
#
# O que este script faz:
#   1. Move a personagem com WASD, setas ou o joystick virtual (toque).
#   2. Guarda a vida (HP) e recebe dano dos inimigos.
#   3. Guarda o XP e o nível, e fica mais forte quando sobe de nível.
#
# "extends CharacterBody2D" significa que este nó é um corpo 2D controlado
# por código (ótimo para personagens que andam).
# ---------------------------------------------------------------------------

# "signal" é um aviso que este nó manda para quem quiser ouvir.
# A tela (HUD) escuta esses avisos para atualizar as barras.
signal vida_mudou(vida_atual: int, vida_maxima: int)
signal xp_mudou(xp_atual: int, xp_necessario: int, nivel: int)
signal morreu

# "@export" faz a variável aparecer no painel Inspetor do Godot,
# assim você pode mudar os valores sem mexer no código.
@export var velocidade: float = 90.0       # pixels por segundo
@export var vida_maxima: int = 100
@export var tempo_invulneravel: float = 0.5 # segundos sem levar dano após um golpe

var vida: int = 0
var xp: int = 0
var nivel: int = 1
var xp_necessario: int = 5   # XP para chegar ao nível 2

var _morto: bool = false
var _invulneravel: float = 0.0
var _tempo: float = 0.0       # relógio usado na animaçãozinha de andar

# "@onready" pega o nó filho só depois que a cena está pronta.
@onready var sprite: Sprite2D = $Sprite2D
@onready var ataque: Node = $AtaqueAutomatico


# _ready roda UMA vez, quando o nó entra no jogo.
func _ready() -> void:
	# Grupos são "etiquetas". Os inimigos procuram quem tem a etiqueta "jogador".
	add_to_group("jogador")
	vida = vida_maxima


# _physics_process roda várias vezes por segundo (60 por padrão).
# "delta" é o tempo (em segundos) desde a última vez.
func _physics_process(delta: float) -> void:
	# Lê as teclas e devolve uma direção, por exemplo (1, 0) = direita.
	# Funciona também com o joystick virtual, que "aperta" essas mesmas ações.
	var direcao := Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")

	velocity = direcao * velocidade
	move_and_slide()   # move o corpo usando a "velocity"

	_animar(direcao, delta)

	# Contagem regressiva da invulnerabilidade (piscar depois de levar dano).
	if _invulneravel > 0.0:
		_invulneravel -= delta
		sprite.modulate.a = 0.4 if int(_invulneravel * 20.0) % 2 == 0 else 1.0
	else:
		sprite.modulate.a = 1.0


# Animação simples: vira o desenho para o lado e dá uma "quicadinha" ao andar.
func _animar(direcao: Vector2, delta: float) -> void:
	if direcao.x != 0.0:
		sprite.flip_h = direcao.x < 0.0
	if direcao != Vector2.ZERO:
		_tempo += delta
		sprite.position.y = -absf(sin(_tempo * 12.0)) * 2.0
	else:
		_tempo = 0.0
		sprite.position.y = 0.0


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


func _morrer() -> void:
	_morto = true
	set_physics_process(false)   # para de processar movimento
	morreu.emit()


func esta_morto() -> bool:
	return _morto
