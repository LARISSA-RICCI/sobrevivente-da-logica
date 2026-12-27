class_name FasePlataforma
extends Node3D
# ---------------------------------------------------------------------------
# FASE DE PLATAFORMA 3D VISTA DE LADO ("2.5D", estilo plataforma antigo).
#
# O mundo é 3D de verdade (blocos com profundidade, câmera em perspectiva,
# montanhas e árvores lá longe), mas a jogadora só anda no plano X/Y, igual
# a um jogo de plataforma clássico. Este script é GENÉRICO: ele monta
# qualquer fase a partir de um MAPA DE TEXTO. Cada fase de plataforma é um
# script pequeno que "estende" este e só troca o mapa e o nome
# (veja trilha_ate_o_lago.gd).
#
# LEGENDA DO MAPA (cada letra = 1 bloco de 1 x 1 metro no mundo 3D;
# a arte usa 32 pixels por metro, igual aos tiles de 32x32 do 2D antigo):
#   .  vazio (céu)              #  chão (grama em cima, terra embaixo)
#   =  plataforma flutuante (dá para subir por baixo)
#   T  tijolo de bits (sólido)  B  bloco de código { } (bata por baixo: XP)
#   G  gema (1 XP)              K  chave de código (5 XP)
#   J  joaninha (inimigo)       C  checkpoint (bandeirinha)
#   P  onde a jogadora começa   F  portal do fim ("return;")
#   decoração (não encosta): a arbusto, f flores, t tufo, o pedra,
#   r árvore, p pinheiro, c cogumelos, s placa "Lago"
#
# COORDENADAS: x = coluna do mapa (direita), y = altura (para CIMA; a
# última linha do mapa fica em y = 0), z = profundidade (+z vem para a
# câmera). A jogadora fica sempre em z = 0.
#
# Como a fase termina: encostou no portal -> volta para a arena 3D, na
# próxima fase (o gerenciador de fases cuida disso, com o Progresso).
# ---------------------------------------------------------------------------

const PX := 1.0 / 32.0                          # 1 pixel da arte, em metros
const PASTA := "res://assets/sprites/plataforma/"
const PASTA_PINTADA := "res://assets/cenarios/handpainted/"
const DANO_DO_BURACO := 15

# Profundidade (eixo z) de cada tipo de bloco, em metros.
const PROF_CHAO := 3.0          # o chão é uma "trilha" larga
const PROF_BLOCO := 1.0         # tijolos e blocos { } são cubos
const PROF_PLATAFORMA := 1.2
const ESPESSURA_PLATAFORMA := 14.0 * PX         # a parte desenhada do tile
const TERRA_EXTRA := 6          # linhas de terra a mais embaixo do mapa (só visual)

# Camadas de física (iguais às da arena: Projeto > Nomes de camadas)
const CAMADA_MUNDO := 1
const CAMADA_JOGADORA := 2
const CAMADA_INIMIGOS := 4
const CAMADA_PLATAFORMA_FINA := 8   # plataformas "=": só seguram quem vem de cima

# Coordenadas no atlas tiles_3d.png (coluna, linha) — gerado por
# scripts/ferramentas/gerar_plataforma_3d.py a partir do tiles.png.
const GRAMA := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)]
const TERRA := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)]
const PLATAFORMA := [Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]
const TIJOLO := Vector2i(3, 2)
const TOPO_GRAMA := [Vector2i(0, 3), Vector2i(1, 3)]
const TOPO_PLATAFORMA := Vector2i(2, 3)
const TOPO_TIJOLO := Vector2i(3, 3)
const TERRA_PURA := Vector2i(4, 3)

# "Luz" pintada nas faces (iluminação simples e leve para o celular):
# o sol vem do alto, um pouco da esquerda.
const LUZ_TOPO := Color(1.08, 1.08, 1.0)
const LUZ_FRENTE := Color(1.0, 1.0, 1.0)
const LUZ_ESQUERDA := Color(0.82, 0.82, 0.9)
const LUZ_DIREITA := Color(0.66, 0.66, 0.78)
const LUZ_BAIXO := Color(0.5, 0.5, 0.62)

# Câmera: perspectiva com lente "fechada" (pouca distorção) e um pouquinho
# de cima. Veja _criar_camera() para o porquê.
const FOV := 35.0
const ALTURA_VISIVEL := 11.25     # metros visíveis na vertical (= os 360 px do 2D)
const INCLINACAO := 9.0           # graus olhando para baixo

var jogadora: CharacterBody3D
var camera: Camera3D
var hud: CanvasLayer
var ponto_de_volta: Vector3
var largura: float = 0.0          # metros
var altura: float = 0.0
var largura_px: int = 0           # (mesmos números do 2D antigo, em pixels)
var altura_px: int = 0
var plataformas_finas: Array[AABB] = []   # para a jogadora saber quando atravessar

var _mapa: PackedStringArray
var _sorteio := RandomNumberGenerator.new()
var _rotulo_contagem: Label
var _aviso: Label
var _camada_textos: CanvasLayer
var _terminou: bool = false
var _chaves_total: int = 0
var _distancia_camera: float = 0.0
var _alvo_camera := Vector2.ZERO
var _nuvens_material: StandardMaterial3D
var _missao: Array[Dictionary] = []   # {dados, feito} (dados_missoes.gd)
var chegou_no_portal: bool = false


# ======== O QUE CADA FASE TROCA (sobrescreva no script da fase) ========

