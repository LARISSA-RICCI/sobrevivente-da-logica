extends CanvasLayer
# ---------------------------------------------------------------------------
# TUTORIAL DA PRIMEIRA PARTIDA: 5 passos curtinhos que ensinam a jogar.
#
#   1) andar   2) girar a câmera   3) ataque automático   4) chute   5) gemas
#
# Cada passo AVANÇA SOZINHO quando ela faz a ação (andou, girou a câmera,
# o bug de treino caiu, chutou, pegou uma gema). Se ela preferir, o botão
# "Próximo" (ou Enter) também avança. "Pular tutorial" (ou Esc) encerra.
#
# Enquanto o tutorial roda:
#   - o spawner fica PAUSADO (não chegam bugs de verdade);
#   - aparecem só "bugs de treino": lentos e que NÃO tiram vida;
#   - o relógio da fase não anda (principal.gd pergunta "rodando").
#
# ABRE SOZINHO só na primeira vez: quando termina (ou é pulado), gravamos
# um aviso num arquivo em user:// (a "pasta de dados" do jogo no aparelho;
# no navegador ela fica guardada no próprio navegador). Esse aviso SÓ
# decide a abertura automática. Rever é sempre possível, sem olhar o arquivo:
#   - botão "Tutorial" na tela de título (ou tecla T): roda o tutorial
#     guiado depois da tela da Fase 1;
#   - menu de pausa (Esc ou P, ou o botão "II" na tela) > "Tutorial":
#     mostra os 5 passos como CARTÕES, com o jogo pausado (abrir_cartoes);
#   - navegador: ?tutorial=1 no fim do link; computador: -- --tutorial
#
# Os textos mudam conforme o aparelho: teclado/mouse ou tela de toque.
# Se ela usar o outro (ex.: notebook com tela de toque), o texto troca.
#
# Quem chama: scripts/mundo/gerenciador_fases.gd, logo depois da tela da
# Fase 1 (Vila):   await tutorial.comecar()
# ---------------------------------------------------------------------------

signal terminou(concluido: bool)   # true = foi até o fim; false = pulou
signal cartoes_fechados            # os cartões (vindos da pausa) fecharam

# ConfigFile = um arquivo de texto simples com [seções] e chave=valor.
const CAMINHO_CONFIG := "user://configuracoes.cfg"
const COR_CAIXA := Color(0.23, 0.13, 0.22, 0.96)     # roxo escuro do joystick
const COR_CONTORNO := Color(0.15, 0.086, 0.12, 1)
const COR_DESTAQUE := Color(0.94, 0.54, 0.14, 1)     # laranja dos botões
const COR_TECLA := Color(1, 0.96, 0.86, 1)

# "static": o teste automático troca o arquivo para não mexer no de verdade.
static var caminho_config: String = CAMINHO_CONFIG

