// ---------------------------------------------------------------------------
// CHÃO PINTADO (Hand-Painted 2D): uma textura de pintura digital repetida
// pelo mundo usando a posição em metros (não estica com o tamanho do plano).
// A pintura já foi preparada para repetir sem emenda, então a repetição é
// normal (sem espelho, que criava desenhos simétricos de caleidoscópio).
// "unshaded": as cores aparecem iguais às da pintura, com um tom ('luz').
// ---------------------------------------------------------------------------
shader_type spatial;
render_mode unshaded;

uniform sampler2D pintura : source_color, filter_linear_mipmap, repeat_enable;
uniform float metros_por_tile = 9.0;
uniform vec4 luz : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float nevoa_longe = 0.0;          // quanto a névoa pinta o chão longe
uniform vec4 cor_nevoa : source_color = vec4(1.0, 0.8, 0.7, 1.0);
uniform float distancia_nevoa = 70.0;
uniform float fade_inicio = 0.0;   // 0 = chão sempre opaco
uniform float fade_fim = 1.0;

varying vec3 posicao_mundo;

void vertex() {
	posicao_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = posicao_mundo.xz / metros_por_tile;
	vec3 c = texture(pintura, uv).rgb;
	// manchas grandes e suaves para a repetição não ficar óbvia
	c *= luz.rgb;
	float d = length(posicao_mundo.xz - CAMERA_POSITION_WORLD.xz);
	float f = smoothstep(distancia_nevoa * 0.45, distancia_nevoa, d) * nevoa_longe;
	c = mix(c, cor_nevoa.rgb, f);
	ALBEDO = c;
	if (fade_inicio > 0.0) {
		ALPHA = 1.0 - smoothstep(fade_inicio, fade_fim, d);
	}
}