func id_da_fase() -> String:
	return "plataforma"


func nome_da_fase() -> String:
	return "Fase de plataforma"


func mapa() -> PackedStringArray:
	return PackedStringArray(["P......F", "########"])


# ======== MONTAGEM ========

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	_sorteio.seed = 77
	if not Progresso.ativo:
		# abriu esta cena direto (F6 no editor): começa do zero
		Progresso.comecar_do_zero(DadosFases.indice_de(id_da_fase()) + 1)
	Progresso.atalho_chefe = false   # a Trilha não tem chefe
	_mapa = mapa()
	altura = float(_mapa.size())
	largura = float(_mapa[0].length())
	altura_px = int(altura * 32)
	largura_px = int(largura * 32)
	_criar_ambiente()
	_criar_blocos()
	_criar_objetos()
	_criar_paredes()
	_criar_camera()
	_criar_fundo()
	_criar_interface()
	_atualizar_hud()


# ---- conversões mapa <-> mundo ----

func _letra(x: int, y: int) -> String:
	if y < 0:
		return "."
	if y >= _mapa.size() or x < 0 or x >= _mapa[0].length():
		return "#"        # fora do mapa conta como chão (sem bordinha)
	return _mapa[y][x]


func _solido(x: int, y: int) -> bool:
	return _letra(x, y) in ["#", "T"]


# Altura (y do mundo) da BASE da linha 'linha' do mapa.
func _y_base(linha: int) -> float:
	return altura - linha - 1.0


# Ponto no chão de uma célula (embaixo dela) e no meio dela.
func _chao_da_celula(x: int, y: int) -> Vector3:
	return Vector3(x + 0.5, _y_base(y), 0.0)


func _meio_da_celula(x: int, y: int) -> Vector3:
	return Vector3(x + 0.5, _y_base(y) + 0.5, 0.0)


# Converte um ponto 3D para a posição na tela (para textos flutuantes).
func para_tela(onde: Vector3) -> Vector2:
	if camera == null or camera.is_position_behind(onde):
		return Vector2(-1000, -1000)
	return camera.unproject_position(onde)


# ---- céu, luz e névoa ----

func _criar_ambiente() -> void:
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color("8fd0f5")
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color.WHITE
	ambiente.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var mundo := WorldEnvironment.new()
	mundo.environment = ambiente
	add_child(mundo)


# ---- os blocos do chão, tijolos e plataformas (uma malha só = leve) ----

func _material_atlas() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	# Chão e plataformas com textura pintada à mão (Hand-Painted 2D).
	m.albedo_texture = load(PASTA_PINTADA + "trilha_tiles.png")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED         # a "luz" vem das cores
	m.vertex_color_use_as_albedo = true
	return m


func _criar_blocos() -> void:
	var atlas: Texture2D = load(PASTA + "tiles_3d.png")
	var tam := Vector2(atlas.get_width(), atlas.get_height())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corpo := StaticBody3D.new()
	corpo.name = "Chao"
	corpo.collision_layer = CAMADA_MUNDO
	corpo.collision_mask = 0
	add_child(corpo)
	var linhas := _mapa.size()
	for y in linhas + TERRA_EXTRA:
		for x in _mapa[0].length():
			var l := _letra_visual(x, y)
			if l == "#":
				_bloco_chao(st, tam, x, y)
			elif l == "T":
				_bloco_cubo(st, tam, x, y, TIJOLO, TOPO_TIJOLO)
	_criar_plataformas_finas(st, tam)
	var malha := st.commit()
	malha.surface_set_material(0, _material_atlas())
	var mi := MeshInstance3D.new()
	mi.name = "Blocos"
	mi.mesh = malha
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_criar_colisoes(corpo)


# Embaixo do mapa a terra continua um pouco (só para os buracos parecerem fundos).
func _letra_visual(x: int, y: int) -> String:
	if y < _mapa.size():
		return _mapa[y][x]
	return "#" if _mapa[_mapa.size() - 1][x] == "#" else "."


func _solido_visual(x: int, y: int, so_cubos := false) -> bool:
	if x < 0 or x >= _mapa[0].length():
		return true
	if y < 0:
		return false
	if y >= _mapa.size() + TERRA_EXTRA:
		return true
	var l := _letra_visual(x, y)
	return l == "T" if so_cubos else l == "#"


# (encolhe um fiozinho para não "vazar" o tile vizinho do atlas)
func _uv(tam: Vector2, celula: Vector2i, altura_px_usada := 32.0) -> Rect2:
	return Rect2((Vector2(celula) * 32.0 + Vector2(0.02, 0.02)) / tam, (Vector2(32.0, altura_px_usada) - Vector2(0.04, 0.04)) / tam)


# Um retângulo (2 triângulos). Os cantos vão: baixo-esq, baixo-dir, cima-dir, cima-esq
# (vistos de frente para a face). uv = região do atlas.
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv: Rect2, normal: Vector3, luz: Color) -> void:
	var uv_a := Vector2(uv.position.x, uv.end.y)
	var uv_b := Vector2(uv.end.x, uv.end.y)
	var uv_c := Vector2(uv.end.x, uv.position.y)
	var uv_d := uv.position
	# (sentido horário visto de frente = a face que o Godot desenha)
	for par in [[a, uv_a], [c, uv_c], [b, uv_b], [a, uv_a], [d, uv_d], [c, uv_c]]:
		st.set_color(luz)
		st.set_normal(normal)
		st.set_uv(par[1])
		st.add_vertex(par[0])


