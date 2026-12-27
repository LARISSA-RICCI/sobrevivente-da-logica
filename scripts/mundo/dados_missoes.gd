class_name DadosMissoes
extends RefCounted
# ---------------------------------------------------------------------------
# MISSÕES DE CADA FASE: a listinha de objetivos que aparece no canto da tela
# (e na tela de abertura da fase). Cada objetivo se marca sozinho quando é
# cumprido. A fase só termina quando TODOS os obrigatórios estão feitos, e o
# CHEFE só aparece depois dos outros objetivos obrigatórios.
#
# Cada objetivo é um dicionário:
#   "id":     nome interno (único na fase)
#   "tipo":   o que é medido. Arena: "pergaminhos", "nivel", "tempo"
#             (segundos NESTA fase), "abates" (bugs derrotados nesta fase),
#             "chefe". Trilha: "portal", "gemas", "chaves". Nave: "ondas",
#             "chefe", "bonus".
#   "alvo":   quanto precisa (ex.: 4 pergaminhos, nível 3, 45 segundos)
#   "texto":  o que aparece na lista. %d vira o alvo.
#   "opcional": true = bônus (não segura o fim da fase)
#
# Os chefes (nome, conceito e regra) ficam em scripts/chefes/.
# ---------------------------------------------------------------------------

const MISSOES := {
	"vila": [
		{"id": "pergaminhos", "tipo": "pergaminhos", "alvo": 4,
			"texto": "Pegue os 4 pergaminhos: INT, STRING, FLOAT e BOOLEAN"},
		{"id": "nivel", "tipo": "nivel", "alvo": 3, "texto": "Chegue ao nível %d"},
		{"id": "chefe", "tipo": "chefe", "alvo": 1, "texto": "Derrote o chefe: Bug Sem Tipo"},
	],
	"trilha": [
		{"id": "gemas", "tipo": "gemas", "alvo": 10, "texto": "Bônus: pegue %d gemas", "opcional": true},
		{"id": "chaves", "tipo": "chaves", "alvo": 3, "texto": "Bônus: pegue as %d chaves de código", "opcional": true},
		{"id": "portal", "tipo": "portal", "alvo": 1, "texto": "Chegue ao portal return;"},
	],
	"lago": [
		{"id": "tempo", "tipo": "tempo", "alvo": 45, "texto": "Sobreviva %d s no Lago"},
		{"id": "abates", "tipo": "abates", "alvo": 15, "texto": "Derrote %d bugs"},
		{"id": "chefe", "tipo": "chefe", "alvo": 1, "texto": "Derrote o chefe: Condicional"},
	],
	"lacos": [
		{"id": "tempo", "tipo": "tempo", "alvo": 45, "texto": "Sobreviva %d s nos Laços"},
		{"id": "abates", "tipo": "abates", "alvo": 20, "texto": "Derrote %d bugs"},
		{"id": "chefe", "tipo": "chefe", "alvo": 1, "texto": "Derrote o chefe: Loop Infinito"},
	],
	"nave": [
		{"id": "ondas", "tipo": "ondas", "alvo": 3, "texto": "Limpe as %d ondas da matriz bugs[l][c]"},
		{"id": "bonus", "tipo": "bonus", "alvo": 1, "texto": "Bônus: acerte o disco BÔNUS", "opcional": true},
		{"id": "chefe", "tipo": "chefe", "alvo": 1, "texto": "Destrua a nave-mãe chefe[0..4]"},
	],
	"ares": [
		{"id": "cristais", "tipo": "cristais", "alvo": 6, "texto": "Colete %d Cristais de Vento"},
		{"id": "abates_ar", "tipo": "abates_ar", "alvo": 12, "texto": "Derrote %d inimigos do ar (Brisa e Rajada)"},
		{"id": "chefe", "tipo": "chefe", "alvo": 1, "texto": "Derrote o chefe: Tornadinho"},
	],
	"castelo": [
		{"id": "tempo", "tipo": "tempo", "alvo": 40, "texto": "Sobreviva %d s no Castelo"},
		{"id": "abates", "tipo": "abates", "alvo": 20, "texto": "Derrote %d bugs"},
		{"id": "chefe", "tipo": "chefe", "alvo": 1, "texto": "Derrote o chefe final: O Algoritmo"},
	],
}

# Nome do chefe de cada fase (aparece no aviso "CHEFE: ..." e na barra).
const CHEFES := {
	"vila": {"nome": "Bug Sem Tipo", "modo": "tipo",
		"dica": "Pegue a bolinha com um valor do TIPO pedido para quebrar o escudo!"},
	"lago": {"nome": "Condicional", "modo": "if",
		"dica": "Só ataque quando a condição for verdadeira (escudo verde). No vermelho: pule as ondas!"},
	"lacos": {"nome": "Loop Infinito", "modo": "for",
		"dica": "O FOR cria um número certo de clones. Derrube todos e o WHILE fica vulnerável!"},
	"nave": {"nome": "Nave-mãe dos Arrays", "modo": "indice",
		"dica": "Só o índice pedido leva dano: acerte chefe[i]!"},
	"ares": {"nome": "Tornadinho", "modo": "encapsulamento",
		"dica": "Cadeado ligado? Chute (F) ou pise para quebrar!"},
	"castelo": {"nome": "O Algoritmo", "modo": "revisao",
		"dica": "Ele junta tudo: tipo, if, loop e índice. Um passo de cada vez!"},
}


# Objetivos da fase (lista vazia se a fase não tem missão).
static func da_fase(id_fase: String) -> Array:
	return MISSOES.get(id_fase, [])


static func chefe_da_fase(id_fase: String) -> Dictionary:
	return CHEFES.get(id_fase, {})


# Texto pronto do objetivo (troca o %d pelo alvo).
static func texto(obj: Dictionary) -> String:
	var t: String = obj.get("texto", "")
	if "%d" in t:
		return t % int(obj.get("alvo", 0))
	return t


# As linhas que a tela de abertura da fase mostra ("Objetivos: ...").
static func linhas_para_tela(id_fase: String) -> String:
	var linhas: Array[String] = []
	for obj in da_fase(id_fase):
		linhas.append("• " + texto(obj))
	return "\n".join(linhas)
