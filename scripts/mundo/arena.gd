@tool
extends Node3D
# ---------------------------------------------------------------------------
# ARENA: o "mundo da lógica" onde a partida acontece — a VILA DAS VARIÁVEIS.
#
# REFORMA DE 30/11/2026 (pedido da Larissa, com a imagem de referência dela):
# vila ao pôr do sol, com uma PRAÇA redonda de pedra (com poço) logo à
# frente da Lex, as 4 barracas listradas rodeando a praça, casas enxaimel
# grandes logo atrás, árvores floridas rosas e laranjas, campos de flores
# bem cheios, dois computadorzinhos retrô no gramado (chegue perto: eles
# mostram uma dica de código) e um LAGO grande no canto sudeste, com a
# ilha segura. A área jogável ficou maior: 140 m x 140 m (antes 100 x 100).
# Onde fica cada coisa grande: scripts/mundo/mapa_vila.gd.
#
# Visual 100% PIXEL ART: tudo é uma imagem 2D em pé ("sprite billboard",
# estilo Doom) que gira para olhar a câmera, igual à Lex. As imagens são
# geradas por scripts/ferramentas/gerar_pixel_art.py e gerar_vila_nova.py
# e ficam em assets/sprites/cenario/.
#
# DESEMPENHO: as coisas que se repetem muito (árvores, flores, grama...)
# usam MultiMesh: centenas de cópias da mesma imagem desenhadas de UMA vez
# só pela placa de vídeo. Assim o cenário fica cheio e o jogo continua leve
# no celular (e longe do limite de ~1000 objetos do Godot 4.3 na Web).
#
# - O chão (shader pixel art), o céu e as paredes invisíveis estão em
#   arena.tscn (assim o editor também mostra o pôr do sol).
# - As DECORAÇÕES são criadas por este script quando a cena abre. Para mudar
#   quantidades ou posições, troque os valores abaixo ou em mapa_vila.gd.
# - O começo (raio "area_livre" em volta de onde a Lex nasce) fica sem
#   obstáculos, para o tutorial e a luta contra os bugs.
#
# "@tool" faz o script rodar também DENTRO do editor do Godot.
# ---------------------------------------------------------------------------

const PIXEL := 0.02                          # 1 pixel da arte = 2 cm no mundo
const PASTA := "res://assets/sprites/cenario/"
# Medidas do lago: ficam em zona_segura.gd (todo mundo usa as mesmas).
const LAGO := ZonaSegura.CENTRO
const RAIO_LAGO := ZonaSegura.RAIO_LAGO
# Metros que o mapa do chão cobre (o mesmo de arena.tscn e gerar_vila_nova.py).
const MAPA_METROS := 192.0
const MAPA_CHAO := "res://assets/texturas/chao/mapa_chao.png"
# Luz quente do pôr do sol: todas as artes recebem este tom ("fim de tarde").
const LUZ_POR_DO_SOL := Color(1.0, 0.93, 0.86)

@export var tamanho: float = MapaVila.TAMANHO  # metade do lado da arena (metros)
@export var area_livre: float = 8.0          # raio sem obstáculos em volta do começo
@export var grupos_de_arvores: int = 26
@export var arvores_soltas: int = 30
@export var grupos_de_arbustos: int = 36
@export var campos_de_flores: int = 40
@export var grupos_de_cogumelos: int = 18
@export var quantidade_pedras: int = 40
@export var quantidade_flores: int = 1400
@export var quantidade_tufos: int = 1300
@export var quantidade_grama_alta: int = 1100
@export var quantidade_simbolos: int = 8     # { } </> ( ) [ ] flutuando (longe da vila)
@export var semente: int = 2026              # mude para sortear outro cenário

var _flutuantes: Array[Node3D] = []          # símbolos que sobem e descem
var _piscantes: Array[Sprite3D] = []         # telas dos computadores (2 quadros)
var _computadores: Array[Dictionary] = []    # {posicao, dica (Label3D), brilho}
var _nuvens: Node3D
var _relogio: float = 0.0

var _aviso_zona_mostrado: bool = false       # aviso da HUD do lago (uma vez)
var _sorteio := RandomNumberGenerator.new()
var _texturas := {}
var _lotes := {}          # nome da imagem -> lista de posições (para o MultiMesh)
var _lotes_deitados := {} # imagens deitadas no chão/água (sombras, folhas)
var _lotes_em_pe := {}    # imagens em pé que NÃO giram (cercas)
var _lotes_brilho := {}   # halos de luz dos lampiões (mistura ADD)
var _mapa: Image          # mapa do chão (para não plantar nada em cima da trilha)