# Os passos. Em "teclas"/"icones": texto = tecla desenhada; "res://..." =
# imagem; começando com "|" = palavrinha solta (ex.: "ou").
const PASSOS := [
	{
		"id": "andar",
		"titulo": "1/5  ANDAR",
		"teclado": "Use W A S D ou as setas para andar.\nEspaço: pular (pise nos bugs!). Ela anda para onde a câmera olha.",
		"toque": "Encoste o dedo no lado ESQUERDO da tela e arraste:\né o joystick. O botão Pular (embaixo à direita) faz ela pular.",
		"teclas": ["W", "A", "S", "D", "|ou", "↑", "←", "↓", "→", "|e", "Espaço"],
		"icones": ["res://assets/sprites/ui/tutorial/joystick.png", "|lado esquerdo", "res://assets/sprites/ui/botao_pular.png"],
	},
	{
		"id": "camera",
		"titulo": "2/5  GIRAR A CÂMERA",
		"teclado": "Clique na tela e mexa o mouse para olhar em volta.\n(Esc solta o mouse de novo.)",
		"toque": "Arraste o dedo no lado DIREITO da tela\npara olhar em volta.",
		"teclas": ["|clique +", "res://assets/sprites/ui/tutorial/mouse.png"],
		"icones": ["res://assets/sprites/ui/tutorial/arrastar.png", "|lado direito"],
	},
	{
		"id": "ataque",
		"titulo": "3/5  ATAQUE AUTOMÁTICO",
		"teclado": "Apareceu um bug de treino! Você não precisa apertar nada:\na faísca de código sai sozinha no bug mais perto.",
		"toque": "Apareceu um bug de treino! Você não precisa tocar em nada:\na faísca de código sai sozinha no bug mais perto.",
		"teclas": ["res://assets/sprites/itens/projetil.png", "|sozinha!"],
		"icones": ["res://assets/sprites/itens/projetil.png", "|sozinha!"],
		# Nos cartões (pausa) não aparece bug de treino: texto sem ele.
		"cartao": "Você não precisa apertar nada: a faísca de código\nsai sozinha e vai no bug mais perto.",
	},
	{
		"id": "chute",
		"titulo": "4/5  CHUTE",
		"teclado": "Bug pertinho? Chute! Aperte F ou o botão direito do mouse.\nEle leva 3 de dano (some num chute) e voa longe.",
		"toque": "Bug pertinho? Chute! Toque no botão Chutar\n(embaixo, à direita, ao lado do Pular). Ele some num chute.",
		"teclas": ["F", "|ou", "|botão direito"],
		"icones": ["res://assets/sprites/ui/botao_chutar.png"],
		"cartao_teclado": "Bug bem pertinho? Chute! Aperte F ou o botão direito do mouse.\nEle leva 2 de dano e voa longe.",
	},
	{
		"id": "gemas",
		"titulo": "5/5  GEMAS DE XP",
		"teclado": "Bugs derrotados soltam gemas. Passe perto para pegar:\nelas enchem a barra azul e você sobe de nível.",
		"toque": "Bugs derrotados soltam gemas. Passe perto para pegar:\nelas enchem a barra azul e você sobe de nível.",
		"teclas": ["res://assets/sprites/itens/icone_gema.png"],
		"icones": ["res://assets/sprites/itens/icone_gema.png"],
	},
]

@export var cena_bug: PackedScene      # bug usado no treino (mesmo do jogo)
@export var cena_gema: PackedScene     # gema extra do passo 5
@export var distancia_andar: float = 3.0   # metros para o passo "andar" contar
@export var giro_camera: float = 1.0       # radianos (~57°) para o passo "câmera"

var rodando: bool = false       # tutorial GUIADO rodando (jogo andando)
var em_cartoes: bool = false    # modo CARTÕES (aberto pela pausa, jogo parado)
var passo: int = -1             # índice em PASSOS (-1 = nada)
var _toque: bool = false        # true = mostra os textos de toque
var _andado: float = 0.0        # metros andados no passo 1
var _girado: float = 0.0        # radianos girados no passo 2
var _ultima_pos: Vector3
var _ultimo_giro: Vector2
var _bugs_treino: Array[Node] = []

@onready var principal: Node = get_parent()
@onready var jogador: Node3D = get_parent().get_node_or_null("Jogador") as Node3D

# Partes da interface (criadas em _montar_interface)
var _raiz: Control
var _caixa: PanelContainer
var _titulo: Label
var _texto: Label
var _linha_teclas: HBoxContainer
var _botao_proximo: Button
var _botao_anterior: Button
var _botao_pular: Button
var _fundo_escuro: ColorRect


func _ready() -> void:
	_toque = DisplayServer.is_touchscreen_available() or get_tree().root.has_meta("simular_toque")
	_montar_interface()
	visible = false


# --------------------------------------------------------------- salvar
# Já viu (concluiu ou pulou)? Lê o arquivo de configurações.
# Arquivo que não existe ou está estragado (corrompido) = "não viu":
# na dúvida, o tutorial abre sozinho (é melhor do que nunca mais abrir).
static func ja_visto() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(caminho_config) != OK:
		return false   # não existe ou não deu para ler
	# "== true": se alguém escreveu um valor estranho, conta como "não viu".
	return cfg.get_value("tutorial", "visto", false) == true


# Grava que o tutorial já foi visto e COMO terminou ("concluido"/"pulado").
static func marcar_visto(como: String) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(caminho_config) != OK:   # mantém outras configurações que existirem
		cfg = ConfigFile.new()           # estragado? começa um arquivo limpo
	cfg.set_value("tutorial", "visto", true)
	cfg.set_value("tutorial", "como", como)
	cfg.save(caminho_config)


