extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: gera as cenas dos modelos 3D provisórios (feitos de formas
# simples) e salva como arquivos .tscn:
#   - cenas/jogador/modelo_personagem.tscn  (a protagonista)
#   - cenas/inimigos/modelo_bug.tscn         (o inimigo Bug)
#
# Por que um script? Montar ~70 pecinhas à mão no editor dá muito trabalho.
# Este script faz isso uma vez. DEPOIS DE GERAR, você pode (e deve!) abrir
# as cenas no Godot e ajustar tudo visualmente: cor, tamanho, posição...
#
# ATENÇÃO: rodar de novo SOBRESCREVE as cenas (e apaga ajustes feitos à mão).
#
# Como rodar (no terminal, dentro da pasta do projeto):
#   godot --headless --script res://scripts/ferramentas/gerar_modelos_3d.gd
# ---------------------------------------------------------------------------

# --- Cores da protagonista (mude aqui se quiser outro tom) ---
const COR_PELE := Color("d9a07a")
const COR_CABELO := Color("5b3420")
const COR_CABELO_CLARO := Color("774528")
const COR_BLUSA := Color("7b3fc4")
const COR_HEADPHONE := Color("2f7de1")
const COR_HEADPHONE_ESCURO := Color("1d4f9e")
const COR_CALCA := Color("2c3e6e")
const COR_TENIS := Color("f4f4f4")
const COR_SOLA := Color("c9c9d1")
const COR_OCULOS := Color("1b1b1f")
const COR_OLHO := Color("2a1a12")

# --- Cores do Bug ---
const COR_BUG := Color("5ccb4a")
const COR_BUG_ESCURO := Color("2f8f3a")
const COR_BRANCO := Color("ffffff")
const COR_PRETO := Color("111111")

var _materiais := {}   # guarda os materiais já criados para reaproveitar
var _raiz: Node3D       # raiz da cena que está sendo montada


func _initialize() -> void:
	_salvar(_montar_personagem(), "res://cenas/jogador/modelo_personagem.tscn")
	_salvar(_montar_bug(), "res://cenas/inimigos/modelo_bug.tscn")
	quit()


# ===================== AJUDANTES =====================

# Cria (ou reaproveita) um material fosco com a cor pedida.
func _material(cor: Color, brilho := false) -> StandardMaterial3D:
	var chave := cor.to_html() + str(brilho)
	if not _materiais.has(chave):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.roughness = 0.85
		if brilho:
			m.roughness = 0.3
		_materiais[chave] = m
	return _materiais[chave]


# Cria um nó vazio (usado como "articulação", ex.: ombro, quadril).
func _pivo(pai: Node, nome: String, posicao: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = nome
	n.position = posicao
	pai.add_child(n)
	n.owner = _raiz   # "owner" = a peça é salva junto com a cena
	return n


# Cria uma peça visível (MeshInstance3D) com a forma, cor e posição dadas.
func _peca(pai: Node, nome: String, forma: Mesh, cor: Color, posicao: Vector3,
		rotacao_graus := Vector3.ZERO, escala := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nome
	m.mesh = forma
	m.material_override = _material(cor)
	m.position = posicao
	m.rotation_degrees = rotacao_graus
	m.scale = escala
	pai.add_child(m)
	m.owner = _raiz
	return m


func _esfera(raio: float, segmentos := 12, aneis := 7) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = raio
	s.height = raio * 2.0
	s.radial_segments = segmentos
	s.rings = aneis
	return s


func _capsula(raio: float, altura: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = raio
	c.height = altura
	c.radial_segments = 12
	c.rings = 4
	return c


func _caixa(tamanho: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = tamanho
	return b


func _cilindro(raio: float, altura: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = raio
	c.bottom_radius = raio
	c.height = altura
	c.radial_segments = 14
	return c


func _salvar(raiz: Node, caminho: String) -> void:
	var cena := PackedScene.new()
	var erro := cena.pack(raiz)
	if erro == OK:
		erro = ResourceSaver.save(cena, caminho)
	print("Salvo ", caminho, " -> ", error_string(erro))
	raiz.free()


# ===================== PROTAGONISTA =====================
# Medidas em metros. A personagem tem ~1,85 m contando o cabelo.
# A frente dela fica para -Z (é para lá que ela olha).

func _montar_personagem() -> Node3D:
	_raiz = Node3D.new()
	_raiz.name = "ModeloPersonagem"
	_raiz.set_script(load("res://scripts/jogador/modelo_personagem.gd"))

	var corpo := _pivo(_raiz, "Corpo", Vector3.ZERO)

	# --- Tronco: blusa roxa ---
	_peca(corpo, "Quadril", _capsula(0.2, 0.42), COR_CALCA, Vector3(0, 0.8, 0),
		Vector3.ZERO, Vector3(1, 1, 0.75))
	_peca(corpo, "Blusa", _capsula(0.245, 0.66), COR_BLUSA, Vector3(0, 1.06, 0),
		Vector3.ZERO, Vector3(1, 1, 0.75))
	_peca(corpo, "Pescoco", _cilindro(0.07, 0.14), COR_PELE, Vector3(0, 1.4, 0))

	# Símbolo </> na frente da blusa. Label3D é um texto dentro do mundo 3D.
	var simbolo := Label3D.new()
	simbolo.name = "SimboloCodigo"
	simbolo.text = "</>"
	simbolo.font_size = 64
	simbolo.outline_size = 10
	simbolo.pixel_size = 0.0028
	simbolo.modulate = Color.WHITE
	simbolo.outline_modulate = Color("3a1670")
	simbolo.position = Vector3(0, 1.1, -0.19)
	simbolo.rotation_degrees = Vector3(0, 180, 0)   # vira o texto para a frente (-Z)
	corpo.add_child(simbolo)
	simbolo.owner = _raiz

	# --- Braços: o "ombro" é um pivô; girar ele balança o braço inteiro ---
	for lado in [-1, 1]:
		var nome := "BracoEsquerdo" if lado < 0 else "BracoDireito"
		var ombro := _pivo(corpo, nome, Vector3(0.29 * lado, 1.3, 0))
		_peca(ombro, "Manga", _esfera(0.11), COR_BLUSA, Vector3(0.01 * lado, -0.04, 0),
			Vector3.ZERO, Vector3(1, 1.25, 1))
		_peca(ombro, "Braco", _capsula(0.062, 0.5), COR_PELE, Vector3(0.03 * lado, -0.27, 0),
			Vector3(0, 0, 6 * lado))
		_peca(ombro, "Mao", _esfera(0.07), COR_PELE, Vector3(0.055 * lado, -0.52, 0))

	# --- Pernas: calça + tênis. O "quadril" de cada perna é o pivô ---
	for lado in [-1, 1]:
		var nome := "PernaEsquerda" if lado < 0 else "PernaDireita"
		var quadril := _pivo(corpo, nome, Vector3(0.11 * lado, 0.75, 0))
		_peca(quadril, "Calca", _capsula(0.095, 0.72), COR_CALCA, Vector3(0, -0.34, 0))
		_peca(quadril, "Tenis", _caixa(Vector3(0.16, 0.11, 0.3)), COR_TENIS,
			Vector3(0, -0.68, -0.05))
		_peca(quadril, "Sola", _caixa(Vector3(0.17, 0.04, 0.31)), COR_SOLA,
			Vector3(0, -0.74, -0.05))

	# --- Cabeça ---
	var cabeca := _pivo(corpo, "Cabeca", Vector3(0, 1.66, 0))
	_peca(cabeca, "Rosto", _esfera(0.24, 16, 10), COR_PELE, Vector3.ZERO)
	_peca(cabeca, "Orelha", _esfera(0.05), COR_PELE, Vector3(0, -0.02, 0),
		Vector3.ZERO, Vector3(5.2, 1, 1))  # as duas orelhas numa peça só (bem achatada)

	# Olhos (atrás das lentes)
	for lado in [-1, 1]:
		_peca(cabeca, "Olho" + ("E" if lado < 0 else "D"), _esfera(0.03), COR_OLHO,
			Vector3(0.085 * lado, 0.0, -0.215))

	# Óculos: duas "rodinhas" (TorusMesh), uma ponte e as hastes.
	var oculos := _pivo(cabeca, "Oculos", Vector3.ZERO)
	for lado in [-1, 1]:
		var aro := TorusMesh.new()
		aro.inner_radius = 0.052
		aro.outer_radius = 0.07
		aro.rings = 16
		aro.ring_segments = 6
		_peca(oculos, "Lente" + ("E" if lado < 0 else "D"), aro, COR_OCULOS,
			Vector3(0.088 * lado, 0.005, -0.235), Vector3(90, 0, 0))
		_peca(oculos, "Haste" + ("E" if lado < 0 else "D"), _caixa(Vector3(0.015, 0.015, 0.22)),
			COR_OCULOS, Vector3(0.2 * lado, 0.01, -0.13), Vector3(0, -12 * lado, 0))
	_peca(oculos, "Ponte", _caixa(Vector3(0.05, 0.014, 0.014)), COR_OCULOS,
		Vector3(0, 0.015, -0.245))

	_montar_cabelo(cabeca)
	_montar_headphone(cabeca)
	return _raiz


# Cabelo cacheado BEM volumoso: várias esferas (os "cachos") em volta da
# cabeça, menos na frente do rosto. Atrás ele desce até os ombros.
func _montar_cabelo(cabeca: Node3D) -> void:
	var cabelo := _pivo(cabeca, "Cabelo", Vector3(0, 0.02, 0))
	var sorteio := RandomNumberGenerator.new()
	sorteio.seed = 4610   # semente fixa: o cabelo sai sempre igual
	var n := 0
	# Cachos espalhados numa "casca" em volta da cabeça.
	for i in 90:
		# Ponto aleatório na superfície de uma esfera.
		var direcao := Vector3(sorteio.randf_range(-1, 1), sorteio.randf_range(-0.55, 1),
			sorteio.randf_range(-1, 1)).normalized()
		# Pula a área do rosto (frente e meio para baixo).
		if direcao.z < -0.35 and direcao.y < 0.45:
			continue
		var raio_cacho := sorteio.randf_range(0.1, 0.15)
		var distancia := 0.25 + sorteio.randf_range(0.0, 0.06)
		var posicao := direcao * distancia
		posicao.x *= 1.15   # um pouco mais largo dos lados (volume!)
		var cor := COR_CABELO if sorteio.randf() < 0.65 else COR_CABELO_CLARO
		_peca(cabelo, "Cacho%d" % n, _esfera(raio_cacho, 8, 5), cor, posicao)
		n += 1
	# Volume de trás que desce até os ombros.
	for i in 22:
		var posicao := Vector3(sorteio.randf_range(-0.3, 0.3), sorteio.randf_range(-0.42, -0.05),
			sorteio.randf_range(0.08, 0.24))
		var cor := COR_CABELO if sorteio.randf() < 0.6 else COR_CABELO_CLARO
		_peca(cabelo, "Cacho%d" % n, _esfera(sorteio.randf_range(0.11, 0.15), 8, 5), cor, posicao)
		n += 1
	# Franjinha de cachos pequenos na testa.
	for i in 5:
		var x := -0.16 + i * 0.08
		_peca(cabelo, "Cacho%d" % n, _esfera(0.07, 8, 5), COR_CABELO,
			Vector3(x, 0.17 + sorteio.randf_range(-0.02, 0.02), -0.19))
		n += 1


# Headphone azul: um arco por cima do cabelo e duas conchas nas laterais.
# Por trás dá para ver bem o arco e as conchas saindo do cabelo.
func _montar_headphone(cabeca: Node3D) -> void:
	var headphone := _pivo(cabeca, "Headphone", Vector3(0, 0, 0.02))
	var raio_arco := 0.54
	var pedacos := 11
	for i in pedacos + 1:
		# Ângulo de 0 (lado direito) até PI (lado esquerdo), passando por cima.
		var angulo := PI * i / pedacos
		var posicao := Vector3(cos(angulo) * raio_arco, 0.06 + sin(angulo) * raio_arco, 0)
		_peca(headphone, "Arco%d" % i, _caixa(Vector3(0.17, 0.07, 0.11)), COR_HEADPHONE,
			posicao, Vector3(0, 0, rad_to_deg(angulo) + 90))
	for lado in [-1, 1]:
		var sufixo := "E" if lado < 0 else "D"
		# Cilindro deitado (rotação de 90° em Z) = conchinha virada para a orelha.
		_peca(headphone, "Concha" + sufixo, _cilindro(0.14, 0.12), COR_HEADPHONE,
			Vector3(0.53 * lado, 0.0, 0), Vector3(0, 0, 90))
		_peca(headphone, "Almofada" + sufixo, _cilindro(0.12, 0.08), COR_HEADPHONE_ESCURO,
			Vector3(0.45 * lado, 0.0, 0), Vector3(0, 0, 90))
		_peca(headphone, "Haste" + sufixo, _caixa(Vector3(0.07, 0.16, 0.08)), COR_HEADPHONE,
			Vector3(0.55 * lado, 0.12, 0))


# ===================== BUG =====================
# Um besourinho verde e fofo, com olhões. A frente dele fica para -Z.

func _montar_bug() -> Node3D:
	_raiz = Node3D.new()
	_raiz.name = "ModeloBug"
	var corpo := _pivo(_raiz, "Corpo", Vector3.ZERO)
	_peca(corpo, "Casco", _esfera(0.42, 12, 7), COR_BUG, Vector3(0, 0.42, 0.08),
		Vector3.ZERO, Vector3(1, 0.8, 1.15))
	_peca(corpo, "Listra", _caixa(Vector3(0.04, 0.05, 0.85)), COR_BUG_ESCURO,
		Vector3(0, 0.76, 0.08))
	_peca(corpo, "Cabeca", _esfera(0.27, 12, 7), COR_BUG_ESCURO, Vector3(0, 0.5, -0.4))
	for lado in [-1, 1]:
		var s := "E" if lado < 0 else "D"
		_peca(corpo, "Olho" + s, _esfera(0.11), COR_BRANCO, Vector3(0.12 * lado, 0.62, -0.58))
		_peca(corpo, "Pupila" + s, _esfera(0.055), COR_PRETO, Vector3(0.13 * lado, 0.63, -0.68))
		_peca(corpo, "Antena" + s, _cilindro(0.015, 0.35), COR_PRETO,
			Vector3(0.1 * lado, 0.88, -0.5), Vector3(-25, 0, -25 * lado))
		_peca(corpo, "PontaAntena" + s, _esfera(0.045), COR_BUG, Vector3(0.18 * lado, 1.04, -0.58))
		# Três perninhas de cada lado.
		for i in 3:
			_peca(corpo, "Perna%s%d" % [s, i], _cilindro(0.03, 0.4), COR_PRETO,
				Vector3(0.38 * lado, 0.14, -0.2 + i * 0.25), Vector3(0, 0, 55 * lado))
	return _raiz
