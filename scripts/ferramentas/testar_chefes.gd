extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: teste automático dos CHEFES (a regra de cada um).
#   Vila  (Bug Sem Tipo): escudo bloqueia; valor do tipo errado não abre
#         (e cura); valor do tipo certo quebra o escudo; aí ele leva dano;
#         o escudo volta depois da janela.
#   Lago  (Condicional): no "false" (vermelho) não leva dano, chute reflete
#         na Lex e saem ondas de choque; no "true" (verde) leva dano.
#   Laços (Loop Infinito): no FOR é invulnerável e cria EXATAMENTE 5 clones
#         com contador; derrubou os 5 -> WHILE vulnerável; na metade da vida
#         um novo FOR (3 clones).
#   Castelo (O Algoritmo): tipo -> if -> for -> índice, um quarto da vida
#         por etapa; pilar errado não abre, o certo abre.
#   Nave  (nave-mãe): só chefe[alvo] leva dano; índice errado não; ao
#         destruir o alvo, ele vira null e o alvo muda; tudo destruído =
#         vitória.
#   godot --headless --path . --script res://scripts/ferramentas/testar_chefes.gd
# ---------------------------------------------------------------------------

var _falhas: Array[String] = []
var _cena: Node
var _missoes: Node
var _jogadora: Node


func _initialize() -> void:
	root.set_meta("pular_telas_de_fase", true)
	Progresso.atalho_usado = true
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	await _quadros(12)
	_cena = current_scene
	_cena.get_node("Spawner").process_mode = Node.PROCESS_MODE_DISABLED
	_jogadora = _cena.get_node("Jogador")
	_jogadora.get_node("AtaqueAutomatico").process_mode = Node.PROCESS_MODE_DISABLED
	_missoes = _cena.get_node("GerenciadorMissoes")
	await _testar_vila()
	await _testar_lago()
	await _testar_lacos()
	await _testar_castelo()
	await _testar_nave()
	print("TESTE CHEFES " + ("PASSOU" if _falhas.is_empty() else "FALHOU: " + ", ".join(_falhas)))
	quit(0 if _falhas.is_empty() else 1)


# Abre a fase na arena e chama o chefe (como o atalho ?chefe=1).
func _chefe_da_fase(id: String) -> Node:
	var fases: Node = _cena.get_node("GerenciadorFases")
	await fases._ir_para_fase(DadosFases.indice_de(id))
	await _quadros(2)
	_missoes.forcar_objetivos_menos_chefe()
	await _quadros(3)
	_jogadora.vida_maxima = 99999
	_jogadora.vida = 99999
	# Lex longe do chefe (para ele não encostar durante o teste)
	var c: Node3D = _missoes.chefe
	_conferir(is_instance_valid(c), "o chefe de %s apareceu" % id)
	return c


func _testar_vila() -> void:
	var c: Node = await _chefe_da_fase("vila")
	if c == null:
		return
	_conferir(c.etapa == "tipo" and c.escudo and not c.vulneravel(), "Bug Sem Tipo começa com escudo")
	_conferir(c.orbes.size() == 4, "4 bolinhas de valores apareceram (%d)" % c.orbes.size())
	var tipos := {}
	for o in c.orbes:
		tipos[o.get_meta("tipo")] = true
	_conferir(tipos.size() == 4, "uma bolinha de cada tipo (INT, STRING, FLOAT, BOOLEAN)")
	var v0: int = c.vida
	c.receber_dano(10)
	_conferir(c.vida == v0, "com escudo, o dano não passa")
	c.vida = v0 - 10
	var errado: Node3D = c.orbe_errado()
	var ok_errado: bool = c.tocar_orbe(errado)
	_conferir(not ok_errado and c.escudo, "valor do tipo ERRADO não quebra o escudo")
	_conferir(c.vida == v0 - 5, "tipo errado cura o chefe (+5)")
	var certo: Node3D = c.orbe_certo()
	_conferir(certo != null, "existe a bolinha do tipo pedido (%s)" % c.tipo_pedido)
	_conferir(c.tocar_orbe(certo) and not c.escudo and c.vulneravel(), "valor do tipo CERTO quebra o escudo")
	var v1: int = c.vida
	c.receber_dano(3)
	_conferir(c.vida == v1 - 3, "sem escudo, ele leva dano")
	# A janela acaba: escudo volta com um tipo novo e bolinhas novas.
	c._janela = 0.05
	await create_timer(0.3).timeout
	_conferir(c.escudo and c.orbes.size() == 4, "depois da janela, o escudo volta (novo tipo %s)" % c.tipo_pedido)
	# Encostar (andar até a bolinha certa) também vale.
	var alvo: Node3D = c.orbe_certo()
	_jogadora.global_position = Vector3(alvo.global_position.x, _jogadora.global_position.y, alvo.global_position.z)
	await _quadros(3)
	_conferir(not c.escudo, "encostar na bolinha certa quebra o escudo")
	# Mata e confere o sinal.
	c.receber_dano(9999)
	await _quadros(2)
	_conferir(_missoes.chefe_derrotado, "Bug Sem Tipo derrotado conta na missão")