# Pediram para rever? (--tutorial no computador, ?tutorial=1 no navegador)
static func pedido_rever() -> bool:
	if "--tutorial" in OS.get_cmdline_user_args():
		return true
	if OS.has_feature("web"):
		var busca = JavaScriptBridge.eval("window.location.search", true)
		if busca is String and "tutorial=1" in busca:
			return true
	return false


# Mostra ou não? Primeira vez, ou quando pediram para rever.
static func deve_mostrar() -> bool:
	return pedido_rever() or not ja_visto()


# --------------------------------------------------------------- fluxo
# Começa o tutorial e ESPERA ele terminar (use com await).
func comecar() -> void:
	rodando = true
	visible = true
	_pausar_jogo_de_verdade(true)
	_ir_para(0)
	await terminou


func pular() -> void:
	if em_cartoes:
		fechar_cartoes()
	elif rodando:
		_encerrar(false)


func proximo() -> void:
	if em_cartoes:
		if passo + 1 >= PASSOS.size():
			fechar_cartoes()
		else:
			_mostrar_cartao(passo + 1)
		return
	if not rodando:
		return
	if passo + 1 >= PASSOS.size():
		_encerrar(true)
	else:
		_ir_para(passo + 1)


func _ir_para(indice: int) -> void:
	passo = indice
	var id: String = PASSOS[passo]["id"]
	_andado = 0.0
	_girado = 0.0
	_ultima_pos = jogador.global_position
	_ultimo_giro = _giro_atual()
	# O ataque automático "descansa" no passo do chute: assim o bug de
	# treino chega pertinho e ela PRECISA chutar.
	jogador.ataque.process_mode = Node.PROCESS_MODE_DISABLED if id == "chute" else Node.PROCESS_MODE_INHERIT
	match id:
		"ataque":
			var bug := _criar_bug_treino(9.0, 1.0)
			# CONNECT_DEFERRED: espera o fim do quadro (o bug ainda está saindo da cena)
			bug.tree_exiting.connect(_passo_feito.bind("ataque"), CONNECT_DEFERRED)
		"chute":
			_criar_bug_treino(4.5, 1.6)
		"gemas":
			# o bug chutado (se sobrou) morre com o tiro e solta gema;
			# e colocamos mais uma gema à frente, para garantir.
			if cena_gema:
				var gema := cena_gema.instantiate()
				principal.add_child(gema)
				gema.global_position = _a_frente(5.0) + Vector3(0, 0.5, 0)
	_mostrar_passo()
	# "Pulinho" da caixa quando troca de passo.
	_caixa.pivot_offset = _caixa.size / 2.0
	_caixa.scale = Vector2(1.06, 1.06)
	create_tween().tween_property(_caixa, "scale", Vector2.ONE, 0.15)


# --------------------------------------------------- modo CARTÕES
# Aberto pelo menu de pausa. O jogo continua PAUSADO: só mostra os 5 passos
# um de cada vez (Anterior / Próximo), sem bug de treino e sem conferir
# ações. Funciona sempre, não importa o que diz o arquivo de configurações.
# Por que não rodar o guiado no meio da partida? Porque lá já tem bugs de
# verdade em volta dela: com o jogo parado ninguém se machuca.
func abrir_cartoes() -> void:
	if rodando or em_cartoes:
		return
	em_cartoes = true
	# Com o jogo pausado, só nós com "Sempre" recebem cliques e teclas.
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = true
	_raiz.modulate.a = 1.0
	_fundo_escuro.visible = true
	_botao_anterior.visible = true
	_botao_proximo.visible = true
	_botao_pular.visible = true
	_mostrar_cartao(0)
	await cartoes_fechados


func fechar_cartoes() -> void:
	if not em_cartoes:
		return
	em_cartoes = false
	passo = -1
	process_mode = Node.PROCESS_MODE_INHERIT
	_fundo_escuro.visible = false
	_botao_anterior.visible = false
	visible = false
	cartoes_fechados.emit()