# Caixa genérica: frente (+z), topo, laterais e baixo (só as faces que aparecem).
# 'faces' = {"topo": uv, "frente": uv, "lado": uv, "baixo": uv} (sem a chave = sem face)
func _caixa(st: SurfaceTool, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, faces: Dictionary) -> void:
	if faces.has("frente"):
		_quad(st, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1),
			faces["frente"], Vector3.BACK, LUZ_FRENTE)
	# topo, laterais e baixo: em fatias de 1 m de fundo, para o desenho repetir
	var fatias := maxi(1, int(round(z1 - z0)))
	var passo := (z1 - z0) / fatias
	for i in fatias:
		var za := z1 - i * passo
		var zb := za - passo
		if faces.has("topo"):
			_quad(st, Vector3(x0, y1, za), Vector3(x1, y1, za), Vector3(x1, y1, zb), Vector3(x0, y1, zb),
				faces["topo"], Vector3.UP, LUZ_TOPO)
		if faces.has("baixo"):
			_quad(st, Vector3(x0, y0, zb), Vector3(x1, y0, zb), Vector3(x1, y0, za), Vector3(x0, y0, za),
				faces["baixo"], Vector3.DOWN, LUZ_BAIXO)
		if faces.has("esquerda"):
			_quad(st, Vector3(x0, y0, zb), Vector3(x0, y0, za), Vector3(x0, y1, za), Vector3(x0, y1, zb),
				faces["esquerda"], Vector3.LEFT, LUZ_ESQUERDA)
		if faces.has("direita"):
			_quad(st, Vector3(x1, y0, za), Vector3(x1, y0, zb), Vector3(x1, y1, zb), Vector3(x1, y1, za),
				faces["direita"], Vector3.RIGHT, LUZ_DIREITA)


func _bloco_chao(st: SurfaceTool, tam: Vector2, x: int, y: int) -> void:
	var esq := not _solido_visual(x - 1, y)
	var dir := not _solido_visual(x + 1, y)
	var em_cima := _solido_visual(x, y - 1)
	var i := 4 if (esq and dir) else 0 if esq else 3 if dir else 1 + (x * 7 + y * 3) % 2
	var frente: Vector2i = TERRA[i] if em_cima else GRAMA[i]
	var lado: Vector2i = TERRA[1] if em_cima else GRAMA[1]
	var faces := {"frente": _uv(tam, frente)}
	if not em_cima:
		faces["topo"] = _uv(tam, TOPO_GRAMA[(x * 3 + y) % 2])
	if esq:
		faces["esquerda"] = _uv(tam, lado)
	if dir:
		faces["direita"] = _uv(tam, lado)
	var yb := _y_base(y)
	_caixa(st, x, x + 1.0, yb, yb + 1.0, -PROF_CHAO / 2.0, PROF_CHAO / 2.0, faces)


func _bloco_cubo(st: SurfaceTool, tam: Vector2, x: int, y: int, frente: Vector2i, topo: Vector2i) -> void:
	var faces := {"frente": _uv(tam, frente)}
	if not (_solido_visual(x, y - 1, true) or _letra_visual(x, y - 1) == "B"):
		faces["topo"] = _uv(tam, topo)
	if not _solido_visual(x, y + 1, true):
		faces["baixo"] = _uv(tam, TERRA_PURA)
	if not (_solido_visual(x - 1, y, true) or _letra_visual(x - 1, y) == "B"):
		faces["esquerda"] = _uv(tam, frente)
	if not (_solido_visual(x + 1, y, true) or _letra_visual(x + 1, y) == "B"):
		faces["direita"] = _uv(tam, frente)
	var yb := _y_base(y)
	_caixa(st, x, x + 1.0, yb, yb + 1.0, -PROF_BLOCO / 2.0, PROF_BLOCO / 2.0, faces)


# Plataformas "=": cada sequência vira uma ponte fina (visual + colisão "de cima").
func _criar_plataformas_finas(st: SurfaceTool, tam: Vector2) -> void:
	var corpo := StaticBody3D.new()
	corpo.name = "PlataformasFinas"
	corpo.collision_layer = CAMADA_PLATAFORMA_FINA
	corpo.collision_mask = 0
	add_child(corpo)
	for y in _mapa.size():
		var x := 0
		while x < _mapa[0].length():
			if _mapa[y][x] != "=":
				x += 1
				continue
			var inicio := x
			while x < _mapa[0].length() and _mapa[y][x] == "=":
				x += 1
			var topo := _y_base(y) + 1.0 - PX          # 1 px abaixo do topo da célula (igual ao 2D)
			var base := topo - ESPESSURA_PLATAFORMA
			var z := PROF_PLATAFORMA / 2.0
			for cx in range(inicio, x):
				var e := cx == inicio
				var d := cx == x - 1
				var uv_frente := _uv(tam, PLATAFORMA[1 if e == d else 0 if e else 2], 14.0)
				var faces := {"frente": uv_frente, "topo": _uv(tam, TOPO_PLATAFORMA), "baixo": _uv(tam, TOPO_PLATAFORMA)}
				if e:
					faces["esquerda"] = Rect2(uv_frente.position, Vector2(uv_frente.size.x * 0.25, uv_frente.size.y))
				if d:
					faces["direita"] = Rect2(uv_frente.position + Vector2(uv_frente.size.x * 0.75, 0), Vector2(uv_frente.size.x * 0.25, uv_frente.size.y))
				_caixa(st, cx, cx + 1.0, base, topo, -z, z, faces)
			# colisão: a caixa inteira da ponte
			var caixa := AABB(Vector3(inicio, base, -z), Vector3(x - inicio, ESPESSURA_PLATAFORMA, z * 2.0))
			plataformas_finas.append(caixa)
			_forma_caixa(corpo, caixa)


