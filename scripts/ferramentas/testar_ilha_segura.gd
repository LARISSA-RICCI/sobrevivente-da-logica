extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: teste automático da ZONA SEGURA (laguinho da Vila).
# Confere que:
#   - a geometria (água / deck / spawn) está certa;
#   - um bug que persegue a Lex no deck entra na água, afunda e NÃO chega
#     no deck; não solta gema de XP;
#   - um bug de treino (dano 0) na água NÃO afunda;
#   - a Lex pode ficar na água e no deck sem morrer;
#   - o spawner nunca cria bugs na água nem no deck.
#   godot --headless --path . --script res://scripts/ferramentas/testar_ilha_segura.gd
# ---------------------------------------------------------------------------

var _falhas: Array[String] = []


func _initialize() -> void:
	_testar_geometria()

	root.set_meta("pular_telas_de_fase", true)
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	await _quadros(6)
	var cena := current_scene
	var jogadora: Node3D = cena.get_node("Jogador")
	cena.get_node("Spawner").process_mode = Node.PROCESS_MODE_DISABLED
	jogadora.get_node("AtaqueAutomatico").process_mode = Node.PROCESS_MODE_DISABLED
	for b in get_nodes_in_group("inimigos"):
		b.queue_free()
	await process_frame

	# Lex no deck: não morre.
	jogadora.global_position = ZonaSegura.CENTRO + Vector3(0, jogadora.global_position.y, 0)
	await _quadros(8)
	_conferir(not jogadora.esta_morto(), "a Lex no deck não morre")
	_conferir(ZonaSegura.no_deck(jogadora.global_position), "a Lex ficou no deck")

	# Lex na água rasa: também não morre.
	var na_agua := ZonaSegura.CENTRO + Vector3(3.6, jogadora.global_position.y, 0)
	_conferir(ZonaSegura.na_agua(na_agua), "o ponto de teste da Lex é água")
	jogadora.global_position = na_agua
	await _quadros(8)
	_conferir(not jogadora.esta_morto(), "a Lex na água rasa não morre")

	# Volta a Lex para o deck e solta um bug em terra, na beira, perseguindo-a.
	jogadora.global_position = ZonaSegura.CENTRO + Vector3(0, jogadora.global_position.y, 0)
	var entrada := Vector3(-ZonaSegura.CENTRO.x, 0, -ZonaSegura.CENTRO.z).normalized()
	# Logo FORA da água, no caminho da entrada (lado da vila).
	var pos_bug := ZonaSegura.empurrar_para_fora(ZonaSegura.CENTRO + entrada * 5.0)
	_conferir(not ZonaSegura.na_agua(pos_bug), "o bug de perseguição nasce em terra")

	var bug: Node3D = load("res://cenas/inimigos/bug.tscn").instantiate()
	bug.cena_gema = load("res://cenas/mundo/gema_xp.tscn")
	bug.velocidade = 4.0   # um pouco mais rápido, para o teste não demorar
	cena.add_child(bug)
	bug.global_position = pos_bug

	var entrou_no_deck_vivo := false
	var afogou := false
	for i in 180:   # até ~3 s de física
		await physics_frame
		if not is_instance_valid(bug):
			afogou = true
			break
		if bug.esta_afogando():
			afogou = true
			# enquanto afunda, pode atravessar o raio; o que importa é não
			# chegar LÁ VIVO (ainda perseguindo).
			break
		if ZonaSegura.no_deck(bug.global_position):
			entrou_no_deck_vivo = true
			break
	_conferir(afogou, "o bug que persegue a Lex no deck afunda na água")
	_conferir(not entrou_no_deck_vivo, "o bug não chegou no deck vivo")
	# Espera o tween de afundar (0,7 s) terminar e a gema (se houvesse) aparecer.
	await create_timer(1.0).timeout
	await process_frame
	_conferir(not is_instance_valid(bug), "o bug afogado sumiu da cena")
	var gemas := _contar_gemas(cena)
	_conferir(gemas == 0, "bug afogado não soltou gema de XP (achadas: %d)" % gemas)

	# Bug de treino (dano 0) na água: NÃO afunda.
	var treino: Node3D = load("res://cenas/inimigos/bug.tscn").instantiate()
	treino.cena_gema = null
	treino.dano = 0
	treino.velocidade = 0.2
	cena.add_child(treino)
	treino.global_position = ZonaSegura.CENTRO + Vector3(3.6, 0, 0)
	_conferir(ZonaSegura.na_agua(treino.global_position), "o bug de treino nasceu na água")
	for i in 40:
		await physics_frame
	_conferir(is_instance_valid(treino) and not treino.esta_afogando(),
		"o bug de treino (dano 0) não afundou na água")
	if is_instance_valid(treino):
		treino.queue_free()

	# Spawner: jogadora no deck, anel curto (cairia na água se não evitou).
	var spawner: Node = cena.get_node("Spawner")
	spawner.distancia_spawn = 3.0
	spawner.process_mode = Node.PROCESS_MODE_INHERIT
	jogadora.global_position = ZonaSegura.CENTRO + Vector3(0, jogadora.global_position.y, 0)
	var nascidos_no_lago := 0
	for i in 20:
		spawner._criar_inimigo()
	await process_frame
	for b in get_nodes_in_group("inimigos"):
		if ZonaSegura.proibida_para_spawn(b.global_position):
			nascidos_no_lago += 1
	_conferir(nascidos_no_lago == 0, "o spawner não cria bugs na água nem no deck")

	print("TESTE ILHA SEGURA " + ("PASSOU" if _falhas.is_empty() else "FALHOU: " + ", ".join(_falhas)))
	quit(0 if _falhas.is_empty() else 1)


func _testar_geometria() -> void:
	_conferir(ZonaSegura.no_deck(ZonaSegura.CENTRO), "o centro do lago é o deck")
	_conferir(not ZonaSegura.na_agua(ZonaSegura.CENTRO), "o centro NÃO é água")
	var agua := ZonaSegura.CENTRO + Vector3(3.5, 0, 0)
	_conferir(ZonaSegura.na_agua(agua), "um ponto a 3,5 m do centro é água")
	_conferir(ZonaSegura.no_lago(agua), "esse ponto também está no lago")
	_conferir(ZonaSegura.proibida_para_spawn(agua), "água é proibida para spawn")
	_conferir(ZonaSegura.proibida_para_spawn(ZonaSegura.CENTRO), "deck é proibido para spawn")
	var terra := ZonaSegura.CENTRO + Vector3(20, 0, 0)
	_conferir(not ZonaSegura.no_lago(terra), "bem longe do lago não é lago")
	_conferir(not ZonaSegura.proibida_para_spawn(terra), "terra é permitida para spawn")
	var empurrado := ZonaSegura.empurrar_para_fora(ZonaSegura.CENTRO)
	_conferir(not ZonaSegura.no_lago(empurrado), "empurrar_para_fora tira do lago")
	print("geometria da zona segura ok? ", _falhas.is_empty())


func _contar_gemas(cena: Node) -> int:
	var n := 0
	for f in cena.get_children():
		if f is Node and f.get_script() != null:
			var caminho := str(f.get_script().resource_path)
			if "gema_xp" in caminho:
				n += 1
	return n


func _conferir(ok: bool, o_que: String) -> void:
	print(("  ok   " if ok else "  FALHOU ") + o_que)
	if not ok:
		_falhas.append(o_que)


func _quadros(n: int) -> void:
	for i in n:
		await process_frame