func anterior() -> void:
	if em_cartoes and passo > 0:
		_mostrar_cartao(passo - 1)


func _mostrar_cartao(indice: int) -> void:
	passo = indice
	_mostrar_passo()


# Chamado quando ela FEZ a ação do passo 'id'.
func _passo_feito(id: String) -> void:
	if rodando and passo >= 0 and PASSOS[passo]["id"] == id:
		proximo()


func _encerrar(concluido: bool) -> void:
	rodando = false
	passo = -1
	marcar_visto("concluido" if concluido else "pulado")
	if jogador != null and jogador.get("ataque") != null:
		jogador.ataque.process_mode = Node.PROCESS_MODE_INHERIT
	for bug in _bugs_treino:
		if is_instance_valid(bug):
			bug.queue_free()
	_bugs_treino.clear()
	_pausar_jogo_de_verdade(false)
	if concluido:
		# Mensagem final rapidinha, depois some.
		_titulo.text = "PRONTO!"
		_texto.text = "Agora é pra valer: os bugs vão chegar. Boa sorte!"
		_preencher_teclas([])
		_botao_proximo.visible = false
		_botao_pular.visible = false
		var t := create_tween()
		t.tween_interval(2.0)
		t.tween_property(_raiz, "modulate:a", 0.0, 0.4)
		t.tween_callback(_esconder)
	else:
		visible = false
	terminou.emit(concluido)


func _esconder() -> void:
	if em_cartoes:
		return   # abriram os cartões nesse meio-tempo: não esconde
	visible = false
	_raiz.modulate.a = 1.0


# Spawner parado = nenhum bug de verdade aparece durante o tutorial.
func _pausar_jogo_de_verdade(pausar: bool) -> void:
	var spawner := principal.get_node_or_null("Spawner")
	if spawner:
		spawner.process_mode = Node.PROCESS_MODE_DISABLED if pausar else Node.PROCESS_MODE_INHERIT


# Bug de treino: nasce 'distancia' metros à frente da câmera, anda devagar
# e tem dano 0 (encosta, mas não machuca).
func _criar_bug_treino(distancia: float, velocidade: float) -> Node3D:
	var bug: Node3D = cena_bug.instantiate()
	bug.velocidade = velocidade   # o bug sorteia ±15% em cima disso
	bug.dano = 0
	principal.add_child(bug)
	bug.global_position = _a_frente(distancia)
	_bugs_treino.append(bug)
	return bug


# Ponto no chão 'metros' à frente de para onde a câmera olha.
func _a_frente(metros: float) -> Vector3:
	var frente: Vector3 = -jogador.camera.global_transform.basis.z
	frente.y = 0.0
	frente = frente.normalized() if frente.length() > 0.01 else Vector3.FORWARD
	var p := jogador.global_position + frente * metros
	p.y = 0.0
	return p


func _giro_atual() -> Vector2:
	return Vector2(jogador.camera.rotation.y, jogador.camera.inclinacao.rotation.x)


# ----------------------------------------------- conferindo as ações
func _process(_delta: float) -> void:
	if not rodando:
		return
	match PASSOS[passo]["id"]:
		"andar":
			var agora := jogador.global_position
			_andado += Vector2(agora.x - _ultima_pos.x, agora.z - _ultima_pos.z).length()
			_ultima_pos = agora
			if _andado >= distancia_andar:
				_passo_feito("andar")
		"camera":
			var g := _giro_atual()
			_girado += absf(angle_difference(_ultimo_giro.x, g.x)) + absf(g.y - _ultimo_giro.y)
			_ultimo_giro = g
			if _girado >= giro_camera:
				_passo_feito("camera")


# Esses dois "avisos" chegam da jogadora (ligados em _ligar_sinais).
func _ao_chutar(acertos: int) -> void:
	if acertos > 0:
		_passo_feito("chute")


func _ao_mudar_xp(_xp: int, _necessario: int, _nivel: int) -> void:
	_passo_feito("gemas")


