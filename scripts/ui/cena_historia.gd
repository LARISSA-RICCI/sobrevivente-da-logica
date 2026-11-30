extends CanvasLayer
# ---------------------------------------------------------------------------
# CENA DE HISTÓRIA: mostra uma sequência de quadros (estilo HQ) com a arte
# da Larissa, uma legenda embaixo e o botão "Pular".
#
# Como usar (de outro script):
#     await cena_historia.mostrar(DadosHistorias.LAGO_INICIO)
#     await cena_historia.mostrar_se_preciso("lago_inicio", DadosHistorias.LAGO_INICIO)
#
# "mostrar_se_preciso" só roda UMA vez (grava em user://configuracoes.cfg).
# Para rever todas as histórias:
#   - navegador: coloque ?historia=1 no fim do link
#   - computador: godot --path . -- --historia
#
# Avança com clique, toque, Enter ou espaço. "Pular" (ou Esc) encerra.
# Enquanto a cena está aberta, o jogo fica PAUSADO (get_tree().paused).
# Esta cena continua funcionando porque está com process_mode = Sempre.
#
# A arte aparece INTEIRA (modo "contain"): se a proporção for diferente
# da tela, ficam faixas pretas nas laterais ou em cima/embaixo. Assim
# nenhum balão ou texto desenhado na arte é cortado.
# ---------------------------------------------------------------------------

signal fechou

@export var duracao_fade: float = 0.35
@export var espera_minima: float = 0.45

const CAMINHO_CONFIG := "user://configuracoes.cfg"

# "static": o teste automático troca o arquivo para não mexer no de verdade.
static var caminho_config: String = CAMINHO_CONFIG

var rodando: bool = false
var _esperando: bool = false
var _pode_avancar: bool = false
var _indice: int = 0
var _quadros: Array = []
var _id_historia: String = ""

@onready var raiz: Control = $Raiz
@onready var imagem: TextureRect = $Raiz/Imagem
@onready var escurecer: ColorRect = $Raiz/Escurecer
@onready var painel_legenda: PanelContainer = $Raiz/PainelLegenda
@onready var rotulo_legenda: Label = $Raiz/PainelLegenda/Margem/Coluna/Legenda
@onready var rotulo_continuar: Label = $Raiz/PainelLegenda/Margem/Coluna/Continuar
@onready var painel_resumo: PanelContainer = $Raiz/PainelResumo
@onready var rotulo_resumo_titulo: Label = $Raiz/PainelResumo/Margem/Coluna/Titulo
@onready var rotulo_resumo: Label = $Raiz/PainelResumo/Margem/Coluna/Texto
@onready var botao_pular: Button = $Raiz/BotaoPular


func _ready() -> void:
	visible = false
	layer = 22
	raiz.resized.connect(_encaixar_imagem)
	botao_pular.pressed.connect(pular)
	var pisca := create_tween().set_loops()
	pisca.tween_property(rotulo_continuar, "modulate:a", 0.25, 0.7)
	pisca.tween_property(rotulo_continuar, "modulate:a", 1.0, 0.7)


# ---------- persistência (uma vez por história, como o tutorial) ----------

static func ja_vista(id_historia: String) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(caminho_config) != OK:
		return false
	return cfg.get_value("historia", id_historia, false)


static func marcar_vista(id_historia: String, como: String = "vista") -> void:
	var cfg := ConfigFile.new()
	cfg.load(caminho_config)
	cfg.set_value("historia", id_historia, true)
	cfg.set_value("historia", id_historia + "_como", como)
	cfg.save(caminho_config)


# Pediram para rever? (--historia no computador, ?historia=1 no navegador)
static func pedido_rever() -> bool:
	if "--historia" in OS.get_cmdline_user_args():
		return true
	if OS.has_feature("web"):
		var busca = JavaScriptBridge.eval("window.location.search", true)
		if busca is String and "historia=1" in busca:
			return true
	return false


static func deve_mostrar(id_historia: String) -> bool:
	return pedido_rever() or not ja_vista(id_historia)


# ---------- API ----------

# Mostra os quadros só se ainda não foram vistos (ou se pediram para rever).
func mostrar_se_preciso(id_historia: String, quadros: Array) -> void:
	if not deve_mostrar(id_historia):
		return
	_id_historia = id_historia
	await mostrar(quadros)


