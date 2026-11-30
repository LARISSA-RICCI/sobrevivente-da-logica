extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: teste automático da fase de plataforma 3D vista de lado.
#
# 1) PULO: parada no chão, segura o pulo e mede a altura (tem que ser a
#    mesma do 2D antigo: ~3,5 blocos) e confere que ela continua no plano z = 0.
# 2) PLATAFORMA FINA "=": pula por BAIXO de uma, atravessa e fica em pé em cima.
# 3) BURACO: solta ela em cima de um buraco: tem que perder vida e voltar
#    para o checkpoint (ponto de volta).
# 4) ROBÔ: um "robozinho" joga a fase sozinho do começo: segura → e pula
#    quando vê parede, buraco ou joaninha na frente (ou quando fica parado).
#    Tem que chegar no portal e voltar para a arena na fase do Lago.
#
# Como rodar:
#   godot --headless --path . --script res://scripts/ferramentas/testar_plataforma.gd
# Com prints (precisa de tela; em servidor use xvfb-run) a cada N segundos:
#   godot --path . --script res://scripts/ferramentas/testar_plataforma.gd -- \
#         ../../tmp/prints 4
# (o caminho é relativo à pasta do projeto, igual ao capturar_tela.gd)
# ---------------------------------------------------------------------------

const CENA := "res://cenas/plataforma/trilha_ate_o_lago.tscn"
const TEMPO_MAXIMO := 150.0
const PX := 1.0 / 32.0

var _fase: Node
var _relogio := 0.0
var _segurar_pulo := 0.0
var _ultimo_x := 0.0
var _parado := 0.0
var _pasta := ""
var _intervalo := 0.0
var _proximo_print := 1.5
var _n_print := 0
var _quedas := 0
var _caindo := false
var _tempo_portal := 0.0
var _nivel_no_fim := 0
var _falhas: Array[String] = []


func _initialize() -> void:
	root.set_meta("pular_telas_de_fase", true)     # sem telas de fase no teste
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_pasta = args[0]
	if args.size() > 1:
		_intervalo = float(args[1])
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
	while current_scene == null or not ("jogadora" in current_scene) or current_scene.jogadora == null:
		await process_frame
	_fase = current_scene
	var j: CharacterBody3D = _fase.jogadora
	print("TESTE: fase 3D aberta, mapa %dx%d blocos (%s)" % [_fase.largura, _fase.altura, _fase.get_class()])
	_checar(_fase is Node3D and j is CharacterBody3D, "a fase é Node3D e a jogadora é CharacterBody3D")
	_checar(_fase.camera is Camera3D and _fase.camera.current, "câmera 3D lateral ativa")
	await _esperar(0.4)
	_checar(j.is_on_floor(), "começa em pé no chão")

	# ---- 1) altura do pulo ----
	var chao_y := j.global_position.y
	var mais_alto := chao_y
	Input.action_press("pular")
	for i in 60:
		await physics_frame
		mais_alto = maxf(mais_alto, j.global_position.y)
	Input.action_release("pular")
	await _esperar(0.8)
	var altura_pulo := mais_alto - chao_y
	var esperado: float = pow(j.forca_pulo, 2) / (2.0 * j.gravidade)   # = 560²/(2·1400) px do 2D
	print("  pulo: %.2f m (2D antigo: %.2f blocos)" % [altura_pulo, esperado])
	_checar(absf(altura_pulo - esperado) < 0.25, "pulo igual ao do 2D (~3,5 blocos)")
	_checar(absf(j.global_position.z) < 0.001, "jogadora continua no plano z = 0")

	# ---- 2) plataforma fina: atravessa por baixo e fica em cima ----
	var alvo := _achar_plataforma_alcancavel()
	if alvo == Vector3.ZERO:
		_checar(false, "achar uma plataforma '=' alcançável no mapa")
	else:
		# tira as joaninhas de perto (o teste é só do pulo, sem empurrão)
		for n in _fase.get_children():
			if n is CharacterBody3D and n != j and n.global_position.distance_to(alvo) < 8.0:
				n.free()
		j.global_position = alvo
		j.velocity = Vector3.ZERO
		await _esperar(0.3)
		Input.action_press("pular")
		await _esperar(0.45)
		Input.action_release("pular")
		await _esperar(0.8)
		var topo: float = alvo.y + 0.0
		for caixa: AABB in _fase.plataformas_finas:
			if alvo.x > caixa.position.x and alvo.x < caixa.end.x and caixa.end.y > alvo.y:
				topo = caixa.end.y
				break
		print("  plataforma fina: pés em y = %.2f, topo da plataforma = %.2f" % [j.global_position.y, topo])
		_checar(j.is_on_floor() and absf(j.global_position.y - topo) < 0.1, "pulou por baixo da plataforma '=' e ficou em cima")

	# ---- 3) buraco: perde vida e volta para o checkpoint ----
	var buraco := _achar_buraco()
	var vida_antes := Progresso.vida
	j.global_position = buraco
	j.velocity = Vector3.ZERO
	await _esperar(1.6)
	print("  buraco em x = %.1f: vida %d -> %d, voltou para %s" % [buraco.x, vida_antes, Progresso.vida, j.global_position])
	_checar(Progresso.vida < vida_antes, "cair no buraco tira vida")
	_checar(j.global_position.distance_to(_fase.ponto_de_volta) < 1.0, "cair no buraco volta para o checkpoint")

	# ---- 4) robô joga a fase inteira ----
	j.reaparecer(_fase.ponto_de_volta)
	Progresso.vida = Progresso.vida_maxima
	_relogio = 0.0
	_proximo_print = 1.5
	_ultimo_x = j.global_position.x
	while true:
		await physics_frame
		if not is_instance_valid(_fase) or current_scene != _fase:
			break
		if _fase.jogadora.travada and _tempo_portal == 0.0:
			_tempo_portal = _relogio
			_nivel_no_fim = Progresso.nivel
		if _relogio > TEMPO_MAXIMO:
			_checar(false, "robô chega no portal em até %d s (parou em x = %.1f)" % [TEMPO_MAXIMO, _fase.jogadora.global_position.x])
			_terminar()
			return
		_pilotar(1.0 / Engine.physics_ticks_per_second)
		_tirar_print()
	_checar(_tempo_portal > 0.0, "robô chegou no portal  return;  em %.1f s (quedas: %d)" % [_tempo_portal, _quedas])
	# Voltou para a arena: espera ela montar e o gerenciador agir.
	while current_scene == null or not current_scene.has_node("GerenciadorFases"):
		await process_frame
	for i in 10:
		await process_frame
	var g: Node = current_scene.get_node("GerenciadorFases")
	var jogador: Node = current_scene.get_node("Jogador")
	var lago := DadosFases.indice_de("lago")
	print("  voltou para a arena: fase %d (lago = %d), nível %d, vida %d/%d" % [
		g.fase_atual, lago, jogador.nivel, jogador.vida, jogador.vida_maxima])
	_checar(g.fase_atual == lago, "a arena continua na fase do Lago")
	_checar(jogador.nivel == _nivel_no_fim and jogador.vida > 0, "nível e vida voltam para a arena")
	_terminar()


