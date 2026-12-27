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
#   "id"              -> apelido curto (usado no atalho de teste ?fase=trilha)
#   "tipo"            -> "arena" (padrão: a arena 3D com a câmera atrás dela),
#                        "plataforma" (fase 3D vista de lado, numa cena própria)
#                        ou "nave" (minigame 2D estilo Space Invaders)
#   "cena"            -> (plataforma ou nave) a cena .tscn da fase
#
# FASES MISTAS (decisão de 29/11/2026, a pedido da Larissa): a partida
# alterna arenas 3D e fases de plataforma vistas de lado (3D "2.5D"
# desde 30/11/2026: todas usam o gerador scripts/plataforma/fase_plataforma.gd). Quando chega a vez de uma
# fase "plataforma", o jogo guarda vida/XP/tempo (Progresso), abre a cena
# dela e, no fim (portal), volta para a arena já na fase SEGUINTE.
#
# COMO CRIAR UMA NOVA FASE DE PLATAFORMA:
#   1. Copie scripts/plataforma/trilha_ate_o_lago.gd com outro nome e
#      desenhe o mapa novo com as letras (legenda em fase_plataforma.gd).
#   2. Copie cenas/plataforma/trilha_ate_o_lago.tscn e troque o script.
#   3. Coloque um dicionário aqui na lista, no lugar onde ela deve
#      acontecer, com "tipo": "plataforma" e "cena": a nova .tscn.
#   4. Teste rápido: rode com ?fase=<id> no link (ou -- --fase=<id>).
#
# "const" = valor fixo, que não muda durante o jogo.
# "class_name DadosFases" deixa usar DadosFases.FASES em qualquer script.
# ---------------------------------------------------------------------------

const PASTA := "res://assets/telas_de_fase/"

# Tela de título (aparece uma vez, quando o jogo abre).
# "video" = apresentação da Lex em loop (Ogg Theora, sem áudio).
# Se o vídeo não carregar, a capa usa o "poster" no mesmo encaixe quadrado.
const TITULO := {
	"nome": "Sobrevivente da Lógica",
	"conceito": "Um jogo sobre lógica de programação",
	"texto": "Os bugs invadiram o mundo da lógica! Ande, desvie e sobreviva. Você ataca sozinha; seu trabalho é se mexer e juntar XP.",
	"imagem": PASTA + "titulo_avatar.png",
	"video": "res://assets/video/apresentacao_lex.ogv",
	"fundo": "res://assets/video/fundo_capa.jpg",
	"poster": "res://assets/video/capa_poster.jpg",
	"foco": Vector2(0.5, 0.3),
	"filtro": "pixel",
	"dicas": [],
}

const FASES := [
	{
		"id": "vila",
		"nome": "Fase 1: Vila das Variáveis",
		"conceito": "Variáveis e tipos de dados",
		"texto": "Uma variável é uma caixinha com nome que guarda um valor, tipo vidas = 3. Colete os 4 pergaminhos — INT, FLOAT, STRING e BOOLEAN — para aprender cada tipo e seguir em frente.",
		"imagem": PASTA + "mini_vila_das_variaveis.png",
		"foco": Vector2(0.5, 0.42),
		"filtro": "pixel",
		"dicas": [PASTA + "pergaminho_int.png", PASTA + "pergaminho_float.png",
			PASTA + "pergaminho_string.png", PASTA + "pergaminho_boolean.png"],
		"comeca_no_tempo": 0.0,
		"comeca_no_nivel": 1,
	},
	{
		"id": "trilha",
		"tipo": "plataforma",
		"cena": "res://cenas/plataforma/trilha_ate_o_lago.tscn",
		"nome": "Trilha até o Lago",
		"conceito": "Sequência: um passo depois do outro",
		"texto": "Um programa é uma sequência de passos. Ande, pule e bata nos blocos { } para ganhar XP. Pise nas joaninhas e chegue ao portal return; para voltar à arena!",
		"imagem": PASTA + "fase_trilha_ate_o_lago.png",
		"foco": Vector2(0.5, 0.5),
		"filtro": "pixel",
		"dicas": [],
		# Na Vila, estes números NÃO encerram a fase (ela acaba ao coletar
		# os 4 pergaminhos). Se o tempo ou o nível chegarem antes, a HUD
		# avisa "Colete os pergaminhos que faltam!".
		"comeca_no_tempo": 60.0,
		"comeca_no_nivel": 4,
	},
	{
		"id": "lago",
		"nome": "Fase 2: Lago Loop",
		"conceito": "IF/ELSE (condicionais)",
		"texto": "Se a água estiver calma, você segue em frente. Se estiver agitada, escolhe outro caminho. É assim que funciona o IF/ELSE: uma decisão com dois caminhos.",
		"imagem": PASTA + "fase_lago_operacoes.png",
		"foco": Vector2(0.5, 0.5),
		"dicas": ["res://assets/historia/lago_loop/dica_chave_condicional.jpg"],
		"comeca_no_tempo": 60.0,
		"comeca_no_nivel": 4,
	},
	{
		"id": "lacos",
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
		"id": "nave",
		"tipo": "nave",
		"cena": "res://cenas/nave/nave_dos_arrays.tscn",
		"nome": "Fase 4: Nave dos Arrays",
		"conceito": "Arrays e matrizes",
		"texto": "Um array guarda vários valores em fila, cada um com um índice: bugs[0], bugs[1], bugs[2]... Os invasores estão em uma matriz (um array de arrays): bugs[linha][coluna]. Derrube as 3 ondas para seguir em frente!",
		"imagem": PASTA + "fase_nave_dos_arrays.png",
		"foco": Vector2(0.42, 0.48),
		"filtro": "suave",
		"dicas": [],
		# Começa quando a fase dos Laços chega nestes números. Ao limpar as
		# 3 ondas, o jogo volta para a arena já no Castelo (como a Trilha
		# volta já no Lago).
		"comeca_no_tempo": 180.0,
		"comeca_no_nivel": 10,
	},
	{
		"id": "ares",
		"tipo": "ares",
		"cena": "res://cenas/ares/fase_dos_ares.tscn",
		"nome": "Fase 5: Fase dos Ares",
		"conceito": "POO: Programação Orientada a Objetos",
		"texto": "Uma CLASSE é um molde: a Brisa, a Rajada e o Tornadinho herdam de Inimigo (HERANÇA). A vida é protegida e só muda por receber_dano(), que recusa dano <= 0 (ENCAPSULAMENTO). E o mesmo atacar() faz cada um atacar do seu jeito (POLIMORFISMO). Atravesse as ilhas, pegue os Cristais de Vento e vença o Tornadinho!",
		"imagem": PASTA + "fase_ares.png",
		"foco": Vector2(0.5, 0.5),
		"filtro": "suave",
		"dicas": [],
		# Começa quando a Nave dos Arrays termina. Ao vencer o Tornadinho,
		# o jogo volta para a arena já no Castelo.
		"comeca_no_tempo": 180.0,
		"comeca_no_nivel": 10,
	},
	{
		"id": "castelo",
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


# Procura uma fase pelo "id" (ex.: "trilha"). Devolve -1 se não achar.
static func indice_de(id: String) -> int:
	for i in FASES.size():
		if FASES[i].get("id", "") == id:
			return i
	return -1