func _testar_lago() -> void:
	var c: Node = await _chefe_da_fase("lago")
	if c == null:
		return
	_conferir(c.etapa == "if", "Condicional usa a regra IF/ELSE")
	c.definir_condicao(false)
	var v0: int = c.vida
	c.receber_dano(10)
	_conferir(c.vida == v0 and not c.vulneravel(), "no else (vermelho), não leva dano")
	_conferir("else" in c.texto_codigo() and "if (escudo == verde)" in c.texto_codigo(), "a HUD mostra o if/else")
	var vida_lex: int = _jogadora.vida
	_jogadora._invulneravel = 0.0
	c.empurrar(Vector3.FORWARD)
	c.receber_dano(3)
	_conferir(_jogadora.vida < vida_lex, "chutar no vermelho reflete o golpe na Lex")
	# Ondas de choque no else
	c._tempo_onda = 0.01
	await create_timer(0.2).timeout
	_conferir(c.ondas.size() >= 1, "no else ele solta ondas de choque para pular")
	c.definir_condicao(true)
	c.receber_dano(10)
	_conferir(c.vida == v0 - 10 and c.vulneravel(), "no if (verde), leva dano")
	# A condição troca sozinha.
	c._tempo_if = 0.01
	await create_timer(0.2).timeout
	_conferir(not c.condicao_verdadeira, "a condição alterna sozinha")
	c.receber_dano(9999)
	_conferir(c.vida == v0 - 10, "com a condição falsa, nem um golpe enorme passa")
	c.definir_condicao(true)
	c.receber_dano(9999)
	await _quadros(2)
	_conferir(_missoes.chefe_derrotado, "Condicional derrotado")


func _testar_lacos() -> void:
	var c: Node = await _chefe_da_fase("lacos")
	if c == null:
		return
	_conferir(c.etapa == "for" and not c.vulneravel(), "Loop Infinito começa no FOR, invulnerável")
	_conferir("i < 5" in c.texto_codigo(), "a HUD mostra for (i = 0; i < 5; i++)")
	var espera := 6.0
	while espera > 0.0 and c.clones_criados < 5:
		await create_timer(0.1).timeout
		espera -= 0.1
	await create_timer(1.0).timeout
	_conferir(c.clones_criados == 5 and c.clones.size() == 5, "o FOR cria EXATAMENTE 5 clones (%d)" % c.clones_criados)
	var v0: int = c.vida
	c.receber_dano(10)
	_conferir(c.vida == v0, "com clones vivos, ele não leva dano")
	for i in 4:
		c.clones[0].receber_dano(99)
		await _quadros(2)
	_conferir(c.clones_derrotados == 4 and not c.em_while, "4 de 5 clones: ainda no FOR (contador %d)" % c.clones_derrotados)
	c.clones[0].receber_dano(99)
	await _quadros(2)
	_conferir(c.em_while and c.vulneravel(), "5 de 5 clones: entra no WHILE, vulnerável")
	_conferir("while (vida > 0)" in c.texto_codigo(), "a HUD mostra while (vida > 0)")
	c._tempo_rajada = 0.01
	await create_timer(0.9).timeout
	_conferir(c.tiros.size() > 0, "no WHILE ele ataca em padrão (anel de tiros)")
	c.receber_dano(c.vida - c.vida_maxima / 2)
	_conferir(c.etapa == "for" and c.for_total == 3 and not c.vulneravel(), "na metade da vida, novo FOR com 3 clones")
	c.em_while = true
	c.receber_dano(9999)
	await _quadros(2)
	_conferir(_missoes.chefe_derrotado, "Loop Infinito derrotado")


