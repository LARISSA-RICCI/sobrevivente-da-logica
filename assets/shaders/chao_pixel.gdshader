// ---------------------------------------------------------------------------
// SHADER DO CHÃO EM PIXEL ART: grama, paralelepípedo e trilhas de terra.
//
// Como funciona:
//  - 4 texturas pixel art (128x128) que repetem sem emenda: grama, grama
//    clara (com florzinhas), paralelepípedo e terra.
//  - Um "mapa" visto de cima (mapa_chao.png) diz o que vai em cada lugar:
//      vermelho = paralelepípedo, verde = terra, azul = onde a grama é clara.
//  - A borda entre um e outro é "serrilhada" em blocos de pixel (sem borrar)
//    e ganha um contorno escuro, como nos desenhos da Larissa.
//  - "unshaded": as cores aparecem iguais às da textura (nada de luz apagando).
//
// Tudo é gerado por scripts/ferramentas/gerar_pixel_art.py.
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
uniform float tamanho_mapa = 128.0;       // metros que o mapa cobre
uniform vec4 contorno_pedra : source_color = vec4(0.32, 0.2, 0.15, 1.0);
uniform vec4 contorno_terra : source_color = vec4(0.13, 0.38, 0.2, 1.0);

varying vec3 posicao_mundo;

void vertex() {
	posicao_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Número "aleatório" fixo para cada bloco (sempre o mesmo para o mesmo lugar).
float sorteio(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = posicao_mundo.xz;
	vec2 uv = p / (pixel * tamanho_textura);
	// Lê o mapa no centro de cada bloco de 3x3 pixels: borda em "degraus".
	vec2 bloco = floor(p / (pixel * 3.0));
	vec2 centro = (bloco + 0.5) * pixel * 3.0;
	vec4 m = texture(mapa, centro / tamanho_mapa + 0.5);
	float serrilha = (sorteio(bloco) - 0.5) * 0.22;

	vec3 c = texture(grama, uv).rgb;
	// Grama clara em manchas grandes (quebra a repetição da textura).
	// A segunda amostra é girada e deslocada para não parecer a mesma.
	if (m.b + serrilha * 0.3 > 0.5) {
		c = texture(grama_clara, vec2(uv.y, -uv.x) + vec2(0.37, 0.61)).rgb;
	}
	float t = m.g + serrilha;
	if (t > 0.5) {
		c = texture(terra, uv).rgb;
	} else if (t > 0.4) {
		c = contorno_terra.rgb;
	}
	float s = m.r + serrilha;
	if (s > 0.5) {
		c = texture(pedras, uv).rgb;
	} else if (s > 0.42) {
		c = contorno_pedra.rgb;
	}
	ALBEDO = c;
}
