extends Node
# ---------------------------------------------------------------------------
# GERENCIADOR DE FASES: decide QUANDO cada fase começa e mostra a tela de
# fase na hora certa.
#
#   1. Quando o jogo abre: tela de TÍTULO (vídeo de apresentação da Lex,
#      com os botões Jogar e Tutorial) e depois a Fase 1.
#      (No "Jogar de novo" o título não aparece de novo, só a Fase 1.)
#   2. Durante a partida: fica olhando o tempo e o nível da jogadora. Quando
#      chega no "comeca_no_tempo" OU no "comeca_no_nivel" da próxima fase,
#      pausa o jogo e mostra a tela dela.
#
#   2a. VILA DAS VARIÁVEIS: a fase 1 NÃO acaba mais por tempo/nível. Ela
#      termina quando a Lex pega os 4 pergaminhos obrigatórios. Se o tempo
#      ou o nível da Trilha chegarem antes, a HUD avisa
#      "Colete os pergaminhos que faltam!".
#
#   2b. TUTORIAL: na primeira partida, logo depois da tela da Fase 1,
#      roda o tutorial (scripts/ui/tutorial.gd). Enquanto ele roda, nenhuma
#      fase nova começa (_ocupado = true) e o relógio não anda.
#
#   2c. HISTÓRIAS: antes da tela de algumas fases, roda uma cutscene em
#      quadros (cenas/ui/cena_historia.tscn). Hoje: abertura do Lago Loop
#      (IF/ELSE), chegada ao castelo no fim do Lago, e uma pausa/revisão
#      antes do Castelo. Cada uma aparece uma vez (ver dados_historias.gd).
#
#   2d. MISSÕES (06/12/2026): nas arenas (Vila, Lago, Laços e Castelo) a
#      fase só termina quando a MISSÃO dela está completa: os objetivos da
#      lista (dados_missoes.gd) e o CHEFE, que aparece depois deles. Quem
#      confere é scripts/mundo/gerenciador_missoes.gd. Os números
#      "comeca_no_tempo"/"comeca_no_nivel" ficam só para os atalhos.
#
#   3. Fase com CENA PRÓPRIA ("tipo": "plataforma" ou "nave"): guarda
#      vida/XP/tempo no Progresso e troca para a cena dela. Quando ela
#      volta (portal da Trilha, ou 3 ondas da Nave dos Arrays), este
#      script devolve os números e já começa a fase seguinte.
#
# Os textos, imagens e marcos de cada fase ficam em scripts/mundo/dados_fases.gd.
#
# ATALHOS DE TESTE (para ir direto a uma fase, sem esperar):
#   - F9 durante a arena: pula para a próxima fase com cena própria
#     (plataforma ou nave).
#   - No navegador: coloque ?fase=trilha no fim do link.
#   - No computador: godot --path . -- --fase=trilha
#   - Direto no CHEFE da fase: ?fase=lago&chefe=1  ou  -- --fase=lago --chefe
#     (sem ?fase=, o ?chefe=1 abre o chefe da Vila).
# ---------------------------------------------------------------------------

signal fase_mudou(indice: int, dados: Dictionary)

@export var mostrar_titulo: bool = true   # desligue para testar mais rápido
@export var mostrar_telas: bool = true    # desligue para não mostrar nenhuma tela

# "static" = a variável é da CLASSE, não do nó: ela sobrevive quando a cena
# é recarregada pelo "Jogar de novo". Assim o título só aparece 1 vez.
static var titulo_ja_mostrado: bool = false

var fase_atual: int = -1       # -1 = nenhuma fase começou ainda
var _ocupado: bool = false     # true enquanto uma tela está aberta
var _avisou_pergaminhos: bool = false