func _testar_castelo() -> void:
	var c: Node = await _chefe_da_fase("castelo")
	if c == null:
		return
	_conferir(c.modo == "revisao" and c.etapa == "tipo", "O Algoritmo começa revisando TIPO")
	c.tocar_orbe(c.orbe_certo())
	c.receber_dano(999)
	_conferir(c.etapa == "if" and c.vida == 75, "1/4 da vida: passa para IF (vida %d)" % c.vida)
	c.definir_condicao(false)
	c.receber_dano(999)
	_conferir(c.vida == 75, "no IF falso não leva dano")
	c.definir_condicao(true)
	c.receber_dano(999)
	_conferir(c.etapa == "for" and c.vida == 50 and c.for_total == 3, "2/4: passa para FOR com 3 clones")
	var espera := 4.0
	while espera > 0.0 and c.clones_criados < 3:
		await create_timer(0.1).timeout
		espera -= 0.1
	await _quadros(2)
	for b in c.clones.duplicate():
		b.receber_dano(99)
	await _quadros(3)
	_conferir(c.em_while, "3 clones derrotados: WHILE")
	c.receber_dano(999)
	_conferir(c.etapa == "indice" and c.vida == 25 and c.orbes.size() == 4, "3/4: passa para ÍNDICE com pilar[0..3]")
	var errado: Node3D = c.orbe_errado()
	_conferir(not c.tocar_orbe(errado) and c.escudo, "pilar com índice errado não abre o escudo")
	_conferir(c.tocar_orbe(c.orbe_certo()) and c.vulneravel(), "pilar[%d] certo abre o escudo" % c.indice_pedido)
	c.receber_dano(999)
	await _quadros(2)
	_conferir(_missoes.chefe_derrotado, "O Algoritmo derrotado")


func _testar_nave() -> void:
	paused = false
	root.set_meta("ir_para_chefe", true)
	Progresso.comecar_do_zero(DadosFases.indice_de("castelo"))
	change_scene_to_file("res://cenas/nave/nave_dos_arrays.tscn")
	await _quadros(14)
	var f: Node = current_scene
	root.remove_meta("ir_para_chefe")
	f.pausar_formacao(true)
	f._chefe_tiro_timer = 9999.0
	_conferir(f.chefe_ativo and f.segmentos_vivos().size() == 5 and f.vida_do_chefe() == 15,
		"atalho do chefe: nave-mãe com chefe[0..4] (15 de vida)")
	_conferir(f.hud.chefe_visivel(), "a barra do chefe aparece na Nave")
	var alvo: int = f.indice_alvo
	var errado := (alvo + 1) % 5
	f.acertar_segmento_de_teste(errado)
	_conferir(f.vida_do_chefe() == 15, "acertar chefe[%d] (índice errado) não dá dano" % errado)
	f.acertar_segmento_de_teste(alvo)
	_conferir(f.vida_do_chefe() == 14, "acertar chefe[%d] (o pedido) dá dano" % alvo)
	f.acertar_segmento_de_teste(alvo)
	f.acertar_segmento_de_teste(alvo)
	_conferir(f.segmentos_vivos().size() == 4 and f.indice_alvo != alvo, "chefe[%d] = null e o alvo muda (agora chefe[%d])" % [alvo, f.indice_alvo])
	f.acertar_segmento_de_teste(alvo)
	_conferir(f.vida_do_chefe() == 12, "o segmento destruído não leva mais dano")
	# Tiro de verdade: alinha a nave com o alvo e atira.
	var seg: Area3D = f._segmento(f.indice_alvo)
	f._nave_mae.position.x = 0.0
	f.remover_barreiras()
	await _quadros(2)
	f.nave.position.x = seg.global_position.x
	var antes: int = f.vida_do_chefe()
	f.forcar_tiro()
	var espera := 2.0
	while espera > 0.0 and f.vida_do_chefe() == antes:
		await create_timer(0.05).timeout
		espera -= 0.05
	_conferir(f.vida_do_chefe() == antes - 1, "um tiro de verdade no segmento pedido tira 1")
	f.forcar_destruir_chefe()
	_conferir(f.chefe_destruido and f._terminou, "nave-mãe destruída: vitória da Nave")


func _conferir(ok: bool, o_que: String) -> void:
	print(("  ok   " if ok else "  FALHOU ") + o_que)
	if not ok:
		_falhas.append(o_que)


func _quadros(n: int) -> void:
	for i in n:
		await process_frame
