extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: teste automático do CHUTE. Abre a arena, coloca um bug a 1 m
# da jogadora, aperta a ação "chutar" (igual à tecla F) e confere se o bug
# perdeu vida e foi empurrado para longe. Depois chuta de novo na hora para
# conferir a recarga, e tenta um bug longe (2,5 m) que NÃO pode ser acertado.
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
	var bug: Node3D = load("res://cenas/inimigos/bug.tscn").instantiate()
	bug.cena_gema = null
	cena.add_child(bug)
	bug.global_position = jogadora.global_position + Vector3(1.0, 0, 0)
	var longe: Node3D = load("res://cenas/inimigos/bug.tscn").instantiate()
	cena.add_child(longe)
	longe.global_position = jogadora.global_position + Vector3(-2.5, 0, 0)
	await process_frame
	var vida_antes: int = bug.vida
	var dist_antes := _dist(bug, jogadora)
	# Aperta "chutar" de verdade (como a tecla F) e solta no quadro seguinte.
	Input.action_press("chutar")
	await process_frame
	await process_frame
	Input.action_release("chutar")
	for i in 12:
		await physics_frame
	var dist_depois := _dist(bug, jogadora)
	print("CHUTE: vida do bug %d -> %d | distância %.2f -> %.2f m | bug longe com vida %d/%d" % [
		vida_antes, bug.vida, dist_antes, dist_depois, longe.vida, 3])
	var segundo: int = jogadora.get_node("Chute").chutar()   # ainda na recarga
	print("CHUTE: chute logo em seguida acertou %d (recarga)" % segundo)
	var ok: bool = bug.vida < vida_antes and dist_depois > dist_antes + 0.5 and longe.vida == 3 and segundo == 0
	print("TESTE CHUTE " + ("PASSOU" if ok else "FALHOU"))
	quit(0 if ok else 1)


func _dist(a: Node3D, b: Node3D) -> float:
	var d := a.global_position - b.global_position
	d.y = 0.0
	return d.length()