func _ready() -> void:
	_sorteio.seed = semente
	var textura_mapa: Texture2D = load(MAPA_CHAO)
	if textura_mapa:
		_mapa = textura_mapa.get_image()
		if _mapa and _mapa.is_compressed():
			_mapa.decompress()
	var decoracao := Node3D.new()
	decoracao.name = "Decoracao"
	add_child(decoracao)
	_criar_horizonte(decoracao)
	_criar_praca(decoracao)
	_criar_vila_das_variaveis(decoracao)
	_criar_lago(decoracao)
	_criar_borda_de_arvores()
	_espalhar()
	_criar_objetos_de_tecnologia(decoracao)
	_montar_lotes(decoracao)
	_criar_particulas(decoracao)
	# Cenários Hand-Painted 2D de cada fase (só no jogo, não no editor).
	if not Engine.is_editor_hint():
		var pintado := Node3D.new()
		pintado.name = "CenarioPintado"
		pintado.set_script(load("res://scripts/mundo/cenario_pintado.gd"))
		add_child(pintado)


# Anima os símbolos, as telas piscando, as nuvens e as dicas dos computadores.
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
	_atualizar_computadores(delta)
	_avisar_zona_segura()


# Quando ela chega perto do lago, a HUD explica a zona segura uma vez.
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


# Computadores retrô: a tela brilha (pulsando) e, quando a Lex chega perto,
# aparece uma dica curta de código em cima deles.
func _atualizar_computadores(delta: float) -> void:
	var principal := get_parent()
	var jogador: Node3D = principal.get_node_or_null("Jogador") if principal else null
	for i in _computadores.size():
		var c: Dictionary = _computadores[i]
		var brilho: Node3D = c["brilho"]
		brilho.scale = Vector3.ONE * (1.0 + sin(_relogio * 2.4 + i) * 0.12)
		var perto := false
		if jogador:
			var d := Vector2(jogador.global_position.x - c["posicao"].x,
				jogador.global_position.z - c["posicao"].z)
			perto = d.length() <= MapaVila.RAIO_DICA
		var dica: Label3D = c["dica"]
		var alvo := 1.0 if perto else 0.0
		var a := move_toward(dica.modulate.a, alvo, delta * 4.0)
		dica.modulate.a = a
		dica.outline_modulate.a = a
		dica.visible = a > 0.01


# ===================== CAMINHOS (mapa do chão) =====================

# O ponto está em cima da praça, de um caminho de pedra ou de uma trilha de
# terra? (Lê o mesmo mapa que o shader do chão usa.)
func _no_caminho(p: Vector3) -> bool:
	if _mapa == null:
		return false
	var w := _mapa.get_width()
	var h := _mapa.get_height()
	var u := int((p.x / MAPA_METROS + 0.5) * w)
	var v := int((p.z / MAPA_METROS + 0.5) * h)
	if u < 0 or v < 0 or u >= w or v >= h:
		return false
	var c := _mapa.get_pixel(u, v)
	return c.r > 0.3 or c.g > 0.3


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
	s.modulate = LUZ_POR_DO_SOL                         # tom quente do pôr do sol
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
	m.albedo_color = LUZ_POR_DO_SOL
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
	# Halos de luz (lampiões): somam cor (mistura ADD), sempre de frente.
	for nome in _lotes_brilho:
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		q.material = _material_brilho(_textura(nome))
		_multimesh(lotes, q, _lotes_brilho[nome], nome)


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



