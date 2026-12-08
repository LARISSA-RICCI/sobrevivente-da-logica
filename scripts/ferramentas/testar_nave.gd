extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: teste automático da fase "Nave dos Arrays".
#
# 1) A nave anda para a direita (ação mover_direita).
# 2) Um tiro da Lex acerta um invasor: ele some e os pontos sobem.
# 3) Limpar a onda avança para a onda 2 (e de novo até a 3ª). Depois vem
#    a nave-mãe (chefe); destruída, o jogo volta para a arena no Castelo.
# 4) Levar um tiro inimigo reduz a vida (e com vida 0 aparece o Fim de jogo).
#
# Como rodar:
#   godot --headless --path . --script res://scripts/ferramentas/testar_nave.gd
# ---------------------------------------------------------------------------

const CENA := "res://cenas/nave/nave_dos_arrays.tscn"
const TEMPO_MAXIMO := 40.0

var _fase: Node
var _relogio := 0.0
var _falhas: Array[String] = []
var _nivel_no_fim := 0


func _initialize() -> void:
	root.set_meta("pular_telas_de_fase", true)
	change_scene_to_file(CENA)
	_rodar()


func _checar(ok: bool, texto: String) -> void:
	print(("  ok   " if ok else "  FALHA ") + texto)
	if not ok:
		_falhas.append(texto)


func _esperar(segundos: float) -> void:
	var fim := _relogio + segundos
	while _relogio < fim:
		await physics_frame


func _physics_process(delta: float) -> bool:
	_relogio += delta
	return false


