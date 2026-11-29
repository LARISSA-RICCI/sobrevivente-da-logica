extends Node3D
# ---------------------------------------------------------------------------
# MODELO DA PERSONAGEM: só a "aparência" da protagonista.
#
# Ela é montada com formas simples (esferas, cápsulas, caixas) dentro da cena
# cenas/jogador/modelo_personagem.tscn. Abra essa cena no Godot para ver e
# mexer em cada pedaço: cabelo, óculos, headphone, blusa, calça e tênis.
#
# Este script só cuida da ANIMAÇÃO feita por código:
#   - andando: pernas e braços balançam e o corpo dá uma "quicadinha";
#   - parada: uma respiração bem de leve.
#
# Por que separar o modelo do jogador? Porque no futuro dá para trocar esta
# cena por um modelo 3D de verdade (feito no Blender, por exemplo) sem mexer
# no script de movimento (jogador.gd).
#
# Direção: a FRENTE da personagem aponta para -Z (o padrão do Godot).
# ---------------------------------------------------------------------------

@export var velocidade_passo: float = 11.0   # quão rápido as pernas balançam
@export var angulo_passo: float = 0.65       # quanto as pernas abrem (radianos)
@export var altura_quique: float = 0.06      # altura da quicadinha ao andar

var _fase: float = 0.0     # "relógio" do passo
var _tempo: float = 0.0    # relógio geral (usado na respiração)

@onready var corpo: Node3D = $Corpo
@onready var braco_esquerdo: Node3D = $Corpo/BracoEsquerdo
@onready var braco_direito: Node3D = $Corpo/BracoDireito
@onready var perna_esquerda: Node3D = $Corpo/PernaEsquerda
@onready var perna_direita: Node3D = $Corpo/PernaDireita
@onready var cabeca: Node3D = $Corpo/Cabeca


# Chamada pelo jogador.gd a cada quadro.
# 'rapidez' vai de 0 (parada) a 1 (correndo na velocidade máxima).
func animar(rapidez: float, delta: float) -> void:
	_tempo += delta
	if rapidez > 0.05:
		_fase += delta * velocidade_passo * rapidez
		var balanco := sin(_fase) * angulo_passo * rapidez
		# Pernas: uma vai para frente enquanto a outra vai para trás.
		perna_esquerda.rotation.x = balanco
		perna_direita.rotation.x = -balanco
		# Braços: ao contrário das pernas (como a gente anda de verdade).
		braco_esquerdo.rotation.x = -balanco * 0.8
		braco_direito.rotation.x = balanco * 0.8
		# Quicadinha: abs(sin) dá dois "pulinhos" por ciclo (um por passo).
		corpo.position.y = absf(sin(_fase)) * altura_quique
		# A cabeça balança um tiquinho para os lados.
		cabeca.rotation.z = sin(_fase) * 0.05
	else:
		# Parada: volta tudo devagar para a posição normal (lerp = "ir chegando").
		var suave := minf(1.0, delta * 10.0)
		perna_esquerda.rotation.x = lerpf(perna_esquerda.rotation.x, 0.0, suave)
		perna_direita.rotation.x = lerpf(perna_direita.rotation.x, 0.0, suave)
		braco_esquerdo.rotation.x = lerpf(braco_esquerdo.rotation.x, 0.0, suave)
		braco_direito.rotation.x = lerpf(braco_direito.rotation.x, 0.0, suave)
		cabeca.rotation.z = lerpf(cabeca.rotation.z, 0.0, suave)
		# Respiração: sobe e desce bem pouquinho.
		corpo.position.y = sin(_tempo * 2.5) * 0.008
