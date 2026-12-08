extends StaticBody3D
# ---------------------------------------------------------------------------
# BLOCO DE CÓDIGO { }: bata nele por BAIXO (pulando) e ele solta XP.
# Depois de usado vira um bloco cinza com ";" (fim da instrução!).
# É um CUBO 3D de 1 m com o desenho do bloco em todas as faces.
# A posição do nó é o CENTRO do bloco.
# ---------------------------------------------------------------------------

@export var xp_do_bloco: int = 3

var fase: Node
var _usado: bool = false
var _visual: MeshInstance3D
var _material: StandardMaterial3D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_material = StandardMaterial3D.new()
	_material.albedo_texture = load("res://assets/sprites/plataforma/bloco_codigo.png")
	_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.vertex_color_use_as_albedo = true
	_material.uv1_scale = Vector3(0.5, 1, 1)         # a imagem tem 2 quadros lado a lado
	_visual = MeshInstance3D.new()
	_visual.mesh = _cubo()
	_visual.material_override = _material
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(1, 1, 1)
	forma.shape = caixa
	add_child(forma)


# Cubo com o desenho inteiro em cada face (o BoxMesh do Godot divide a
# textura em 6 pedaços, por isso a gente monta na mão). Faces com "luz"
# pintada igual aos blocos do chão.
func _cubo() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := 0.5
	# [normal, 4 cantos (baixo-esq, baixo-dir, cima-dir, cima-esq), luz]
	var faces := [
		[Vector3.BACK, [Vector3(-h, -h, h), Vector3(h, -h, h), Vector3(h, h, h), Vector3(-h, h, h)], Color(1, 1, 1)],
		[Vector3.UP, [Vector3(-h, h, h), Vector3(h, h, h), Vector3(h, h, -h), Vector3(-h, h, -h)], Color(1.08, 1.08, 1.0)],
		[Vector3.DOWN, [Vector3(-h, -h, -h), Vector3(h, -h, -h), Vector3(h, -h, h), Vector3(-h, -h, h)], Color(0.5, 0.5, 0.62)],
		[Vector3.LEFT, [Vector3(-h, -h, -h), Vector3(-h, -h, h), Vector3(-h, h, h), Vector3(-h, h, -h)], Color(0.82, 0.82, 0.9)],
		[Vector3.RIGHT, [Vector3(h, -h, h), Vector3(h, -h, -h), Vector3(h, h, -h), Vector3(h, h, h)], Color(0.66, 0.66, 0.78)],
	]
	var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for f in faces:
		for i in [0, 2, 1, 0, 3, 2]:     # sentido horário = face da frente no Godot
			st.set_color(f[2])
			st.set_normal(f[0])
			st.set_uv(uvs[i])
			st.add_vertex(f[1][i])
	return st.commit()


# Chamada pela jogadora quando bate a cabeça aqui.
func bater() -> void:
	if _usado:
		return
	_usado = true
	_material.uv1_offset = Vector3(0.5, 0, 0)        # quadro 2: bloco usado ";"
	# "pulinho" do bloco
	var t := create_tween()
	t.tween_property(_visual, "position:y", 0.25, 0.07)
	t.tween_property(_visual, "position:y", 0.0, 0.1)
	if fase:
		fase.ganhar_xp(xp_do_bloco, global_position + Vector3(0, 0.75, 0))
		fase.soltar_gema_animada(global_position + Vector3(0, 0.62, 0.6))
