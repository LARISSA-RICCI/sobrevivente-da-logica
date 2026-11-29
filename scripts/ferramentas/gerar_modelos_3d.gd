extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: gera a cena do modelo 3D provisório do inimigo Bug (feito de
# formas simples) e salva como arquivo .tscn:
#   - cenas/inimigos/modelo_bug.tscn
#
# (Antes este script também montava a protagonista com formas 3D. Em
# 29/11/2026 ela virou pixel art: veja scripts/ferramentas/recortar_personagem.py
# e scripts/jogador/modelo_personagem.gd.)
#
# Por que um script? Montar dezenas de pecinhas à mão no editor dá muito trabalho.
# Este script faz isso uma vez. DEPOIS DE GERAR, você pode (e deve!) abrir
# as cenas no Godot e ajustar tudo visualmente: cor, tamanho, posição...
#
# ATENÇÃO: rodar de novo SOBRESCREVE as cenas (e apaga ajustes feitos à mão).
#
# Como rodar (no terminal, dentro da pasta do projeto):
#   godot --headless --script res://scripts/ferramentas/gerar_modelos_3d.gd
# ---------------------------------------------------------------------------

# --- Cores do Bug ---
const COR_BUG := Color("5ccb4a")
const COR_BUG_ESCURO := Color("2f8f3a")
const COR_BRANCO := Color("ffffff")
const COR_PRETO := Color("111111")

var _materiais := {}   # guarda os materiais já criados para reaproveitar
var _raiz: Node3D       # raiz da cena que está sendo montada


func _initialize() -> void:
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
