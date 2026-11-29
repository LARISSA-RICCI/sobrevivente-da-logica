@tool
extends Node3D
# ---------------------------------------------------------------------------
# ARENA: o "mundo da lógica" onde a partida acontece.
#
# - O chão (com a grade) e as paredes invisíveis estão na cena arena.tscn.
# - As DECORAÇÕES (árvores, pedras, casinhas da Vila das Variáveis, placas)
#   são criadas por este script quando a cena abre. Assim fica fácil mudar a
#   quantidade de árvores ou as cores só trocando os valores abaixo.
#
# "@tool" faz o script rodar também DENTRO do editor do Godot, para você
# ver as decorações enquanto edita. (Elas não são salvas no arquivo .tscn,
# são recriadas toda vez.)
#
# As decorações não têm colisão (os bugs passam por elas), exceto as
# casinhas, que são sólidas.
# ---------------------------------------------------------------------------

@export var tamanho: float = 50.0            # metade do lado da arena (metros)
@export var quantidade_arvores: int = 45
@export var quantidade_pedras: int = 25
@export var semente: int = 2026              # mude para sortear outro cenário

var _sorteio := RandomNumberGenerator.new()
var _materiais := {}


func _ready() -> void:
	_sorteio.seed = semente
	var decoracao := Node3D.new()
	decoracao.name = "Decoracao"
	add_child(decoracao)
	_criar_vila_das_variaveis(decoracao)
	_criar_borda_de_arvores(decoracao)
	_espalhar(decoracao)


# ===================== AJUDANTES =====================

func _material(cor: Color) -> StandardMaterial3D:
	var chave := cor.to_html()
	if not _materiais.has(chave):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.roughness = 0.9
		_materiais[chave] = m
	return _materiais[chave]