# Material de halo de luz: soma a cor (ADD), sempre de frente, sem névoa.
func _material_brilho(textura: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = textura
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.disable_fog = true
	m.albedo_color = Color(1, 1, 1, 0.8)
	return m


# Halo de luz (lampião aceso) — todos juntos num MultiMesh.
func _brilhar(nome: String, posicao: Vector3, tamanho_m: float) -> void:
	if not _lotes_brilho.has(nome):
		_lotes_brilho[nome] = []
	_lotes_brilho[nome].append(Transform3D(Basis.from_scale(Vector3.ONE * tamanho_m), posicao))


func _lampiao(posicao: Vector3) -> void:
	_plantar("lampiao", posicao, 1.0, 0.5)
	_brilhar("brilho_quente", posicao + Vector3(0, 1.92, 0), 1.3)


# ===================== HORIZONTE =====================

# Montanhas ROXAS com neve (como na referência), colinas verdes na frente e
# nuvens andando: faixas pixel art coladas em "cilindros" gigantes em volta
# da arena. De longe e com a névoa, dão profundidade.
func _criar_horizonte(pai: Node3D) -> void:
	_anel(pai, "res://assets/texturas/ceu/montanhas_roxas.png", 170.0, 46.0, -3.0, 4.0,
		Color(1.0, 0.9, 0.95))
	_anel(pai, "res://assets/texturas/ceu/colinas_perto.png", 104.0, 13.0, -1.5, 7.0,
		Color(1.0, 0.9, 0.82))
	_nuvens = _anel(pai, "res://assets/texturas/ceu/nuvens.png", 185.0, 18.0, 24.0, 4.0,
		Color(1.0, 0.82, 0.86))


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


# ===================== PRAÇA =====================

# Praça redonda de pedra logo à frente do começo: poço no meio, canteiros de
# flores em volta dele, bancos e lampiões na borda (nada de disco vazio).
func _criar_praca(pai: Node3D) -> void:
	var praca := Node3D.new()
	praca.name = "Praca"
	pai.add_child(praca)
	var c := MapaVila.PRACA
	_sprite(praca, "poco", MapaVila.POCO, 1.3, 1, 2.4)
	_solido(praca, MapaVila.POCO, _caixa(Vector3(2.2, 2.0, 1.8)), 2.0)
	# canteiros de flores em volta do poço (anel), deixando passagens
	for i in 8:
		var ang := TAU * i / 8.0 + 0.2
		var p := c + Vector3(cos(ang) * 3.3, 0, sin(ang) * 2.9)
		_plantar("canteiro_1" if i % 2 == 0 else "canteiro_2", p, 0.9, 0.0)
	# bancos e lampiões na borda da praça
	for ang in [0.55, 2.6, 3.7, 5.7]:
		_plantar("banco", c + Vector3(cos(ang) * 5.4, 0, sin(ang) * 5.4), 1.2, 1.2)
	for ang in [0.0, PI * 0.5 + 0.3, PI, PI * 1.5 - 0.3]:
		_lampiao(c + Vector3(cos(ang) * 6.9, 0, sin(ang) * 6.9))
	# vasos de flor e caixotes espalhados pela borda
	for ang in [1.1, 2.0, 4.3, 5.1]:
		_plantar(_sortear(["flores_campo_1", "flores_campo_2"]),
			c + Vector3(cos(ang) * 7.2, 0, sin(ang) * 7.2), 0.9, 0.0)


# ===================== VILA DAS VARIÁVEIS =====================

# Casas enxaimel GRANDES e barracas listradas rodeando a praça (mapa_vila.gd).
func _criar_vila_das_variaveis(pai: Node3D) -> void:
	var vila := Node3D.new()
	vila.name = "VilaDasVariaveis"
	pai.add_child(vila)
	for c in MapaVila.CASAS:
		var pos := Vector3(c[1], 0, c[2])
		var largura := MapaVila.largura_casa(c[0], c[3])
		_sprite(vila, c[0], pos, c[3], 1, largura * 1.05)
		_solido(vila, pos, _caixa(Vector3(largura, 5.0, MapaVila.PROFUNDIDADE_CASA)), 5.0)
		# canteiros e moitas floridas no pé da casa (a casa não fica "solta")
		for lado in [-1.0, 1.0]:
			_plantar(_sortear(["arbusto_flores", "flores_campo_1", "flores_campo_2"]),
				pos + Vector3(lado * (largura / 2.0 + 0.7), 0, 0.6), 1.1, 0.0)
		_plantar(_sortear(["canteiro_1", "canteiro_2"]), pos + Vector3(-largura * 0.28, 0, 1.9), 1.0, 0.0)
	for b in MapaVila.BARRACAS:
		var pos := Vector3(b[1], 0, b[2])
		_sprite(vila, b[0], pos, MapaVila.ESCALA_BARRACA, 1, 4.2)
		_solido(vila, pos, _caixa(MapaVila.CAIXA_BARRACA), MapaVila.CAIXA_BARRACA.y)
	# caixotes e barris entre as barracas e nas pontas da feira
	for p in [Vector3(-7.4, 0, -26.0), Vector3(7.4, 0, -26.0), Vector3(-14.4, 0, -24.6)]:
		_plantar("barril", p)
	for p in [Vector3(-7.0, 0, -24.8), Vector3(-0.2, 0, -26.6), Vector3(7.0, 0, -24.8),
			Vector3(-14.9, 0, -26.0)]:
		_plantar("caixote", p)
	_plantar("caixotes_empilhados", Vector3(-15.6, 0, -27.6), 1.0)
	# Árvores redondas grandes nos vãos entre as casas (aparecem por trás
	# dos telhados, como na referência).
	for x in [-27.0, -5.8, 4.6, 15.3, 27.0]:
		_plantar(_sortear(["arvore_verde", "arvore_clara", "arvore_verde"]),
			Vector3(x, 0, -37.5 - _sorteio.randf_range(0.0, 2.0)), _sorteio.randf_range(1.8, 2.1))
	# lampiões na feira e nas trilhas
	for p in [Vector3(-15.4, 0, -21.4), Vector3(15.4, 0, -21.4), Vector3(2.6, 0, -2.0),
			Vector3(-2.7, 0, -6.4), Vector3(-26.0, 0, -9.4), Vector3(27.0, 0, -11.0),
			Vector3(12.6, 0, 0.6), Vector3(-12.0, 0, 3.6)]:
		_lampiao(p)
	# Placa de entrada (com caixotes empilhados, barril e um pinheiro atrás,
	# como na referência).
	_sprite(vila, "placa_vila", Vector3(-5.4, 0, -8.6), 1.25, 1, 2.8)
	_plantar("caixotes_empilhados", Vector3(-8.2, 0, -9.2), 1.0)
	_plantar("barril", Vector3(-7.6, 0, -8.0))
	_plantar("pinheiro", Vector3(-8.8, 0, -11.6), 1.3)
	_plantar("flores_campo_1", Vector3(-3.6, 0, -8.0), 0.8, 0.0)
	# Plaquinhas com dicas curtas, cada uma com canteiro e pedra no pé.
	_placa_com_canteiro(vila, "placa_dica_variavel", Vector3(-13.2, 0, -8.8))
	_placa_com_canteiro(vila, "placa_dica_tipos", Vector3(-17.0, 0, -23.0))
	_placa_com_canteiro(vila, "placa_dica_explore", Vector3(17.0, 0, -23.0))
	# Cerca de madeira do lado direito da praça e outra no oeste.
	_cerca(Vector3(9.8, 0, -5.6), Vector3(20.5, 0, -7.4))
	_cerca(Vector3(-31.0, 0, -3.2), Vector3(-20.0, 0, -4.0))
	_cerca(Vector3(25.0, 0, -36.0), Vector3(25.0, 0, -26.0))
	# Árvores GRANDES e floridas em lugares fixos (como na referência).
	var grandes := [["arvore_rosa", -17.0, -8.0, 1.75], ["arvore_outono", -25.5, -14.0, 1.6],
		["arvore_rosa", 16.6, -29.0, 1.6], ["arvore_outono", 22.0, -3.0, 1.8],
		["arvore_rosa", 29.0, -16.5, 1.6], ["arvore_rosa", -27.5, -23.5, 1.5],
		["arvore_outono", 28.0, -24.0, 1.5],
		["arvore_rosa", -36.0, -10.0, 1.6], ["arvore_outono", 38.0, -14.0, 1.6],
		["arvore_rosa", 14.0, 13.0, 1.5], ["arvore_rosa", -20.0, 8.0, 1.6],
		["arvore_outono", -12.0, 20.0, 1.5], ["pinheiro", 19.0, -12.5, 1.25]]
	for a in grandes:
		_plantar(a[0], Vector3(a[1], 0, a[2]), a[3])
	# Fileira de árvores redondas atrás das casas (fundo verde da referência),
	# com algumas floridas no meio.
	var x := -46.0
	while x <= 46.0:
		var z := -41.0 - _sorteio.randf_range(0.0, 7.0)
		var tipo := "arvore_verde" if _sorteio.randf() < 0.6 else _sortear(
			["arvore_clara", "arvore_rosa", "arvore_outono", "pinheiro"])
		_plantar(tipo, Vector3(x + _sorteio.randf_range(-1, 1), 0, z), _sorteio.randf_range(1.1, 1.5))
		x += _sorteio.randf_range(3.0, 4.5)


func _placa_com_canteiro(pai: Node3D, nome: String, posicao: Vector3) -> void:
	_sprite(pai, nome, posicao, 1.1, 1, 1.6)
	_plantar(_sortear(["flores_campo_1", "flores_campo_2"]), posicao + Vector3(-0.9, 0, 0.3), 0.8, 0.0)
	_plantar("margaridas", posicao + Vector3(0.9, 0, 0.35), 1.0, 0.0)
	_plantar("pedra", posicao + Vector3(0.5, 0, 0.6), 0.6, 0.3)


# ===================== LAGO (zona segura) =====================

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
	shader.set_shader_parameter("pixel", 0.06)
	# brilhos rosados: o céu de pôr do sol refletido na água
	shader.set_shader_parameter("agua_clara", Color(1.0, 0.78, 0.86))
	shader.set_shader_parameter("limiar_brilho", 1.86)
	shader.set_shader_parameter("agua", Color(0.24, 0.52, 0.84))
	shader.set_shader_parameter("agua_funda", Color(0.18, 0.32, 0.64))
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
	for i in 22:
		var ang := _sorteio.randf() * TAU
		var r := _sorteio.randf_range(0.3, 0.8)
		var p := LAGO + Vector3(cos(ang) * RAIO_LAGO.x * r, 0.05, sin(ang) * RAIO_LAGO.y * r)
		if ZonaSegura.no_deck(p) or ZonaSegura.distancia_elipse(p) < 0.25 or _na_trilha_do_deck(p):
			continue
		_deitar("vitoria_regia", p, Vector2.ONE * 0.75, _sorteio.randf() * TAU)
	# taboas, pedras e flores na beirada (a entrada, do lado da vila, fica livre)
	var n_beira := 64
	for i in n_beira:
		var ang := TAU * i / float(n_beira) + _sorteio.randf_range(-0.04, 0.04)
		var p := LAGO + Vector3(cos(ang) * RAIO_LAGO.x * 1.03, 0, sin(ang) * RAIO_LAGO.y * 1.03)
		if _na_trilha_do_deck(p):
			continue
		match i % 4:
			0: _plantar("pedrinhas", p, 1.3, 0.0)
			1: _plantar("taboa", p, _sorteio.randf_range(1.0, 1.5), 0.0)
			2: _plantar(_sortear(["lupinos_rosa", "lupinos_roxo", "margaridas"]), p, 1.0, 0.0)
			_: _plantar(_sortear(["flores_campo_1", "arbusto_flores", "pedra"]), p, 1.0, 0.0)
	# árvores em volta do lado de fora (sul e leste), integrando o lago à vila
	for i in 18:
		var ang := _sorteio.randf_range(-0.6, PI * 0.95)
		var r := _sorteio.randf_range(1.22, 1.5)
		var p := LAGO + Vector3(cos(ang) * RAIO_LAGO.x * r, 0, sin(ang) * RAIO_LAGO.y * r)
		if absf(p.x) < tamanho - 2.0 and absf(p.z) < tamanho - 2.0:
			_plantar(_sortear(["arvore_rosa", "arvore_verde", "arvore_clara", "arvore_outono"]), p,
				_sorteio.randf_range(1.1, 1.45))
	# cerca na beirada leste e placa na entrada
	_cerca(LAGO + Vector3(RAIO_LAGO.x * 1.12, 0, -5.0), LAGO + Vector3(RAIO_LAGO.x * 1.12, 0, 5.0))
	var entrada := Vector3(-LAGO.x, 0, -LAGO.z).normalized()
	var lado := Vector3(entrada.z, 0, -entrada.x)
	var beira := LAGO + Vector3(entrada.x * RAIO_LAGO.x, 0, entrada.z * RAIO_LAGO.y) * 1.0
	_plantar("placa_lago", beira + entrada * 1.8 + lado * 2.6)
	_lampiao(beira + entrada * 1.6 - lado * 2.4)
	_plantar("banco", beira + entrada * 2.6 - lado * 4.6, 1.2, 1.2)
	_plantar("flores_campo_1", beira + entrada * 2.2 + lado * 4.4, 1.0, 0.0)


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
	mat.albedo_color = LUZ_POR_DO_SOL
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	plano.material = mat
	deck.mesh = plano
	deck.position = LAGO + Vector3(0, 0.07, 0)
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lago.add_child(deck)
	# Tocos e pedras na beira do deck, mais um lampião para marcar de longe.
	for i in 5:
		var ang := TAU * i / 5.0 + 0.35
		var r := ZonaSegura.RAIO_DECK * 0.84
		_plantar("toco", LAGO + Vector3(cos(ang) * r, 0, sin(ang) * r), 0.8, 0.3)
	_plantar("pedra_grande", LAGO + Vector3(-1.5, 0, 1.1), 1.0, 0.7)
	_plantar("pedra", LAGO + Vector3(1.5, 0, 1.0), 0.9, 0.4)
	_plantar("flores_campo_2", LAGO + Vector3(-0.4, 0, 1.6), 0.8, 0.0)
	_lampiao(LAGO + Vector3(0.6, 0, 0.5))


# Pedrinhas da beira noroeste (lado da vila / do começo do jogo) até o deck,
# para ela ver o caminho. A água rasa também é andável; as pedras só guiam.
func _criar_pedrinhas_do_deck() -> void:
	var entrada := Vector3(-LAGO.x, 0, -LAGO.z).normalized()
	for i in 9:
		var t := 0.24 + i * 0.09
		var p := LAGO + Vector3(entrada.x * RAIO_LAGO.x * t, 0, entrada.z * RAIO_LAGO.y * t)
		if ZonaSegura.no_deck(p):
			continue
		_plantar("pedrinhas", p, 1.45 + (i % 2) * 0.15, 0.35)
		if i % 2 == 1:
			_plantar("pedra", p + Vector3(entrada.z, 0, -entrada.x) * 0.5, 0.7, 0.25)


func _na_trilha_do_deck(pos: Vector3) -> bool:
	var entrada := Vector3(-LAGO.x, 0, -LAGO.z).normalized()
	var ate := pos - LAGO
	ate.y = 0.0
	# ponto perto da reta que liga o centro à entrada (produto vetorial 2D)
	var cruz := absf(ate.x * entrada.z - ate.z * entrada.x)
	var ao_longo := ate.dot(entrada)
	return cruz < 1.8 and ao_longo > 1.5


# ===================== NATUREZA =====================

const ARVORES := ["arvore_verde", "arvore_verde", "arvore_clara", "arvore_outono",
	"arvore_rosa", "arvore_rosa", "arvore_macas", "pinheiro", "pinheiro_pequeno"]
const FLORES_CAMPO := ["lupinos_rosa", "lupinos_rosa", "lupinos_roxo", "margaridas",
	"margaridas_amarelas", "flores_campo_1", "flores_campo_2", "flores_1", "flores_2"]


func _arvore(posicao: Vector3, com_sombra := true, nome := "") -> void:
	if nome == "":
		nome = _sortear(ARVORES)
	_plantar(nome, posicao, _sorteio.randf_range(1.0, 1.4), -1.0 if com_sombra else 0.0)


# Três fileiras de árvores em volta da arena (as paredes invisíveis ficam ali).
func _criar_borda_de_arvores() -> void:
	for fileira in 3:
		var recuo := tamanho + fileira * 3.0
		var passo := 2.4 + fileira * 0.6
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
		var centro := _ponto_livre(area_livre + 8.0)
		var tipo := _sortear(ARVORES)
		for i in _sorteio.randi_range(3, 6):
			var p := _perto(centro, 3.4)
			if _lugar_ok(p, false):
				_arvore(p, true, tipo if _sorteio.randf() < 0.7 else "")
		for i in 3:
			var p := _perto(centro, 5.0)
			if _lugar_ok(p, true):
				_plantar(_sortear(["arbusto", "arbusto_amarelo", "arbusto_flores"]), p, 1.1)
		_plantar(_sortear(["cogumelos_azuis", "cogumelos_roxos"]), _perto(centro, 3.5), 1.0)
	for i in arvores_soltas:
		_arvore(_ponto_livre(area_livre + 5.0))
	# Arbustos em grupos de 3 a 5.
	for g in grupos_de_arbustos:
		var centro := _ponto_livre(area_livre)
		for i in _sorteio.randi_range(3, 5):
			var p := _perto(centro, 1.6)
			if _lugar_ok(p, true):
				_plantar(_sortear(["arbusto", "arbusto_flores", "arbusto_amarelo"]), p,
					_sorteio.randf_range(0.9, 1.4))
	# CAMPOS DE FLORES (manchas bem cheias e coloridas, como na referência).
	# Alguns em lugares fixos perto da praça e da entrada; o resto sorteado.
	var campos := [Vector3(-12.5, 0, -2.0), Vector3(12.0, 0, -3.0), Vector3(-7.5, 0, 6.5),
		Vector3(8.0, 0, 7.0), Vector3(-19.0, 0, -2.5), Vector3(19.5, 0, 2.0),
		Vector3(-4.5, 0, 14.0), Vector3(5.0, 0, 20.0)]
	for i in campos_de_flores:
		campos.append(_ponto_livre(3.0, true))
	for centro in campos:
		var raio := _sorteio.randf_range(2.5, 4.0)
		var principal := _sortear(FLORES_CAMPO)
		for i in _sorteio.randi_range(20, 32):
			var p := _perto(centro, raio)
			if _lugar_ok(p, true):
				var nome := principal if _sorteio.randf() < 0.55 else _sortear(FLORES_CAMPO)
				_plantar(nome, p, _sorteio.randf_range(0.85, 1.2), 0.0)
	for g in grupos_de_cogumelos:
		var centro := _ponto_livre(area_livre - 2.0)
		for i in _sorteio.randi_range(1, 3):
			_plantar(_sortear(["cogumelos_azuis", "cogumelos_roxos"]), _perto(centro, 1.0),
				_sorteio.randf_range(0.8, 1.2), 0.6)
	for i in quantidade_pedras:
		_plantar(_sortear(["pedra", "pedra", "pedra_grande", "pedrinhas", "toco"]),
			_ponto_livre(area_livre - 2.0, true), _sorteio.randf_range(0.8, 1.2))
	# Florzinhas, tufos e grama alta: em qualquer lugar fora dos caminhos.
	for i in quantidade_flores:
		_plantar(_sortear(FLORES_CAMPO), _ponto_livre(1.5, true), _sorteio.randf_range(0.8, 1.1), 0.0)
	for i in quantidade_tufos:
		_plantar("tufo", _ponto_livre(1.0, true), _sorteio.randf_range(0.9, 1.5), 0.0)
	for i in quantidade_grama_alta:
		_plantar(_sortear(["grama_alta_1", "grama_alta_2"]), _ponto_livre(1.0, true),
			_sorteio.randf_range(0.9, 1.4), 0.0)
	# Grama alta na beirinha das trilhas (borda do caminho mais natural).
	for i in 700:
		var p := Vector3(_sorteio.randf_range(-tamanho + 3, tamanho - 3), 0,
			_sorteio.randf_range(-tamanho + 3, tamanho - 3))
		if _no_caminho(p):
			continue
		var perto_da_trilha := false
		for d in [Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0), Vector3(0, 0, 1.2), Vector3(0, 0, -1.2)]:
			if _no_caminho(p + d):
				perto_da_trilha = true
				break
		if perto_da_trilha and _lugar_ok(p, true):
			_plantar(_sortear(["grama_alta_1", "grama_alta_2", "tufo", "margaridas"]), p,
				_sorteio.randf_range(0.8, 1.2), 0.0)
	# Placas com pedacinhos de código e cercas soltas pelo campo.
	var placas := ["placa_x10", "placa_if", "placa_while", "placa_vila_seta"]
	for i in 8:
		var p := _ponto_livre(area_livre + 6.0)
		_plantar(placas[i % placas.size()], p)
		_plantar(_sortear(["flores_campo_1", "margaridas"]), p + Vector3(0.7, 0, 0.3), 0.8, 0.0)
	for i in 8:
		var a := _ponto_livre(area_livre + 8.0)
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