# Colisão do chão/tijolos: junta blocos vizinhos da mesma linha numa caixa só.
func _criar_colisoes(corpo: StaticBody3D) -> void:
	for y in _mapa.size():
		var x := 0
		while x < _mapa[0].length():
			if not _solido(x, y):
				x += 1
				continue
			var inicio := x
			while x < _mapa[0].length() and _solido(x, y):
				x += 1
			var yb := _y_base(y)
			var embaixo := 0.0
			if y == _mapa.size() - 1:
				embaixo = 2.0     # a última linha é mais grossa (ninguém atravessa)
			_forma_caixa(corpo, AABB(Vector3(inicio, yb - embaixo, -PROF_CHAO / 2.0), Vector3(x - inicio, 1.0 + embaixo, PROF_CHAO)))


func _forma_caixa(corpo: StaticBody3D, caixa: AABB) -> void:
	var forma := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = caixa.size
	forma.shape = b
	forma.position = caixa.get_center()
	corpo.add_child(forma)


# ---- objetos do mapa (jogadora, inimigos, gemas, decoração) ----

func _criar_objetos() -> void:
	var decoracao := Node3D.new()
	decoracao.name = "Decoracao"
	add_child(decoracao)
	for y in _mapa.size():
		for x in _mapa[y].length():
			var l := _mapa[y][x]
			var chao := _chao_da_celula(x, y)
			var meio := _meio_da_celula(x, y)
			match l:
				"P":
					_criar_jogadora(chao)
				"B":
					var b := StaticBody3D.new()
					b.set_script(load("res://scripts/plataforma/bloco_codigo.gd"))
					b.position = meio
					b.fase = self
					add_child(b)
				"G", "K":
					var c := Area3D.new()
					c.set_script(load("res://scripts/plataforma/coletavel.gd"))
					c.tipo = "chave" if l == "K" else "gema"
					c.position = meio
					c.fase = self
					add_child(c)
					if l == "K":
						_chaves_total += 1
				"J":
					var j := CharacterBody3D.new()
					j.set_script(load("res://scripts/plataforma/joaninha.gd"))
					j.position = chao
					j.fase = self
					add_child(j)
				"C", "F":
					var m := Area3D.new()
					m.set_script(load("res://scripts/plataforma/marco.gd"))
					m.tipo = "portal" if l == "F" else "checkpoint"
					m.position = chao
					m.fase = self
					add_child(m)
				"a":
					_enfeite(decoracao, ["arbusto", "arbusto_flores"], chao, _fundo())
				"f":
					_enfeite(decoracao, ["flores_1", "flores_2"], chao, _fundo())
				"t":
					_enfeite(decoracao, ["tufo"], chao, _frente())
				"o":
					_enfeite(decoracao, ["pedra"], chao, _fundo())
				"r":
					_enfeite(decoracao, ["arvore_verde", "arvore_rosa", "arvore_outono"], chao, -1.15)
				"p":
					_enfeite(decoracao, ["pinheiro"], chao, -1.15)
				"c":
					_enfeite(decoracao, ["../cenario/cogumelos_azuis", "../cenario/cogumelos_roxos"], chao, _fundo())
				"s":
					_enfeite(decoracao, ["placa_lago"], chao, -0.7)
			# Enche o chão sozinho: tufos, flores e arbustos em cima da grama
			# (agora espalhados também na profundidade da trilha).
			if l == "#" and not _solido(x, y - 1) and _letra(x, y - 1) == ".":
				var sorteio := _sorteio.randf()
				var em_cima := Vector3(x + _sorteio.randf_range(0.12, 0.88), _y_base(y) + 1.0, 0.0)
				if sorteio < 0.25:
					_enfeite(decoracao, ["tufo"], em_cima, _frente())
				elif sorteio < 0.42:
					_enfeite(decoracao, ["flores_1", "flores_2"], em_cima, _fundo())
				elif sorteio < 0.47:
					_enfeite(decoracao, ["arbusto", "arbusto_flores"], em_cima, _fundo())
				if _sorteio.randf() < 0.3:      # tufinho extra lá atrás
					_enfeite(decoracao, ["tufo"], em_cima + Vector3(_sorteio.randf_range(-0.3, 0.3), 0, 0), -1.3)
	if jogadora == null:
		_criar_jogadora(Vector3(2, altura, 0))


func _fundo() -> float:
	return _sorteio.randf_range(-1.35, -0.55)


func _frente() -> float:
	return _sorteio.randf_range(0.55, 1.35)


# Sprite 2D em pé no mundo 3D (os pés no ponto 'pe'), na profundidade z.
# Enfeites pixel art que ganham versão pintada (Hand-Painted 2D) e a altura
# dela em metros.
const ENFEITES_PINTADOS := {
	"arvore_verde": ["prop_arvore_vila", 4.6],
	"arvore_rosa": ["prop_arvore_lacos", 4.4],
	"arvore_outono": ["prop_arvore_vila", 4.2],
	"pinheiro": ["prop_pinheiro_noite", 4.0],
}


