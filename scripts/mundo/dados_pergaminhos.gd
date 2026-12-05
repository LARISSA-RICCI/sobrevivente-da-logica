class_name DadosPergaminhos
extends RefCounted
# ---------------------------------------------------------------------------
# PERGAMINHOS DA VILA DAS VARIÁVEIS: posições, textos dos cards e regras.
#
# São 4 obrigatórios (INT, FLOAT, STRING e BOOLEAN) — um por tipo, porque
# cada tipo merece a própria explicação (a tela da fase já lista os quatro).
# A fase 1 termina quando a Lex pega esses 4. Tempo (60 s) e nível 4 NÃO
# encerram mais a Vila: se ela chegar lá antes, a HUD avisa
# "Colete os pergaminhos que faltam!".
#
# O BOOLEAN fica ESCONDIDO atrás da barraca BOOLEAN (exploração). A seta
# da HUD não aponta para ele até os outros 3 serem pegos (ou ela chegar
# perto). Um brilho com faíscas aparece na borda da barraca, como pista.
#
# Tem também um 5º pergaminho BÔNUS (CONSTANTE), atrás das casas do lado
# oeste. Ele NÃO conta no 0/4 e não é preciso para terminar a fase; dá
# um pouco de XP.
#
# Só aparecem na fase da Vila (o cenário é reaproveitado nas outras arenas).
# ---------------------------------------------------------------------------

# Texto do aviso quando o tempo/nível da Trilha chega e ainda falta pergaminho.
const AVISO_FALTAM := "Colete os pergaminhos que faltam!"

# Distância (m) em que a seta passa a apontar para o pergaminho escondido
# mesmo antes de pegar os outros.
const DISTANCIA_REVELA_ESCONDIDO := 10.0

const LISTA := [
	{
		"id": "int",
		"titulo": "INT",
		"texto": "INT é um número inteiro, sem vírgula.\n\nvidas = 3",
		"posicao": Vector3(-6.6, 0, -4.2),       # entrada, perto da placa
		"obrigatorio": true,
		"escondido": false,
	},
	{
		"id": "float",
		"titulo": "FLOAT",
		"texto": "FLOAT é um número com vírgula (ponto no código).\n\naltura = 1.70",
		"posicao": ZonaSegura.CENTRO + Vector3(1.8, 0, -0.9),   # no deck (a ~2 m do meio)
		"obrigatorio": true,
		"escondido": false,
	},
	{
		"id": "string",
		"titulo": "STRING",
		"texto": "STRING é um texto, sempre entre aspas.\n\nnome = \"Lex\"",
		"posicao": Vector3(14.6, 0, 5.6),        # trilha da praça até o lago
		"obrigatorio": true,
		"escondido": false,
	},
	{
		"id": "boolean",
		"titulo": "BOOLEAN",
		# Fica atrás da barraca BOOLEAN (x=11, z=-25,6), entre ela e a casa de
		# trás. O card festeja a descoberta.
		"texto": "BOOLEAN é verdadeiro ou falso.\n\nfeliz = true\n\nExplorar compensa!",
		"posicao": Vector3(11.0, 0, -28.8),
		"obrigatorio": true,
		"escondido": true,
		# Pista visível na borda leste da barraca (brilho + faíscas).
		"pista": Vector3(14.0, 0, -26.0),
	},
	{
		"id": "constante",
		"titulo": "CONSTANTE",
		"texto": "CONSTANTE é um valor que não muda.\n\nPI = 3.14\n\nVocê achou um pergaminho bônus!",
		"posicao": Vector3(-32.0, 0, -33.4),     # atrás da casa do canto oeste
		"obrigatorio": false,
		"escondido": false,
		"xp": 5,
	},
]


static func obrigatorios() -> Array:
	var lista: Array = []
	for d in LISTA:
		if d.get("obrigatorio", true):
			lista.append(d)
	return lista


static func total_obrigatorios() -> int:
	return obrigatorios().size()
