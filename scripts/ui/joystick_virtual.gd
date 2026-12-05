extends Control
# ---------------------------------------------------------------------------
# JOYSTICK VIRTUAL: controle por toque para celular e tablet.
#
# Como funciona: ao encostar o dedo na parte esquerda da tela, aparece um
# joystick ali. Arrastar o dedo muda a direção. Ele "aperta" as mesmas ações
# do teclado (mover_esquerda, mover_direita...), então o script do jogador
# nem precisa saber se você está no teclado ou no toque!
#
# No computador o clique do mouse NÃO vira toque (o clique serve para
# prender o mouse e girar a câmera). Para testar o toque no PC, use o modo
# celular das ferramentas de desenvolvedor do navegador (versão Web) ou
# ative "Emulate Touch From Mouse" em Configurações do Projeto >
# Dispositivos de Entrada > Apontamento.
# ---------------------------------------------------------------------------

@export var raio: float = 80.0          # tamanho do joystick, em pixels
@export var zona_morta: float = 0.2     # ignora movimentos muito pequenos
# Cores no estilo pixel art do jogo: fundo roxo escuro transparente,
# bolinha laranja (cor dos botões) e contorno escuro grosso.
@export var cor_base: Color = Color(0.23, 0.13, 0.22, 0.35)
@export var cor_bolinha: Color = Color(0.94, 0.54, 0.14, 0.9)
@export var cor_contorno: Color = Color(0.15, 0.086, 0.12, 0.9)

var _dedo: int = -1                     # qual dedo está controlando (-1 = nenhum)
var _centro: Vector2 = Vector2.ZERO     # onde o dedo encostou
var _deslocamento: Vector2 = Vector2.ZERO


# _input recebe todos os eventos de entrada (toques, teclas, mouse...).
func _input(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch:
		if evento.pressed and _dedo == -1 and _esta_na_area(evento.position):
			# Dedo encostou: começa o joystick aqui.
			_dedo = evento.index
			_centro = evento.position
			_deslocamento = Vector2.ZERO
			queue_redraw()
		elif not evento.pressed and evento.index == _dedo:
			# Dedo saiu da tela: para tudo.
			_parar()
	elif evento is InputEventScreenDrag and evento.index == _dedo:
		# Limita o deslocamento ao raio do joystick.
		_deslocamento = (evento.position - _centro).limit_length(raio)
		_aplicar_direcao(_deslocamento / raio)
		queue_redraw()


# O joystick só aceita toques na metade esquerda da tela.
func _esta_na_area(posicao: Vector2) -> bool:
	return posicao.x < get_viewport_rect().size.x * 0.5


# Transforma a direção do joystick em "teclas apertadas".
func _aplicar_direcao(direcao: Vector2) -> void:
	if direcao.length() < zona_morta:
		direcao = Vector2.ZERO
	_definir_acao("mover_esquerda", "mover_direita", direcao.x)
	_definir_acao("mover_cima", "mover_baixo", direcao.y)


# 'valor' negativo aperta a ação 'negativa'; positivo aperta a 'positiva'.
func _definir_acao(negativa: String, positiva: String, valor: float) -> void:
	if valor < 0.0:
		Input.action_press(negativa, -valor)
		Input.action_release(positiva)
	elif valor > 0.0:
		Input.action_press(positiva, valor)
		Input.action_release(negativa)
	else:
		Input.action_release(negativa)
		Input.action_release(positiva)


func _parar() -> void:
	_dedo = -1
	_deslocamento = Vector2.ZERO
	_aplicar_direcao(Vector2.ZERO)
	queue_redraw()


# _draw desenha formas direto na tela. Só desenha enquanto o dedo está ativo.
func _draw() -> void:
	if _dedo == -1:
		return
	# antialiased = false: borda "serrilhada" de pixel, sem suavizar.
	draw_circle(_centro, raio, cor_base)
	draw_arc(_centro, raio, 0.0, TAU, 32, cor_contorno, 6.0, false)
	var bolinha := _centro + _deslocamento
	draw_circle(bolinha, raio * 0.4, cor_bolinha)
	draw_circle(bolinha + Vector2(-raio * 0.1, -raio * 0.1), raio * 0.14, Color(1, 0.8, 0.45, 0.9))
	draw_arc(bolinha, raio * 0.4, 0.0, TAU, 20, cor_contorno, 5.0, false)
