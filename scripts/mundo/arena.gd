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
#
# Objetos de tecnologia (inspirados num vídeo da Larissa): chaves { }
# flutuando, monitores retrô com teclado e blocos de servidor/chip com
# luzinhas que piscam. As chaves e as luzinhas são animadas em _process.
# ---------------------------------------------------------------------------

@export var tamanho: float = 50.0            # metade do lado da arena (metros)
@export var quantidade_arvores: int = 45
@export var quantidade_pedras: int = 25
@export var semente: int = 2026              # mude para sortear outro cenário
@export var quantidade_chaves: int = 14      # chaves { } flutuando
@export var quantidade_servidores: int = 6

# Listas preenchidas ao criar as decorações, usadas na animação (_process).
var _flutuantes: Array[Node3D] = []          # chaves { } que sobem e descem
var _luzinhas: Array[StandardMaterial3D] = []  # materiais das luzes que piscam
var _relogio: float = 0.0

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
	_criar_objetos_de_tecnologia(decoracao)


# Anima as chaves flutuando e as luzinhas piscando.
# (No editor não anima, para não ficar mexendo enquanto você edita.)
func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_relogio += delta
	for i in _flutuantes.size():
		var chave := _flutuantes[i]
		# sin() vai de -1 a 1 e volta: um sobe-e-desce suave.
		chave.position.y = chave.get_meta("altura") + sin(_relogio * 1.6 + i) * 0.25
	for i in _luzinhas.size():
		# Cada luz pisca num ritmo diferente (por causa do "+ i * 1.7").
		var acesa := sin(_relogio * 3.0 + i * 1.7) > -0.2
		_luzinhas[i].emission_energy_multiplier = 2.5 if acesa else 0.2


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


