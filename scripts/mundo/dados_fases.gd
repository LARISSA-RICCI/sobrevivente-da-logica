class_name DadosFases
extends RefCounted
# ---------------------------------------------------------------------------
# DADOS DAS FASES: tudo o que aparece nas telas de fase fica AQUI, num
# dicionário fácil de editar. Quer mudar um texto, a imagem ou quando a
# fase começa? Mude só este arquivo, não precisa mexer em mais nada.
#
# Cada fase é um Dictionary (dicionário = pares "chave": valor) com:
#   "nome"            -> título grande da tela (ex.: "Fase 1: Vila das Variáveis")
#   "conceito"        -> o conceito de lógica que a fase ensina
#   "texto"           -> explicação curtinha, em linguagem simples
#   "imagem"          -> arte de fundo (as artes da Larissa em assets/telas_de_fase/)
#   "foco"            -> que ponto da arte fica no MEIO da tela, já que a arte
#                        cobre a tela toda e as sobras são cortadas.
#                        Vector2(0.5, 0.5) = centro; (0.5, 0.2) = mais para cima.
#   "filtro"          -> "suave" (artes grandes) ou "pixel" (pixels nítidos,
#                        bom para miniaturas pequenas de pixel art). Opcional.
#   "dicas"           -> lista de imagens pequenas (ex.: pergaminhos). Pode ser [].
#   "comeca_no_tempo" -> a fase começa quando a partida chega a estes segundos...
#   "comeca_no_nivel" -> ...OU quando a jogadora chega a este nível (o que vier primeiro)
#
# "const" = valor fixo, que não muda durante o jogo.
# "class_name DadosFases" deixa usar DadosFases.FASES em qualquer script.
# ---------------------------------------------------------------------------

const PASTA := "res://assets/telas_de_fase/"

# Tela de título (aparece uma vez, quando o jogo abre).
const TITULO := {
	"nome": "Sobrevivente da Lógica",
	"conceito": "Um jogo sobre lógica de programação",
	"texto": "Os bugs invadiram o mundo da lógica! Ande, desvie e sobreviva. Você ataca sozinha; seu trabalho é se mexer e juntar XP.",
	"imagem": PASTA + "titulo_avatar.png",
	"foco": Vector2(0.5, 0.3),
	"filtro": "pixel",
	"dicas": [],
}

const FASES := [
	{
		"nome": "Fase 1: Vila das Variáveis",
		"conceito": "Variáveis e tipos de dados",
		"texto": "Uma variável é uma caixinha com nome que guarda um valor, tipo vidas = 3. Cada valor tem um TIPO: INT (inteiro), FLOAT (com vírgula), STRING (texto) e BOOLEAN (verdadeiro ou falso).",
		"imagem": PASTA + "mini_vila_das_variaveis.png",
		"foco": Vector2(0.5, 0.42),
		"filtro": "pixel",
		"dicas": [PASTA + "pergaminho_int.png", PASTA + "pergaminho_float.png",
			PASTA + "pergaminho_string.png", PASTA + "pergaminho_boolean.png"],
		"comeca_no_tempo": 0.0,
		"comeca_no_nivel": 1,
	},
	{
		"nome": "Fase 2: Lago das Operações",
		"conceito": "Operações aritméticas (+  -  ×  ÷)",
		"texto": "Os baús só abrem com a conta certa: 4 + 2 = 6, 6 - 1 = 5, 3 × 2 = 6. O computador faz contas o tempo todo: somar, subtrair, multiplicar e dividir.",
		"imagem": PASTA + "fase_lago_operacoes.png",
		"foco": Vector2(0.5, 0.5),
		"dicas": [],
		"comeca_no_tempo": 60.0,
		"comeca_no_nivel": 4,
	},
	{
		"nome": "Fase 3: Laços de Repetição",
		"conceito": "FOR (guerreiro) vs WHILE (mago)",
		"texto": "Use FOR quando você SABE quantas vezes vai repetir (\"repita 5 vezes\"). Use WHILE quando NÃO sabe: ele repete ENQUANTO a condição for verdadeira.",
		"imagem": PASTA + "fase_lacos_for_while.png",
		"foco": Vector2(0.5, 0.56),
		"dicas": [],
		"comeca_no_tempo": 120.0,
		"comeca_no_nivel": 7,
	},
	{
		"nome": "Fase final: Castelo do Objetivo Final",
		"conceito": "Algoritmo: juntando tudo",
		"texto": "Um algoritmo é uma sequência de passos para resolver um problema. Variáveis, operações e laços juntos: agora é com você!",
		"imagem": PASTA + "fase_castelo_final.png",
		"foco": Vector2(0.5, 0.44),
		"dicas": [PASTA + "pergaminho_algoritmo.png"],
		"comeca_no_tempo": 180.0,
		"comeca_no_nivel": 10,
	},
]