func _rodar() -> void:
	# espera a cena montar a nave e a primeira onda
	while current_scene == null or not (current_scene is FaseNave) or current_scene.nave == null:
		await process_frame
		if _relogio > 8.0:
			_checar(false, "a fase Nave dos Arrays abriu (timeout)")
			_terminar()
			return
	_fase = current_scene
	print("TESTE: Nave dos Arrays aberta (onda %d, invasores %d)" % [_fase.onda_atual, _fase.quantidade_invasores()])
	_checar(_fase is Node3D and _fase.nave is Area3D, "a fase é Node3D e a nave é Area3D")
	_checar(_fase.onda_atual == 1 and _fase.quantidade_invasores() == 40, "onda 1 começa com uma matriz 5x8 (40 bugs)")
	# a carta de arrays não aparece (pulamos as telas no teste)
	_checar(_fase._em_intro == false, "a carta de introdução foi pulada no teste")
	_checar(_fase.get_node_or_null("MenuPausa") != null, "menu de pausa (Esc/P e Tutorial) está na fase")
	_checar(_fase.get_node_or_null("Tutorial") != null, "o Tutorial (cartões da pausa) está na fase")
	await _esperar(0.3)

	# ---- 1) a nave se move ----
	var x0: float = _fase.nave.position.x
	Input.action_press("mover_direita")
	await _esperar(0.4)
	Input.action_release("mover_direita")
	var x1: float = _fase.nave.position.x
	print("  nave andou de x = %.1f para %.1f" % [x0, x1])
	_checar(x1 > x0 + 2.0, "a nave anda para a direita com mover_direita")
	Input.action_press("mover_esquerda")
	await _esperar(0.4)
	Input.action_release("mover_esquerda")
	var x2: float = _fase.nave.position.x
	_checar(x2 < x1 - 2.0, "a nave anda para a esquerda com mover_esquerda")

	# ---- 2) um tiro mata um invasor ----
	# Congela a formação e tira as barreiras (senão o tiro encosta num
	# bloco { } ou o bug sai da linha de tiro enquanto o tiro sobe).
	_fase.pausar_formacao(true)
	_fase.remover_barreiras()
	await _esperar(0.1)
	var alvo: Area3D = _achar_invasor(4, 3)
	_checar(alvo != null, "achou o invasor bugs[4][3]")
	if alvo != null:
		_fase.nave.position.x = alvo.position.x
		var vivos_antes: int = _fase.quantidade_invasores()
		var pts_antes: int = _fase.pontos
		var vida_antes := Progresso.vida
		_fase.forcar_tiro()
		_checar(_fase._tiro_jogador != null, "Espaço/forcar_tiro cria um tiro da nave")
		var z_tiro: float = _fase._tiro_jogador.position.z if _fase._tiro_jogador else 0.0
		var dist: float = maxf(z_tiro - alvo.position.z, 2.0)
		var espera: float = dist / 22.0 + 0.45
		print("  viewport %s, nave z=%.1f, alvo z=%.1f, tiro z=%.1f, espera %.2f s" % [
			str(_fase.get_viewport().get_visible_rect().size), _fase.nave.position.z, alvo.position.z, z_tiro, espera])
		await _esperar(espera)
		var vivos_depois: int = _fase.quantidade_invasores()
		var tiro_depois := "sumiu" if not is_instance_valid(_fase._tiro_jogador) else str(_fase._tiro_jogador.position)
		print("  tiro: invasores %d -> %d, pontos %d -> %d (tiro saiu em z=%.1f, depois: %s)" % [vivos_antes, vivos_depois, pts_antes, _fase.pontos, z_tiro, tiro_depois])
		_checar(vivos_depois == vivos_antes - 1, "o tiro da Lex derruba um invasor")
		_checar(_fase.pontos > pts_antes, "derrubar um invasor soma pontos")
		_checar(Progresso.vida == vida_antes, "um tiro bem-sucedido não tira vida")
	_fase.pausar_formacao(false)

	# ---- 3) limpar a onda avança ----
	# mata o resto da onda 1 de uma vez (o gancho do teste)
	_fase.forcar_limpar_onda()
	# a troca de onda espera 1,4 s
	await _esperar(2.0)
	print("  depois da onda 1: onda %d, completadas %d, invasores %d" % [
		_fase.onda_atual, _fase.ondas_completadas, _fase.quantidade_invasores()])
	_checar(_fase.ondas_completadas == 1, "limpar a onda 1 conta como onda completada")
	_checar(_fase.onda_atual == 2 and _fase.quantidade_invasores() == 40, "a onda 2 começa com a matriz de novo")

	# ---- 4) levar um tiro reduz a vida ----
	var vida1 := Progresso.vida
	_fase.acertar_nave_de_teste()
	await _esperar(0.25)
	print("  hit: vida %d -> %d" % [vida1, Progresso.vida])
	_checar(Progresso.vida == vida1 - 34, "levar um tiro tira 34 de vida")
	# no período de invulnerabilidade, um segundo tiro não deve contar
	var vida2 := Progresso.vida
	_fase.acertar_nave_de_teste()
	await _esperar(0.2)
	_checar(Progresso.vida == vida2, "logo depois do hit, ela fica invulnerável")

	# ---- 4b) vida chega a 0: fim de jogo (numa fase FRESCA, depois da vitória
	# seria tarde). Fazemos isso numa segunda passagem, depois de testar a
	# volta para o Castelo. Primeiro terminamos as ondas 2 e 3. ----
	_nivel_no_fim = Progresso.nivel
	_fase.forcar_limpar_onda()
	await _esperar(2.0)
	_checar(_fase.onda_atual == 3, "a onda 3 começa depois de limpar a 2")
	_fase.forcar_limpar_onda()
	# Desde as missões (06/12/2026): depois da 3ª onda vem a nave-mãe
	# (chefe). Só o índice pedido leva dano (testar_chefes.gd confere a
	# regra); aqui a gente só destrói ela para seguir.
	await _esperar(2.4)
	_checar(_fase.chefe_ativo and _fase.segmentos_vivos().size() == 5, "depois da 3ª onda aparece a nave-mãe chefe[0..4]")
	_checar(current_scene == _fase, "a fase não acaba antes do chefe")
	_checar(_fase.missao_feita("ondas"), "a missão marcou as 3 ondas")
	_fase.forcar_destruir_chefe()
	_checar(_fase.chefe_destruido, "a nave-mãe foi destruída")
	# vitória: espera o aviso e a troca de cena
	var limite := _relogio + 6.0
	while current_scene == _fase and _relogio < limite:
		await process_frame
	# voltou para a arena?
	while (current_scene == null or not current_scene.has_node("GerenciadorFases")) and _relogio < limite + 4.0:
		await process_frame
	if current_scene == null or not current_scene.has_node("GerenciadorFases"):
		_checar(false, "depois das 3 ondas e do chefe, o jogo volta para a arena")
		_terminar()
		return
	# espera o gerenciador aplicar o Progresso e ir para o Castelo
	# (mostrar_telas está desligado pelo meta pular_telas_de_fase)
	for i in 20:
		await process_frame
	var g: Node = current_scene.get_node("GerenciadorFases")
	var jogador: Node = current_scene.get_node("Jogador")
	var castelo := DadosFases.indice_de("castelo")
	var nave_i := DadosFases.indice_de("nave")
	print("  voltou para a arena: fase %d (nave = %d, castelo = %d), nível %d, vida %d/%d" % [
		g.fase_atual, nave_i, castelo, jogador.nivel, jogador.vida, jogador.vida_maxima])
	_checar(nave_i == 4 and castelo == 5, "a Nave dos Arrays fica depois dos Laços e antes do Castelo")
	_checar(g.fase_atual == castelo, "depois das 3 ondas, a arena segue no Castelo")
	_checar(jogador.vida > 0, "a vida volta para a arena")
	_checar(DadosFases.indice_de("nave") >= 0, "o atalho ?fase=nave / --fase=nave existe")

	# ---- 4c) reabre a fase e testa o fim de jogo por vida 0 ----
	# (não depende da cena anterior; a gente recomeça do zero)
	Progresso.comecar_do_zero(castelo)
	root.set_meta("pular_telas_de_fase", true)
	change_scene_to_file(CENA)
	_relogio = 0.0
	while current_scene == null or not (current_scene is FaseNave) or current_scene.nave == null:
		await process_frame
		if _relogio > 8.0:
			_checar(false, "reabriu a fase para o teste de fim de jogo")
			_terminar()
			return
	_fase = current_scene
	await _esperar(0.3)
	# 3 tiros de 34 derrubam 100 de vida
	for i in 3:
		_fase._invulneravel = 0.0
		_fase.acertar_nave_de_teste()
		await _esperar(0.35)
	# a tela de Fim de jogo aparece depois de 0,8 s
	await _esperar(1.0)
	print("  depois de 3 hits: vida %d, morreu = %s, fim visível = %s" % [
		Progresso.vida, _fase._morreu, _fase.hud.fim_de_jogo.visible])
	_checar(_fase._morreu and Progresso.vida == 0, "com a vida em 0 a Lex 'morre' na fase")
	_checar(_fase.hud.fim_de_jogo.visible, "aparece a tela de Fim de jogo")

	_terminar()


func _achar_invasor(linha: int, coluna: int) -> Area3D:
	for inv in _fase._invasores:
		if is_instance_valid(inv) and int(inv.get_meta("linha")) == linha and int(inv.get_meta("coluna")) == coluna:
			return inv
	return null


func _terminar() -> void:
	Input.action_release("mover_direita")
	Input.action_release("mover_esquerda")
	Input.action_release("atirar")
	if _falhas.is_empty():
		print("TESTE PASSOU: Nave dos Arrays ok (pontos finais conferidos, Castelo em seguida)")
		quit(0)
	else:
		print("TESTE FALHOU: ", ", ".join(_falhas))
		quit(1)
