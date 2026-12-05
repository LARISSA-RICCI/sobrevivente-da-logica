extends Area3D
# ---------------------------------------------------------------------------
# MARCOS da fase de plataforma:
#   "checkpoint" -> bandeirinha: se cair num buraco, você volta para cá.
#   "portal"     -> fim da fase ("return;"): volta para a arena 3D.
# A posição do nó fica no chão (embaixo do desenho).
# ---------------------------------------------------------------------------

const PX := 1.0 / 32.0

@export var tipo: String = "checkpoint"

var fase: Node
var _sprite: Sprite3D
var _ativo: bool = false
var _relogio: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	if tipo == "portal":
		_sprite = FasePlataforma.criar_sprite(load("res://assets/sprites/plataforma/portal.png"), 1)
		_sprite.position = Vector3(0, 60.0 * PX, -0.1)
		caixa.size = Vector3(40.0 * PX, 90.0 * PX, 1.0)
		forma.position = Vector3(0, 45.0 * PX, 0)
	else:
		_sprite = FasePlataforma.criar_sprite(load("res://assets/sprites/plataforma/checkpoint.png"), 2)
		_sprite.position = Vector3(12.0 * PX, 36.0 * PX, -0.1)
		caixa.size = Vector3(24.0 * PX, 72.0 * PX, 1.0)
		forma.position = Vector3(0, 36.0 * PX, 0)
	forma.shape = caixa
	add_child(_sprite)
	add_child(forma)
	body_entered.connect(_ao_encostar)


func _process(delta: float) -> void:
	_relogio += delta
	if tipo == "portal":
		# o redemoinho "pulsa" de leve
		_sprite.modulate = Color(1, 1, 1).lerp(Color(0.8, 1.0, 1.0), 0.5 + 0.5 * sin(_relogio * 4.0))


func _ao_encostar(corpo: Node3D) -> void:
	if _ativo or not corpo.is_in_group("jogadora_plataforma") or fase == null:
		return
	_ativo = true
	if tipo == "portal":
		fase.terminar()
	else:
		_sprite.frame = 1
		var t := create_tween()
		t.tween_property(_sprite, "scale", Vector3(1.2, 1.2, 1.2), 0.08)
		t.tween_property(_sprite, "scale", Vector3.ONE, 0.12)
		fase.salvar_checkpoint(global_position + Vector3(0, 2.0 * PX, 0))
