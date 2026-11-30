extends Node2D
# Campo de estrelas em 3 camadas, com parallax (as de trás andam mais
# devagar). Desenhado com _draw, bem leve no navegador e no celular.
const CAMADAS := [
	{"qtd": 50, "vel": 8.0, "tam": 1.0, "cor": Color(0.55, 0.55, 0.7, 0.6)},
	{"qtd": 35, "vel": 18.0, "tam": 1.5, "cor": Color(0.85, 0.9, 1.0, 0.85)},
	{"qtd": 18, "vel": 36.0, "tam": 2.0, "cor": Color(1.0, 0.95, 0.7, 1.0)},
]

var _estrelas: Array = []   # cada item: {pos, vel, tam, cor, pisca}


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var tela := get_viewport().get_visible_rect().size
	# cobre telas largas (celular deitado)
	var larg := maxf(tela.x, 1600.0)
	var alt := maxf(tela.y, 900.0)
	for c in CAMADAS:
		for i in c["qtd"]:
			_estrelas.append({
				"pos": Vector2(rng.randf() * larg, rng.randf() * alt),
				"vel": c["vel"] * rng.randf_range(0.7, 1.3),
				"tam": c["tam"],
				"cor": c["cor"],
				"pisca": rng.randf() * TAU,
			})


func _process(delta: float) -> void:
	var tela := get_viewport().get_visible_rect().size
	for e in _estrelas:
		e["pos"].y += e["vel"] * delta
		e["pisca"] += delta * 3.0
		if e["pos"].y > tela.y + 4.0:
			e["pos"].y = -4.0
			e["pos"].x = fmod(e["pos"].x + 17.0, maxf(tela.x, 1.0))
	queue_redraw()


func _draw() -> void:
	for e in _estrelas:
		var a: float = 0.65 + 0.35 * sin(e["pisca"])
		var c: Color = e["cor"]
		c.a *= a
		var p: Vector2 = e["pos"]
		var t: float = e["tam"]
		draw_rect(Rect2(p, Vector2(t, t)), c)
		# algumas ganham uma cruzinha (estrelinha de 4 pontas)
		if t >= 2.0:
			var c2 := c
			c2.a *= 0.5
			draw_rect(Rect2(p + Vector2(-t, 0), Vector2(t * 3.0, t)), c2)
			draw_rect(Rect2(p + Vector2(0, -t), Vector2(t, t * 3.0)), c2)
