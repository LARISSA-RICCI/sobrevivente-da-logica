@tool
extends Node3D
# ---------------------------------------------------------------------------
# ARENA: o "mundo da lógica" onde a partida acontece.
#
# Visual 100% PIXEL ART (decisão de 29/11/2026, a pedido da Larissa): tudo é
# uma imagem 2D em pé ("sprite billboard", estilo Doom) que gira para olhar
# a câmera, igual à personagem. As imagens são geradas por
#   scripts/ferramentas/gerar_pixel_art.py
# e ficam em assets/sprites/cenario/.
#
# - O chão (shader pixel art) e as paredes invisíveis estão em arena.tscn.
# - As DECORAÇÕES são criadas por este script quando a cena abre. Para mudar
#   quantidades ou posições, troque os valores abaixo.
#
# "@tool" faz o script rodar também DENTRO do editor do Godot, para você
# ver as decorações enquanto edita. (Elas não são salvas no arquivo .tscn,
# são recriadas toda vez.)
#
# Desempenho: cada sprite é 1 objeto para a placa de vídeo. Ficamos bem
# abaixo de ~1000 objetos para o jogo rodar liso no celular (no navegador
# o Godot 4.3 tinha um problema acima disso, veja o README).
# ---------------------------------------------------------------------------

const PIXEL := 0.02                          # 1 pixel da arte = 2 cm no mundo
const PASTA := "res://assets/sprites/cenario/"

@export var tamanho: float = 50.0            # metade do lado da arena (metros)
@export var quantidade_arvores: int = 40
@export var quantidade_arbustos: int = 34
@export var quantidade_pedras: int = 20
@export var quantidade_flores: int = 70
@export var quantidade_tufos: int = 110
@export var quantidade_simbolos: int = 12    # { } </> ( ) [ ] flutuando
@export var quantidade_servidores: int = 6
@export var semente: int = 2026              # mude para sortear outro cenário

# Listas preenchidas ao criar as decorações, usadas na animação (_process).
var _flutuantes: Array[Node3D] = []          # símbolos que sobem e descem
var _piscantes: Array[Sprite3D] = []         # monitores e servidores (2 quadros)
var _relogio: float = 0.0

var _sorteio := RandomNumberGenerator.new()
var _texturas := {}
var _material_sombra: StandardMaterial3D
var _malha_sombra: QuadMesh


func _ready() -> void:
	_sorteio.seed = semente
	var decoracao := Node3D.new()
	decoracao.name = "Decoracao"
	add_child(decoracao)
	_criar_vila_das_variaveis(decoracao)
	_criar_borda_de_arvores(decoracao)
	_espalhar(decoracao)
	_criar_objetos_de_tecnologia(decoracao)


# Anima os símbolos flutuando e as telas/luzinhas piscando.
# (No editor não anima, para não ficar mexendo enquanto você edita.)
func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_relogio += delta
	for i in _flutuantes.size():
		var simbolo := _flutuantes[i]
		# sin() vai de -1 a 1 e volta: um sobe-e-desce suave.
		simbolo.position.y = simbolo.get_meta("altura") + sin(_relogio * 1.6 + i) * 0.25
	for i in _piscantes.size():
		# Cada um troca de quadro num ritmo diferente (por causa do "+ i * 0.37").
		_piscantes[i].frame = int(_relogio * 1.5 + i * 0.37) % 2


# ===================== AJUDANTES =====================

func _textura(nome: String) -> Texture2D:
	if not _texturas.has(nome):
		_texturas[nome] = load(PASTA + nome + ".png")
	return _texturas[nome]


# Cria um sprite pixel art em pé, com os pés no chão em 'posicao'.
#   escala: 1 = tamanho normal da arte
#   quadros: quantos quadros lado a lado a imagem tem (animação)
#   largura_sombra: largura da sombrinha no chão em metros (0 = sem sombra)
func _sprite(pai: Node3D, nome: String, posicao: Vector3, escala := 1.0,
		quadros := 1, largura_sombra := -1.0) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = _textura(nome)
	s.hframes = quadros
	s.pixel_size = PIXEL * escala
	# Y-Billboard: gira só no eixo Y para olhar a câmera (fica sempre "em pé").
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	# Nearest: pixels nítidos, sem borrar.
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	# Discard: o fundo transparente é "recortado" (não borra e não atrapalha
	# a ordem de quem está na frente de quem).
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = false                    # cores fiéis à arte, sem luz apagando
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var altura := s.texture.get_height() * s.pixel_size
	s.position = posicao + Vector3(0, altura / 2.0, 0)
	pai.add_child(s)
	if largura_sombra < 0.0:
		largura_sombra = s.texture.get_width() / float(quadros) * s.pixel_size * 0.8
	if largura_sombra > 0.0:
		_sombra(pai, posicao, largura_sombra)
	return s


