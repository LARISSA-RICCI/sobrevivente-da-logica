// ---------------------------------------------------------------------------
// SHADER DO CHÃO EM PIXEL ART: grama, paralelepípedo e trilhas de terra.
//
// Como funciona:
//  - 4 texturas pixel art (128x128) que repetem sem emenda: grama, grama
//    clara (com florzinhas), paralelepípedo e terra.
//  - Um "mapa" visto de cima (mapa_chao.png) diz o que vai em cada lugar:
//      vermelho = paralelepípedo, verde = terra, azul = grama clara,
//      alfa = grama mais escura/alta (manchas).
//  - A borda da PEDRA é "serrilhada" em blocos de pixel e ganha contorno
//    escuro (como a praça da referência). A borda da TERRA é SUAVE: um
//    degradê quadriculado (dithering) de grama -> terra, sem linha dura.
//  - Para a textura não parecer "chapada e repetida", cada bloco de 3x3
//    pixels ganha um tom diferente vindo de um ruído grande (manchas de
//    grama mais clara/escura), e a cor final recebe a luz quente do pôr do
//    sol ('luz').
//  - "unshaded": as cores aparecem iguais às da textura (nada de luz apagando).
//
// Texturas e mapa: scripts/ferramentas/gerar_pixel_art.py e gerar_vila_nova.py.
// ---------------------------------------------------------------------------
shader_type spatial;
render_mode unshaded;

uniform sampler2D grama : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D grama_clara : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D pedras : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D terra : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D mapa : filter_linear, repeat_disable;

uniform float pixel = 0.02;               // tamanho de 1 pixel no mundo (m)
uniform float tamanho_textura = 128.0;    // pixels de cada textura
uniform float tamanho_mapa = 192.0;       // metros que o mapa cobre
uniform vec4 contorno_pedra : source_color = vec4(0.32, 0.2, 0.15, 1.0);
uniform vec4 grama_escura : source_color = vec4(0.16, 0.42, 0.2, 1.0);
uniform vec4 luz : source_color = vec4(1.0, 0.93, 0.85, 1.0);   // pôr do sol
uniform float variacao = 0.16;            // força das manchas de cor

varying vec3 posicao_mundo;

void vertex() {
	posicao_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Número "aleatório" fixo para cada bloco (sempre o mesmo para o mesmo lugar).
float sorteio(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Ruído suave (manchas grandes) para variar o tom.
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = sorteio(i);
	float b = sorteio(i + vec2(1.0, 0.0));
	float c = sorteio(i + vec2(0.0, 1.0));
	float d = sorteio(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Matriz de Bayer 4x4 (o quadriculado dos jogos 16-bit).
float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int i = x + y * 4;
	float m[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0,
		3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return m[i] / 16.0;
}

void fragment() {
	vec2 p = posicao_mundo.xz;
	vec2 uv = p / (pixel * tamanho_textura);
	// Lê o mapa no centro de cada bloco de 3x3 pixels: borda em "degraus".
	vec2 bloco = floor(p / (pixel * 3.0));
	vec2 centro = (bloco + 0.5) * pixel * 3.0;
	vec4 m = texture(mapa, centro / tamanho_mapa + 0.5);
	float serrilha = (sorteio(bloco) - 0.5) * 0.22;
	float dither = (bayer4(bloco) - 0.5) * 0.7;

	// Manchas grandes (3 escalas) para quebrar a repetição.
	float n = ruido(centro * 0.09) * 0.55 + ruido(centro * 0.27 + 7.3) * 0.3
		+ ruido(centro * 0.8 + 3.1) * 0.15;

	vec3 c = texture(grama, uv).rgb;
	if (m.b + serrilha * 0.3 + dither * 0.25 > 0.5) {
		c = texture(grama_clara, vec2(uv.y, -uv.x) + vec2(0.37, 0.61)).rgb;
	}
	// grama mais escura (fundo de moita) em manchas
	if (m.a + dither * 0.35 > 0.62) {
		c = mix(c, grama_escura.rgb, 0.45);
	}
	// tom da mancha: mais amarelado no claro, mais azulado no escuro
	float tom = (n - 0.5) * variacao * 2.0;
	c *= 1.0 + tom;
	c.r += tom * 0.12;

	// Terra: degradê quadriculado (borda suave) com uma faixa de grama
	// mais escura (pisada) logo antes.
	float t = m.g + serrilha * 0.6;
	if (t + dither * 0.45 > 0.5) {
		vec3 ct = texture(terra, uv).rgb;
		ct *= 1.0 + (n - 0.5) * variacao;
		c = ct;
	} else if (t > 0.3) {
		c *= 0.86;
	}
	float s = m.r + serrilha;
	if (s > 0.5) {
		c = texture(pedras, uv).rgb * (1.0 + (n - 0.5) * variacao * 0.8);
	} else if (s > 0.42) {
		c = contorno_pedra.rgb;
	}
	ALBEDO = c * luz.rgb;
}
