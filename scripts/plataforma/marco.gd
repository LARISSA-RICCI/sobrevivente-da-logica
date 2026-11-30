extends Area2D
# ---------------------------------------------------------------------------
# MARCOS da fase de plataforma:
#   "checkpoint" -> bandeirinha: se cair num buraco, você volta para cá.
#   "portal"     -> fim da fase ("return;"): volta para a arena 3D.
# A posição do nó fica no chão (embaixo do desenho).
# ---------------------------------------------------------------------------

@export var tipo: String = "checkpoint"

var fase: Node
var _sprite: Sprite2D
var _ativo: bool = false
var _relogio: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_sprite = Sprite2D.new()
	var forma := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	if tipo == "portal":
		_sprite.texture = load("res://assets/sprites/plataforma/portal.png")
		_sprite.offset = Vector2(0, -60)
		r.size = Vector2(40, 90)
		forma.position = Vector2(0, -45)
	else:
		_sprite.texture = load("res://assets/sprites/plataforma/checkpoint.png")
		_sprite.hframes = 2
		_sprite.offset = Vector2(12, -36)
		r.size = Vector2(24, 72)
		forma.position = Vector2(0, -36)
	forma.shape = r
	add_child(_sprite)
	add_child(forma)
	body_entered.connect(_ao_encostar)


func _process(delta: float) -> void:
	_relogio += delta
	if tipo == "portal":
		# o redemoinho "pulsa" de leve
		_sprite.modulate = Color(1, 1, 1).lerp(Color(0.8, 1.0, 1.0), 0.5 + 0.5 * sin(_relogio * 4.0))


func _ao_encostar(corpo: Node2D) -> void:
	if _ativo or not corpo.is_in_group("jogadora_2d") or fase == null:
		return
	_ativo = true
	if tipo == "portal":
		fase.terminar()
	else:
		_sprite.frame = 1
		var t := create_tween()
		t.tween_property(_sprite, "scale", Vector2(1.2, 1.2), 0.08)
		t.tween_property(_sprite, "scale", Vector2.ONE, 0.12)
		fase.salvar_checkpoint(global_position + Vector2(0, -2))
