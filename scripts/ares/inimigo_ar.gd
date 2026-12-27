class_name InimigoAr
extends CharacterBody3D
# ---------------------------------------------------------------------------
# INIMIGO AR: a CLASSE-MOLDE dos inimigos da Fase dos Ares (POO).
#
# Em Programação Orientada a Objetos, uma CLASSE é um molde: ela diz quais
# dados (atributos) e ações (métodos) todo objeto criado a partir dela tem.
#
#   class_name Inimigo      <- o nome do molde
#   var nome: String        <- atributos
#   var tipo: String
#   var vida: int
#   func atacar(): pass     <- métodos
#   func receber_dano(dano): ...
#
# A Brisa, a Rajada e o Tornadinho HERDAM deste molde ("extends InimigoAr"):
# ganham nome, tipo, vida e receber_dano() prontos, e cada um troca só o
# atacar() pelo seu jeito (isso é POLIMORFISMO).
#
# ENCAPSULAMENTO: a vida é protegida. Ninguém deve mudar "vida" direto;
# o dano só entra pelo método receber_dano(), que recusa dano <= 0.
# ---------------------------------------------------------------------------

signal morreu(inimigo: Node)

var nome: String = "Inimigo"
var tipo: String = "Ar"
var vida: int = 3
var vida_maxima: int = 3

var jogador: Node3D
var fase: Node            # a cena da Fase dos Ares (para criar tiros, avisos...)
var morrendo: bool = false
var conta_para_missao: bool = true
var _empurrao: Vector3 = Vector3.ZERO
var _ultimo_golpe_de_perto: int = -10   # quadro do último chute/pisão
var modelo: Node3D
var rotulo_classe: Label3D

const CENA_GEMA := preload("res://cenas/mundo/gema_xp.tscn")


func _ready() -> void:
	add_to_group("inimigos")
	add_to_group("inimigos_do_ar")
	jogador = get_tree().get_first_node_in_group("jogador")
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 0
	_montar_visual()
	_criar_rotulo()


# Cada filha monta o próprio corpo 3D.
func _montar_visual() -> void:
	modelo = Node3D.new()
	add_child(modelo)


# Etiqueta flutuante "Brisa : Inimigo" (mostra Classe e Herança).
func _criar_rotulo() -> void:
	rotulo_classe = Label3D.new()
	rotulo_classe.text = "%s : Inimigo" % nome
	rotulo_classe.font = load("res://assets/fontes/PixelOperator.ttf")
	rotulo_classe.font_size = 40
	rotulo_classe.pixel_size = 0.012
	rotulo_classe.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo_classe.modulate = Color(1, 1, 1, 0.92)
	rotulo_classe.outline_size = 10
	rotulo_classe.outline_modulate = Color(0.12, 0.06, 0.2, 0.9)
	rotulo_classe.no_depth_test = true
	rotulo_classe.position = Vector3(0, altura_do_rotulo(), 0)
	add_child(rotulo_classe)


func altura_do_rotulo() -> float:
	return 2.2


# MÉTODO do molde: cada filha sobrescreve com o seu ataque (polimorfismo).
func atacar() -> void:
	pass


# MÉTODO do molde com ENCAPSULAMENTO: protege a vida.
#   - dano <= 0 é inválido e é recusado;
#   - senão, a vida diminui; em 0, o inimigo morre.
func receber_dano(dano: int) -> void:
	if morrendo:
		return
	if dano <= 0:
		recusar_dano()
		return
	vida -= dano
	_piscar()
	if vida <= 0:
		morrer()


func recusar_dano() -> void:
	texto_flutuante("VALOR INVÁLIDO! (dano <= 0)", Color("ff4a5a"))


# O chute e o pisão chamam empurrar() logo antes de receber_dano().
# Assim dá para saber se o golpe veio de perto (chute/pisão) ou do tiro.
func empurrar(impulso: Vector3) -> void:
	impulso.y = 0.0
	_empurrao = impulso * 0.35
	_ultimo_golpe_de_perto = Engine.get_process_frames()


func golpe_de_perto() -> bool:
	return Engine.get_process_frames() - _ultimo_golpe_de_perto <= 1


func esta_afogando() -> bool:
	return false


func morrer() -> void:
	if morrendo:
		return
	morrendo = true
	collision_layer = 0
	if conta_para_missao and is_inside_tree():
		get_tree().call_group("contadores_de_abates", "ao_abate", self)
	if is_inside_tree() and get_parent():
		var gema := CENA_GEMA.instantiate()
		gema.position = global_position + Vector3(0, 0.3, 0)
		get_parent().call_deferred("add_child", gema)
	morreu.emit(self)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(modelo, "scale", Vector3(1.4, 0.1, 1.4), 0.25)
	tw.tween_property(self, "position:y", position.y + 0.6, 0.25)
	tw.chain().tween_callback(queue_free)


func _piscar() -> void:
	if modelo == null:
		return
	modelo.scale = Vector3(1.25, 0.8, 1.25)
	create_tween().tween_property(modelo, "scale", Vector3.ONE, 0.15)


# ---------- ajudas ----------

func distancia_ate_jogador() -> float:
	if not is_instance_valid(jogador):
		return 9999.0
	var d := jogador.global_position - global_position
	d.y = 0.0
	return d.length()


func direcao_para_jogador() -> Vector3:
	if not is_instance_valid(jogador):
		return Vector3.FORWARD
	var d := jogador.global_position - global_position
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3.FORWARD


func aplicar_empurrao(delta: float) -> void:
	if _empurrao.length() > 0.01:
		global_position += _empurrao * delta
		_empurrao = _empurrao.move_toward(Vector3.ZERO, 20.0 * delta)


func texto_flutuante(texto: String, cor: Color, altura := 1.8) -> void:
	if fase and fase.has_method("texto_flutuante"):
		fase.texto_flutuante(texto, global_position + Vector3(0, altura, 0), cor)


# Materiais e peças low-poly.
static func material(cor: Color, brilho := Color(0, 0, 0), energia := 0.0, alfa := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor.r, cor.g, cor.b, alfa)
	m.roughness = 0.8
	if energia > 0.0:
		m.emission_enabled = true
		m.emission = brilho
		m.emission_energy_multiplier = energia
	if alfa < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func peca(pai: Node, malha: Mesh, mat: Material, pos: Vector3, escala := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	mi.scale = escala
	mi.rotation = rot
	pai.add_child(mi)
	return mi


static func esfera(r: float, seg := 10, aneis := 6) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	s.rings = aneis
	return s


func colisor(raio: float, altura_centro: float) -> void:
	var c := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = raio
	c.shape = s
	c.position = Vector3(0, altura_centro, 0)
	add_child(c)
