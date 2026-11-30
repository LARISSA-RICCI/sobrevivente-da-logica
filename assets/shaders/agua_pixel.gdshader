// ---------------------------------------------------------------------------
// ÁGUA EM PIXEL ART (o laguinho da arena).
//
// Desenha um lago redondo "ondulado" num plano deitado no chão:
//  - borda: contorno escuro + faixa de espuma clara;
//  - meio: dois tons de azul (mais fundo no centro) e brilhos que andam
//    devagar com o tempo (TIME), tudo em blocos de pixel (sem borrar).
// "unshaded": cores iguais às da paleta, como o resto do cenário.
// ---------------------------------------------------------------------------
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec2 tamanho = vec2(14.0, 11.0);   // tamanho do plano (m), igual ao da malha
uniform float pixel = 0.04;                // tamanho do "pixel" da água (m)
uniform vec4 agua_funda : source_color = vec4(0.13, 0.36, 0.66, 1.0);
uniform vec4 agua : source_color = vec4(0.2, 0.56, 0.86, 1.0);
uniform vec4 agua_clara : source_color = vec4(0.55, 0.86, 1.0, 1.0);
uniform vec4 espuma : source_color = vec4(0.88, 0.97, 1.0, 1.0);
uniform vec4 contorno : source_color = vec4(0.15, 0.086, 0.12, 1.0);
uniform float limiar_brilho = 1.55;         // maior = menos brilhos na água

void fragment() {
	// "Encaixa" a posição na grade de pixels.
	vec2 p = floor(UV * tamanho / pixel) * pixel;
	vec2 c = (p / tamanho - 0.5) * 2.0;            // de -1 a 1
	float borda = length(c) + sin(atan(c.y, c.x) * 6.0) * 0.035;
	if (borda > 1.0) {
		discard;                                    // fora do lago: transparente
	}
	vec3 cor = agua.rgb;
	if (borda > 0.95) {
		cor = contorno.rgb;
	} else if (borda > 0.89) {
		cor = espuma.rgb;
	} else {
		if (borda < 0.55) {
			cor = agua_funda.rgb;
		}
		// brilhos: listrinhas que se mexem com o tempo
		float onda = sin(p.x * 2.3 + p.y * 0.7 + TIME * 1.4) + sin(p.y * 3.1 - TIME * 0.9);
		if (onda > limiar_brilho) {
			cor = agua_clara.rgb;
		}
	}
	ALBEDO = cor;
}
