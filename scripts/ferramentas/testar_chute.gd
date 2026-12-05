extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: teste automático do CHUTE. Abre a arena, coloca um bug a 1 m
# da jogadora, aperta a ação "chutar" (igual à tecla F) e confere se o bug
# perdeu vida e foi empurrado para longe. Um bug a 2,2 m TAMBÉM é acertado
# (alcance 2,5 m). Um bug a 3,5 m NÃO pode ser acertado. Depois chuta de
# novo na hora para conferir a recarga, e no fim confere que um bug comum
# (3 de vida) cai com um único chute.
#   godot --headless --path . --script res://scripts/ferramentas/testar_chute.gd
# ---------------------------------------------------------------------------

func _initialize() -> void:
	root.set_meta("pular_telas_de_fase", true)
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	await process_frame
	await process_frame
	var cena := current_scene
	cena.get_node("Spawner").process_mode = Node.PROCESS_MODE_DISABLED   # sem bugs novos
	for b in get_nodes_in_group("inimigos"):
		b.queue_free()
	await process_frame
	var jogadora: Node3D = cena.get_node("Jogador")
	jogadora.get_node("AtaqueAutomatico").process_mode = Node.PROCESS_MODE_DISABLED
	var chute: Node = jogadora.get_node("Chute")
	var bug: Node3D = load("res://cenas/inimigos/bug.tscn").instantiate()
	bug.cena_gema = null
	bug.vida = 8   # sobrevive ao chute para medirmos o empurrão
	cena.add_child(bug)
	bug.global_position = jogadora.global_position + Vector3(1.0, 0, 0)
	var medio: Node3D = load("res://cenas/inimigos/bug.tscn").instantiate()
	medio.cena_gema = null
	medio.vida = 8
	cena.add_child(medio)
	medio.global_position = jogadora.global_position + Vector3(-2.2, 0, 0)
	var longe: Node3D = load("res://cenas/inimigos/bug.tscn").instantiate()
	longe.cena_gema = null
	cena.add_child(longe)
	longe.global_position = jogadora.global_position + Vector3(0, 0, 3.5)
	await process_frame
	var vida_antes: int = bug.vida
	var vida_medio_antes: int = medio.vida
	var dist_antes := _dist(bug, jogadora)
	# Aperta "chutar" de verdade (como a tecla F) e solta no quadro seguinte.
	Input.action_press("chutar")
	await process_frame
	await process_frame
	Input.action_release("chutar")
	for i in 12:
		await physics_frame
	var dist_depois := _dist(bug, jogadora)
	print("CHUTE: vida do bug %d -> %d | distância %.2f -> %.2f m | médio %d -> %d | longe %d/%d | alcance %.1f m, dano %d" % [
		vida_antes, bug.vida, dist_antes, dist_depois, vida_medio_antes, medio.vida, longe.vida, 3, chute.alcance, chute.dano])
	var segundo: int = chute.chutar()   # ainda na recarga
	print("CHUTE: chute logo em seguida acertou %d (recarga)" % segundo)
	var ok_perto: bool = bug.vida < vida_antes and dist_depois > dist_antes + 0.5
	var ok_medio: bool = medio.vida < vida_medio_antes
	var ok_longe: bool = longe.vida == 3
	var ok_recarga: bool = segundo == 0
	# Espera a recarga acabar de verdade (não só N quadros: no headless
	# o relógio pode passar devagar ou depressa demais).
	var espera_recarga := 3.0
	while chute.fracao_recarga() > 0.0 and espera_recarga > 0.0:
		await process_frame
		espera_recarga -= 0.05
	if chute.fracao_recarga() > 0.0:
		await create_timer(0.6).timeout
	var comum: Node3D = load("res://cenas/inimigos/bug.tscn").instantiate()
	comum.cena_gema = null
	cena.add_child(comum)
	comum.global_position = jogadora.global_position + Vector3(0, 0, -1.0)
	await process_frame
	var acertos_um: int = chute.chutar()
	await process_frame
	var comum_morreu: bool = not is_instance_valid(comum) or comum.vida <= 0
	print("CHUTE: bug comum (3 de vida) caiu em 1 chute? %s (acertos=%d)" % [comum_morreu, acertos_um])
	var ok: bool = ok_perto and ok_medio and ok_longe and ok_recarga and comum_morreu and acertos_um >= 1
	print("TESTE CHUTE " + ("PASSOU" if ok else "FALHOU"))
	quit(0 if ok else 1)


func _dist(a: Node3D, b: Node3D) -> float:
	var d := a.global_position - b.global_position
	d.y = 0.0
	return d.length()
