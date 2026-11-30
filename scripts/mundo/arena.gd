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
# CENÁRIO CHEIO (29/11/2026, pedido dela): árvores em grupos, arbustos,
# canteiros, cogumelos, cercas, placas, postes, um laguinho, borboletas,
# nuvens andando e colinas em camadas no horizonte.
#
# DESEMPENHO: as coisas que se repetem muito (árvores, flores, tufos...)
# usam MultiMesh: centenas de cópias da mesma imagem desenhadas de UMA vez
# só pela placa de vídeo. Assim o cenário fica cheio e o jogo continua leve
# no celular (e longe do limite de ~1000 objetos do Godot 4.3 na Web).
#
# - O chão (shader pixel art) e as paredes invisíveis estão em arena.tscn.
# - As DECORAÇÕES são criadas por este script quando a cena abre. Para mudar
#   quantidades ou posições, troque os valores abaixo.
# - O MEIO da arena (raio "area_livre") fica só com florzinhas e grama, para
#   não atrapalhar a luta contra os bugs.
#
# "@tool" faz o script rodar também DENTRO do editor do Godot.
# ---------------------------------------------------------------------------

const PIXEL := 0.02                          # 1 pixel da arte = 2 cm no mundo
const PASTA := "res://assets/sprites/cenario/"
# Medidas do laguinho: ficam em zona_segura.gd (todo mundo usa as mesmas).
const LAGO := ZonaSegura.CENTRO
const RAIO_LAGO := ZonaSegura.RAIO_LAGO

@export var tamanho: float = 50.0            # metade do lado da arena (metros)
@export var area_livre: float = 9.0          # raio do meio sem obstáculos
@export var grupos_de_arvores: int = 16
@export var arvores_soltas: int = 18
@export var grupos_de_arbustos: int = 30
@export var quantidade_canteiros: int = 10
@export var grupos_de_cogumelos: int = 22
@export var quantidade_pedras: int = 26
@export var quantidade_flores: int = 560
@export var quantidade_tufos: int = 760
@export var quantidade_simbolos: int = 12    # { } </> ( ) [ ] flutuando
@export var quantidade_servidores: int = 6
@export var semente: int = 2026              # mude para sortear outro cenário

var _flutuantes: Array[Node3D] = []          # símbolos que sobem e descem
var _piscantes: Array[Sprite3D] = []         # monitores e servidores (2 quadros)
var _nuvens: Node3D
var _relogio: float = 0.0

var _aviso_zona_mostrado: bool = false       # aviso da HUD do laguinho (uma vez)
var _sorteio := RandomNumberGenerator.new()
var _texturas := {}
var _lotes := {}          # nome da imagem -> lista de posições (para o MultiMesh)
var _lotes_deitados := {} # imagens deitadas no chão/água (sombras, folhas)
var _lotes_em_pe := {}    # imagens em pé que NÃO giram (cercas)
var _material_sombra: StandardMaterial3D
var _malha_sombra: QuadMesh


func _ready() -> void:
	_sorteio.seed = semente
	var decoracao := Node3D.new()
	decoracao.name = "Decoracao"
	add_child(decoracao)
	_criar_horizonte(decoracao)
	_criar_vila_das_variaveis(decoracao)
	_criar_lago(decoracao)
	_criar_borda_de_arvores()
	_espalhar()
	_criar_objetos_de_tecnologia(decoracao)
	_montar_lotes(decoracao)
	_criar_particulas(decoracao)


# Anima os símbolos, as telas/luzinhas piscando e as nuvens andando.
func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_relogio += delta
	for i in _flutuantes.size():
		var simbolo := _flutuantes[i]
		simbolo.position.y = simbolo.get_meta("altura") + sin(_relogio * 1.6 + i) * 0.25
	for i in _piscantes.size():
		_piscantes[i].frame = int(_relogio * 1.5 + i * 0.37) % 2
	if _nuvens:
		_nuvens.rotation.y += delta * 0.004     # bem devagar, dando a volta no céu
	_avisar_zona_segura()



