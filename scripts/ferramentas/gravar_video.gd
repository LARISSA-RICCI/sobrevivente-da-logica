extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: "robô cinegrafista" do vídeo-tutorial. Joga um pedaço do jogo
# sozinho (aperta as teclas de verdade: W, Espaço, F, P, Enter...) enquanto
# o Movie Maker do Godot grava tudo quadro a quadro.
#
#   xvfb-run godot --path . --resolution 1280x720 --write-movie clipe.avi \
#       --fixed-fps 30 --script res://scripts/ferramentas/gravar_video.gd \
#       -- --video=<segmento> [--fase=...]
#
# Segmentos: abertura (capa + tutorial guiado), vila (pergaminhos, pulo,
# chute, lago, pausa), trilha, lago, lacos, castelo, nave.
# Quem chama tudo isso e monta o vídeo: scripts/ferramentas/gravar_video_tutorial.sh
# ---------------------------------------------------------------------------

const Tutorial := preload("res://scripts/ui/tutorial.gd")
const CenaHistoria := preload("res://scripts/ui/cena_historia.gd")
const CFG := "user://video_tutorial_config.cfg"   # não mexe no configuracoes.cfg de verdade

var _seg := "vila"
var _cena: Node
var _jog: CharacterBody3D
var _proteger := true


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--video="):
			_seg = a.trim_prefix("--video=")
	# Arquivo de configurações só do vídeo, zerado: tutorial e histórias
	# contam como "primeira vez".
	if FileAccess.file_exists(CFG):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	Tutorial.caminho_config = CFG
	CenaHistoria.caminho_config = CFG
	if _seg == "vila":
		root.set_meta("pular_telas_de_fase", true)
	change_scene_to_file("res://cenas/mundo/principal.tscn")
	# trava de segurança: nenhum clipe passa de 3 minutos
	create_timer(180.0, true).timeout.connect(func():
		print("VIDEO: tempo máximo, encerrando")
		quit())
	_rodar.call_deferred()


func _rodar() -> void:
	await _quadros(3)
	match _seg:
		"abertura": await _abertura()
		"vila": await _vila()
		"trilha": await _trilha()
		"lago", "lacos", "castelo": await _arena_fase()
		"nave": await _nave()
	print("VIDEO: segmento %s terminou" % _seg)
	quit()


# ------------------------------------------------------------- utilidades

func _quadros(n: int) -> void:
	for i in n:
		await process_frame


func _esperar(s: float) -> void:
	await create_timer(s, true).timeout


