class_name DadosHistorias
extends RefCounted
# ---------------------------------------------------------------------------
# HISTÓRIAS EM QUADROS (cutscenes estilo HQ): os retratos e as legendas
# de cada cena de história. A cena reutilizável é cenas/ui/cena_historia.tscn.
#
# Cada quadro é um dicionário com:
#   "imagem"         -> arte (assets/historia/...)
#   "legenda"        -> texto curto embaixo (string vazia = sem caixa,
#                       para não repetir um balão que já está desenhado)
#   "resumo_titulo"  -> (opcional) título de um cartão de revisão
#   "resumo"         -> (opcional) texto do cartão de revisão
#   "foco"           -> (opcional) não usado no modo "contain" (a arte
#                       inteira aparece, com faixas pretas se precisar)
#   "filtro"         -> "suave" (padrão) ou "pixel"
#
# Quem chama: scripts/mundo/gerenciador_fases.gd, antes da TelaDeFase.
# ---------------------------------------------------------------------------

const PASTA := "res://assets/historia/lago_loop/"


# Abertura do Lago Loop: a Lex chega, ganha a chave condicional e aprende IF/ELSE.
const LAGO_INICIO := [
	{
		"imagem": PASTA + "01_vila_placa_lago_loop.jpg",
		"legenda": "A Lex segue a placa rumo ao Lago Loop.",
	},
	{
		"imagem": PASTA + "02_lex_no_lago.jpg",
		"legenda": "À beira do lago, um velho pescador observa a Lex.",
	},
	# O balão com a fala do pescador já está na arte: só uma legenda curtinha.
	{
		"imagem": PASTA + "03_chave_condicional.jpg",
		"legenda": "O pescador entrega a chave condicional.",
	},
	{
		"imagem": PASTA + "04_if_else_agua.jpg",
		"legenda": "A lição do IF/ELSE.",
	},
]


# Fim do Lago: a Lex atravessa o lago à noite e chega ao portão do castelo.
const LAGO_FIM := [
	{
		"imagem": PASTA + "05_barco_castelo.jpg",
		"legenda": "A Lex atravessa o lago até o castelo...",
	},
	{
		"imagem": PASTA + "06_guarda_bau_portao.jpg",
		"legenda": "No portão, a Lex e o guarda se encontram diante do baú de ouro.",
	},
]


# Pausa antes do Castelo: o texto da arte já diz que é hora de refletir.
# O segundo quadro é um cartão com o resumo do que foi aprendido.
const PAUSA_CASTELO := [
	{
		"imagem": PASTA + "07_noite_pausar_refletir.jpg",
		"legenda": "",
	},
	{
		"imagem": PASTA + "07_noite_pausar_refletir.jpg",
		"legenda": "",
		"resumo_titulo": "O que a Lex aprendeu até agora",
		"resumo": "• Variáveis: caixinhas com nome e tipo (INT, FLOAT, STRING, BOOLEAN).\n• Operadores: somar, subtrair, multiplicar e dividir.\n• IF/ELSE: se a água está calma, siga; senão, escolha outro caminho.",
	},
]
