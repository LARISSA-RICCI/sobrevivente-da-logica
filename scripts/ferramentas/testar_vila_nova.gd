extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: teste automático da VILA NOVA (reforma de 30/11/2026).
# Confere que:
#   - a arena tem 140 m x 140 m (paredes em ±69,5 m) e o spawner usa 66 m;
#   - as casas, barracas e o poço têm colisão (a Lex não atravessa uma casa);
#   - o spawner nunca cria bugs dentro de casas/barracas, nem na água;
#   - os 2 computadores retrô existem, brilham e mostram a dica só de perto;
#   - o cenário continua leve (poucos nós; o que se repete é MultiMesh).
#   godot --headless --path . --script res://scripts/ferramentas/testar_vila_nova.gd
# ---------------------------------------------------------------------------

var _falhas: Array[String] = []


func _initialize() -> void:
	root.set_meta("pular_telas_de_fase", true)
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	await _quadros(8)
	var cena := current_scene
	var jogadora: CharacterBody3D = cena.get_node("Jogador")
	var arena: Node3D = cena.get_node("Arena")
	var spawner: Node = cena.get_node("Spawner")
	spawner.process_mode = Node.PROCESS_MODE_DISABLED
	jogadora.get_node("AtaqueAutomatico").process_mode = Node.PROCESS_MODE_DISABLED
	for b in get_nodes_in_group("inimigos"):
		b.queue_free()
	await process_frame

	# Tamanho da arena.
	var norte: Node3D = arena.get_node("Paredes/Norte")
	var leste: Node3D = arena.get_node("Paredes/Leste")
	_conferir(is_equal_approx(norte.position.z, -69.5) and is_equal_approx(leste.position.x, 69.5),
		"paredes em ±69,5 m (arena de 140 m x 140 m)")
	_conferir(is_equal_approx(spawner.limite_arena, MapaVila.LIMITE_SPAWN) and MapaVila.LIMITE_SPAWN > 60.0,
		"spawner usa o limite novo (%.0f m)" % spawner.limite_arena)
	_conferir(arena.tamanho >= 70.0, "arena.gd usa o tamanho novo")

	# Colisão das casas: a Lex anda para o norte contra a casa do meio.
	var casa: Array = MapaVila.CASAS[2]
	var frente := Vector3(casa[1], jogadora.global_position.y, casa[2] + MapaVila.PROFUNDIDADE_CASA / 2.0 + 2.0)
	jogadora.global_position = frente
	await _quadros(2)
	Input.action_press("mover_cima")
	await create_timer(1.6).timeout
	Input.action_release("mover_cima")
	var dentro := MapaVila.dentro_de_construcao(jogadora.global_position, -0.2)
	_conferir(not dentro and jogadora.global_position.z > casa[2],
		"a Lex não atravessou a casa (z=%.2f, casa em z=%.2f)" % [jogadora.global_position.z, casa[2]])

	# Spawner: jogadora no meio da feira (cercada de barracas e casas).
	spawner.distancia_spawn = 6.0
	var ruins := 0
	for lugar in [Vector3(0, 0, -28.5), Vector3(-21.0, 0, -25.0), Vector3(11.0, 0, -29.0)]:
		jogadora.global_position = lugar + Vector3(0, 0.1, 0)
		for i in 60:
			var p: Vector3 = spawner._posicao_spawn()
			if MapaVila.dentro_de_construcao(p, 0.0) or ZonaSegura.proibida_para_spawn(p):
				ruins += 1
	_conferir(ruins == 0, "o spawner não cria bugs dentro de casas/barracas/lago (ruins: %d)" % ruins)

	# Computadores retrô: 2, com brilho, dica escondida longe e visível perto.
	var dicas: Array = []
	for n in arena.find_children("DicaComputador*", "Label3D", true, false):
		dicas.append(n)
	_conferir(dicas.size() == MapaVila.COMPUTADORES.size() and dicas.size() == 2,
		"há 2 computadores com dica (achados %d)" % dicas.size())
	_conferir(arena.find_children("BrilhoComputador*", "", true, false).size() == 2,
		"os 2 computadores brilham")
	jogadora.global_position = Vector3(0, 0.1, 6)
	await create_timer(0.6).timeout
	var algum_visivel := false
	for d in dicas:
		algum_visivel = algum_visivel or d.visible
	_conferir(not algum_visivel, "longe dos computadores a dica fica escondida")
	var pc: Vector3 = MapaVila.COMPUTADORES[0]["posicao"]
	jogadora.global_position = pc + Vector3(0.0, 0.1, 1.6)
	await create_timer(0.6).timeout
	_conferir(dicas.size() > 0 and dicas[0].visible and dicas[0].modulate.a > 0.5
		and "int vidas = 3" in dicas[0].text, "perto do computador aparece '> int vidas = 3'")

	# Leveza: contar nós do cenário e lotes MultiMesh.
	var decoracao := arena.get_node("Decoracao")
	var nos := decoracao.find_children("*", "", true, false).size()
	var lotes := decoracao.find_children("Lote_*", "MultiMeshInstance3D", true, false)
	var copias := 0
	for l in lotes:
		copias += l.multimesh.instance_count
	print("  info: %d nós no cenário, %d lotes MultiMesh com %d cópias" % [nos, lotes.size(), copias])
	_conferir(nos < 260, "cenário com poucos nós (%d)" % nos)
	_conferir(copias > 4000, "o que se repete está em MultiMesh (%d cópias)" % copias)

	print("TESTE VILA NOVA " + ("PASSOU" if _falhas.is_empty() else "FALHOU: " + ", ".join(_falhas)))
	quit(0 if _falhas.is_empty() else 1)


func _conferir(ok: bool, o_que: String) -> void:
	print(("  ok   " if ok else "  FALHOU ") + o_que)
	if not ok:
		_falhas.append(o_que)


func _quadros(n: int) -> void:
	for i in n:
		await process_frame