# Material que BRILHA (tela de monitor, luzinhas). Cada chamada cria um novo,
# para cada luzinha poder piscar sozinha.
func _material_brilhante(cor: Color, energia := 1.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = energia
	return m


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


# ---------- Objetos de tecnologia ----------

# Chaves { } gigantes flutuando (um texto 3D que sempre olha para a câmera).
# Se 'simbolo' ficar vazio, sorteia um.
func _chaves_flutuantes(pai: Node3D, posicao: Vector3, simbolo := "") -> void:
	var simbolos := ["{ }", "{ }", "</>", "( )", "[ ]"]
	var cores := [Color("c77dff"), Color("ffd166"), Color("7ad7f0"), Color("ff7eb6")]
	if simbolo == "":
		simbolo = simbolos[_sorteio.randi() % simbolos.size()]
	var rotulo := _texto(pai, simbolo, posicao,
		_sorteio.randi_range(150, 230), cores[_sorteio.randi() % cores.size()])
	rotulo.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y   # gira só no eixo Y
	rotulo.outline_size = 28
	rotulo.set_meta("altura", posicao.y)                  # altura "do meio" do sobe-e-desce
	_flutuantes.append(rotulo)


# Monitor retrô cinza com teclado (como os computadores dos anos 90).
func _monitor_retro(pai: Node3D, posicao: Vector3, angulo: float) -> void:
	var pc := Node3D.new()
	pc.position = posicao
	pc.rotation.y = angulo
	pc.scale = Vector3.ONE * 1.4
	pai.add_child(pc)
	var cinza := Color("d8d3c3")
	_peca(pc, _caixa(Vector3(0.9, 0.12, 0.7)), cinza.darkened(0.1), Vector3(0, 0.06, 0))   # base
	_peca(pc, _caixa(Vector3(1.1, 0.95, 0.9)), cinza, Vector3(0, 0.6, 0))                   # gabinete
	# Tela verde que brilha, com um "código" escrito.
	var tela := MeshInstance3D.new()
	tela.mesh = _caixa(Vector3(0.85, 0.65, 0.04))
	tela.material_override = _material_brilhante(Color("1f6f4a"), 0.8)
	tela.position = Vector3(0, 0.63, 0.46)
	pc.add_child(tela)
	var codigo := _texto(pc, "> print(\"Olá\")\n> _", Vector3(0, 0.63, 0.49), 11, Color("b6ffcf"))
	codigo.outline_size = 0
	# Teclado: uma placa com 3 fileiras de teclas.
	_peca(pc, _caixa(Vector3(1.0, 0.06, 0.38)), cinza, Vector3(0, 0.03, 0.75))
	for fileira in 3:
		for tecla in 8:
			_peca(pc, _caixa(Vector3(0.09, 0.04, 0.08)), Color("8d8a80"),
				Vector3(-0.42 + tecla * 0.12, 0.08, 0.63 + fileira * 0.11))


# Bloco de servidor / chip com luzinhas laranja, azul e verde.
func _servidor(pai: Node3D, posicao: Vector3, angulo: float) -> void:
	var srv := Node3D.new()
	srv.position = posicao
	srv.rotation.y = angulo
	pai.add_child(srv)
	var andares := _sorteio.randi_range(2, 4)
	var cores_luz := [Color("ff9f1c"), Color("3a86ff"), Color("38d36b")]
	for andar in andares:
		var y := 0.25 + andar * 0.5
		_peca(srv, _caixa(Vector3(1.2, 0.46, 0.9)), Color("2b2d42"), Vector3(0, y, 0))
		_peca(srv, _caixa(Vector3(1.0, 0.04, 0.02)), Color("4a4e69"), Vector3(0, y - 0.1, 0.46))
		for i in 5:
			var luz := MeshInstance3D.new()
			luz.mesh = _caixa(Vector3(0.07, 0.07, 0.03))
			var material := _material_brilhante(cores_luz[(i + andar) % cores_luz.size()], 2.5)
			luz.material_override = material
			luz.position = Vector3(-0.4 + i * 0.13, y + 0.08, 0.46)
			srv.add_child(luz)
			_luzinhas.append(material)
	# Um "chip" em cima, com perninhas prateadas dos lados.
	var topo := 0.25 + andares * 0.5 - 0.2
	_peca(srv, _caixa(Vector3(0.6, 0.1, 0.6)), Color("1b1b2f"), Vector3(0, topo + 0.05, 0))
	for i in 4:
		for lado in [-1, 1]:
			_peca(srv, _caixa(Vector3(0.05, 0.04, 0.12)), Color("c0c0c8"),
				Vector3(-0.21 + i * 0.14, topo + 0.03, 0.34 * lado))
			_peca(srv, _caixa(Vector3(0.12, 0.04, 0.05)), Color("c0c0c8"),
				Vector3(0.34 * lado, topo + 0.03, -0.21 + i * 0.14))


# Espalha os objetos de tecnologia: alguns perto do começo (para aparecerem
# logo na tela) e o resto sorteado pela arena.
func _criar_objetos_de_tecnologia(pai: Node3D) -> void:
	var tecnologia := Node3D.new()
	tecnologia.name = "ObjetosDeTecnologia"
	pai.add_child(tecnologia)
	# Perto do começo, à vista da câmera.
	_monitor_retro(tecnologia, Vector3(5.5, 0, -7.5), deg_to_rad(-25))
	_servidor(tecnologia, Vector3(-6.5, 0, -8.5), deg_to_rad(30))
	_chaves_flutuantes(tecnologia, Vector3(3.5, 2.6, -12), "{ }")
	_chaves_flutuantes(tecnologia, Vector3(-2.5, 3.4, -15), "</>")
	# O resto, sorteado.
	for i in 3:
		var p := _ponto_livre(9.0)
		_monitor_retro(tecnologia, p, atan2(-p.x, -p.z))   # virado para o centro
	for i in quantidade_servidores:
		var p := _ponto_livre(9.0)
		_servidor(tecnologia, p, atan2(-p.x, -p.z))
	for i in quantidade_chaves:
		_chaves_flutuantes(tecnologia, _ponto_livre(8.0) + Vector3(0, _sorteio.randf_range(2.0, 3.5), 0))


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