func _enfeite(pai: Node3D, nomes: Array, pe: Vector3, z: float) -> void:
	var nome: String = nomes[_sorteio.randi() % nomes.size()]
	var s: Sprite3D
	if ENFEITES_PINTADOS.has(nome):
		var info: Array = ENFEITES_PINTADOS[nome]
		var tex: Texture2D = load(PASTA_PINTADA + info[0] + ".png")
		s = criar_sprite(tex)
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.pixel_size = float(info[1]) / float(tex.get_height())
		s.position = Vector3(pe.x, pe.y + float(info[1]) / 2.0 - 0.05, z)
	else:
		s = criar_sprite(load(PASTA + nome + ".png"))
		s.position = Vector3(pe.x, pe.y + (s.texture.get_height() / 2.0 - 1.0) * PX, z)
	s.flip_h = _sorteio.randf() < 0.5 and not nomes[0].begins_with("placa")   # placa com texto não espelha
	pai.add_child(s)


# Sprite3D com o jeito pixel art (usado por todos os objetos da fase).
static func criar_sprite(textura: Texture2D, quadros := 1) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = textura
	s.hframes = quadros
	s.pixel_size = PX                                  # 32 px da arte = 1 metro
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD       # fundo transparente não tampa nada
	s.shaded = false
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return s


func _criar_jogadora(pe: Vector3) -> void:
	jogadora = CharacterBody3D.new()
	jogadora.set_script(load("res://scripts/plataforma/jogadora_plataforma.gd"))
	jogadora.name = "Jogadora"
	jogadora.position = pe
	jogadora.fase = self
	add_child(jogadora)
	ponto_de_volta = pe


# Paredes invisíveis nas pontas do mapa.
func _criar_paredes() -> void:
	var corpo := StaticBody3D.new()
	corpo.name = "Paredes"
	corpo.collision_layer = CAMADA_MUNDO
	add_child(corpo)
	for x in [-1.0, largura]:
		_forma_caixa(corpo, AABB(Vector3(x, -10.0, -PROF_CHAO), Vector3(1.0, altura * 3.0 + 10.0, PROF_CHAO * 2.0)))


# ---- câmera ----
# PERSPECTIVA (e não ortogonal): só com perspectiva o que está LONGE anda
# mais devagar de verdade, então montanhas, colinas e árvores do fundo
# fazem parallax "de graça", pela profundidade. A lente é fechada (35°) e a
# câmera fica longe (~18 m), então os blocos quase não deformam e o pulo
# continua fácil de medir, igual num plataforma clássico. Ela também olha
# um pouquinho de cima (9°) para mostrar o topo dos blocos.
func _criar_camera() -> void:
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = FOV
	camera.near = 0.5
	camera.far = 600.0
	_distancia_camera = (ALTURA_VISIVEL / 2.0) / tan(deg_to_rad(FOV / 2.0))
	camera.rotation_degrees = Vector3(-INCLINACAO, 0, 0)
	add_child(camera)
	camera.make_current()
	_alvo_camera = Vector2(jogadora.position.x, jogadora.position.y + 1.5)
	_alvo_camera = _limitar(_alvo_camera)
	_posicionar_camera(_alvo_camera)


func _meia_tela() -> Vector2:
	var tela := get_viewport().get_visible_rect().size
	var aspecto := tela.x / maxf(tela.y, 1.0)
	return Vector2(ALTURA_VISIVEL / 2.0 * aspecto, ALTURA_VISIVEL / 2.0)


# A câmera não mostra além das pontas do mapa (igual aos limites do 2D).
func _limitar(alvo: Vector2) -> Vector2:
	var meia := _meia_tela()
	alvo.x = clampf(alvo.x, meia.x, maxf(meia.x, largura - meia.x))
	alvo.y = clampf(alvo.y, meia.y - 0.5, maxf(meia.y, altura - meia.y + 0.5))
	return alvo


# 'alvo' = o ponto do plano da jogadora (z = 0) que fica no meio da tela.
func _posicionar_camera(alvo: Vector2) -> void:
	var inclinacao := deg_to_rad(INCLINACAO)
	camera.position = Vector3(alvo.x, alvo.y + _distancia_camera * sin(inclinacao), _distancia_camera * cos(inclinacao))


func _mover_camera(delta: float) -> void:
	var meia := _meia_tela()
	var p := jogadora.global_position + Vector3(0, 1.5, 0)
	var alvo := _alvo_camera
	alvo.x = lerpf(alvo.x, p.x, minf(1.0, 7.0 * delta))
	# "zona morta" na vertical: só sobe/desce quando ela sai da faixa do meio
	var cima := meia.y * 0.35
	var baixo := meia.y * 0.1
	var y_desejado := alvo.y
	if p.y > alvo.y + cima:
		y_desejado = p.y - cima
	elif p.y < alvo.y - baixo:
		y_desejado = p.y + baixo
	alvo.y = lerpf(alvo.y, y_desejado, minf(1.0, 7.0 * delta))
	_alvo_camera = _limitar(alvo)
	_posicionar_camera(_alvo_camera)


