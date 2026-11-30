extends Area2D
# ---------------------------------------------------------------------------
# COLETÁVEL da fase de plataforma: "gema" (1 XP) ou "chave" de código (5 XP).
# Fica flutuando de leve; quando a jogadora encosta, some e conta ponto.
# ---------------------------------------------------------------------------

@export var tipo: String = "gema"

var fase: Node
var _sprite: Sprite2D
var _relogio: float = 0.0
var _pego: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_sprite = Sprite2D.new()
	if tipo == "chave":
		_sprite.texture = load("res://assets/sprites/plataforma/chave.png")
		_sprite.hframes = 2
	else:
		_sprite.texture = load("res://assets/sprites/itens/gema_xp.png")
		_sprite.hframes = 4
	add_child(_sprite)
	var forma := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 12.0
	forma.shape = c
	add_child(forma)
	body_entered.connect(_ao_pegar)
	_relogio = position.x * 0.05       # cada uma balança num tempo diferente


func _process(delta: float) -> void:
	_relogio += delta
	_sprite.position.y = sin(_relogio * 3.0) * 2.0
	_sprite.frame = int(_relogio * (8.0 if tipo == "gema" else 2.0)) % _sprite.hframes


func _ao_pegar(corpo: Node2D) -> void:
	if _pego or not corpo.is_in_group("jogadora_2d"):
		return
	_pego = true
	if fase:
		fase.coletar(tipo, global_position)
	var t := create_tween().set_parallel()
	t.tween_property(self, "position:y", position.y - 20.0, 0.25)
	t.tween_property(self, "modulate:a", 0.0, 0.25)
	t.chain().tween_callback(queue_free)