# Quando ela chega perto do laguinho, a HUD explica a zona segura uma vez.
func _avisar_zona_segura() -> void:
	if _aviso_zona_mostrado:
		return
	var principal := get_parent()
	if principal == null or not principal.has_node("Jogador") or not principal.has_node("Hud"):
		return
	var jogador: Node3D = principal.get_node("Jogador")
	if not ZonaSegura.perto_do_lago(jogador.global_position):
		return
	_aviso_zona_mostrado = true
	principal.get_node("Hud").mostrar_aviso(
		"Zona segura: os bugs não atravessam a água! Eles afundam.")


# ===================== AJUDANTES =====================

func _textura(nome: String) -> Texture2D:
	if not _texturas.has(nome):
		_texturas[nome] = load(PASTA + nome + ".png")
	return _texturas[nome]


# Sprite3D "sozinho" (para coisas animadas ou únicas, como as barracas).
#   escala: 1 = tamanho normal da arte
#   quadros: quantos quadros lado a lado a imagem tem (animação)
#   largura_sombra: largura da sombrinha no chão em metros (0 = sem sombra)
func _sprite(pai: Node3D, nome: String, posicao: Vector3, escala := 1.0,
		quadros := 1, largura_sombra := -1.0) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = _textura(nome)
	s.hframes = quadros
	s.pixel_size = PIXEL * escala
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y      # gira só no eixo Y
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST   # pixels nítidos
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD        # recorta o fundo
	s.shaded = false                                    # cores fiéis à arte
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var altura := s.texture.get_height() * s.pixel_size
	s.position = posicao + Vector3(0, altura / 2.0, 0)
	pai.add_child(s)
	if largura_sombra < 0.0:
		largura_sombra = s.texture.get_width() / float(quadros) * s.pixel_size * 0.8
	if largura_sombra > 0.0:
		_sombra(posicao, largura_sombra)
	return s


# "Planta" uma cópia de uma imagem que se repete muito. Ela não vira um nó:
# vai para uma lista e, no fim, cada lista vira UM MultiMesh.
func _plantar(nome: String, posicao: Vector3, escala := 1.0, largura_sombra := -1.0) -> void:
	if not _lotes.has(nome):
		_lotes[nome] = []
	_lotes[nome].append(Transform3D(Basis.from_scale(Vector3.ONE * escala), posicao))
	if largura_sombra < 0.0:
		largura_sombra = _textura(nome).get_width() * PIXEL * escala * 0.8
	if largura_sombra > 0.0:
		_sombra(posicao, largura_sombra)


# Sombrinha oval no chão (todas juntas num MultiMesh também).
func _sombra(posicao: Vector3, largura: float) -> void:
	_deitar("sombra", posicao + Vector3(0, 0.02, 0), Vector2(largura, largura / 3.0))


func _deitar(nome: String, posicao: Vector3, tamanho_m: Vector2, angulo := 0.0) -> void:
	if not _lotes_deitados.has(nome):
		_lotes_deitados[nome] = []
	var base := Basis(Vector3.UP, angulo).scaled(Vector3(tamanho_m.x, 1, tamanho_m.y))
	_lotes_deitados[nome].append(Transform3D(base, posicao))


