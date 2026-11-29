// ---------------------------------------------------------------------------
// SHADER DO CHÃO: grama com uma "grade" bem suave, como papel quadriculado.
// Combina com o tema de lógica de programação (parece um plano cartesiano).
//
// Um shader é um programinha que roda na placa de vídeo e decide a cor de
// cada pixel. Você pode mudar as cores e o tamanho da grade pelo Inspetor
// (Shader Parameters) sem mexer neste código.
// ---------------------------------------------------------------------------
shader_type spatial;

uniform vec4 cor_grama : source_color = vec4(0.40, 0.64, 0.34, 1.0);
uniform vec4 cor_grama_escura : source_color = vec4(0.35, 0.58, 0.31, 1.0);
uniform vec4 cor_linha : source_color = vec4(0.50, 0.73, 0.42, 1.0);
uniform float tamanho_quadrado = 2.0;   // em metros
uniform float espessura_linha = 0.025;   // de 0 a 0.5

varying vec3 posicao_mundo;

void vertex() {
	// Posição de cada ponto no mundo (para a grade não "andar" com o objeto).
	posicao_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = posicao_mundo.xz / tamanho_quadrado;
	// Xadrez bem sutil: alterna entre duas cores de grama.
	float xadrez = mod(floor(p.x) + floor(p.y), 2.0);
	vec3 cor = mix(cor_grama.rgb, cor_grama_escura.rgb, xadrez * 0.5);
	// Linhas da grade: perto da borda de cada quadrado, usa a cor da linha.
	vec2 borda = abs(fract(p) - 0.5);
	float linha = step(0.5 - espessura_linha, max(borda.x, borda.y));
	cor = mix(cor, cor_linha.rgb, linha * 0.5);
	ALBEDO = cor;
	ROUGHNESS = 0.95;
}