# Computador retrô do gramado (terminal ">_"), com brilho verde e dica.
func _computador(pai: Node3D, dados: Dictionary) -> void:
	var pos: Vector3 = dados["posicao"]
	var tela := _sprite(pai, "computador_retro", pos, 1.35, 2, 1.6)
	_piscantes.append(tela)
	# brilho verde atrás da tela (pulsa em _atualizar_computadores)
	var brilho := MeshInstance3D.new()
	brilho.name = "BrilhoComputador%d" % (_computadores.size() + 1)
	var q := QuadMesh.new()
	q.size = Vector2(2.6, 2.6)
	q.material = _material_brilho(_textura("brilho_verde"))
	brilho.mesh = q
	brilho.position = pos + Vector3(0, 1.15, -0.05)
	brilho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(brilho)
	# dica de código (aparece quando a Lex chega perto)
	var dica := Label3D.new()
	dica.name = "DicaComputador%d" % (_computadores.size() + 1)
	dica.text = dados["dica"]
	dica.font = load("res://assets/fontes/PixelOperator.ttf")
	dica.font_size = 32
	dica.outline_size = 10
	dica.pixel_size = 0.011
	dica.modulate = Color(0.55, 1.0, 0.7, 0.0)
	dica.outline_modulate = Color(0.06, 0.12, 0.08, 0.0)
	dica.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	dica.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	dica.no_depth_test = true
	dica.position = pos + Vector3(0, 2.75, 0)
	dica.visible = false
	pai.add_child(dica)
	_computadores.append({"posicao": pos, "dica": dica, "brilho": brilho})
	# florzinhas no pé (ele está "no gramado", como na referência)
	_plantar("margaridas", pos + Vector3(-1.0, 0, 0.4), 1.0, 0.0)
	_plantar("lupinos_roxo", pos + Vector3(1.1, 0, 0.2), 0.9, 0.0)


