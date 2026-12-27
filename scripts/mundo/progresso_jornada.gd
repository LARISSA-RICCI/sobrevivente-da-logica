class_name ProgressoJornada
extends RefCounted
# ---------------------------------------------------------------------------
# PROGRESSO DA JORNADA (Mapa da Jornada).
#
# Guarda, no mesmo arquivo de configurações do tutorial e das histórias
# (user://configuracoes.cfg, seção [jornada]), quais fases a jogadora já
# CONCLUIU. A partir disso o mapa sabe:
#   - fase concluída  -> estrelinha dourada;
#   - próxima fase    -> liberada e brilhando (é a mais longe liberada);
#   - fases seguintes -> trancadas (cadeado).
# A Vila (fase 0) começa sempre liberada.
#
# Também guarda o "recado" de uma cena para outra (variáveis static, que
# sobrevivem à troca de cena):
#   - pedido_mapa: a próxima vez que a cena principal abrir, mostra o MAPA
#     em vez do título (atalho ?mapa=1 / --mapa, botão Mapa, volta ao menu);
#   - avanco_de: o mapa abriu logo depois de concluir esta fase (-1 = não);
#   - viagem: a jogadora escolheu uma fase no mapa NO MEIO de uma partida,
#     então vida/XP/tempo guardados no Progresso continuam valendo;
#   - fase_escolhida: fase que o mapa mandou começar (-1 = nenhuma).
# ---------------------------------------------------------------------------

const CAMINHO_CONFIG := "user://configuracoes.cfg"
const SECAO := "jornada"
const TOTAL := 6

# "static": o teste automático troca o arquivo para não mexer no de verdade.
static var caminho_config: String = CAMINHO_CONFIG

static var pedido_mapa: bool = false
static var avanco_de: int = -1
static var viagem: bool = false
static var fase_escolhida: int = -1
static var desbloqueadas_teste: int = -1   # ?desbloqueadas=N (só nesta visita, não grava)
static var _atalho_lido: bool = false


static func _ler() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(caminho_config)   # se não existir, fica vazio (tudo bem)
	return cfg


static func concluidas() -> Array:
	var cfg := _ler()
	var lista: Array = []
	var salvo: Variant = cfg.get_value(SECAO, "concluidas", [])
	if salvo is Array or salvo is PackedStringArray:
		for id in salvo:
			lista.append(str(id))
	return lista


static func esta_concluida(indice: int) -> bool:
	if indice < 0 or indice >= DadosFases.FASES.size():
		return false
	return str(DadosFases.FASES[indice].get("id", "")) in concluidas()


# Quantas fases estão liberadas (1 = só a Vila ... 6 = todas).
static func desbloqueadas() -> int:
	if desbloqueadas_teste > 0:
		return clampi(desbloqueadas_teste, 1, TOTAL)
	var maior := 0
	for i in DadosFases.FASES.size():
		if esta_concluida(i):
			maior = i + 2   # concluiu a fase i -> libera a i+1
	var cfg := _ler()
	maior = maxi(maior, int(cfg.get_value(SECAO, "desbloqueadas", 1)))
	return clampi(maior, 1, TOTAL)


static func esta_desbloqueada(indice: int) -> bool:
	return indice >= 0 and indice < desbloqueadas()


# A fase da vez: a primeira liberada que ainda não foi concluída
# (ou a última, se tudo já foi concluído).
static func fase_da_vez() -> int:
	var n := desbloqueadas()
	for i in n:
		if not esta_concluida(i):
			return i
	return n - 1


# Marca a fase como concluída e libera a próxima. Concluir uma fase
# também conta as anteriores como liberadas (quem entrou por atalho).
static func marcar_concluida(indice: int) -> void:
	if indice < 0 or indice >= DadosFases.FASES.size():
		return
	var cfg := _ler()
	var lista := concluidas()
	var id := str(DadosFases.FASES[indice].get("id", ""))
	if id not in lista:
		lista.append(id)
	var antes := clampi(int(cfg.get_value(SECAO, "desbloqueadas", 1)), 1, TOTAL)
	cfg.set_value(SECAO, "concluidas", lista)
	cfg.set_value(SECAO, "desbloqueadas", clampi(maxi(antes, indice + 2), 1, TOTAL))
	cfg.save(caminho_config)


# Quem concluiu a fase "indice" deve ver o mapa? Não, quando as telas
# estão desligadas (testes e ferramentas de print usam pular_telas_de_fase).
static func mapa_entre_fases(arvore: SceneTree) -> bool:
	if arvore.root.has_meta("pular_telas_de_fase") or arvore.root.has_meta("pular_mapa"):
		return false
	return true


# Chamado quando uma fase com cena própria (Trilha, Nave) termina.
# Devolve true se mandou abrir o mapa.
static func ir_para_mapa_depois_de(arvore: SceneTree, id_fase: String) -> bool:
	var indice := DadosFases.indice_de(id_fase)
	marcar_concluida(indice)
	if not mapa_entre_fases(arvore):
		return false
	avanco_de = indice
	viagem = true
	Progresso.ativo = true
	arvore.paused = false
	arvore.change_scene_to_file("res://cenas/ui/mapa_jornada.tscn")
	return true


# Lê ?mapa=1 / --mapa (e ?desbloqueadas=N) uma vez por abertura do jogo.
static func ler_atalho(arvore: SceneTree) -> void:
	if _atalho_lido:
		return
	_atalho_lido = true
	var mapa := false
	var desb := ""
	for arg in OS.get_cmdline_user_args():
		if arg == "--mapa" or arg.begins_with("--mapa="):
			mapa = arg == "--mapa" or arg.trim_prefix("--mapa=") != "0"
		if arg.begins_with("--desbloqueadas="):
			desb = arg.trim_prefix("--desbloqueadas=")
			mapa = true
	if OS.has_feature("web"):
		var busca := str(JavaScriptBridge.eval("window.location.search", true))
		if "mapa=" not in busca:
			busca = str(JavaScriptBridge.eval("window.location.href", true))
		if "mapa=" in busca:
			var v := busca.split("mapa=")[1].split("&")[0].split("#")[0]
			mapa = v != "0" and v != "false"
		if "desbloqueadas=" in busca:
			desb = busca.split("desbloqueadas=")[1].split("&")[0].split("#")[0]
			mapa = true
	if arvore.root.has_meta("atalho_mapa"):
		mapa = true
	if arvore.root.has_meta("atalho_desbloqueadas"):
		desb = str(arvore.root.get_meta("atalho_desbloqueadas"))
	if desb.is_valid_int():
		desbloqueadas_teste = clampi(int(desb), 1, TOTAL)
	if mapa:
		pedido_mapa = true
