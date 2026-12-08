class_name Progresso
extends RefCounted
# ---------------------------------------------------------------------------
# PROGRESSO DA PARTIDA: guarda vida, XP, nível e tempo quando o jogo TROCA
# DE CENA (arena 3D -> fase de plataforma de lado -> arena 3D de novo).
#
# Por que precisa disso? Quando o Godot troca de cena, tudo da cena antiga
# é apagado, inclusive a jogadora e os números dela. Variáveis "static"
# são da CLASSE (não de um nó), então sobrevivem à troca de cena.
#
# Quem usa:
#   - gerenciador_fases.gd: guarda tudo antes de ir para a plataforma e
#     devolve para a jogadora 3D quando volta.
#   - fase_plataforma.gd: lê e muda vida/XP durante a fase de plataforma.
# ---------------------------------------------------------------------------

static var ativo: bool = false         # true = estamos no meio de uma partida "viajando"
static var vida: int = 100
static var vida_maxima: int = 100
static var xp: int = 0
static var nivel: int = 1
static var xp_necessario: int = 5
static var tempo: float = 0.0          # segundos de partida
static var proxima_fase: int = 0       # índice em DadosFases.FASES ao voltar para a arena
static var gemas: int = 0              # gemas pegas nas fases de plataforma
static var chaves: int = 0             # chaves de código pegas
static var atalho_usado: bool = false  # o atalho de teste (?fase=...) só vale 1 vez
static var atalho_chefe: bool = false  # ?chefe=1 / --chefe: começa a fase já no chefe


# Copia os números da jogadora 3D (antes de sair da arena).
static func guardar(jogador: Node, tempo_partida: float, indice_proxima: int) -> void:
	ativo = true
	vida = jogador.vida
	vida_maxima = jogador.vida_maxima
	xp = jogador.xp
	nivel = jogador.nivel
	xp_necessario = jogador.xp_necessario
	tempo = tempo_partida
	proxima_fase = indice_proxima


# Começo "do zero" (usado pelo atalho de teste que abre direto a plataforma).
static func comecar_do_zero(indice_proxima: int) -> void:
	ativo = true
	vida = 100; vida_maxima = 100; xp = 0; nivel = 1; xp_necessario = 5
	tempo = 0.0; gemas = 0; chaves = 0
	proxima_fase = indice_proxima


# Devolve os números para a jogadora 3D (quando volta para a arena).
static func aplicar(jogador: Node) -> void:
	jogador.vida_maxima = vida_maxima
	jogador.vida = vida
	jogador.xp = xp
	jogador.nivel = nivel
	jogador.xp_necessario = xp_necessario
	# cada nível deixa o ataque ~8% mais rápido (igual a _subir_de_nivel)
	for i in nivel - 1:
		jogador.ataque.acelerar(0.92)
	jogador.emitir_estado()
	ativo = false


# Mesmas regras de XP da jogadora 3D (jogador.gd). Devolve quantos níveis subiu.
static func ganhar_xp(quantidade: int) -> int:
	var subiu := 0
	xp += quantidade
	while xp >= xp_necessario:
		xp -= xp_necessario
		nivel += 1
		xp_necessario = int(xp_necessario * 1.4) + 2
		vida_maxima += 10
		vida = vida_maxima
		subiu += 1
	return subiu