func _tecla(codigo: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = codigo
	e.physical_keycode = codigo
	e.pressed = true
	Input.parse_input_event(e)
	await _quadros(2)
	var s := e.duplicate()
	s.pressed = false
	Input.parse_input_event(s)
	await _quadros(1)


func _pegar_principal() -> void:
	while current_scene == null or not current_scene.has_node("Jogador"):
		await process_frame
	_cena = current_scene
	_jog = _cena.get_node("Jogador")


# Mantém a Lex viva durante a gravação (sem piscar).
func _physics_process(_d: float) -> bool:
	if _proteger and is_instance_valid(_jog) and _jog.vida < 45:
		_jog.vida = _jog.vida_maxima
		_jog.emitir_estado()
	return false


func _yaw_para(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


func _girar_camera_para(alvo: Vector3, s: float) -> void:
	var cam: Node3D = _jog.camera
	var fim := _yaw_para(alvo - _jog.global_position)
	var ini := cam.rotation.y
	var n := int(s * 60.0)
	for i in n:
		await physics_frame
		var t := smoothstep(0.0, 1.0, float(i + 1) / n)
		cam.rotation.y = lerp_angle(ini, fim, t)


# Anda até o ponto (a câmera vai virando junto, suave). Pula se enroscar.
func _andar_ate(alvo: Vector3, max_s := 20.0, raio := 0.7) -> void:
	var cam: Node3D = _jog.camera
	var t := 0.0
	var parado := 0.0
	var ultimo := _jog.global_position
	while t < max_s:
		await physics_frame
		if paused:
			break   # abriu um card de pergaminho: quem chamou fecha
		t += 1.0 / 60.0
		var d := alvo - _jog.global_position
		d.y = 0
		if d.length() < raio:
			break
		cam.rotation.y = lerp_angle(cam.rotation.y, _yaw_para(d), 0.06)
		Input.action_press("mover_cima")
		var andou := (_jog.global_position - ultimo).length()
		ultimo = _jog.global_position
		parado = parado + 1.0 / 60.0 if andou < 0.02 else 0.0
		if parado > 0.4:
			Input.action_press("pular_arena")
			await physics_frame
			Input.action_release("pular_arena")
			parado = 0.0
	Input.action_release("mover_cima")
	print("  andou até %s -> %s (%.1fs)" % [alvo, _jog.global_position, t])


func _bug_parado(pos: Vector3, vida := 3) -> Node3D:
	var bug: Node3D = load("res://cenas/inimigos/bug.tscn").instantiate()
	bug.cena_gema = load("res://cenas/mundo/gema_xp.tscn")
	bug.dano = 0
	bug.vida = vida
	bug.velocidade = 0.0
	_cena.add_child(bug)
	bug.global_position = pos
	return bug


func _fechar_cartao() -> void:
	# espera o card do pergaminho abrir, deixa ler e fecha com Enter
	for i in 90:
		if paused:
			break
		await process_frame
	if paused:
		await _esperar(3.2)
		await _tecla(KEY_ENTER)
		await _esperar(0.5)


func _frente(m: float) -> Vector3:
	var f: Vector3 = -_jog.camera.global_transform.basis.z
	f.y = 0
	return _jog.global_position + f.normalized() * m


# --------------------------------------------------------------- segmentos

# Capa com o vídeo -> botão Tutorial (T) -> tela da Vila -> tutorial guiado.
func _abertura() -> void:
	await _pegar_principal()
	var tut: Node = _cena.get_node("Tutorial")
	await _esperar(7.5)
	await _tecla(KEY_T)            # botão "Tutorial (T)" da capa
	await _esperar(4.5)            # tela da Fase 1
	await _tecla(KEY_ENTER)
	while not tut.rodando:
		await process_frame
	await _esperar(2.5)
	# 1/5 andar
	Input.action_press("mover_cima")
	while tut.rodando and tut.passo == 0:
		await physics_frame
	Input.action_release("mover_cima")
	await _esperar(2.0)
	# 2/5 câmera
	var cam: Node3D = _jog.camera
	var ini := cam.rotation.y
	for i in 120:
		await physics_frame
		cam.rotation.y = ini + sin(float(i) / 120.0 * PI) * 0.9 + float(i) / 120.0 * 0.6
		if tut.passo != 1:
			break
	await _esperar(2.0)
	# 3/5 ataque automático: só espera o bug de treino cair
	var t := 0.0
	while tut.rodando and tut.passo == 2 and t < 15.0:
		await physics_frame
		t += 1.0 / 60.0
	await _esperar(2.0)
	# 4/5 chute: espera o bug chegar pertinho e chuta (F)
	t = 0.0
	while tut.rodando and tut.passo == 3 and t < 15.0:
		var perto := false
		for b in get_nodes_in_group("inimigos"):
			if b.global_position.distance_to(_jog.global_position) < 1.6:
				perto = true
		if perto:
			await _tecla(KEY_F)
			await _esperar(0.6)
		await physics_frame
		t += 1.0 / 60.0
	await _esperar(1.5)
	# 5/5 gemas: anda pegando as gemas
	t = 0.0
	while tut.rodando and tut.passo == 4 and t < 10.0:
		var gema: Node3D = null
		for n in _cena.get_children():
			if n.get_script() and "gema_xp" in str(n.get_script().resource_path):
				gema = n
		if gema:
			await _andar_ate(gema.global_position, 3.0, 0.4)
		else:
			await physics_frame
		t += 0.5
	Input.action_release("mover_cima")
	await _esperar(5.0)


# Vila: pergaminhos, pulo + pisão, chute, ilha segura no lago, pausa.
func _vila() -> void:
	await _pegar_principal()
	_cena.get_node("Spawner").process_mode = Node.PROCESS_MODE_DISABLED
	for b in get_nodes_in_group("inimigos"):
		b.queue_free()
	await _esperar(1.0)
	# pergaminho INT
	await _andar_ate(Vector3(-6.6, 0, -4.2))
	await _fechar_cartao()
	# Pulo + pisão num bug parado
	_jog.get_node("AtaqueAutomatico").process_mode = Node.PROCESS_MODE_DISABLED
	var alvo_pisao := Vector3(-1.0, 0, 0.5)
	await _girar_camera_para(alvo_pisao, 0.6)
	var bug := _bug_parado(alvo_pisao)
	await _esperar(0.6)
	Input.action_press("mover_cima")
	while is_instance_valid(bug) and bug.global_position.distance_to(_jog.global_position) > 2.2:
		await physics_frame
	await _tecla(KEY_SPACE)
	for i in 60:
		await physics_frame
		if _jog.is_on_floor() and i > 20:
			break
	Input.action_release("mover_cima")
	await _esperar(1.6)
	# Chute num bug à frente
	var bug2 := _bug_parado(_frente(1.6) + Vector3(0.2, 0, 0), 3)
	await _esperar(0.8)
	await _tecla(KEY_F)
	await _esperar(1.8)
	_jog.get_node("AtaqueAutomatico").process_mode = Node.PROCESS_MODE_INHERIT
	# Agora com bugs de verdade
	var sp: Node = _cena.get_node("Spawner")
	sp.process_mode = Node.PROCESS_MODE_INHERIT
	# pergaminho STRING
	await _andar_ate(Vector3(14.6, 0, 5.6))
	await _fechar_cartao()
	# Lago: entra na ilha (deck) e pega o FLOAT; bugs que entram na água afundam
	await _andar_ate(ZonaSegura.CENTRO + Vector3(1.8, 0, -0.9), 25.0)
	await _fechar_cartao()
	await _andar_ate(ZonaSegura.CENTRO, 3.0, 0.4)
	# olha para a vila, de onde os bugs vêm
	await _girar_camera_para(Vector3(0, 0, 0), 1.0)
	# vários bugs vindo pela água
	var entrada := Vector3(-ZonaSegura.CENTRO.x, 0, -ZonaSegura.CENTRO.z).normalized()
	var lateral := Vector3(-entrada.z, 0, entrada.x)
	_jog.get_node("AtaqueAutomatico").process_mode = Node.PROCESS_MODE_DISABLED
	await _esperar(1.0)
	var beira := ZonaSegura.empurrar_para_fora(ZonaSegura.CENTRO + entrada * 9.0)
	# câmera de "replay" mais alta, de lado, mostrando a beira do lago
	var cam := Camera3D.new()
	cam.fov = 55.0
	cam.far = 300.0
	_cena.add_child(cam)
	var meio := ZonaSegura.CENTRO.lerp(beira, 0.55)
	cam.global_position = meio + lateral * 7.0 + Vector3(0, 6.0, 0) - entrada * 2.0
	cam.look_at(meio + Vector3(0, 0.3, 0), Vector3.UP)
	cam.current = true
	for k in 6:
		var b: Node3D = load("res://cenas/inimigos/bug.tscn").instantiate()
		b.cena_gema = load("res://cenas/mundo/gema_xp.tscn")
		b.velocidade = 2.6
		_cena.add_child(b)
		b.global_position = ZonaSegura.empurrar_para_fora(beira + lateral * (k - 2.5) * 1.3 + entrada * 1.5)
		await _esperar(0.35)
	await _esperar(6.5)
	cam.queue_free()
	_jog.camera.get_node("Inclinacao/SpringArm3D/Camera3D").current = true
	_jog.get_node("AtaqueAutomatico").process_mode = Node.PROCESS_MODE_INHERIT
	# Pausa (P) -> Tutorial -> cartões
	await _tecla(KEY_P)
	await _esperar(2.5)
	var menu: Node = _cena.get_node_or_null("MenuPausa")
	if menu == null:
		for n in _cena.get_children():
			if n.has_method("abrir_tutorial"):
				menu = n
	menu.abrir_tutorial()
	await _esperar(2.5)
	var tut: Node = _cena.get_node("Tutorial")
	for i in 2:
		tut.proximo()
		await _esperar(2.2)
	await _tecla(KEY_ESCAPE)
	await _esperar(1.0)
	# pergaminho BOOLEAN (escondido atrás da barraca)
	sp.process_mode = Node.PROCESS_MODE_DISABLED
	await _andar_ate(Vector3(20.0, 0, 6.0), 12.0)
	await _andar_ate(Vector3(16.5, 0, -18.0), 15.0)
	await _andar_ate(Vector3(15.5, 0, -29.0), 10.0)
	await _andar_ate(Vector3(11.0, 0, -28.8), 6.0)
	await _fechar_cartao()
	await _esperar(2.0)


# Trilha até o Lago: tela da fase + robô que corre e pula até o portal.
const PX := 1.0 / 32.0
var _ultimo_x := 0.0
var _parado := 0.0
var _segurar := 0.0

func _trilha() -> void:
	await _pegar_principal()
	_proteger = false
	await _esperar(4.5)
	await _tecla(KEY_ENTER)
	while current_scene == null or not ("jogadora" in current_scene) or current_scene.jogadora == null:
		await process_frame
	var fase: Node = current_scene
	await _esperar(1.0)
	var t := 0.0
	while is_instance_valid(fase) and current_scene == fase and t < 150.0:
		await physics_frame
		t += 1.0 / 60.0
		Progresso.vida = maxi(Progresso.vida, 40)
		_pilotar(fase, 1.0 / 60.0)
	Input.action_release("mover_direita")
	Input.action_release("pular")
	print("  trilha: %.1fs" % t)
	await _quadros(10)


func _pilotar(fase: Node, delta: float) -> void:
	var j: CharacterBody3D = fase.jogadora
	if j.travada:
		Input.action_release("mover_direita")
		return
	Input.action_press("mover_direita")
	var p := j.global_position
	var cy := int(floor(fase.altura - p.y - 2.0 * PX))
	var frente := int(p.x + 22.0 * PX)
	var parede: bool = fase._solido(frente, cy) or fase._solido(frente, cy - 1)
	var chao_a_frente := false
	for dy in range(1, 4):
		if fase._letra(frente, cy + dy) in ["#", "T", "="]:
			chao_a_frente = true
	var buraco := j.is_on_floor() and not chao_a_frente
	var inimigo := false
	for n in fase.get_children():
		if n is CharacterBody3D and n != j and n.collision_layer == 4:
			var d: Vector3 = n.global_position - p
			if d.x > 0 and d.x < 2.5 and absf(d.y) < 1.25:
				inimigo = true
	if absf(p.x - _ultimo_x) < 0.5 * PX:
		_parado += delta
	else:
		_parado = 0.0
	_ultimo_x = p.x
	if j.is_on_floor() and (parede or buraco or inimigo or _parado > 0.3):
		Input.action_press("pular")
		_segurar = 0.5
		_parado = 0.0
	if _segurar > 0.0:
		_segurar -= delta
		if _segurar <= 0.0:
			Input.action_release("pular")


# Lago / Laços / Castelo: história (se tiver), tela da fase e um pouco de luta.
func _arena_fase() -> void:
	await _pegar_principal()
	var hist: Node = _cena.get_node("CenaHistoria")
	await _esperar(0.5)
	while hist.rodando:
		await _esperar(4.0)
		await _tecla(KEY_ENTER)
		await _esperar(0.3)
	await _esperar(4.5)
	await _tecla(KEY_ENTER)
	await _esperar(1.0)
	# luta: anda em círculo pela praça, atirando sozinha e chutando quem chega perto
	var sp: Node = _cena.get_node("Spawner")
	var ultimo_chute := -10.0
	var pontos := [Vector3(6, 0, -4), Vector3(0, 0, 4), Vector3(-6, 0, -2), Vector3(-2, 0, -10)]
	var dur := 16.0
	var t0 := Time.get_ticks_msec()
	var i := 0
	var tempo := 0.0
	while tempo < dur:
		var antes := _jog.global_position
		await _andar_ate(pontos[i % pontos.size()], 4.0)
		tempo += 4.0 if _jog.global_position.distance_to(antes) < 0.1 else _jog.global_position.distance_to(antes) / 5.5
		i += 1
		if tempo - ultimo_chute > 4.0:
			for b in get_nodes_in_group("inimigos"):
				if b.global_position.distance_to(_jog.global_position) < 2.2:
					ultimo_chute = tempo
					await _tecla(KEY_F)
					break
	await _esperar(1.0)


# Nave dos Arrays: tela da fase, cartão do array e a nave atirando.
func _nave() -> void:
	await _pegar_principal()
	await _esperar(4.5)
	await _tecla(KEY_ENTER)
	while current_scene == null or not (current_scene is FaseNave):
		await process_frame
	var fase: FaseNave = current_scene
	await _esperar(5.0)
	await _tecla(KEY_ENTER)
	var t := 0.0
	while is_instance_valid(fase) and current_scene == fase and t < 70.0 and fase.ondas_completadas < 2:
		await physics_frame
		t += 1.0 / 60.0
		Progresso.vida = maxi(Progresso.vida, 40)
		if not is_instance_valid(fase.nave):
			continue
		# mira no bug mais perto da nave (o mais baixo)
		var alvo_x := fase.nave.position.x
		var melhor := -INF
		for inv in fase._invasores:
			if is_instance_valid(inv) and inv.position.z > melhor:
				melhor = inv.position.z
				alvo_x = inv.position.x
		var dx := alvo_x - fase.nave.position.x
		Input.action_release("mover_esquerda")
		Input.action_release("mover_direita")
		if dx > 0.25:
			Input.action_press("mover_direita")
		elif dx < -0.25:
			Input.action_press("mover_esquerda")
		if absf(dx) < 0.6 and not is_instance_valid(fase._tiro_jogador):
			Input.action_press("atirar")
			await physics_frame
			Input.action_release("atirar")
	Input.action_release("mover_esquerda")
	Input.action_release("mover_direita")
	print("  nave: %.1fs, ondas %d, pontos %d" % [t, fase.ondas_completadas, fase.pontos])
	await _esperar(2.0)
