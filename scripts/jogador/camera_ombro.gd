extends Node3D
# ---------------------------------------------------------------------------
# CÂMERA DE OMBRO (terceira pessoa): fica atrás e um pouco acima da
# personagem, e segue ela suavemente.
#
# Como a cena está montada:
#   CameraOmbro (este nó)  -> gira para os LADOS (eixo Y, "yaw")
#     Inclinacao           -> inclina para CIMA/BAIXO (eixo X, "pitch")
#       SpringArm3D        -> um "braço com mola": se tiver uma parede entre
#         Camera3D            a personagem e a câmera, ele encolhe sozinho.
#
# Controles:
#   - Computador: clique na tela para "prender" o mouse e mexa o mouse para
#     girar. Aperte Esc para soltar o mouse (no jogo, o Esc também abre
#     o menu de pausa: veja scripts/ui/menu_pausa.gd).
#   - Celular/tablet: arraste o dedo na METADE DIREITA da tela.
#     (A metade esquerda é do joystick de movimento.)
#
# "top_level = true" (na cena) faz este nó NÃO herdar a posição do jogador
# automaticamente. Assim a gente mesmo move a câmera, com suavidade.
# ---------------------------------------------------------------------------

@export var sensibilidade_mouse: float = 0.0035   # radianos por pixel
@export var sensibilidade_toque: float = 0.006
@export var inclinacao_inicial: float = -0.38      # ~22 graus, olhando um pouco de cima
@export var inclinacao_minima: float = -1.1       # olhando bem de cima
@export var inclinacao_maxima: float = 0.15       # quase na altura do chão
@export var suavidade: float = 10.0               # maior = segue mais grudado
@export var altura_alvo: float = 1.45             # a câmera mira nos ombros/cabeça

var _dedo: int = -1   # dedo que está girando a câmera (-1 = nenhum)

@onready var inclinacao: Node3D = $Inclinacao
@onready var _alvo: Node3D = get_parent()   # o jogador


func _ready() -> void:
	inclinacao.rotation.x = inclinacao_inicial
	# Começa já na posição certa (sem "voar" até a personagem no início).
	global_position = _alvo.global_position + Vector3.UP * altura_alvo


func _process(delta: float) -> void:
	# Segue o jogador suavemente: a cada quadro anda uma parte do caminho.
	var destino := _alvo.global_position + Vector3.UP * altura_alvo
	global_position = global_position.lerp(destino, minf(1.0, suavidade * delta))


# _unhandled_input recebe os eventos que a interface (botões) não usou.
func _unhandled_input(evento: InputEvent) -> void:
	# No celular, o Godot também cria um "mouse de mentira" para cada toque
	# (para os botões funcionarem). Esses eventos vêm com device = -1
	# (DEVICE_ID_EMULATION). Se a câmera usasse eles, mexer o joystick
	# também giraria a câmera e o toque tentaria "prender o mouse". Então
	# ignoramos: no celular a câmera só usa o toque de verdade (lá embaixo).
	if evento is InputEventMouse and evento.device == InputEvent.DEVICE_ID_EMULATION:
		return

	# --- Mouse ---
	if evento is InputEventMouseButton and evento.pressed:
		# Clicou: prende o mouse (ele some e fica no centro da tela).
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif evento.is_action_pressed("ui_cancel"):
		# Esc: solta o mouse.
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_girar(evento.relative * sensibilidade_mouse)

	# --- Toque (lado direito da tela) ---
	elif evento is InputEventScreenTouch:
		var lado_direito: bool = evento.position.x > get_viewport().get_visible_rect().size.x * 0.5
		if evento.pressed and _dedo == -1 and lado_direito:
			_dedo = evento.index
		elif not evento.pressed and evento.index == _dedo:
			_dedo = -1
	elif evento is InputEventScreenDrag and evento.index == _dedo:
		_girar(evento.relative * sensibilidade_toque)


# Gira a câmera. 'quanto.x' = mexeu para os lados; 'quanto.y' = para cima/baixo.
func _girar(quanto: Vector2) -> void:
	rotation.y -= quanto.x
	inclinacao.rotation.x = clampf(inclinacao.rotation.x - quanto.y,
		inclinacao_minima, inclinacao_maxima)
