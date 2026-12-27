extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: teste automático do PULO e do PISÃO na arena 3D.
# Confere que:
#   - a ação "pular_arena" (Espaço) faz a Lex subir uns 1,2–1,5 m;
#   - não tem pulo duplo (apertar de novo no ar não dá outro impulso);
#   - a ação "pular" (W / seta para cima / Espaço das plataformas) NÃO
#     faz ela pular na arena;
#   - o pulo funciona na água rasa do laguinho;
#   - cair em cima de um bug dá um pisão (3 de dano) e um pulinho.
#   godot --headless --fixed-fps 60 --path . --script res://scripts/ferramentas/testar_pulo.gd
# ---------------------------------------------------------------------------

var _falhas: Array[String] = []


func _initialize() -> void:
	root.set_meta("pular_telas_de_fase", true)
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	await process_frame
	await process_frame
	var cena := current_scene
	cena.get_node("Spawner").process_mode = Node.PROCESS_MODE_DISABLED
	for b in get_nodes_in_group("inimigos"):
		b.queue_free()
	await process_frame
	var jogadora: CharacterBody3D = cena.get_node("Jogador")
	jogadora.get_node("AtaqueAutomatico").process_mode = Node.PROCESS_MODE_DISABLED

	await _aguardar_chao(jogadora)
	var y0 := jogadora.global_position.y

	# 1) W / ação "pular" das plataformas NÃO pulam na arena.
	Input.action_press("pular")
	for i in 8:
		await physics_frame
	Input.action_release("pular")
	await physics_frame
	_conferir(jogadora.global_position.y <= y0 + 0.08, "ação 'pular' (W/↑) não pula na arena (y=%.2f)" % jogadora.global_position.y)

	Input.action_press("mover_cima")
	for i in 8:
		await physics_frame
	Input.action_release("mover_cima")
	await _aguardar_chao(jogadora)
	# W anda, mas a altura continua no chão.
	_conferir(jogadora.is_on_floor() or jogadora.global_position.y <= 0.15, "W só anda, não pula")

	# 2) Espaço ("pular_arena") pula uns 1,2–1,5 m e não tem pulo duplo.
	jogadora.global_position = Vector3(0, 0, 0)
	jogadora.velocity = Vector3.ZERO
	await _aguardar_chao(jogadora)
	var base := jogadora.global_position.y
	var max_y := base
	var pulou_sinal := [false]
	jogadora.pulou.connect(func(): pulou_sinal[0] = true)
	Input.action_press("pular_arena")
	await physics_frame
	Input.action_release("pular_arena")
	var segundo_impulso := false
	var ja_subiu := false
	for i in 90:
		await physics_frame
		max_y = maxf(max_y, jogadora.global_position.y)
		if jogadora.global_position.y > base + 0.4:
			ja_subiu = true
		# No meio do pulo, aperta de novo: não pode ganhar outro impulso.
		if ja_subiu and not segundo_impulso and jogadora.velocity.y > 0.0:
			var vy_antes := jogadora.velocity.y
			Input.action_press("pular_arena")
			await physics_frame
			Input.action_release("pular_arena")
			# Se tivesse pulo duplo, a velocidade vertical voltaria para ~7,3.
			if jogadora.velocity.y > vy_antes + 2.0:
				segundo_impulso = true
		if jogadora.is_on_floor() and ja_subiu:
			break
	var altura := max_y - base
	print("PULO: altura = %.2f m (base %.2f, ápice %.2f) | sinal=%s | pulo duplo? %s" % [
		altura, base, max_y, pulou_sinal[0], segundo_impulso])
	_conferir(pulou_sinal[0], "o sinal 'pulou' disparou")
	_conferir(altura >= 1.15 and altura <= 1.65, "altura do pulo entre 1,15 e 1,65 m (foi %.2f)" % altura)
	_conferir(not segundo_impulso, "não tem pulo duplo")

	# 3) Pulo na água rasa do laguinho.
	var agua := ZonaSegura.CENTRO + Vector3(0, 0, 3.6)  # fora do deck, dentro da água
	_conferir(ZonaSegura.na_agua(agua), "o ponto de teste é água rasa")
	jogadora.global_position = agua
	jogadora.velocity = Vector3.ZERO
	await _aguardar_chao(jogadora)
	var base_agua := jogadora.global_position.y
	var max_agua := base_agua
	Input.action_press("pular_arena")
	await physics_frame
	Input.action_release("pular_arena")
	for i in 80:
		await physics_frame
		max_agua = maxf(max_agua, jogadora.global_position.y)
		if jogadora.is_on_floor() and max_agua > base_agua + 0.5:
			break
	var altura_agua := max_agua - base_agua
	print("PULO na água: altura = %.2f m" % altura_agua)
	_conferir(altura_agua >= 1.15, "pula também na água rasa (%.2f m)" % altura_agua)

	# 4) Pisão: um bug à frente, ela pula e cai em cima.
	jogadora.global_position = Vector3(4, 0, 4)
	jogadora.velocity = Vector3.ZERO
	await _aguardar_chao(jogadora)
	var alvo: Node3D = load("res://cenas/inimigos/bug.tscn").instantiate()
	alvo.cena_gema = null
	alvo.dano = 0   # não machuca a Lex durante o teste
	cena.add_child(alvo)
	alvo.global_position = jogadora.global_position + Vector3(0.15, 0, 0)
	# Trava o bug no lugar (senão ele anda para longe enquanto ela sobe).
	alvo.velocidade = 0.0
	alvo.velocity = Vector3.ZERO
	alvo.set_physics_process(false)
	await process_frame
	var vida_antes: int = alvo.vida
	var pisou_sinal := [0]
	jogadora.pisou.connect(func(n): pisou_sinal[0] = n)
	Input.action_press("pular_arena")
	await physics_frame
	Input.action_release("pular_arena")
	# Espera ela subir e cair em cima do bug.
	for i in 100:
		await physics_frame
		# Mantém o bug debaixo dela, como se ela tivesse pulado no lugar.
		if is_instance_valid(alvo):
			var p := jogadora.global_position
			alvo.global_position = Vector3(p.x + 0.05, 0.0, p.z)
		if pisou_sinal[0] > 0:
			break
	# Mais uns quadros para o dano / bounce aplicarem.
	for i in 8:
		await physics_frame
	var morreu := not is_instance_valid(alvo)
	var vida_depois: int = 0 if morreu else int(alvo.vida)
	var quicou := jogadora.velocity.y > 1.0 or jogadora.global_position.y > 0.2
	print("PISÃO: vida %d -> %d | sinal=%d | quicou=%s | y=%.2f vy=%.2f" % [
		vida_antes, vida_depois, pisou_sinal[0], quicou, jogadora.global_position.y, jogadora.velocity.y])
	_conferir(pisou_sinal[0] > 0, "o sinal 'pisou' disparou")
	_conferir(morreu or vida_depois <= vida_antes - 3, "o pisão tirou 3 de dano (ou matou o bug)")
	_conferir(quicou, "depois do pisão ela dá um pulinho")

	if _falhas.is_empty():
		print("TESTE PULO PASSOU")
		quit(0)
	else:
		for f in _falhas:
			print("FALHOU: ", f)
		print("TESTE PULO FALHOU")
		quit(1)


func _aguardar_chao(j: CharacterBody3D) -> void:
	for i in 30:
		await physics_frame
		if j.is_on_floor():
			return


func _conferir(ok: bool, nome: String) -> void:
	print("  [", "OK" if ok else "X", "] ", nome)
	if not ok:
		_falhas.append(nome)
