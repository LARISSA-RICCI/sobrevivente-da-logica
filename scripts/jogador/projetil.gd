extends Area3D
# ---------------------------------------------------------------------------
# PROJÉTIL: voa em linha reta e causa dano no primeiro inimigo que acertar.
# Area3D é uma área que "sente" quando outros corpos entram nela.
# ---------------------------------------------------------------------------

var direcao: Vector3 = Vector3.FORWARD   # definido por quem cria o projétil
var dano: int = 1
@export var velocidade: float = 16.0     # metros por segundo
@export var tempo_de_vida: float = 1.5   # some sozinho depois desse tempo
var _tempo: float = 0.0


func _ready() -> void:
	# Quando um corpo entra na área, chama _ao_acertar.
	body_entered.connect(_ao_acertar)
	# Cria um cronômetro de uso único para remover o projétil depois de um tempo.
	get_tree().create_timer(tempo_de_vida).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	position += direcao * velocidade * delta
	# Troca entre os 2 quadros da faísca (efeito de brilho enquanto voa).
	_tempo += delta
	$Visual.frame = int(_tempo * 14.0) % 2


func _ao_acertar(corpo: Node) -> void:
	if corpo.is_in_group("inimigos"):
		corpo.receber_dano(dano)
		queue_free()   # o projétil some ao acertar