# Sombrinha oval no chão (a mesma imagem e o mesmo material para todas).
func _sombra(pai: Node3D, posicao: Vector3, largura: float) -> void:
	if _material_sombra == null:
		_material_sombra = StandardMaterial3D.new()
		_material_sombra.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material_sombra.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material_sombra.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_material_sombra.albedo_texture = load("res://assets/sprites/sombra.png")
		_malha_sombra = QuadMesh.new()
		_malha_sombra.size = Vector2(1, 1.0 / 3.0)
		_malha_sombra.orientation = PlaneMesh.FACE_Y
		_malha_sombra.material = _material_sombra
	var m := MeshInstance3D.new()
	m.mesh = _malha_sombra
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = posicao + Vector3(0, 0.02, 0)
	m.scale = Vector3(largura, 1, largura)
	pai.add_child(m)


# Corpo sólido invisível (ninguém atravessa): usado nas casas e barracas.
func _solido(pai: Node3D, posicao: Vector3, tamanho_caixa: Vector3) -> void:
	var corpo := StaticBody3D.new()
	corpo.position = posicao + Vector3(0, tamanho_caixa.y / 2.0, 0)
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = tamanho_caixa
	forma.shape = caixa
	corpo.add_child(forma)
	pai.add_child(corpo)


func _sortear(lista: Array) -> String:
	return lista[_sorteio.randi() % lista.size()]


# ===================== VILA DAS VARIÁVEIS =====================

# Inspirada na arte da Larissa: barracas coloridas (INT, STRING, FLOAT e
# BOOLEAN) numa pracinha de paralelepípedo, com casinhas de enxaimel atrás.
# Fica à frente de onde a jogadora começa (para o lado -Z).
func _criar_vila_das_variaveis(pai: Node3D) -> void:
	var vila := Node3D.new()
	vila.name = "VilaDasVariaveis"
	pai.add_child(vila)
	# Casinhas atrás das barracas.
	var casas := [["casa_laranja", -13.0, -26.0], ["casa_vinho", -5.0, -27.5],
		["casa_laranja", 4.0, -28.0], ["casa_vinho", 12.5, -26.5]]
	for c in casas:
		_sprite(vila, c[0], Vector3(c[1], 0, c[2]), 1.45, 1, 4.6)
		_solido(vila, Vector3(c[1], 0, c[2]), Vector3(5.0, 5.0, 3.0))
	# Barracas, uma para cada tipo de variável.
	var barracas := ["barraca_int", "barraca_string", "barraca_float", "barraca_boolean"]
	for i in barracas.size():
		var x := -9.6 + i * 6.4
		var z := -19.0 - absf(x) * 0.12           # leve curva, como uma feira
		_sprite(vila, barracas[i], Vector3(x, 0, z), 1.0, 1, 3.2)
		_solido(vila, Vector3(x, 0, z), Vector3(3.2, 2.2, 1.4))
	# Barris, caixotes e lampiões espalhados pela praça.
	for p in [Vector3(-12.8, 0, -17.6), Vector3(13.0, 0, -18.0), Vector3(-6.6, 0, -18.2)]:
		_sprite(vila, "barril", p)
	for p in [Vector3(-12.2, 0, -16.6), Vector3(6.5, 0, -17.8), Vector3(12.2, 0, -16.9)]:
		_sprite(vila, "caixote", p)
	for p in [Vector3(-15.5, 0, -15.5), Vector3(15.5, 0, -15.5), Vector3(-3.0, 0, -4.5),
			Vector3(3.0, 0, -4.5)]:
		_sprite(vila, "lampiao", p, 1.0, 1, 0.5)
	# Placa de boas-vindas na beira do caminho.
	_sprite(vila, "placa_vila", Vector3(-3.8, 0, -8.5), 1.0, 1, 2.4)


# ===================== NATUREZA =====================

const ARVORES := ["arvore_verde", "arvore_verde", "arvore_clara", "arvore_outono",
	"arvore_rosa", "arvore_macas", "pinheiro", "pinheiro_pequeno"]


func _arvore(pai: Node3D, posicao: Vector3, com_sombra := true) -> void:
	var s := _sprite(pai, _sortear(ARVORES), posicao, _sorteio.randf_range(0.9, 1.25),
		1, -1.0 if com_sombra else 0.0)
	s.flip_h = _sorteio.randf() < 0.5          # espelha metade, para variar