func _criar_objetos_de_tecnologia(pai: Node3D) -> void:
	var tecnologia := Node3D.new()
	tecnologia.name = "ObjetosDeTecnologia"
	pai.add_child(tecnologia)
	for dados in MapaVila.COMPUTADORES:
		_computador(tecnologia, dados)
	# Símbolos de código flutuando só nos campos de fora (não na vila).
	for i in quantidade_simbolos:
		_simbolo(tecnologia, _ponto_livre(area_livre + 10.0) + Vector3(0, _sorteio.randf_range(1.6, 3.0), 0))


# ===================== PARTÍCULAS =====================

# Borboletas voando perto das flores e pontinhos de luz (pólen) pelo campo.
# CPUParticles3D: cada "nuvem" de partículas é 1 objeto só para a placa de vídeo.
func _criar_particulas(pai: Node3D) -> void:
	# no editor e no modo "headless" (testes sem tela) não precisa de partículas
	if Engine.is_editor_hint() or DisplayServer.get_name() == "headless":
		return
	var lugares := [Vector3(-12, 1.2, -2), Vector3(12, 1.2, -3), LAGO + Vector3(-6, 1.2, -8),
		Vector3(-30, 1.2, 12), Vector3(32, 1.2, -8), Vector3(-6, 1.2, 18), Vector3(0, 1.2, -16)]
	for i in lugares.size():
		var cor := "borboleta_laranja" if i % 2 == 0 else "borboleta_azul"
		pai.add_child(_particulas(cor, lugares[i], Vector3(5, 1.2, 5), 5, 2, 0.5, 8.0))
	pai.add_child(_particulas("faisca", Vector3(0, 1.0, -6), Vector3(55, 1.5, 55), 110, 1, 0.12, 5.0))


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



