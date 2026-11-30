extends Area3D
# ---------------------------------------------------------------------------
# COLETÁVEL da fase de plataforma: "gema" (1 XP) ou "chave" de código (5 XP).
# Fica flutuando de leve; quando a jogadora encosta, some e conta ponto.
# ---------------------------------------------------------------------------

const PX := 1.0 / 32.0

@export var tipo: String = "gema"

var fase: Node
var _sprite: Sprite3D
var _relogio: float = 0.0
var _pego: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	if tipo == "chave":
		_sprite = FasePlataforma.criar_sprite(load("res://assets/sprites/plataforma/chave.png"), 2)
	else:
		_sprite = FasePlataforma.criar_sprite(load("res://assets/sprites/itens/gema_xp.png"), 4)
	add_child(_sprite)
	var forma := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = 12.0 * PX
	forma.shape = esfera
	add_child(forma)
	body_entered.connect(_ao_pegar)
	_relogio = position.x * 1.6       # cada uma balança num tempo diferente


func _process(delta: float) -> void:
	_relogio += delta
	_sprite.position.y = sin(_relogio * 3.0) * 2.0 * PX
	_sprite.frame = int(_relogio * (8.0 if tipo == "gema" else 2.0)) % _sprite.hframes


func _ao_pegar(corpo: Node3D) -> void:
	if _pego or not corpo.is_in_group("jogadora_plataforma"):
		return
	_pego = true
	if fase:
		fase.coletar(tipo, global_position)
	var t := create_tween().set_parallel()
	t.tween_property(self, "position:y", position.y + 20.0 * PX, 0.25)
	t.tween_property(_sprite, "modulate:a", 0.0, 0.25)
	t.chain().tween_callback(queue_free)
