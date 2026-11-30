class_name MapaVila
extends RefCounted
# ---------------------------------------------------------------------------
# MAPA DA VILA DAS VARIÁVEIS (reforma de 30/11/2026, a partir da imagem de
# referência da Larissa): ONDE fica cada coisa grande do cenário.
#
#   - a arena tem 140 m x 140 m (antes eram 100 m x 100 m);
#   - a Lex começa em (0, 0), na trilha de terra da entrada, olhando para
#     o norte (-Z), onde fica a PRAÇA redonda de pedra com o poço;
#   - atrás da praça, as 4 barracas (INT, STRING, FLOAT, BOOLEAN) e, atrás
#     delas, a fileira de casas enxaimel; mais casas dos lados da praça;
#   - o LAGO grande fica no canto sudeste (medidas em zona_segura.gd).
#
# Este arquivo só guarda posições e perguntas ("aqui é dentro de uma casa?").
# Quem desenha é arena.gd; quem evita nascer bug dentro das casas é
# spawner.gd. Os caminhos de terra e a praça estão desenhados no mapa do chão
# (scripts/ferramentas/gerar_vila_nova.py usa as MESMAS medidas).
# ---------------------------------------------------------------------------

const TAMANHO := 70.0          # metade do lado da arena (paredes em ±69,5)
const LIMITE_SPAWN := 66.0     # bugs nascem até aqui (um pouco antes da parede)

const PRACA := Vector3(0, 0, -16)
const RAIO_PRACA := 6.5

# 1 pixel das artes = 0,02 m. 'escala' aumenta o sprite (casas e barracas
# ficaram MAIORES que antes, a pedido dela: "maiores e mais perto").
# [imagem, x, z, escala]
const CASAS := [
	# fileira atrás das barracas
	["casa_larga_vermelha", -21.5, -32.5, 1.75],
	["casa_vinho", -11.0, -34.0, 1.75],
	["casa_larga_laranja", -0.5, -35.0, 1.75],
	["casa_vermelha", 9.8, -34.0, 1.75],
	["casa_larga_vinho", 20.8, -32.5, 1.75],
	# dos lados da praça
	["casa_laranja", -21.0, -19.5, 1.7],
	["casa_larga_vermelha", 22.0, -19.0, 1.7],
	# cantinhos da vila
	["casa_larga_laranja", -32.0, -29.0, 1.7],
	["casa_vermelha", 32.5, -29.5, 1.7],
	["casa_vinho", -45.0, -17.0, 1.6],
	["casa_larga_vermelha", -52.0, -1.0, 1.6],
	["casa_laranja", -38.0, 7.0, 1.6],
	["casa_larga_laranja", 47.0, -24.0, 1.6],
	["casa_vermelha", 46.0, 0.0, 1.6],
]

# [imagem, x, z] — mesmas cores da referência: vermelho (Potions) = INT,
# verde (Goods) = STRING, azul = FLOAT, laranja (Provisions) = BOOLEAN.
const ESCALA_BARRACA := 1.45
const BARRACAS := [
	["barraca_int", -11.0, -25.6],
	["barraca_string", -3.7, -25.2],
	["barraca_float", 3.7, -25.2],
	["barraca_boolean", 11.0, -25.6],
]

const POCO := Vector3(0, 0, -16)

# Os dois computadorzinhos retrô do gramado (com a dica de código).
const COMPUTADORES := [
	{"posicao": Vector3(-10.5, 0, -7.5), "dica": "> int vidas = 3"},
	{"posicao": Vector3(8.8, 0, -9.4), "dica": "> String nome = \"Lex\""},
]
const RAIO_DICA := 3.6

# Tamanho (no chão) da caixa de colisão de cada tipo, em metros.
const PROFUNDIDADE_CASA := 3.2
const CAIXA_BARRACA := Vector3(4.6, 2.6, 1.6)


static func largura_casa(nome: String, escala: float) -> float:
	var px := 236.0 if nome.begins_with("casa_larga") else 204.0
	return px * 0.02 * escala * 0.82


# Retângulos (centro x, centro z, meia largura, meia profundidade) de tudo
# que é sólido no chão: casas, barracas e o poço.
static func solidos() -> Array:
	var lista: Array = []
	for c in CASAS:
		lista.append(Rect2(c[1] - largura_casa(c[0], c[3]) / 2.0,
			c[2] - PROFUNDIDADE_CASA / 2.0, largura_casa(c[0], c[3]), PROFUNDIDADE_CASA))
	for b in BARRACAS:
		lista.append(Rect2(b[1] - CAIXA_BARRACA.x / 2.0, b[2] - CAIXA_BARRACA.z / 2.0,
			CAIXA_BARRACA.x, CAIXA_BARRACA.z))
	lista.append(Rect2(POCO.x - 1.1, POCO.z - 0.9, 2.2, 1.8))
	return lista


# Está dentro (ou a 'margem' metros) de uma casa, barraca ou do poço?
static func dentro_de_construcao(pos: Vector3, margem := 0.6) -> bool:
	var p := Vector2(pos.x, pos.z)
	for r in solidos():
		if r.grow(margem).has_point(p):
			return true
	return false


# Miolo da vila (praça, barracas e casas): árvores grandes e moitas não
# são sorteadas aqui (só o que está na lista fixa de arena.gd).
static func no_miolo_da_vila(pos: Vector3) -> bool:
	return pos.x > -27.0 and pos.x < 27.0 and pos.z > -38.0 and pos.z < -5.0