# ---- fundo com profundidade de verdade ----
# Cada camada do 2D antigo agora é um painel BEM longe da trilha. Quanto
# mais longe, mais devagar ela anda na tela (perspectiva). A distância é
# escolhida para dar o mesmo "scroll" do parallax 2D: distância = d / s.
func _criar_fundo() -> void:
	var chao_px := altura_px - 3 * 32
	# [imagem, scroll do 2D, base (y em px, como no 2D), cor de baixo, anda sozinho (px/s), tom]
	var camadas := [
		["nuvens", 0.08, chao_px - 190, Color(0, 0, 0, 0), -7.0, Color.WHITE],
		["montanhas", 0.15, chao_px - 40, Color("6262a8"), 0.0, Color(0.92, 0.94, 1.0)],
		["colinas", 0.3, chao_px - 16, Color("3fa050"), 0.0, Color(0.9, 0.95, 1.0)],
		["arvores", 0.5, chao_px + 6, Color("173f2c"), 0.0, Color(0.84, 0.9, 1.0)],
	]
	_criar_ceu()
	_criar_props_pintados()
	var d := _distancia_camera
	var y0 := _limitar(Vector2(0, 0)).y            # altura "normal" da câmera
	var cam_y0 := y0 + d * sin(deg_to_rad(INCLINACAO))
	var meia_larg := ALTURA_VISIVEL / 2.0 * 2.4     # cobre até telas bem largas (celular deitado)
	for c in camadas:
		continue   # Hand-Painted 2D: o panorama pintado já traz montanhas, colinas e árvores
		var dist: float = d / c[1]                  # distância da câmera
		var escala: float = dist / d                # quanto maior precisa ser
		var z := d * cos(deg_to_rad(INCLINACAO)) - dist
		var tex: Texture2D = load(PASTA + c[0] + ".png")
		var ps: float = PX * escala                 # tamanho do pixel lá longe
		var y_base_m: float = (altura_px - c[2]) * PX
		# onde a linha do meio da tela "passa" naquela distância
		var centro_y := cam_y0 - dist * tan(deg_to_rad(INCLINACAO))
		var y_base := centro_y + (y_base_m - y0) * escala
		var x0 := meia_larg - meia_larg * escala - 4.0
		var x1 := largura - meia_larg + meia_larg * escala + 4.0
		var larg := x1 - x0
		var alt := tex.get_height() * ps
		var mat := _material_fundo(tex, c[5])
		# (0.996 na vertical: não deixa a linha de cima "vazar" embaixo)
		mat.uv1_scale = Vector3(larg / (tex.get_width() * ps), 0.996, 1)
		mat.uv1_offset = Vector3(0, 0.002, 0)
		_painel(c[0], Vector3(x0, y_base, z), Vector2(larg, alt), mat)
		if c[0] == "nuvens":
			_nuvens_material = mat
			mat.set_meta("px_por_uv", tex.get_width())
		if c[3].a > 0.0:
			var cor := StandardMaterial3D.new()        # pinta embaixo (sem "buraco" de céu)
			cor.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			cor.albedo_color = Color(c[3].r * c[5].r, c[3].g * c[5].g, c[3].b * c[5].b)
			_painel(c[0] + "_base", Vector3(x0, y_base - 40.0 * escala + 2.0 * ps, z - 0.05 * escala), Vector2(larg, 40.0 * escala), cor)