# Material de sprite para o MultiMesh: mesmo jeito do Sprite3D (nítido,
# recortado, sem luz) e, se 'gira', sempre de frente para a câmera.
func _material(textura: Texture2D, gira: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = textura
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if gira:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		m.billboard_keep_scale = true
	return m


func _multimesh(pai: Node3D, malha: Mesh, transformacoes: Array, nome: String) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha
	mm.instance_count = transformacoes.size()
	for i in transformacoes.size():
		mm.set_instance_transform(i, transformacoes[i])
	var no := MultiMeshInstance3D.new()
	no.name = "Lote_" + nome
	no.multimesh = mm
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(no)


# Transforma todas as listas em MultiMesh (1 objeto por tipo de imagem).
func _montar_lotes(pai: Node3D) -> void:
	var lotes := Node3D.new()
	lotes.name = "Lotes"
	pai.add_child(lotes)
	for nome in _lotes:
		var tex := _textura(nome)
		var q := QuadMesh.new()
		q.size = tex.get_size() * PIXEL
		q.center_offset = Vector3(0, q.size.y / 2.0, 0)   # pés no chão
		q.material = _material(tex, true)
		_multimesh(lotes, q, _lotes[nome], nome)
	for nome in _lotes_em_pe:
		var tex := _textura(nome)
		var q := QuadMesh.new()
		q.size = tex.get_size() * PIXEL
		q.center_offset = Vector3(0, q.size.y / 2.0, 0)
		q.material = _material(tex, false)
		_multimesh(lotes, q, _lotes_em_pe[nome], nome)
	for nome in _lotes_deitados:
		var tex: Texture2D = load("res://assets/sprites/sombra.png") if nome == "sombra" else _textura(nome)
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		q.orientation = PlaneMesh.FACE_Y
		var m := _material(tex, false)
		if nome == "sombra":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA   # sombra é meio transparente
		q.material = m
		_multimesh(lotes, q, _lotes_deitados[nome], nome)


# Corpo sólido invisível (ninguém atravessa): casas, barracas.
func _solido(pai: Node3D, posicao: Vector3, forma_3d: Shape3D, altura := 1.0) -> void:
	var corpo := StaticBody3D.new()
	corpo.position = posicao + Vector3(0, altura / 2.0, 0)
	var forma := CollisionShape3D.new()
	forma.shape = forma_3d
	corpo.add_child(forma)
	pai.add_child(corpo)


func _caixa(tamanho_caixa: Vector3) -> BoxShape3D:
	var caixa := BoxShape3D.new()
	caixa.size = tamanho_caixa
	return caixa


func _sortear(lista: Array) -> String:
	return lista[_sorteio.randi() % lista.size()]


# Ponto perto de outro (para montar grupinhos).
func _perto(centro: Vector3, raio: float) -> Vector3:
	var ang := _sorteio.randf() * TAU
	var r := sqrt(_sorteio.randf()) * raio
	return centro + Vector3(cos(ang) * r, 0, sin(ang) * r)


# Cerca reta de 'a' até 'b' (pedaços de 1,3 m que NÃO giram para a câmera).
func _cerca(a: Vector3, b: Vector3) -> void:
	var nome := "cerca"
	if not _lotes_em_pe.has(nome):
		_lotes_em_pe[nome] = []
	var largura := _textura(nome).get_width() * PIXEL
	var direcao := (b - a)
	var pedacos := maxi(1, int(round(direcao.length() / largura)))
	var angulo := atan2(-direcao.z, direcao.x)
	for i in pedacos:
		var p := a + direcao * ((i + 0.5) / pedacos)
		_lotes_em_pe[nome].append(Transform3D(Basis(Vector3.UP, angulo), p))


# ===================== HORIZONTE =====================

# Colinas e montanhas em camadas, mais nuvens andando: faixas pixel art
# coladas em "cilindros" gigantes em volta da arena. De longe e com a névoa,
# dão profundidade (cada camada se mexe diferente quando a câmera anda).
func _criar_horizonte(pai: Node3D) -> void:
	# um tom de pôr do sol nas montanhas = parecem mais longe ("perspectiva do ar")
	_anel(pai, "res://assets/texturas/ceu/montanhas_longe.png", 165.0, 40.0, -3.0, 5.0,
		Color(1.0, 0.86, 0.9))
	_anel(pai, "res://assets/texturas/ceu/colinas_perto.png", 100.0, 14.0, -1.5, 7.0)
	_nuvens = _anel(pai, "res://assets/texturas/ceu/nuvens.png", 185.0, 18.0, 22.0, 4.0)


func _anel(pai: Node3D, caminho: String, raio: float, altura: float, base: float,
		repeticoes: float, tom := Color.WHITE) -> MeshInstance3D:
	# Faixa em volta da arena: 64 "tiras" em pé formando um círculo. A imagem
	# se repete 'repeticoes' vezes na volta toda (u) e ocupa a altura toda (v).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados := 64
	for i in lados:
		var a0 := TAU * i / lados
		var a1 := TAU * (i + 1) / lados
		var p0 := Vector3(cos(a0) * raio, 0, sin(a0) * raio)
		var p1 := Vector3(cos(a1) * raio, 0, sin(a1) * raio)
		var u0 := repeticoes * i / lados
		var u1 := repeticoes * (i + 1) / lados
		var cima := Vector3(0, altura, 0)
		for v in [[p0 + cima, Vector2(u0, 0)], [p1 + cima, Vector2(u1, 0)], [p0, Vector2(u0, 1)],
				[p1 + cima, Vector2(u1, 0)], [p1, Vector2(u1, 1)], [p0, Vector2(u0, 1)]]:
			st.set_uv(v[1])
			st.add_vertex(v[0])
	var m := _material(load(caminho), false)
	m.disable_fog = true      # a névoa apagaria as cores de tão longe
	m.texture_repeat = true
	m.albedo_color = tom
	st.set_material(m)
	var no := MeshInstance3D.new()
	no.mesh = st.commit()
	no.position.y = base
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(no)
	return no


# ===================== VILA DAS VARIÁVEIS =====================

# Inspirada na arte da Larissa: barracas coloridas (INT, STRING, FLOAT e
# BOOLEAN) numa pracinha de paralelepípedo, com casinhas de enxaimel atrás.
func _criar_vila_das_variaveis(pai: Node3D) -> void:
	var vila := Node3D.new()
	vila.name = "VilaDasVariaveis"
	pai.add_child(vila)
	var casas := [["casa_laranja", -13.0, -26.0], ["casa_vinho", -5.0, -27.5],
		["casa_laranja", 4.0, -28.0], ["casa_vinho", 12.5, -26.5],
		["casa_vinho", -20.0, -24.0], ["casa_laranja", 19.5, -24.5]]
	for c in casas:
		_sprite(vila, c[0], Vector3(c[1], 0, c[2]), 1.45, 1, 4.6)
		_solido(vila, Vector3(c[1], 0, c[2]), _caixa(Vector3(5.0, 5.0, 3.0)), 5.0)
	var barracas := ["barraca_int", "barraca_string", "barraca_float", "barraca_boolean"]
	for i in barracas.size():
		var x := -9.6 + i * 6.4
		var z := -19.0 - absf(x) * 0.12           # leve curva, como uma feira
		_sprite(vila, barracas[i], Vector3(x, 0, z), 1.0, 1, 3.2)
		_solido(vila, Vector3(x, 0, z), _caixa(Vector3(3.2, 2.2, 1.4)), 2.2)
	for p in [Vector3(-12.8, 0, -17.6), Vector3(13.0, 0, -18.0), Vector3(-6.6, 0, -18.2),
			Vector3(-16.5, 0, -21.0), Vector3(16.8, 0, -21.5)]:
		_plantar("barril", p)
	for p in [Vector3(-12.2, 0, -16.6), Vector3(6.5, 0, -17.8), Vector3(12.2, 0, -16.9),
			Vector3(-17.2, 0, -20.0), Vector3(17.5, 0, -20.4)]:
		_plantar("caixote", p)
	# lampiões: na praça e ao longo do caminho de pedra
	for p in [Vector3(-15.5, 0, -15.5), Vector3(15.5, 0, -15.5), Vector3(-3.0, 0, -4.5),
			Vector3(3.0, 0, -4.5), Vector3(-3.2, 0, -10.5), Vector3(3.2, 0, -10.5)]:
		_plantar("lampiao", p, 1.0, 0.5)
	_sprite(vila, "placa_vila", Vector3(-3.8, 0, -8.5), 1.0, 1, 2.4)
	# Plaquinhas com dicas curtas (pedido da Larissa): ajudam a ler o conceito
	# e a explorar, sem atrapalhar o caminho.
	_sprite(vila, "placa_dica_variavel", Vector3(4.8, 0, -8.8), 1.0, 1, 1.6)
	_sprite(vila, "placa_dica_tipos", Vector3(-11.5, 0, -14.0), 1.0, 1, 1.6)
	_sprite(vila, "placa_dica_explore", Vector3(14.2, 0, -14.2), 1.0, 1, 1.6)
	# canteiros e cercas em volta da praça
	for p in [Vector3(-8.0, 0, -13.5), Vector3(8.0, 0, -13.5), Vector3(-14.5, 0, -12.5),
			Vector3(14.5, 0, -12.5)]:
		_plantar(_sortear(["canteiro_1", "canteiro_2"]), p, 1.0, 0.0)
	_cerca(Vector3(-17, 0, -12.2), Vector3(-6, 0, -12.2))
	_cerca(Vector3(6, 0, -12.2), Vector3(17, 0, -12.2))
	_cerca(Vector3(-22.5, 0, -29), Vector3(-22.5, 0, -14))
	_cerca(Vector3(22.5, 0, -29), Vector3(22.5, 0, -14))


# ===================== LAGUINHO =====================

func _criar_lago(pai: Node3D) -> void:
	var lago := Node3D.new()
	lago.name = "Laguinho"
	pai.add_child(lago)
	var agua := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = RAIO_LAGO * 2.0
	var shader := ShaderMaterial.new()
	shader.shader = load("res://assets/shaders/agua_pixel.gdshader")
	shader.set_shader_parameter("tamanho", plano.size)
	plano.material = shader
	agua.mesh = plano
	agua.position = LAGO + Vector3(0, 0.03, 0)
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lago.add_child(agua)
	# Sem parede invisível na água: a Lex anda na água rasa (e não se afoga).
	# Os bugs que entram afundam (ver bug.gd e zona_segura.gd).
	_criar_deck(lago)
	_criar_pedrinhas_do_deck()
	# vitórias-régias deitadas na água (fora do deck e da trilha)
	for i in 7:
		var ang := _sorteio.randf() * TAU
		var r := _sorteio.randf_range(0.45, 0.78)
		var p := LAGO + Vector3(cos(ang) * RAIO_LAGO.x * r, 0.05, sin(ang) * RAIO_LAGO.y * r)
		if ZonaSegura.no_deck(p) or ZonaSegura.distancia_elipse(p) < 0.42:
			continue
		_deitar("vitoria_regia", p, Vector2.ONE * 0.6, _sorteio.randf() * TAU)
	# taboas, pedras e uma cerca na beirada (a entrada sudoeste fica livre)
	for i in 22:
		var ang := TAU * i / 22.0 + _sorteio.randf_range(-0.1, 0.1)
		var p := LAGO + Vector3(cos(ang) * RAIO_LAGO.x * 1.02, 0, sin(ang) * RAIO_LAGO.y * 1.02)
		# não planta em cima da trilha de pedrinhas (lado da vila / spawn)
		if ZonaSegura.distancia_elipse(p) < 1.0 and _na_trilha_do_deck(p):
			continue
		if i % 3 == 0:
			_plantar("pedrinhas", p, 1.2, 0.0)
		elif i % 3 == 1:
			_plantar("taboa", p, _sorteio.randf_range(1.0, 1.4), 0.0)
		else:
			_plantar(_sortear(["flores_1", "flores_2", "arbusto_flores"]), p, 1.0, 0.0)
	# cerca na beirada oeste, deixando a entrada sudoeste aberta
	_cerca(LAGO + Vector3(-7.8, 0, -3.2), LAGO + Vector3(-7.8, 0, 3.5))
	_plantar("placa_lago", LAGO + Vector3(-5.8, 0, -6.4))


# Deck de madeira no meio do lago (a ilha seca onde ela se esconde).
func _criar_deck(lago: Node3D) -> void:
	var deck := MeshInstance3D.new()
	deck.name = "Deck"
	var plano := PlaneMesh.new()
	var diametro := ZonaSegura.RAIO_DECK * 2.0
	plano.size = Vector2(diametro, diametro)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = _textura("deck_madeira")
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	plano.material = mat
	deck.mesh = plano
	deck.position = LAGO + Vector3(0, 0.07, 0)
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lago.add_child(deck)
	# Tocos e pedras na beira do deck, mais um lampião para marcar de longe.
	for i in 4:
		var ang := TAU * i / 4.0 + 0.35
		var r := ZonaSegura.RAIO_DECK * 0.82
		_plantar("toco", LAGO + Vector3(cos(ang) * r, 0, sin(ang) * r), 0.75, 0.3)
	_plantar("pedra_grande", LAGO + Vector3(-1.3, 0, 0.9), 0.95, 0.7)
	_plantar("pedra", LAGO + Vector3(1.15, 0, -0.8), 0.9, 0.4)
	_plantar("lampiao", LAGO + Vector3(0.55, 0, 0.35), 1.0, 0.4)


# Pedrinhas da beira sudoeste (lado da vila / do começo do jogo) até o deck,
# para ela ver o caminho. A água rasa também é andável; as pedras só guiam.
func _criar_pedrinhas_do_deck() -> void:
	var entrada := Vector3(-LAGO.x, 0, -LAGO.z).normalized()
	for i in 5:
		var t := 0.42 + i * 0.12
		var p := LAGO + Vector3(entrada.x * RAIO_LAGO.x * t, 0, entrada.z * RAIO_LAGO.y * t)
		if ZonaSegura.no_deck(p):
			continue
		_plantar("pedrinhas", p, 1.35 + (i % 2) * 0.15, 0.35)
		if i % 2 == 1:
			_plantar("pedra", p + Vector3(entrada.z, 0, -entrada.x) * 0.4, 0.7, 0.25)


func _na_trilha_do_deck(pos: Vector3) -> bool:
	var entrada := Vector3(-LAGO.x, 0, -LAGO.z).normalized()
	var ate := pos - LAGO
	ate.y = 0.0
	# ponto perto da reta que liga o centro à entrada (produto vetorial 2D)
	var cruz := absf(ate.x * entrada.z - ate.z * entrada.x)
	var ao_longo := ate.dot(entrada)
	return cruz < 1.6 and ao_longo > 1.5


# ===================== NATUREZA =====================

const ARVORES := ["arvore_verde", "arvore_verde", "arvore_clara", "arvore_outono",
	"arvore_rosa", "arvore_macas", "pinheiro", "pinheiro_pequeno"]


func _arvore(posicao: Vector3, com_sombra := true, nome := "") -> void:
	if nome == "":
		nome = _sortear(ARVORES)
	_plantar(nome, posicao, _sorteio.randf_range(0.9, 1.25), -1.0 if com_sombra else 0.0)


# Três fileiras de árvores em volta da arena (as paredes invisíveis ficam ali).
func _criar_borda_de_arvores() -> void:
	for fileira in 3:
		var recuo := tamanho + fileira * 3.0
		var passo := 2.2 + fileira * 0.5
		var x := -recuo
		while x <= recuo:
			for lado in [-1.0, 1.0]:
				var j := _sorteio.randf_range(-0.8, 0.8)
				_arvore(Vector3(x + j, 0, lado * recuo + j), fileira == 0)
				_arvore(Vector3(lado * recuo + j, 0, x + j), fileira == 0)
			x += passo
		# arbustos na frente da primeira fileira
		if fileira == 0:
			x = -recuo
			while x <= recuo:
				for lado in [-1.0, 1.0]:
					_plantar(_sortear(["arbusto", "arbusto_flores", "arbusto_amarelo"]),
						Vector3(x, 0, lado * (recuo - 1.8)), _sorteio.randf_range(1.0, 1.5), 0.0)
					_plantar(_sortear(["arbusto", "arbusto_flores", "arbusto_amarelo"]),
						Vector3(lado * (recuo - 1.8), 0, x), _sorteio.randf_range(1.0, 1.5), 0.0)
				x += 3.1


func _espalhar() -> void:
	# Árvores em grupinhos (do mesmo tipo, como um bosque) + algumas soltas.
	for g in grupos_de_arvores:
		var centro := _ponto_livre(area_livre + 6.0)
		var tipo := _sortear(ARVORES)
		for i in _sorteio.randi_range(3, 6):
			_arvore(_perto(centro, 3.2), true, tipo if _sorteio.randf() < 0.7 else "")
		# em volta do bosque: arbustos e cogumelos
		for i in 3:
			_plantar(_sortear(["arbusto", "arbusto_amarelo"]), _perto(centro, 4.8), 1.1)
		_plantar(_sortear(["cogumelos_azuis", "cogumelos_roxos"]), _perto(centro, 3.5), 1.0)
	for i in arvores_soltas:
		_arvore(_ponto_livre(area_livre + 4.0))
	# Arbustos em grupos de 3 a 5.
	for g in grupos_de_arbustos:
		var centro := _ponto_livre(area_livre)
		for i in _sorteio.randi_range(3, 5):
			_plantar(_sortear(["arbusto", "arbusto_flores", "arbusto_amarelo"]),
				_perto(centro, 1.6), _sorteio.randf_range(0.9, 1.4))
	for i in quantidade_canteiros:
		_plantar(_sortear(["canteiro_1", "canteiro_2"]), _ponto_livre(area_livre), 1.0, 0.0)
	for g in grupos_de_cogumelos:
		var centro := _ponto_livre(area_livre - 2.0)
		for i in _sorteio.randi_range(1, 3):
			_plantar(_sortear(["cogumelos_azuis", "cogumelos_roxos"]), _perto(centro, 1.0),
				_sorteio.randf_range(0.8, 1.2), 0.6)
	for i in quantidade_pedras:
		_plantar(_sortear(["pedra", "pedra", "pedra_grande", "pedrinhas", "toco"]),
			_ponto_livre(area_livre - 2.0), _sorteio.randf_range(0.8, 1.2))
	# Florzinhas e tufos de grama: em qualquer lugar (são baixinhos, não atrapalham).
	for i in quantidade_flores:
		_plantar(_sortear(["flores_1", "flores_2"]), _ponto_livre(1.5), 1.0, 0.0)
	for i in quantidade_tufos:
		_plantar("tufo", _ponto_livre(1.0), _sorteio.randf_range(0.9, 1.5), 0.0)
	# Placas com pedacinhos de código e cercas soltas pelo campo.
	var placas := ["placa_x10", "placa_if", "placa_while", "placa_vila_seta"]
	for i in 8:
		_plantar(placas[i % placas.size()], _ponto_livre(area_livre + 1.0))
	for i in 7:
		var a := _ponto_livre(area_livre + 4.0)
		var ang := _sorteio.randf() * TAU
		_cerca(a, a + Vector3(cos(ang), 0, sin(ang)) * _sorteio.randf_range(4.0, 8.0))


# ===================== TECNOLOGIA =====================

func _simbolo(pai: Node3D, posicao: Vector3, nome := "") -> void:
	if nome == "":
		nome = _sortear(["simbolo_chaves", "simbolo_chaves", "simbolo_tag",
			"simbolo_parenteses", "simbolo_colchetes"])
	var s := _sprite(pai, nome, posicao, _sorteio.randf_range(1.0, 1.5), 1, 0.0)
	s.set_meta("altura", s.position.y)          # altura "do meio" do sobe-e-desce
	_flutuantes.append(s)
	_sombra(Vector3(posicao.x, 0, posicao.z), 0.9)


func _monitor(pai: Node3D, posicao: Vector3) -> void:
	_piscantes.append(_sprite(pai, "monitor", posicao, 1.3, 2))


func _servidor(pai: Node3D, posicao: Vector3) -> void:
	var nome := _sortear(["servidor_2", "servidor_3"])
	_piscantes.append(_sprite(pai, nome, posicao, 1.2, 2))


func _criar_objetos_de_tecnologia(pai: Node3D) -> void:
	var tecnologia := Node3D.new()
	tecnologia.name = "ObjetosDeTecnologia"
	pai.add_child(tecnologia)
	_monitor(tecnologia, Vector3(5.2, 0, -7.0))
	_servidor(tecnologia, Vector3(-7.0, 0, -6.0))
	_simbolo(tecnologia, Vector3(3.5, 2.2, -11.5), "simbolo_chaves")
	_simbolo(tecnologia, Vector3(-1.5, 3.0, -14.0), "simbolo_tag")
	for i in 3:
		_monitor(tecnologia, _ponto_livre(area_livre))
	for i in quantidade_servidores - 1:
		_servidor(tecnologia, _ponto_livre(area_livre))
	for i in quantidade_simbolos:
		_simbolo(tecnologia, _ponto_livre(area_livre - 1.0) + Vector3(0, _sorteio.randf_range(1.6, 3.0), 0))


# ===================== PARTÍCULAS =====================

# Borboletas voando perto das flores e pontinhos de luz (pólen) pelo campo.
# CPUParticles3D: cada "nuvem" de partículas é 1 objeto só para a placa de vídeo.
func _criar_particulas(pai: Node3D) -> void:
	# no editor e no modo "headless" (testes sem tela) não precisa de partículas
	if Engine.is_editor_hint() or DisplayServer.get_name() == "headless":
		return
	var lugares := [Vector3(-8, 1.2, -13), Vector3(9, 1.2, -13), LAGO + Vector3(0, 1.2, -6),
		Vector3(-22, 1.2, 10), Vector3(24, 1.2, -6), Vector3(-6, 1.2, 24)]
	for i in lugares.size():
		var cor := "borboleta_laranja" if i % 2 == 0 else "borboleta_azul"
		pai.add_child(_particulas(cor, lugares[i], Vector3(5, 1.2, 5), 5, 2, 0.5, 8.0))
	pai.add_child(_particulas("faisca", Vector3(0, 1.0, 0), Vector3(40, 1.5, 40), 90, 1, 0.12, 5.0))


func _particulas(nome: String, posicao: Vector3, caixa: Vector3, quantidade: int,
		quadros: int, tamanho_m: float, vida: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = posicao
	p.amount = quantidade
	p.lifetime = vida
	p.preprocess = vida
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = caixa
	p.direction = Vector3(1, 0.2, 0)
	p.spread = 180.0
	p.gravity = Vector3(0, 0.03, 0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.9
	p.damping_min = 0.05
	p.damping_max = 0.2
	p.anim_speed_min = 5.0 if quadros > 1 else 0.0
	p.anim_speed_max = 9.0 if quadros > 1 else 0.0
	var malha := QuadMesh.new()
	malha.size = Vector2(tamanho_m, tamanho_m * 0.86)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = _textura(nome)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.particles_anim_h_frames = quadros
	m.particles_anim_v_frames = 1
	m.particles_anim_loop = true
	malha.material = m
	p.mesh = malha
	return p


# Sorteia um ponto dentro da arena, longe do centro, da vila, do caminho e do
# lago. 'qualquer_lugar' = só evita a vila e o lago (para flores e grama).
func _ponto_livre(distancia_minima_centro: float, qualquer_lugar := false) -> Vector3:
	for tentativa in 40:
		var p := Vector3(_sorteio.randf_range(-tamanho + 3, tamanho - 3), 0,
			_sorteio.randf_range(-tamanho + 3, tamanho - 3))
		var longe_do_centro := Vector2(p.x, p.z).length() > distancia_minima_centro
		var longe_da_vila := absf(p.x) > 23.0 or p.z > -12.0 or p.z < -31.0
		var fora_do_caminho := qualquer_lugar or absf(p.x) > 3.0 or p.z > 4.0 or p.z < -14.0
		var d := Vector2((p.x - LAGO.x) / RAIO_LAGO.x, (p.z - LAGO.z) / RAIO_LAGO.y)
		var longe_do_lago := d.length() > 1.35
		if longe_do_centro and longe_da_vila and fora_do_caminho and longe_do_lago:
			return p
	return Vector3(tamanho - 5, 0, tamanho - 5)
