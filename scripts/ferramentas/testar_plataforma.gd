extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: teste automático da fase de plataforma. Um "robozinho" joga a
# fase sozinho: segura → e pula quando vê parede, buraco ou joaninha na
# frente (ou quando fica parado). Se chegar no portal, o teste PASSOU.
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
var _vida_antes := 0
var _caindo := false
var _quadros_na_arena := 0
var _abriu := false
var _tempo_portal := 0.0
var _nivel_no_fim := 0


func _initialize() -> void:
	root.set_meta("pular_telas_de_fase", true)     # sem telas de fase no teste
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_pasta = args[0]
	if args.size() > 1:
		_intervalo = float(args[1])
	change_scene_to_file(CENA)


func _process(delta: float) -> bool:
	if not _abriu:
		_fase = current_scene
		if _fase == null or _fase.jogadora == null:
			_fase = null
			return false
		_abriu = true
		_ultimo_x = _fase.jogadora.global_position.x
		_vida_antes = Progresso.vida
		print("TESTE: fase aberta, mapa %dx%d px" % [_fase.largura_px, _fase.altura_px])
	# A fase terminou e voltou para a arena?
	if not is_instance_valid(_fase) or current_scene != _fase:
		if current_scene == null or not current_scene.has_node("GerenciadorFases"):
			return false
		_quadros_na_arena += 1
		if _quadros_na_arena < 10:
			return false       # espera a arena montar e o gerenciador agir
		var g: Node = current_scene.get_node("GerenciadorFases")
		var jogador: Node = current_scene.get_node("Jogador")
		var lago := DadosFases.indice_de("lago")
		print("TESTE: voltou para a arena: fase %d (lago = %d), nível %d, vida %d/%d, tempo %.0f s" % [
			g.fase_atual, lago, jogador.nivel, jogador.vida, jogador.vida_maxima, current_scene.tempo_decorrido])
		var ok: bool = g.fase_atual == lago and jogador.nivel == _nivel_no_fim and jogador.vida > 0
		print(("TESTE PASSOU" if ok else "TESTE FALHOU") + ": portal em %.1f s (gemas %d, chaves %d, nível %d, quedas %d)" % [
			_tempo_portal, Progresso.gemas, Progresso.chaves, _nivel_no_fim, _quedas])
		quit(0 if ok else 1)
		return true
	if _fase.jogadora.travada and _tempo_portal == 0.0:
		_tempo_portal = _relogio
		_nivel_no_fim = Progresso.nivel
	_relogio += delta
	if _relogio > TEMPO_MAXIMO:
		print("TESTE FALHOU: não chegou no fim em %d s (x = %d)" % [TEMPO_MAXIMO, _fase.jogadora.global_position.x])
		quit(1)
		return true
	_pilotar(delta)
	if _intervalo > 0.0 and _relogio >= _proximo_print and DisplayServer.get_name() != "headless":
		_proximo_print += _intervalo
		_n_print += 1
		var img := root.get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path("res://%s/plataforma_%02d.png" % [_pasta, _n_print]))
	return false


func _pilotar(delta: float) -> void:
	var j: CharacterBody2D = _fase.jogadora
	if j.travada:
		Input.action_release("mover_direita")
		return
	Input.action_press("mover_direita")
	var p := j.global_position
	var cx := int(p.x / 32.0)
	var cy := int((p.y - 2.0) / 32.0)       # linha onde estão os pés
	var frente := int((p.x + 22.0) / 32.0)
	var parede: bool = _fase._solido(frente, cy) or _fase._solido(frente, cy - 1)
	var chao_a_frente := false
	for dy in range(1, 4):
		var l: String = _fase._letra(frente, cy + dy)
		if l in ["#", "T", "="]:
			chao_a_frente = true
	var buraco := j.is_on_floor() and not chao_a_frente
	var inimigo := false
	for n in _fase.get_children():
		if n is CharacterBody2D and n != j and n.collision_layer == 4:
			var d: Vector2 = n.global_position - p
			if d.x > 0 and d.x < 80 and absf(d.y) < 40:
				inimigo = true
	# parado no mesmo lugar? tenta pular
	if absf(p.x - _ultimo_x) < 0.5:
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
	if j.global_position.y > _fase.altura_px + 30 and not _caindo:
		_quedas += 1
		print("  caiu perto de x = %d (%.1f s)" % [p.x, _relogio])
	_caindo = j.global_position.y > _fase.altura_px + 30