# O ponto serve para plantar algo? 'pequeno' = flor/grama (pode ficar perto
# das casas e no miolo da vila); senão é árvore/moita (mais afastado).
func _lugar_ok(p: Vector3, pequeno: bool) -> bool:
	if absf(p.x) > tamanho - 2.5 or absf(p.z) > tamanho - 2.5:
		return false
	if _no_caminho(p):
		return false
	if MapaVila.dentro_de_construcao(p, 0.9 if pequeno else 2.2):
		return false
	if ZonaSegura.distancia_elipse(p) < (1.08 if pequeno else 1.3):
		return false
	if not pequeno and MapaVila.no_miolo_da_vila(p):
		return false
	return true


# Sorteia um ponto livre dentro da arena, a pelo menos 'distancia_minima_centro'
# metros de onde a Lex começa (0, 0), fora dos caminhos, das casas e do lago.
func _ponto_livre(distancia_minima_centro: float, pequeno := false) -> Vector3:
	for tentativa in 40:
		var p := Vector3(_sorteio.randf_range(-tamanho + 3, tamanho - 3), 0,
			_sorteio.randf_range(-tamanho + 3, tamanho - 3))
		if Vector2(p.x, p.z).length() > distancia_minima_centro and _lugar_ok(p, pequeno):
			return p
	return Vector3(tamanho - 5, 0, -tamanho + 5)