# _input vem ANTES da câmera e dos botões: dá para ver tudo o que ela aperta.
func _input(evento: InputEvent) -> void:
	if not rodando and not em_cartoes:
		return
	# Troca os textos se ela mudou de aparelho (teclado <-> toque).
	var era_toque := _toque
	if evento is InputEventScreenTouch:
		_toque = true
	elif evento is InputEventKey or (evento is InputEventMouseButton and evento.device != InputEvent.DEVICE_ID_EMULATION):
		_toque = false
	if era_toque != _toque:
		_mostrar_passo()
		_ajustar_escala()
	# Esc pula. Mas se o mouse estiver preso, o 1º Esc só solta o mouse
	# (é a câmera que faz isso) — senão não dava para clicar nos botões.
	# (Nos cartões o mouse já está solto: Esc fecha e volta para o jogo.)
	if evento.is_action_pressed("ui_cancel") and (em_cartoes or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED):
		get_viewport().set_input_as_handled()
		pular()
	elif evento is InputEventKey and evento.pressed and not evento.echo \
			and evento.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		proximo()


# --------------------------------------------------------------- visual
func _mostrar_passo() -> void:
	var dados: Dictionary = PASSOS[passo]
	_titulo.text = dados["titulo"]
	var aparelho := "toque" if _toque else "teclado"
	_texto.text = dados[aparelho]
	if em_cartoes:
		# texto próprio dos cartões, se o passo tiver ("cartao_toque", "cartao")
		_texto.text = dados.get("cartao_" + aparelho, dados.get("cartao", _texto.text))
	_preencher_teclas(dados["icones" if _toque else "teclas"])
	var ultimo := em_cartoes and passo == PASSOS.size() - 1
	_botao_proximo.text = "Voltar ao jogo" if ultimo else "Próximo"
	if not _toque:
		_botao_proximo.text += " (Enter)"
	if em_cartoes:
		_botao_anterior.disabled = passo == 0
		_botao_pular.text = "Fechar" if _toque else "Fechar (Esc)"
	else:
		_botao_pular.text = "Pular tutorial" if _toque else "Pular tutorial (Esc)"


func _preencher_teclas(lista: Array) -> void:
	for antigo in _linha_teclas.get_children():
		antigo.queue_free()
	for item: String in lista:
		if item.begins_with("res://"):
			_linha_teclas.add_child(_icone(item))
		elif item.begins_with("|"):
			var palavra := Label.new()
			palavra.text = item.substr(1)
			_linha_teclas.add_child(palavra)
		else:
			_linha_teclas.add_child(_tecla(item))
	_linha_teclas.visible = not lista.is_empty()


# Uma "tecla de teclado" em pixel art: clarinha, contorno escuro e a
# borda de baixo mais grossa (parece que dá para apertar).
func _tecla(letra: String) -> Control:
	var caixa := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COR_TECLA
	estilo.border_color = COR_CONTORNO
	estilo.set_border_width_all(3)
	estilo.border_width_bottom = 7
	estilo.content_margin_left = 10
	estilo.content_margin_right = 10
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 6
	caixa.add_theme_stylebox_override("panel", estilo)
	caixa.custom_minimum_size = Vector2(40, 40)
	var rotulo := Label.new()
	rotulo.text = letra
	rotulo.theme_type_variation = "Titulo"   # fonte Press Start 2P do tema
	rotulo.add_theme_color_override("font_color", COR_CONTORNO)
	rotulo.add_theme_constant_override("outline_size", 0)
	rotulo.add_theme_constant_override("shadow_offset_x", 0)
	rotulo.add_theme_constant_override("shadow_offset_y", 0)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caixa.add_child(rotulo)
	return caixa


func _icone(caminho: String) -> Control:
	var textura: Texture2D = load(caminho)
	if caminho.ends_with("projetil.png"):
		# a imagem do tiro tem 2 quadros lado a lado: pega só o primeiro
		var recorte := AtlasTexture.new()
		recorte.atlas = textura
		recorte.region = Rect2(0, 0, textura.get_width() / 2.0, textura.get_height())
		textura = recorte
	var icone := TextureRect.new()
	icone.texture = textura
	icone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # pixels nítidos
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.custom_minimum_size = Vector2(48, 48)
	return icone