@onready var principal: Node = get_parent()
@onready var jogador: Node = get_parent().get_node("Jogador")
@onready var tela_de_fase: CanvasLayer = get_parent().get_node("TelaDeFase")
@onready var tutorial: CanvasLayer = get_parent().get_node("Tutorial")
@onready var cena_historia: CanvasLayer = get_parent().get_node("CenaHistoria")


func _ready() -> void:
	# A ferramenta de screenshot pede para pular as telas (marca no "root").
	if get_tree().root.has_meta("pular_telas_de_fase"):
		mostrar_titulo = false
		mostrar_telas = false
	_comecar.call_deferred()   # espera a cena inteira ficar pronta


func _comecar() -> void:
	ProgressoJornada.ler_atalho(get_tree())
	# Veio do MAPA DA JORNADA: começa a fase que a jogadora escolheu lá.
	if ProgressoJornada.fase_escolhida >= 0:
		var escolhida := ProgressoJornada.fase_escolhida
		ProgressoJornada.fase_escolhida = -1
		titulo_ja_mostrado = true
		if Progresso.ativo:
			# Continuando a partida depois de concluir a fase anterior.
			Progresso.aplicar(jogador)
			principal.tempo_decorrido = Progresso.tempo
		else:
			# Veio do menu: começa a fase no tempo/nível em que ela costuma começar.
			var dados_escolhida: Dictionary = DadosFases.FASES[escolhida]
			principal.tempo_decorrido = dados_escolhida["comeca_no_tempo"]
			while jogador.nivel < int(dados_escolhida.get("comeca_no_nivel", 1)):
				jogador._subir_de_nivel()
			jogador.emitir_estado()
		await _ir_para_fase(escolhida)
		return
	# Pediram o mapa: atalho ?mapa=1 / --mapa, ou botão Mapa do título.
	if ProgressoJornada.pedido_mapa:
		ProgressoJornada.pedido_mapa = false
		ProgressoJornada.viagem = false
		titulo_ja_mostrado = true
		get_tree().change_scene_to_file("res://cenas/ui/mapa_jornada.tscn")
		return
	# Voltando de uma fase de plataforma: devolve vida/XP/tempo e segue.
	if Progresso.ativo:
		Progresso.aplicar(jogador)
		principal.tempo_decorrido = Progresso.tempo
		titulo_ja_mostrado = true
		await _ir_para_fase(Progresso.proxima_fase)
		return
	# Atalho de teste: ?fase=trilha (navegador) ou -- --fase=trilha
	var pedida := _fase_pedida()
	if pedida >= 0:
		titulo_ja_mostrado = true
		var dados: Dictionary = DadosFases.FASES[pedida]
		principal.tempo_decorrido = dados["comeca_no_tempo"]
		# Indo direto ao chefe: a Lex chega no nível em que estaria na fase
		# (luta justa, como numa partida de verdade).
		if Progresso.atalho_chefe:
			while jogador.nivel < int(dados.get("comeca_no_nivel", 1)):
				jogador._subir_de_nivel()
			jogador.emitir_estado()
		await _ir_para_fase(pedida)
		return
	if mostrar_telas and mostrar_titulo and not titulo_ja_mostrado:
		titulo_ja_mostrado = true
		_ocupado = true
		tela_de_fase.com_botao_tutorial = true   # botão "Tutorial" só no título
		await tela_de_fase.mostrar(DadosFases.TITULO)
		tela_de_fase.com_botao_tutorial = false
		_tutorial_pedido = tela_de_fase.pediu_tutorial
		if tela_de_fase.pediu_mapa:
			ProgressoJornada.viagem = false
			get_tree().change_scene_to_file("res://cenas/ui/mapa_jornada.tscn")
			return
		_ocupado = false
	await _ir_para_fase(0)