func _peca(pai: Node3D, forma: Mesh, cor: Color, posicao: Vector3,
		escala := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = forma
	m.material_override = _material(cor)
	m.position = posicao
	m.scale = escala
	pai.add_child(m)
	return m


func _cone(raio: float, altura: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = raio
	c.height = altura
	c.radial_segments = 7    # poucos lados = visual "low-poly"
	return c


func _cilindro(raio: float, altura: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = raio
	c.bottom_radius = raio
	c.height = altura
	c.radial_segments = 7
	return c


func _caixa(tamanho_caixa: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = tamanho_caixa
	return b


func _texto(pai: Node3D, texto: String, posicao: Vector3, tamanho_fonte := 64,
		cor := Color.WHITE) -> Label3D:
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.font_size = tamanho_fonte
	rotulo.outline_size = 12
	rotulo.modulate = cor
	rotulo.outline_modulate = Color("2b2140")
	rotulo.pixel_size = 0.01
	rotulo.position = posicao
	pai.add_child(rotulo)
	return rotulo


# ===================== DECORAÇÕES =====================

# Árvore low-poly: tronco + duas "camadas" de cone.
func _arvore(pai: Node3D, posicao: Vector3) -> void:
	var arvore := Node3D.new()
	arvore.position = posicao
	arvore.rotation.y = _sorteio.randf() * TAU
	var escala := _sorteio.randf_range(0.8, 1.4)
	arvore.scale = Vector3.ONE * escala
	pai.add_child(arvore)
	var verdes := [Color("3f9e4d"), Color("58b85a"), Color("2f8a5e"), Color("7cc46a")]
	var verde: Color = verdes[_sorteio.randi() % verdes.size()]
	_peca(arvore, _cilindro(0.18, 1.2), Color("8a5a3b"), Vector3(0, 0.6, 0))
	_peca(arvore, _cone(1.2, 1.8), verde, Vector3(0, 1.8, 0))
	_peca(arvore, _cone(0.85, 1.4), verde.lightened(0.1), Vector3(0, 2.6, 0))


# Pedra: uma esfera com poucos lados, achatada.
func _pedra(pai: Node3D, posicao: Vector3) -> void:
	var s := SphereMesh.new()
	s.radial_segments = 6
	s.rings = 3
	var tam := _sorteio.randf_range(0.3, 0.8)
	s.radius = tam
	s.height = tam * 1.4
	var p := _peca(pai, s, Color("a7adc2"), posicao + Vector3(0, tam * 0.3, 0))
	p.rotation.y = _sorteio.randf() * TAU


# Florzinha: caule + bolinha colorida (cores "de código": roxo, rosa, amarelo).
func _flor(pai: Node3D, posicao: Vector3) -> void:
	var cores := [Color("c77dff"), Color("ff7eb6"), Color("ffd166"), Color("7ad7f0")]
	_peca(pai, _cilindro(0.02, 0.3), Color("3f8f3f"), posicao + Vector3(0, 0.15, 0))
	var s := SphereMesh.new()
	s.radius = 0.09
	s.height = 0.18
	s.radial_segments = 6
	s.rings = 3
	_peca(pai, s, cores[_sorteio.randi() % cores.size()], posicao + Vector3(0, 0.33, 0))


# Casinha com telhado (PrismMesh = prisma, parece um telhado) e colisão.
func _casinha(pai: Node3D, posicao: Vector3, cor_parede: Color, cor_telhado: Color,
		placa: String) -> void:
	var casa := StaticBody3D.new()   # corpo sólido: ninguém atravessa
	casa.position = posicao
	pai.add_child(casa)
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(3, 2.4, 3)
	forma.shape = caixa
	forma.position = Vector3(0, 1.2, 0)
	casa.add_child(forma)
	_peca(casa, _caixa(Vector3(3, 2.4, 3)), cor_parede, Vector3(0, 1.2, 0))
	var telhado := PrismMesh.new()
	telhado.size = Vector3(3.6, 1.4, 3.4)
	_peca(casa, telhado, cor_telhado, Vector3(0, 3.1, 0))
	# Porta e janela viradas para o centro da arena (+Z da casinha).
	_peca(casa, _caixa(Vector3(0.8, 1.4, 0.1)), Color("7a4a2e"), Vector3(-0.6, 0.7, 1.52))
	_peca(casa, _caixa(Vector3(0.7, 0.6, 0.1)), Color("bfe8ff"), Vector3(0.75, 1.5, 1.52))
	# Plaquinha com o "valor da variável" em cima da porta.
	_texto(casa, placa, Vector3(0, 2.75, 1.75), 56, Color("fff5c2"))


# Vila das Variáveis: algumas casinhas, cada uma "guardando" um valor, e uma
# placa de boas-vindas. Fica à frente de onde a jogadora começa.
func _criar_vila_das_variaveis(pai: Node3D) -> void:
	var vila := Node3D.new()
	vila.name = "VilaDasVariaveis"
	pai.add_child(vila)
	_casinha(vila, Vector3(-9, 0, -20), Color("ffe3b3"), Color("e85d75"), "vidas = 3")
	_casinha(vila, Vector3(0, 0, -24), Color("d9f0ff"), Color("7b3fc4"), "nome = \"Larissa\"")
	_casinha(vila, Vector3(9, 0, -20), Color("e6ffd9"), Color("2f7de1"), "feliz = true")

	# Placa de boas-vindas: dois postes e uma tábua.
	var placa := Node3D.new()
	placa.position = Vector3(-4.5, 0, -9)
	placa.rotation.y = deg_to_rad(15)
	vila.add_child(placa)
	_peca(placa, _cilindro(0.08, 1.6), Color("8a5a3b"), Vector3(-0.9, 0.8, 0))
	_peca(placa, _cilindro(0.08, 1.6), Color("8a5a3b"), Vector3(0.9, 0.8, 0))
	_peca(placa, _caixa(Vector3(2.4, 0.8, 0.12)), Color("c8915e"), Vector3(0, 1.45, 0))
	_texto(placa, "Vila das Variáveis", Vector3(0, 1.45, 0.08), 40)


# Uma fileira de árvores em volta da arena (as paredes invisíveis ficam ali).
func _criar_borda_de_arvores(pai: Node3D) -> void:
	var passo := 4.0
	var x := -tamanho
	while x <= tamanho:
		for z in [-tamanho, tamanho]:
			_arvore(pai, Vector3(x + _sorteio.randf_range(-1, 1), 0, z + _sorteio.randf_range(-1.5, 1.5)))
			_arvore(pai, Vector3(z + _sorteio.randf_range(-1.5, 1.5), 0, x + _sorteio.randf_range(-1, 1)))
		x += passo


# Árvores, pedras e flores espalhadas, deixando o centro livre.
func _espalhar(pai: Node3D) -> void:
	for i in quantidade_arvores:
		_arvore(pai, _ponto_livre(10.0))
	for i in quantidade_pedras:
		_pedra(pai, _ponto_livre(6.0))
	for i in 120:
		_flor(pai, _ponto_livre(3.0))


# Sorteia um ponto dentro da arena, longe do centro e longe da vila.
func _ponto_livre(distancia_minima_centro: float) -> Vector3:
	for tentativa in 30:
		var p := Vector3(_sorteio.randf_range(-tamanho + 3, tamanho - 3), 0,
			_sorteio.randf_range(-tamanho + 3, tamanho - 3))
		var longe_do_centro := Vector2(p.x, p.z).length() > distancia_minima_centro
		var longe_da_vila := Vector2(p.x, p.z + 20).length() > 9.0
		if longe_do_centro and longe_da_vila:
			return p
	return Vector3(tamanho - 5, 0, tamanho - 5)