# Monta a caixa (em cima, no meio) e o botão "Pular" (canto de cima,
# à direita). Tudo por código, usando o tema pixel do projeto.
func _montar_interface() -> void:
	layer = 15   # por cima da HUD (10), embaixo das telas de fase (20)
	_raiz = Control.new()
	# O tamanho da _raiz é ajustado em _ajustar_escala (no celular fica maior).
	_raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE   # cliques "vazam" para o jogo
	add_child(_raiz)

	# Fundo escuro (só nos cartões): mostra que o jogo está parado.
	_fundo_escuro = ColorRect.new()
	_fundo_escuro.color = Color(0.05, 0.02, 0.08, 0.55)
	_fundo_escuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo_escuro.visible = false
	_raiz.add_child(_fundo_escuro)

	_caixa = PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COR_CAIXA
	estilo.border_color = COR_CONTORNO
	estilo.set_border_width_all(4)
	estilo.border_width_bottom = 8
	estilo.content_margin_left = 22
	estilo.content_margin_right = 22
	estilo.content_margin_top = 14
	estilo.content_margin_bottom = 14
	_caixa.add_theme_stylebox_override("panel", estilo)
	# Preso no topo, centralizado, abaixo do relógio e do nome da fase.
	_caixa.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_caixa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caixa.offset_top = 84
	_caixa.custom_minimum_size = Vector2(640, 0)
	_raiz.add_child(_caixa)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	_caixa.add_child(coluna)

	_titulo = Label.new()
	_titulo.theme_type_variation = "Titulo"
	_titulo.add_theme_color_override("font_color", COR_DESTAQUE)
	coluna.add_child(_titulo)

	_texto = Label.new()
	coluna.add_child(_texto)

	_linha_teclas = HBoxContainer.new()
	_linha_teclas.add_theme_constant_override("separation", 8)
	_linha_teclas.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_child(_linha_teclas)

	var linha_botoes := HBoxContainer.new()
	linha_botoes.alignment = BoxContainer.ALIGNMENT_END
	linha_botoes.add_theme_constant_override("separation", 12)
	coluna.add_child(linha_botoes)
	_botao_anterior = Button.new()   # só aparece nos cartões
	_botao_anterior.text = "Anterior"
	_botao_anterior.focus_mode = Control.FOCUS_NONE
	_botao_anterior.visible = false
	_botao_anterior.pressed.connect(anterior)
	linha_botoes.add_child(_botao_anterior)
	_botao_proximo = Button.new()
	_botao_proximo.focus_mode = Control.FOCUS_NONE   # Enter é tratado em _input
	_botao_proximo.pressed.connect(proximo)
	linha_botoes.add_child(_botao_proximo)

	# "Pular tutorial": sempre visível, no canto de cima à direita.
	_botao_pular = Button.new()
	_botao_pular.focus_mode = Control.FOCUS_NONE
	_botao_pular.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_botao_pular.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_botao_pular.offset_top = 14
	_botao_pular.offset_right = -16
	_botao_pular.pressed.connect(pular)
	_raiz.add_child(_botao_pular)

	get_viewport().size_changed.connect(_ajustar_escala)
	_ajustar_escala()
	_ligar_sinais.call_deferred()


# No celular a tela é pequena: tudo do tutorial fica 1,35x maior (e a
# caixa sobe um pouco, para não tampar a cabeça da personagem).
# Truque: a _raiz encolhe (tela / 1,35) e depois é ampliada (scale 1,35),
# então as âncoras (meio, canto direito) continuam no lugar certo.
func _ajustar_escala() -> void:
	var fator := 1.35 if _toque else 1.0
	_caixa.offset_top = 60 if _toque else 84
	_raiz.scale = Vector2(fator, fator)
	_raiz.size = get_viewport().get_visible_rect().size / fator


func _ligar_sinais() -> void:
	# Na Nave dos Arrays não tem Jogador 3D: os cartões da pausa ainda
	# funcionam, só o tutorial guiado (que nasce bugs de treino) precisa dele.
	if jogador == null:
		return
	var chute := jogador.get_node_or_null("Chute")
	if chute and chute.has_signal("chutou"):
		chute.chutou.connect(_ao_chutar)
	if jogador.has_signal("xp_mudou"):
		jogador.xp_mudou.connect(_ao_mudar_xp)