func _process(_delta: float) -> void:
	if _ocupado or jogador.esta_morto():
		return
	var proxima := fase_atual + 1
	if proxima >= DadosFases.FASES.size():
		return   # já está na última fase
	# Arenas com missão: só avança quando a missão (objetivos + chefe) acaba.
	var missoes := _missoes()
	if missoes != null and missoes.tem_missao():
		if missoes.missao_completa():
			_concluir_fase_e_seguir(proxima)
		elif fase_atual == 0 and _vila_espera_pergaminhos() and not _pergaminhos().todos_coletados():
			_avisar_pergaminhos_faltando(DadosFases.FASES[proxima])
		return
	# Vila sem gerenciador de missões: só avança com os pergaminhos.
	if fase_atual == 0 and _vila_espera_pergaminhos():
		if _pergaminhos().todos_coletados() and not _pergaminhos().card_aberto():
			_concluir_fase_e_seguir(proxima)
		else:
			_avisar_pergaminhos_faltando(DadosFases.FASES[proxima])
		return
	var dados: Dictionary = DadosFases.FASES[proxima]
	var chegou_no_tempo: bool = principal.tempo_decorrido >= dados["comeca_no_tempo"]
	var chegou_no_nivel: bool = jogador.nivel >= dados["comeca_no_nivel"]
	if chegou_no_tempo or chegou_no_nivel:
		_concluir_fase_e_seguir(proxima)


# A fase atual terminou: marca no progresso da jornada e abre o MAPA DA
# JORNADA, onde a Lex anda pela trilha até a próxima fase. Quem escolhe
# "Jogar Fase" lá é que começa a próxima. Testes e ferramentas de print
# (pular_telas_de_fase) continuam indo direto para a próxima fase.
func _concluir_fase_e_seguir(proxima: int) -> void:
	ProgressoJornada.marcar_concluida(fase_atual)
	if not mostrar_telas or not ProgressoJornada.mapa_entre_fases(get_tree()):
		_ir_para_fase(proxima)
		return
	_ocupado = true
	Progresso.guardar(jogador, principal.tempo_decorrido, proxima)
	ProgressoJornada.avanco_de = fase_atual
	ProgressoJornada.viagem = true
	get_tree().paused = false
	get_tree().change_scene_to_file("res://cenas/ui/mapa_jornada.tscn")


func _ir_para_fase(indice: int) -> void:
	_ocupado = true
	fase_atual = indice
	var dados: Dictionary = DadosFases.FASES[indice]
	fase_mudou.emit(indice, dados)
	if mostrar_telas:
		await _mostrar_historia(dados)
		await tela_de_fase.mostrar(dados)
	if _e_cena_apartada(dados):
		# guarda tudo e troca para a cena (ela volta sozinha no fim)
		Progresso.guardar(jogador, principal.tempo_decorrido, indice + 1)
		get_tree().paused = false
		get_tree().change_scene_to_file(dados["cena"])
		return
	# Primeira partida: tutorial logo depois da tela da Fase 1 (Vila).
	if indice == 0 and _tutorial_agora():
		await tutorial.comecar()
	_ocupado = false


# Cenas de história (cutscene em quadros) que rodam UMA vez, antes da
# tela da fase. Se as telas estão desligadas (ferramentas de print), as
# histórias também são puladas.
func _mostrar_historia(dados: Dictionary) -> void:
	var id_fase: String = dados.get("id", "")
	if id_fase == "lago":
		await cena_historia.mostrar_se_preciso("lago_inicio", DadosHistorias.LAGO_INICIO)
	elif id_fase == "lacos":
		await cena_historia.mostrar_se_preciso("lago_fim", DadosHistorias.LAGO_FIM)
	elif id_fase == "castelo":
		await cena_historia.mostrar_se_preciso("pausa_castelo", DadosHistorias.PAUSA_CASTELO)


# O tutorial roda só na Fase 1 da primeira vez (ou se pediram para rever
# com ?tutorial=1 / --tutorial). As ferramentas de print/teste que pulam
# as telas também pulam o tutorial, a não ser que peçam ele ("forcar_tutorial").
static var _tutorial_ja_rodou_nesta_sessao: bool = false
var _tutorial_pedido: bool = false   # apertou "Tutorial" no título

