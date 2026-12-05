extends Node3D
# ---------------------------------------------------------------------------
# Campo de estrelas 3D em 3 camadas. Cada estrela é uma instância de um
# MultiMesh (leve na Web e no celular). Elas andam na profundidade com
# velocidades diferentes: o parallax sai da perspectiva e do movimento.
# ---------------------------------------------------------------------------

var _lotes: Array = []   # {mm: MultiMesh, vel: float, z_min: float, z_max: float}


func _ready() -> void:
	_montar(
		220,
		Vector3(90.0, 50.0, 120.0),
		0.05,
		Color(0.65, 0.72, 1.0),
		1.4,
		-90.0,
		40.0
	)
	_montar(
		140,
		Vector3(70.0, 36.0, 90.0),
		0.09,
		Color(0.95, 0.95, 1.0),
		2.6,
		-70.0,
		30.0
	)
	_montar(
		80,
		Vector3(48.0, 24.0, 60.0),
		0.14,
		Color(1.0, 0.92, 0.7),
		4.2,
		-50.0,
		22.0
	)


func _montar(quantidade: int, area: Vector3, tamanho: float, cor: Color, vel: float, z_min: float, z_max: float) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(tamanho, tamanho, tamanho)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = cor
	mat.emission_enabled = true
	mat.emission = cor
	mat.emission_energy_multiplier = 1.6
	mesh.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = quantidade
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026 + quantidade
	for i in quantidade:
		var x := rng.randf_range(-area.x, area.x)
		var y := rng.randf_range(-2.0, area.y)
		var z := rng.randf_range(z_min, z_max)
		var t := Transform3D()
		t.origin = Vector3(x, y, z)
		mm.set_instance_transform(i, t)
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	_lotes.append({"mm": mm, "vel": vel, "z_min": z_min, "z_max": z_max, "area": area})


func _process(delta: float) -> void:
	for lote in _lotes:
		var mm: MultiMesh = lote["mm"]
		var vel: float = lote["vel"]
		var z_min: float = lote["z_min"]
		var z_max: float = lote["z_max"]
		var area: Vector3 = lote["area"]
		for i in mm.instance_count:
			var t: Transform3D = mm.get_instance_transform(i)
			t.origin.z += vel * delta
			if t.origin.z > z_max:
				t.origin.z = z_min
				t.origin.x = randf_range(-area.x, area.x)
				t.origin.y = randf_range(-2.0, area.y)
			mm.set_instance_transform(i, t)
