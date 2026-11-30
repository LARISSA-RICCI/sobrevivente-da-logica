extends StaticBody2D
# ---------------------------------------------------------------------------
# BLOCO DE CÓDIGO { }: bata nele por BAIXO (pulando) e ele solta XP.
# Depois de usado vira um bloco cinza com ";" (fim da instrução!).
# A posição do nó é o CENTRO do bloco (32x32).
# ---------------------------------------------------------------------------

@export var xp_do_bloco: int = 3

var fase: Node
var _usado: bool = false
var _sprite: Sprite2D


func _ready() -> void:
	collision_layer = 1
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/sprites/plataforma/bloco_codigo.png")
	_sprite.hframes = 2
	add_child(_sprite)
	var forma := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(32, 32)
	forma.shape = r
	add_child(forma)


# Chamada pela jogadora quando bate a cabeça aqui.
func bater() -> void:
	if _usado:
		return
	_usado = true
	_sprite.frame = 1
	# "pulinho" do bloco
	var t := create_tween()
	t.tween_property(_sprite, "position:y", -8.0, 0.07)
	t.tween_property(_sprite, "position:y", 0.0, 0.1)
	if fase:
		fase.ganhar_xp(xp_do_bloco, global_position + Vector2(0, -24))
		fase.soltar_gema_animada(global_position + Vector2(0, -20))