func _terminar() -> void:
	Input.action_release("mover_direita")
	Input.action_release("pular")
	if _falhas.is_empty():
		print("TESTE PASSOU: fase 3D de lado ok (gemas %d, chaves %d, nível %d)" % [Progresso.gemas, Progresso.chaves, _nivel_no_fim])
		quit(0)
	else:
		print("TESTE FALHOU: ", ", ".join(_falhas))
		quit(1)


# Uma plataforma "=" com chão firme logo embaixo (2 ou 3 blocos), para o teste do pulo.
func _achar_plataforma_alcancavel() -> Vector3:
	var m: PackedStringArray = _fase._mapa
	for y in m.size():
		for x in m[0].length():
			if m[y][x] != "=":
				continue
			for dy in range(2, 4):
				if y + dy < m.size() and m[y + dy][x] == "#" and m[y + dy - 1][x] == ".":
					return Vector3(x + 0.5, _fase._y_base(y + dy) + 1.0, 0.0)
	return Vector3.ZERO


# O primeiro buraco do chão (coluna sem "#" na última linha), um pouco acima.
func _achar_buraco() -> Vector3:
	var m: PackedStringArray = _fase._mapa
	var ultima := m[m.size() - 1]
	for x in range(4, ultima.length()):
		if ultima[x] == "." and ultima[x - 1] == ".":
			return Vector3(x + 0.0, _fase.altura - 9.0, 0.0)
	return Vector3(20.5, 6, 0)


func _pilotar(delta: float) -> void:
	var j: CharacterBody3D = _fase.jogadora
	if j.travada:
		Input.action_release("mover_direita")
		return
	Input.action_press("mover_direita")
	var p := j.global_position
	var cy := int(floor(_fase.altura - p.y - 2.0 * PX))     # linha onde estão os pés
	var frente := int(p.x + 22.0 * PX)
	var parede: bool = _fase._solido(frente, cy) or _fase._solido(frente, cy - 1)
	var chao_a_frente := false
	for dy in range(1, 4):
		var l: String = _fase._letra(frente, cy + dy)
		if l in ["#", "T", "="]:
			chao_a_frente = true
	var buraco := j.is_on_floor() and not chao_a_frente
	var inimigo := false
	for n in _fase.get_children():
		if n is CharacterBody3D and n != j and n.collision_layer == 4:
			var d: Vector3 = n.global_position - p
			if d.x > 0 and d.x < 2.5 and absf(d.y) < 1.25:
				inimigo = true
	# parado no mesmo lugar? tenta pular
	if absf(p.x - _ultimo_x) < 0.5 * PX:
		_parado += delta
	else:
		_parado = 0.0
	_ultimo_x = p.x
	if j.is_on_floor() and (parede or buraco or inimigo or _parado > 0.3):
		Input.action_press("pular")
		_segurar_pulo = 0.5
		_parado = 0.0
	if _segurar_pulo > 0.0:
		_segurar_pulo -= delta
		if _segurar_pulo <= 0.0:
			Input.action_release("pular")
	if p.y < -30.0 * PX and not _caindo:
		_quedas += 1
		print("  caiu perto de x = %.1f (%.1f s)" % [p.x, _relogio])
	_caindo = p.y < -30.0 * PX


func _tirar_print() -> void:
	if _intervalo > 0.0 and _relogio >= _proximo_print and DisplayServer.get_name() != "headless":
		_proximo_print += _intervalo
		_n_print += 1
		var img := root.get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path("res://%s/plataforma_%02d.png" % [_pasta, _n_print]))
