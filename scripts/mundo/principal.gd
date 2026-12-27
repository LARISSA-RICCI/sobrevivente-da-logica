extends Node3D
# ---------------------------------------------------------------------------
# PRINCIPAL: a cena que reúne tudo (arena, jogador, inimigos, interface).
# Ela liga a jogadora à HUD e controla o tempo de partida.
# ---------------------------------------------------------------------------

var tempo_decorrido: float = 0.0   # segundos que a partida já durou

@onready var jogador: CharacterBody3D = $Jogador
@onready var hud: CanvasLayer = $Hud
@onready var gerenciador_fases: Node = $GerenciadorFases
@onready var tutorial: CanvasLayer = $Tutorial


func _ready() -> void:
	# Liga os "avisos" (signals) da jogadora às funções da HUD.
	# Sempre que a vida mudar, a HUD atualiza a barra, e assim por diante.
	jogador.vida_mudou.connect(hud.atualizar_vida)
	jogador.xp_mudou.connect(hud.atualizar_xp)
	jogador.morreu.connect(_ao_morrer)
	# Quando uma fase nova começa, a HUD mostra o nome dela.
	gerenciador_fases.fase_mudou.connect(func(_indice, dados): hud.atualizar_fase(dados["nome"]))
	# Mostra o estado inicial (vida cheia, 0 de XP).
	jogador.emitir_estado()


func _process(delta: float) -> void:
	# Só conta o tempo enquanto o jogador está vivo e o tutorial não está rodando.
	if not jogador.esta_morto() and not tutorial.rodando:
		tempo_decorrido += delta
		hud.atualizar_tempo(tempo_decorrido)


# Quando a jogadora morre: pausa o jogo, solta o mouse e mostra a tela de fim.
func _ao_morrer() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE   # para conseguir clicar no botão
	hud.mostrar_fim_de_jogo(tempo_decorrido, jogador.nivel)
