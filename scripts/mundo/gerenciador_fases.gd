extends Node
# ---------------------------------------------------------------------------
# GERENCIADOR DE FASES: decide QUANDO cada fase começa e mostra a tela de
# fase na hora certa.
#
#   1. Quando o jogo abre: tela de TÍTULO (com o avatar) e depois a Fase 1.
#      (No "Jogar de novo" o título não aparece de novo, só a Fase 1.)
#   2. Durante a partida: fica olhando o tempo e o nível da jogadora. Quando
#      chega no "comeca_no_tempo" OU no "comeca_no_nivel" da próxima fase,
#      pausa o jogo e mostra a tela dela.
#
# Os textos, imagens e marcos de cada fase ficam em scripts/mundo/dados_fases.gd.
# ---------------------------------------------------------------------------

signal fase_mudou(indice: int, dados: Dictionary)

@export var mostrar_titulo: bool = true   # desligue para testar mais rápido
@export var mostrar_telas: bool = true    # desligue para não mostrar nenhuma tela

# "static" = a variável é da CLASSE, não do nó: ela sobrevive quando a cena
# é recarregada pelo "Jogar de novo". Assim o título só aparece 1 vez.
static var titulo_ja_mostrado: bool = false

var fase_atual: int = -1       # -1 = nenhuma fase começou ainda
var _ocupado: bool = false     # true enquanto uma tela está aberta

@onready var principal: Node = get_parent()
@onready var jogador: Node = get_parent().get_node("Jogador")
@onready var tela_de_fase: CanvasLayer = get_parent().get_node("TelaDeFase")


func _ready() -> void:
	# A ferramenta de screenshot pede para pular as telas (marca no "root").
	if get_tree().root.has_meta("pular_telas_de_fase"):
		mostrar_titulo = false
		mostrar_telas = false
	_comecar.call_deferred()   # espera a cena inteira ficar pronta


func _comecar() -> void:
	if mostrar_telas and mostrar_titulo and not titulo_ja_mostrado:
		titulo_ja_mostrado = true
		_ocupado = true
		await tela_de_fase.mostrar(DadosFases.TITULO)
		_ocupado = false
	await _ir_para_fase(0)


func _process(_delta: float) -> void:
	if _ocupado or jogador.esta_morto():
		return
	var proxima := fase_atual + 1
	if proxima >= DadosFases.FASES.size():
		return   # já está na última fase
	var dados: Dictionary = DadosFases.FASES[proxima]
	var chegou_no_tempo: bool = principal.tempo_decorrido >= dados["comeca_no_tempo"]
	var chegou_no_nivel: bool = jogador.nivel >= dados["comeca_no_nivel"]
	if chegou_no_tempo or chegou_no_nivel:
		_ir_para_fase(proxima)


func _ir_para_fase(indice: int) -> void:
	_ocupado = true
	fase_atual = indice
	var dados: Dictionary = DadosFases.FASES[indice]
	fase_mudou.emit(indice, dados)
	if mostrar_telas:
		await tela_de_fase.mostrar(dados)
	_ocupado = false
