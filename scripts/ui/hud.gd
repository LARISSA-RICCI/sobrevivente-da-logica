extends CanvasLayer
# ---------------------------------------------------------------------------
# HUD: a interface do jogo (barra de vida, XP, nível, tempo e tela de fim).
# "CanvasLayer" desenha por cima do jogo e não se mexe com a câmera.
#
# Este script NÃO sabe nada da jogadora. Quem liga os dois é a cena
# principal, chamando estas funções quando algo muda.
# ---------------------------------------------------------------------------

@onready var rotulo_vida: Label = $RotuloVida
@onready var barra_vida: ProgressBar = $BarraVida
@onready var rotulo_nivel: Label = $RotuloNivel
@onready var barra_xp: ProgressBar = $BarraXP
@onready var rotulo_tempo: Label = $RotuloTempo
@onready var rotulo_fase: Label = $RotuloFase
@onready var rotulo_dica: Label = $RotuloDica
@onready var fim_de_jogo: Control = $FimDeJogo
@onready var rotulo_resumo: Label = $FimDeJogo/Centro/Caixa/RotuloResumo
@onready var botao_reiniciar: Button = $FimDeJogo/Centro/Caixa/BotaoReiniciar

var _tween_dica: Tween


func _ready() -> void:
	# Pinta as barras: vermelha para a vida e azul/ciano para o XP.
	_pintar_barra(barra_vida, Color("e04a4a"))
	_pintar_barra(barra_xp, Color("3de0d0"))
	botao_reiniciar.pressed.connect(_reiniciar)
	# No celular/tablet, mostra a dica dos controles de toque.
	if DisplayServer.is_touchscreen_available():
		rotulo_dica.text = "Esquerda da tela: andar  ·  Direita da tela: arrastar para girar a câmera"
	# A dica some devagarinho depois de 10 segundos.
	_agendar_sumico_da_dica(10.0)


# Barra no estilo pixel art: quadradona (sem cantos redondos) e com
# contorno escuro grosso, igual ao contorno dos sprites.
const COR_CONTORNO := Color("26161f")

func _pintar_barra(barra: ProgressBar, cor: Color) -> void:
	var preenchimento := StyleBoxFlat.new()
	preenchimento.bg_color = cor
	preenchimento.border_color = COR_CONTORNO
	preenchimento.set_border_width_all(3)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color("3a2238")
	fundo.border_color = COR_CONTORNO
	fundo.set_border_width_all(3)
	barra.add_theme_stylebox_override("fill", preenchimento)
	barra.add_theme_stylebox_override("background", fundo)



# Troca o texto da dica (ex.: aviso da zona segura) e some depois de um tempo.
func mostrar_aviso(texto: String, duracao := 8.0) -> void:
	rotulo_dica.text = texto
	rotulo_dica.modulate.a = 1.0
	_agendar_sumico_da_dica(duracao)


func _agendar_sumico_da_dica(duracao: float) -> void:
	if _tween_dica:
		_tween_dica.kill()
	_tween_dica = create_tween()
	_tween_dica.tween_interval(duracao)
	_tween_dica.tween_property(rotulo_dica, "modulate:a", 0.0, 1.5)


func atualizar_vida(atual: int, maxima: int) -> void:
	barra_vida.max_value = maxima
	barra_vida.value = atual
	rotulo_vida.text = "Vida %d/%d" % [atual, maxima]   # % troca os %d pelos valores


func atualizar_xp(atual: int, necessario: int, nivel: int) -> void:
	barra_xp.max_value = necessario
	barra_xp.value = atual
	rotulo_nivel.text = "Nível %d" % nivel


func atualizar_tempo(segundos: float) -> void:
	var minutos := int(segundos) / 60
	var resto := int(segundos) % 60
	rotulo_tempo.text = "%02d:%02d" % [minutos, resto]   # %02d = 2 dígitos, com zero à esquerda


# Mostra o nome da fase atual embaixo do relógio.
func atualizar_fase(nome: String) -> void:
	rotulo_fase.text = nome


# Mostra a tela de "Fim de jogo" com o resumo da partida.
func mostrar_fim_de_jogo(segundos: float, nivel: int) -> void:
	var minutos := int(segundos) / 60
	var resto := int(segundos) % 60
	rotulo_resumo.text = "Você sobreviveu %02d:%02d\nNível alcançado: %d" % [minutos, resto, nivel]
	fim_de_jogo.visible = true
	botao_reiniciar.grab_focus()   # Enter/Espaço também reinicia


func _reiniciar() -> void:
	get_tree().paused = false         # despausa o jogo
	get_tree().reload_current_scene() # recarrega a cena: começa tudo de novo