# Mostra os quadros agora, pausa o jogo e espera a jogadora terminar.
func mostrar(quadros: Array) -> void:
	if quadros.is_empty() or rodando:
		return
	_quadros = quadros
	_indice = 0
	rodando = true
	_esperando = false
	_pode_avancar = false
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	raiz.modulate.a = 0.0
	_preencher_quadro(_quadros[_indice])
	await create_tween().tween_property(raiz, "modulate:a", 1.0, duracao_fade).finished
	_esperando = true
	_pode_avancar = false
	await get_tree().create_timer(espera_minima).timeout
	if rodando:
		_pode_avancar = true
	if rodando:
		await fechou


func pular() -> void:
	if not rodando:
		return
	_encerrar("pulada")


func avancar() -> void:
	if not rodando or not _esperando or not _pode_avancar:
		return
	if _indice + 1 >= _quadros.size():
		_encerrar("vista")
		return
	_esperando = false
	_pode_avancar = false
	_indice += 1
	await create_tween().tween_property(raiz, "modulate:a", 0.0, duracao_fade * 0.6).finished
	if not rodando:
		return
	_preencher_quadro(_quadros[_indice])
	await create_tween().tween_property(raiz, "modulate:a", 1.0, duracao_fade * 0.6).finished
	if not rodando:
		return
	_esperando = true
	await get_tree().create_timer(espera_minima).timeout
	if rodando:
		_pode_avancar = true


# ---------- interno ----------

func _preencher_quadro(dados: Dictionary) -> void:
	var textura: Texture2D = load(dados.get("imagem", ""))
	imagem.texture = textura
	if dados.get("filtro", "suave") == "pixel":
		imagem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	else:
		imagem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var tem_resumo: bool = not String(dados.get("resumo", "")).is_empty()
	var legenda: String = dados.get("legenda", "")
	painel_resumo.visible = tem_resumo
	escurecer.visible = tem_resumo
	if tem_resumo:
		rotulo_resumo_titulo.text = dados.get("resumo_titulo", "O que a Lex aprendeu até agora")
		rotulo_resumo.text = dados["resumo"]
		painel_legenda.visible = false
	else:
		painel_legenda.visible = not legenda.is_empty()
		rotulo_legenda.text = legenda
	_encaixar_imagem()


# Modo "contain": a arte inteira cabe na área de cima (deixa espaço para a
# caixa de legenda, se ela estiver visível). Nada é cortado nem esticado.
func _encaixar_imagem() -> void:
	if imagem.texture == null:
		return
	var tela: Vector2 = raiz.size
	if tela.x <= 1.0 or tela.y <= 1.0:
		return
	# A arte usa a tela INTEIRA; a caixa de legenda (se houver) fica por cima,
	# embaixo, para o quadro ficar o maior possível sem cortar nada.
	var arte: Vector2 = imagem.texture.get_size()
	var escala: float = minf(tela.x / arte.x, tela.y / arte.y)
	var tamanho: Vector2 = arte * escala
	imagem.size = tamanho
	imagem.position = Vector2((tela.x - tamanho.x) * 0.5, (tela.y - tamanho.y) * 0.5)


func _encerrar(como: String) -> void:
	if not rodando:
		return
	rodando = false
	_esperando = false
	_pode_avancar = false
	if _id_historia != "":
		marcar_vista(_id_historia, como)
		_id_historia = ""
	await create_tween().tween_property(raiz, "modulate:a", 0.0, duracao_fade).finished
	visible = false
	get_tree().paused = false
	fechou.emit()


# Clique, toque, Enter ou espaço avançam. Esc pula a história inteira.
# O clique no botão "Pular" é do próprio botão (não passa por aqui).
func _unhandled_input(evento: InputEvent) -> void:
	if not rodando:
		return
	if evento is InputEventKey and evento.pressed and not evento.echo:
		if evento.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			pular()
			return
		if evento.keycode == KEY_ENTER or evento.keycode == KEY_KP_ENTER or evento.keycode == KEY_SPACE:
			get_viewport().set_input_as_handled()
			avancar()
			return
	var apertou: bool = (evento is InputEventMouseButton and evento.pressed) \
		or (evento is InputEventScreenTouch and evento.pressed)
	if apertou:
		get_viewport().set_input_as_handled()
		avancar()
