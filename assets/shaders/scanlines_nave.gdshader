shader_type canvas_item;
// Scanlines leves (estilo CRT de Atari), bem baratas: só escurece
// uma linha sim, outra não. Intensidade baixa para não cansar no celular.
uniform float intensidade : hint_range(0.0, 0.5) = 0.12;

void fragment() {
	float linha = mod(floor(FRAGCOORD.y), 2.0);
	float sombra = 1.0 - linha * intensidade;
	COLOR = vec4(0.0, 0.0, 0.0, linha * intensidade);
}
