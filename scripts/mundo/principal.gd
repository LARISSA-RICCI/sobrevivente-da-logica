extends Node2D
# ---------------------------------------------------------------------------
# PRINCIPAL: a cena que reúne tudo (chão, jogador, inimigos, interface).
# Ela também controla o tempo de partida.
# ---------------------------------------------------------------------------

var tempo_decorrido: float = 0.0   # segundos que a partida já durou

@onready var jogador: CharacterBody2D = $Jogador


func _process(delta: float) -> void:
	# Só conta o tempo enquanto o jogador está vivo.
	if not jogador.esta_morto():
		tempo_decorrido += delta
