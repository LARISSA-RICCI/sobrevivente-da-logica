extends Node3D
# ---------------------------------------------------------------------------
# MODELO DA PERSONAGEM: só a "aparência" da protagonista, em PIXEL ART.
#
# Funciona como nos jogos antigos tipo Doom (o chamado "2.5D"): o mundo é 3D,
# mas a personagem é uma IMAGEM 2D que fica sempre virada para a câmera
# (isso se chama "billboard"). Para parecer que ela gira, a gente troca a
# imagem conforme o ângulo:
#
#     câmera atrás dela            -> mostra as COSTAS  (o normal do jogo)
#     ela andando para o lado      -> mostra o LADO (esquerdo ou direito)
#     ela andando para a câmera    -> mostra a FRENTE
#
# As imagens e as animações ficam em:
#     assets/sprites/personagem/personagem_quadros.tres
# (abra esse arquivo no Godot para ver cada animação e os quadros dela).
# Os PNGs são gerados pelo script scripts/ferramentas/recortar_personagem.py
# a partir da arte aprovada (assets/referencias/personagem-turnaround.jpg).
#
# Como o jogador.gd usa este nó:
#   - Gira ESTE nó (rotation.y) para a direção em que ela anda. A imagem não
#     gira junto (billboard), mas o script lê esse giro para escolher a vista.
#   - Chama animar(rapidez, delta) a cada quadro.
#
# Direção: a FRENTE da personagem aponta para -Z (o padrão do Godot).
# ---------------------------------------------------------------------------

# Ângulo (em graus) entre "para onde ela olha" e "para onde a câmera olha".
# Até limite_costas: costas. Acima de limite_frente: frente. No meio: lado.
@export var limite_costas: float = 55.0
@export var limite_frente: float = 125.0
# Velocidade da animação de andar (1.0 = a do arquivo de quadros).
@export var velocidade_animacao: float = 1.2

var _vista: String = "costas"   # costas, frente, lado_esquerda ou lado_direita

@onready var sprite: AnimatedSprite3D = $Sprite


# Chamada pelo jogador.gd a cada quadro.
# 'rapidez' vai de 0 (parada) a 1 (andando na velocidade máxima).
func animar(rapidez: float, _delta: float) -> void:
	var estado := "andar" if rapidez > 0.05 else "parado"
	_vista = _escolher_vista()
	var nome := estado + "_" + _vista
	if sprite.animation != nome:
		# Troca de animação mas continua no mesmo passo (o pé não "pula").
		var quadro := sprite.frame
		var progresso := sprite.frame_progress
		sprite.play(nome)
		if estado == "andar":
			sprite.set_frame_and_progress(quadro, progresso)
	sprite.speed_scale = velocidade_animacao * maxf(rapidez, 0.3)


# Descobre qual vista mostrar comparando a direção dela com a da câmera.
func _escolher_vista() -> String:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return "costas"
	# Direções "no chão" (sem a parte de cima/baixo, o y).
	var olhar_camera := -camera.global_basis.z
	var olhar_dela := -global_basis.z
	olhar_camera.y = 0.0
	olhar_dela.y = 0.0
	if olhar_camera.length() < 0.01 or olhar_dela.length() < 0.01:
		return _vista
	# signed_angle_to = ângulo com sinal: positivo = ela está virada para a
	# ESQUERDA da tela; negativo = para a DIREITA.
	var angulo := rad_to_deg(olhar_camera.signed_angle_to(olhar_dela, Vector3.UP))
	if absf(angulo) <= limite_costas:
		return "costas"
	if absf(angulo) >= limite_frente:
		return "frente"
	return "lado_esquerda" if angulo > 0.0 else "lado_direita"


# Qual vista está aparecendo agora (útil para testes e para a HUD).
func vista_atual() -> String:
	return _vista


# Poses rápidas de squash/stretch (o pulo e o chute chamam).
func pose_pulo() -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(0.86, 1.24, 0.86), 0.08)
	tw.tween_property(self, "scale", Vector3(0.95, 1.08, 0.95), 0.12)


func pose_chao() -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(1.22, 0.74, 1.22), 0.06)
	tw.tween_property(self, "scale", Vector3.ONE, 0.12)


func pose_chute() -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(1.22, 0.80, 1.22), 0.05)
	tw.tween_property(self, "scale", Vector3(0.86, 1.20, 0.86), 0.08)
	tw.tween_property(self, "scale", Vector3.ONE, 0.14)