# Duas fileiras de árvores em volta da arena (as paredes invisíveis ficam ali).
func _criar_borda_de_arvores(pai: Node3D) -> void:
	var borda := Node3D.new()
	borda.name = "BordaDeArvores"
	pai.add_child(borda)
	for fileira in 2:
		var recuo := tamanho + fileira * 3.2
		var passo := 2.6 + fileira * 0.6
		var x := -recuo
		while x <= recuo:
			for lado in [-1.0, 1.0]:
				var j := _sorteio.randf_range(-0.8, 0.8)
				_arvore(borda, Vector3(x + j, 0, lado * recuo + j), false)
				_arvore(borda, Vector3(lado * recuo + j, 0, x + j), false)
			x += passo


# Árvores, arbustos, pedras, flores e tufos de grama espalhados.
func _espalhar(pai: Node3D) -> void:
	var natureza := Node3D.new()
	natureza.name = "Natureza"
	pai.add_child(natureza)
	for i in quantidade_arvores:
		_arvore(natureza, _ponto_livre(11.0))
	for i in quantidade_arbustos:
		_sprite(natureza, _sortear(["arbusto", "arbusto_flores", "arbusto_amarelo"]),
			_ponto_livre(5.0), _sorteio.randf_range(0.9, 1.3))
	for i in quantidade_pedras:
		_sprite(natureza, _sortear(["pedra", "pedra", "pedra_grande"]), _ponto_livre(5.0),
			_sorteio.randf_range(0.8, 1.2))
	for i in quantidade_flores:
		_sprite(natureza, _sortear(["flores_1", "flores_2"]), _ponto_livre(2.5), 1.0, 1, 0.0)
	for i in quantidade_tufos:
		_sprite(natureza, "tufo", _ponto_livre(1.5), _sorteio.randf_range(0.9, 1.4), 1, 0.0)


# ===================== TECNOLOGIA =====================

# Objetos de tecnologia (inspirados num vídeo da Larissa): símbolos de código
# gigantes flutuando, monitores retrô e servidores com luzinhas piscando.
func _simbolo(pai: Node3D, posicao: Vector3, nome := "") -> void:
	if nome == "":
		nome = _sortear(["simbolo_chaves", "simbolo_chaves", "simbolo_tag",
			"simbolo_parenteses", "simbolo_colchetes"])
	var s := _sprite(pai, nome, posicao, _sorteio.randf_range(1.0, 1.5), 1, 0.0)
	s.set_meta("altura", s.position.y)          # altura "do meio" do sobe-e-desce
	_flutuantes.append(s)
	_sombra(pai, Vector3(posicao.x, 0, posicao.z), 0.9)


func _monitor(pai: Node3D, posicao: Vector3) -> void:
	_piscantes.append(_sprite(pai, "monitor", posicao, 1.3, 2))


func _servidor(pai: Node3D, posicao: Vector3) -> void:
	var nome := _sortear(["servidor_2", "servidor_3"])
	_piscantes.append(_sprite(pai, nome, posicao, 1.2, 2))


# Alguns perto do começo (para aparecerem logo na tela) e o resto sorteado.
func _criar_objetos_de_tecnologia(pai: Node3D) -> void:
	var tecnologia := Node3D.new()
	tecnologia.name = "ObjetosDeTecnologia"
	pai.add_child(tecnologia)
	_monitor(tecnologia, Vector3(5.2, 0, -7.0))
	_servidor(tecnologia, Vector3(-7.0, 0, -6.0))
	_simbolo(tecnologia, Vector3(3.5, 2.2, -11.5), "simbolo_chaves")
	_simbolo(tecnologia, Vector3(-1.5, 3.0, -14.0), "simbolo_tag")
	for i in 3:
		_monitor(tecnologia, _ponto_livre(9.0))
	for i in quantidade_servidores - 1:
		_servidor(tecnologia, _ponto_livre(9.0))
	for i in quantidade_simbolos:
		_simbolo(tecnologia, _ponto_livre(8.0) + Vector3(0, _sorteio.randf_range(1.6, 3.0), 0))


# Sorteia um ponto dentro da arena, longe do centro e longe da vila.
func _ponto_livre(distancia_minima_centro: float) -> Vector3:
	for tentativa in 30:
		var p := Vector3(_sorteio.randf_range(-tamanho + 3, tamanho - 3), 0,
			_sorteio.randf_range(-tamanho + 3, tamanho - 3))
		var longe_do_centro := Vector2(p.x, p.z).length() > distancia_minima_centro
		var longe_da_vila := absf(p.x) > 17.0 or p.z > -12.0 or p.z < -32.0
		var fora_do_caminho := absf(p.x) > 3.0 or p.z > 4.0 or p.z < -14.0
		if longe_do_centro and longe_da_vila and fora_do_caminho:
			return p
	return Vector3(tamanho - 5, 0, tamanho - 5)
