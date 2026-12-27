class_name ZonaSegura
extends RefCounted
# ---------------------------------------------------------------------------
# ZONA SEGURA: o laguinho da Vila das Variáveis (o que já existe no cenário).
#
# No meio da água tem um deck de madeira. A Lex anda na água rasa (ela NÃO
# se afoga) e se esconde no deck. Os bugs que entram na água afundam e
# somem, SEM soltar gema de XP (para não virar uma fazendinha de pontos).
#
# O cenário da Vila é reaproveitado em TODAS as arenas 3D de hoje (Vila,
# Lago, Laços e Castelo), então a zona segura vale nessas fases também.
#
# Os bugs de treino do tutorial (dano 0) NÃO afundam, para o tutorial da
# primeira partida não quebrar se um deles cair na água por acidente.
#
# Este arquivo só guarda as medidas e as perguntas ("está na água?",
# "está no deck?"). Quem desenha o lago é arena.gd; quem afunda os bugs
# é bug.gd; quem evita nascer aí é spawner.gd.
# ---------------------------------------------------------------------------

# Centro e raios do lago (os mesmos de arena.gd, para todo mundo usar
# o mesmo número). O lago é uma elipse. Na reforma da Vila (30/11/2026) ele
# ficou BEM maior e foi para o canto sudeste: 17 m no eixo X e 12 m no Z
# (antes: 7 m x 5,5 m). gerar_vila_nova.py usa as mesmas medidas no chão.
const CENTRO := Vector3(34, 0, 26)
const RAIO_LAGO := Vector2(17.0, 12.0)

# Raio do deck seco no meio (metros). Dentro dele a água não vale.
const RAIO_DECK := 2.6

# A beirada de espuma (uns 8% da elipse) NÃO conta como água fundo: assim
# ela pode pisar na orla sem "estar na água", e os bugs só afundam de
# verdade quando entram no lago.
const RAIO_AGUA := 0.92

# O laguinho só existe na Vila. Nos cenários pintados do Lago, dos Laços e
# do Castelo (scripts/mundo/cenario_pintado.gd) ele fica desligado, para os
# bugs não afundarem num lago invisível.
static var lago_da_vila_ativo: bool = true


# Distância "elíptica" até o centro: 1.0 = exatamente na borda da água.
static func distancia_elipse(pos: Vector3) -> float:
	return Vector2((pos.x - CENTRO.x) / RAIO_LAGO.x, (pos.z - CENTRO.z) / RAIO_LAGO.y).length()


# Em qualquer parte do laguinho (água + deck), incluindo a beirada.
static func no_lago(pos: Vector3) -> bool:
	if not lago_da_vila_ativo:
		return false
	return distancia_elipse(pos) <= 1.0


# Em cima do deck de madeira (ilha seca).
static func no_deck(pos: Vector3) -> bool:
	if not lago_da_vila_ativo:
		return false
	var d := Vector2(pos.x - CENTRO.x, pos.z - CENTRO.z)
	return d.length() <= RAIO_DECK


# Dentro da água de verdade (não é deck e não é só a espuma da beirada).
static func na_agua(pos: Vector3) -> bool:
	if not lago_da_vila_ativo:
		return false
	return distancia_elipse(pos) <= RAIO_AGUA and not no_deck(pos)


# O spawner não pode criar bugs na água NEM no deck.
static func proibida_para_spawn(pos: Vector3) -> bool:
	return no_lago(pos)


# Empurra um ponto para logo fora do lago (plano B se o sorteio cair dentro).
static func empurrar_para_fora(pos: Vector3) -> Vector3:
	if not lago_da_vila_ativo:
		return pos
	var d := distancia_elipse(pos)
	if d >= 1.12:
		return Vector3(pos.x, 0.0, pos.z)
	var ox := pos.x - CENTRO.x
	var oz := pos.z - CENTRO.z
	if ox * ox + oz * oz < 0.0001:
		ox = 1.0
		oz = 0.0
	var escala := 1.12 / maxf(d, 0.001)
	return Vector3(CENTRO.x + ox * escala, 0.0, CENTRO.z + oz * escala)


# Perto o bastante para mostrar o aviso da HUD.
static func perto_do_lago(pos: Vector3) -> bool:
	if not lago_da_vila_ativo:
		return false
	return distancia_elipse(pos) <= 1.7