func _tutorial_agora() -> bool:
	# Pedido pelo botão: SEMPRE roda (não olha o arquivo de configurações).
	if _tutorial_pedido or get_tree().root.has_meta("forcar_tutorial"):
		_tutorial_pedido = false
		return true
	if not mostrar_telas or _tutorial_ja_rodou_nesta_sessao:
		return false
	if not tutorial.deve_mostrar():
		return false
	_tutorial_ja_rodou_nesta_sessao = true   # "Jogar de novo" não repete o --tutorial
	return true


# true enquanto uma tela/história/tutorial está aberta (o menu de pausa
# não abre por cima delas).
func ocupado() -> bool:
	return _ocupado


# F9 = atalho de teste: vai para a próxima fase de plataforma agora.
func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed and evento.keycode == KEY_F9 and not _ocupado:
		for i in range(fase_atual + 1, DadosFases.FASES.size()):
			if _e_cena_apartada(DadosFases.FASES[i]):
				_ir_para_fase(i)
				return


# Fase com cena própria (sai da arena e depois volta). Hoje: plataforma
# (Trilha) e nave (Nave dos Arrays).
func _e_cena_apartada(dados: Dictionary) -> bool:
	var tipo: String = str(dados.get("tipo", "arena"))
	return tipo != "arena" and dados.get("cena", "") != ""


# Lê o atalho "fase=..." do link (navegador) ou da linha de comando.
# Vale só uma vez por partida (senão o "Jogar de novo" voltaria para lá).
func _fase_pedida() -> int:
	if Progresso.atalho_usado:
		return -1
	Progresso.atalho_usado = true
	var texto := ""
	var chefe := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fase="):
			texto = arg.trim_prefix("--fase=")
		if arg == "--chefe" or arg == "--chefe=1":
			chefe = true
	if OS.has_feature("web"):
		# str(): no HTML5 o eval às vezes não devolve um String nativo.
		var busca := str(JavaScriptBridge.eval("window.location.search", true))
		if "fase=" not in busca and "chefe=" not in busca:
			busca = str(JavaScriptBridge.eval("window.location.href", true))
		if "fase=" in busca:
			texto = busca.split("fase=")[1].split("&")[0].split("#")[0]
		if "chefe=" in busca:
			var v := busca.split("chefe=")[1].split("&")[0].split("#")[0]
			chefe = v != "0" and v != "false"
	if get_tree().root.has_meta("atalho_chefe"):
		chefe = true
	if get_tree().root.has_meta("atalho_fase"):
		texto = str(get_tree().root.get_meta("atalho_fase"))
	Progresso.atalho_chefe = chefe
	if texto == "":
		return 0 if chefe else -1
	return DadosFases.indice_de(texto)


# ---------- pergaminhos da Vila (objetivo da fase 1) ----------

func _pergaminhos() -> Node:
	return principal.get_node_or_null("GerenciadorPergaminhos")


func _missoes() -> Node:
	return principal.get_node_or_null("GerenciadorMissoes")


func _vila_espera_pergaminhos() -> bool:
	var g := _pergaminhos()
	return g != null and g.has_method("todos_coletados")


func _avisar_pergaminhos_faltando(proxima: Dictionary) -> void:
	if _avisou_pergaminhos:
		return
	var chegou_no_tempo: bool = principal.tempo_decorrido >= proxima["comeca_no_tempo"]
	var chegou_no_nivel: bool = jogador.nivel >= proxima["comeca_no_nivel"]
	if not (chegou_no_tempo or chegou_no_nivel):
		return
	_avisou_pergaminhos = true
	var hud: CanvasLayer = principal.get_node_or_null("Hud")
	if hud and hud.has_method("mostrar_aviso"):
		hud.mostrar_aviso(DadosPergaminhos.AVISO_FALTAM)