func _material_fundo(tex: Texture2D, tom: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.albedo_color = tom
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.texture_repeat = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	return mat


# Um painel retangular em pé, virado para a câmera (canto de baixo-esquerda em 'canto').
func _painel(nome: String, canto: Vector3, tamanho: Vector2, mat: Material) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = tamanho
	q.material = mat
	var mi := MeshInstance3D.new()
	mi.name = "Fundo_" + nome
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = canto + Vector3(tamanho.x / 2.0, tamanho.y / 2.0, 0)
	add_child(mi)
	return mi


# O fundo pintado fica "grudado" na câmera (como o céu antigo, ele não anda).
func _criar_ceu() -> void:
	var tex: Texture2D = load(PASTA_PINTADA + "trilha_fundo.png")
	var dist := 500.0
	var alt := 2.0 * dist * tan(deg_to_rad(FOV / 2.0)) * 1.02
	var larg := alt * 2.6
	var mat := _material_fundo(tex, Color.WHITE)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	# cobre a tela inteira sem esticar a pintura (corta um pouco em cima/embaixo)
	var aspecto_tex := float(tex.get_width()) / float(tex.get_height())
	var aspecto_painel := larg / alt
	if aspecto_painel > aspecto_tex:
		mat.uv1_scale = Vector3(1, aspecto_tex / aspecto_painel, 1)
		mat.uv1_offset = Vector3(0, (1.0 - mat.uv1_scale.y) * 0.35, 0)
	else:
		mat.uv1_scale = Vector3(aspecto_painel / aspecto_tex, 1, 1)
		mat.uv1_offset = Vector3((1.0 - mat.uv1_scale.x) * 0.5, 0, 0)
	var q := QuadMesh.new()
	q.size = Vector2(larg, alt)
	q.material = mat
	var mi := MeshInstance3D.new()
	mi.name = "Fundo_ceu"
	mi.mesh = q
	mi.position = Vector3(0, 0, -dist)
	camera.add_child(mi)


# Alguns enfeites pintados (árvores, lampiões e juncos) bem ao fundo da trilha,
# logo atrás do cenário, para dar profundidade de conto de fadas.
func _criar_props_pintados() -> void:
	var props := [
		["prop_arvore_vila", 7.0], ["prop_lampiao", 3.2], ["prop_arvore_vila", 6.0],
		["prop_junco", 2.2], ["prop_arvore_vila", 7.5], ["prop_lampiao", 3.2],
	]
	var chao_y := _y_base(_mapa.size() - 3) if _mapa.size() >= 3 else 0.0
	var x := 3.0
	var i := 0
	while x < largura:
		var p: Array = props[i % props.size()]
		var tex: Texture2D = load(PASTA_PINTADA + p[0] + ".png")
		if tex:
			var s := Sprite3D.new()
			s.texture = tex
			s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			s.shaded = false
			s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			var altura_m: float = p[1]
			s.pixel_size = altura_m / float(tex.get_height())
			s.modulate = Color(0.86, 0.88, 0.96)   # um pouco mais claro/azulado = longe
			s.position = Vector3(x, chao_y + altura_m / 2.0 - 0.2, -3.2)
			s.name = "PropPintado_%d" % i
			add_child(s)
		i += 1
		x += 9.0 + float((i * 5) % 4)


# ---- interface (igual à do 2D) ----

func _criar_interface() -> void:
	hud = load("res://cenas/ui/hud.tscn").instantiate()
	add_child(hud)
	hud.atualizar_fase(nome_da_fase())
	# (sem setinhas especiais: as fontes pixel podem não ter esses símbolos)
	var dica := "Setas ou A/D: andar  ·  Espaço, W ou seta para cima: pular  ·  pise nas joaninhas!"
	if DisplayServer.is_touchscreen_available():
		dica = "Botões da esquerda: andar  ·  botão da direita: pular  ·  pise nas joaninhas!"
	hud.rotulo_dica.text = dica
	# textos flutuantes (+XP) ficam numa camada própria, embaixo da HUD
	_camada_textos = CanvasLayer.new()
	_camada_textos.layer = 5
	add_child(_camada_textos)
	# contador de gemas e chaves (canto de cima, à direita)
	# Herda o tema global (Pixel Operator 16, contorno e sombra).
	var camada := CanvasLayer.new()
	camada.layer = 11
	add_child(camada)
	_rotulo_contagem = Label.new()
	_rotulo_contagem.anchor_left = 1.0
	_rotulo_contagem.anchor_right = 1.0
	_rotulo_contagem.offset_left = -360
	_rotulo_contagem.offset_right = -16
	_rotulo_contagem.offset_top = 10
	_rotulo_contagem.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	camada.add_child(_rotulo_contagem)
	# aviso no meio da tela ("Checkpoint!", "Trilha concluída!")
	# TituloGrande = Press Start 2P no tamanho 24 (grade de 8 px).
	_aviso = Label.new()
	_aviso.theme_type_variation = &"TituloGrande"
	_aviso.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_aviso.offset_left = -500
	_aviso.offset_right = 500
	_aviso.offset_top = 150
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.add_theme_color_override("font_color", Color("ffe08a"))
	camada.add_child(_aviso)
	_mostrar_aviso(nome_da_fase() + "\nChegue ao portal  return;", 3.0)
	_criar_botoes_de_toque()
	_montar_missao()


# Botões de toque (só aparecem em celular/tablet).
func _criar_botoes_de_toque() -> void:
	var camada := CanvasLayer.new()
	camada.name = "ControlesDeToque"
	camada.layer = 12
	add_child(camada)
	var botoes := {}
	for acao in [["mover_esquerda", "botao_esquerda"], ["mover_direita", "botao_direita"], ["pular", "botao_pular"]]:
		var b := TouchScreenButton.new()
		b.texture_normal = load(PASTA + acao[1] + ".png")
		b.action = acao[0]
		b.passby_press = acao[0] != "pular"        # dá para arrastar o dedo de um para o outro
		b.visibility_mode = TouchScreenButton.VISIBILITY_TOUCHSCREEN_ONLY
		b.scale = Vector2(2, 2)
		b.modulate = Color(1, 1, 1, 0.8)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		camada.add_child(b)
		botoes[acao[0]] = b
	var posicionar := func() -> void:
		var tela := get_viewport().get_visible_rect().size
		botoes["mover_esquerda"].position = Vector2(30, tela.y - 160)
		botoes["mover_direita"].position = Vector2(190, tela.y - 160)
		botoes["pular"].position = Vector2(tela.x - 170, tela.y - 170)
	posicionar.call()
	get_viewport().size_changed.connect(posicionar)


# ======== DURANTE A FASE ========

func _process(delta: float) -> void:
	if _nuvens_material:       # as nuvens andam devagarinho sozinhas
		_nuvens_material.uv1_offset.x += 7.0 * delta / float(_nuvens_material.get_meta("px_por_uv")) / 2.0
	if _terminou:
		return
	Progresso.tempo += delta
	hud.atualizar_tempo(Progresso.tempo)
	# caiu num buraco?
	if jogadora.global_position.y < -40.0 * PX:
		perder_vida(DANO_DO_BURACO)
		jogadora.reaparecer(ponto_de_volta)


func _physics_process(delta: float) -> void:
	if camera and jogadora:
		_mover_camera(delta)


func _atualizar_hud() -> void:
	hud.atualizar_vida(Progresso.vida, Progresso.vida_maxima)
	hud.atualizar_xp(Progresso.xp, Progresso.xp_necessario, Progresso.nivel)
	hud.atualizar_tempo(Progresso.tempo)
	_rotulo_contagem.text = "Gemas %d   Chaves %d/%d" % [Progresso.gemas, Progresso.chaves, _chaves_total]
	_atualizar_missao()


# ---- MISSÃO da Trilha: chegar ao portal (+ bônus de gemas e chaves) ----

func _montar_missao() -> void:
	_missao.clear()
	for obj in DadosMissoes.da_fase(id_da_fase()):
		var d: Dictionary = obj.duplicate()
		if d["tipo"] == "chaves":
			if _chaves_total <= 0:
				continue
			d["alvo"] = _chaves_total
		_missao.append({"dados": d, "feito": false})
	hud.mostrar_missao(_itens_missao())


func _progresso_missao(d: Dictionary) -> int:
	match str(d["tipo"]):
		"gemas":
			return Progresso.gemas
		"chaves":
			return Progresso.chaves
		"portal":
			return 1 if chegou_no_portal else 0
	return 0


func _itens_missao() -> Array:
	var itens: Array = []
	for m in _missao:
		var d: Dictionary = m["dados"]
		var t := DadosMissoes.texto(d)
		if not m["feito"] and d["tipo"] != "portal":
			t += " (%d/%d)" % [mini(_progresso_missao(d), int(d["alvo"])), int(d["alvo"])]
		itens.append({"texto": t, "feito": m["feito"], "opcional": d.get("opcional", false)})
	return itens


func _atualizar_missao() -> void:
	if _missao.is_empty() or hud == null:
		return
	for m in _missao:
		var d: Dictionary = m["dados"]
		if not m["feito"] and _progresso_missao(d) >= int(d["alvo"]):
			m["feito"] = true
			if d["tipo"] != "portal":
				hud.mostrar_banner("Objetivo cumprido!\n" + DadosMissoes.texto(d), Color("7af07a"), 1.4)
	hud.atualizar_missao(_itens_missao())


func missao_feita(id: String) -> bool:
	for m in _missao:
		if m["dados"]["id"] == id:
			return m["feito"]
	return false


func ganhar_xp(quantidade: int, onde: Vector3) -> void:
	var subiu := Progresso.ganhar_xp(quantidade)
	_texto_flutuante("+%d XP" % quantidade, onde, Color("7af0e0"))
	if subiu > 0:
		_mostrar_aviso("Subiu para o nível %d!" % Progresso.nivel, 1.6)
	_atualizar_hud()


func perder_vida(quantidade: int) -> void:
	Progresso.vida = maxi(Progresso.vida - quantidade, 0)
	if Progresso.vida <= 0:
		# Nesta fase ninguém perde a partida: volta para o checkpoint com meia vida.
		Progresso.vida = Progresso.vida_maxima / 2
		jogadora.reaparecer(ponto_de_volta)
		_mostrar_aviso("Ops! Tente de novo do checkpoint", 2.0)
	_atualizar_hud()


func coletar(tipo: String, onde: Vector3) -> void:
	if tipo == "chave":
		Progresso.chaves += 1
		ganhar_xp(5, onde)
		_mostrar_aviso("Chave de código! %d/%d" % [Progresso.chaves, _chaves_total], 1.4)
	else:
		Progresso.gemas += 1
		ganhar_xp(1, onde)


# Gema que pula de dentro do bloco de código (só enfeite: o XP já contou).
func soltar_gema_animada(onde: Vector3) -> void:
	var s := criar_sprite(load("res://assets/sprites/itens/gema_xp.png"), 4)
	s.position = onde
	add_child(s)
	var t := create_tween()
	t.tween_property(s, "position:y", onde.y + 34.0 * PX, 0.25).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(s, "frame", 3, 0.25)
	t.tween_property(s, "modulate:a", 0.0, 0.2)
	t.tween_callback(s.queue_free)


func salvar_checkpoint(ponto: Vector3) -> void:
	ponto_de_volta = ponto
	_mostrar_aviso("Checkpoint!", 1.2)


# Encostou no portal: comemora e volta para a arena 3D.
func terminar() -> void:
	if _terminou:
		return
	_terminou = true
	jogadora.travada = true
	chegou_no_portal = true
	_atualizar_missao()
	_mostrar_aviso("Trilha concluída!\nGemas: %d   Chaves: %d/%d" % [Progresso.gemas, Progresso.chaves, _chaves_total], 3.0)
	await get_tree().create_timer(2.2).timeout
	# Mapa da Jornada: mostra a Lex andando da Trilha até o Lago.
	if ProgressoJornada.ir_para_mapa_depois_de(get_tree(), id_da_fase()):
		return
	Progresso.ativo = true
	get_tree().change_scene_to_file("res://cenas/mundo/principal.tscn")


func _mostrar_aviso(texto: String, segundos: float) -> void:
	_aviso.text = texto
	_aviso.modulate.a = 1.0
	var t := _aviso.create_tween()
	t.tween_interval(segundos)
	t.tween_property(_aviso, "modulate:a", 0.0, 0.4)


func _texto_flutuante(texto: String, onde: Vector3, cor: Color) -> void:
	var r := Label.new()
	r.text = texto
	# 32 = Pixel Operator 2x (no 2D a câmera dava zoom 2 nos textos)
	r.add_theme_font_size_override("font_size", 32)
	r.add_theme_color_override("font_color", cor)
	r.position = para_tela(onde) - Vector2(48, 24)
	_camada_textos.add_child(r)
	var t := r.create_tween().set_parallel()
	t.tween_property(r, "position:y", r.position.y - 44.0, 0.7)
	t.tween_property(r, "modulate:a", 0.0, 0.7).set_delay(0.3)
	t.chain().tween_callback(r.queue_free)
