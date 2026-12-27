shader_type canvas_item;
// ---------------------------------------------------------------------------
// CAPA EM TELA CHEIA: o vídeo de apresentação da Lex é quadrado (720x720).
// Em vez de deixar faixas nas laterais, este shader desenha o vídeo inteiro
// encostado na direita (tela deitada) ou no meio (tela em pé) e PREENCHE o
// resto com as cores da própria borda do vídeo, suavizadas. Assim o céu do
// pôr do sol continua até a borda da tela, sem faixa borrada e sem cortar a Lex.
// O nó que usa o shader cobre a tela toda.
// ---------------------------------------------------------------------------

uniform vec2 tela = vec2(1280.0, 720.0);

void fragment() {
	vec2 p = UV * tela;          // posição em pixels dentro da tela
	bool deitada = tela.x >= tela.y;
	vec2 origem;                 // canto de cima à esquerda do vídeo
	float lado;                  // lado do quadrado do vídeo
	if (deitada) {
		// Deitada: vídeo com a altura da tela, encostado na direita.
		lado = tela.y;
		origem = vec2(tela.x - lado, 0.0);
	} else {
		// Em pé: vídeo com a largura da tela, um pouco abaixo do meio.
		lado = tela.x;
		origem = vec2(0.0, (tela.y - lado) * 0.42);
	}
	vec2 v = (p - origem) / lado;   // 0..1 dentro do vídeo

	// Cor média da borda esquerda/direita (ao longo da vertical) e de cima/baixo.
	vec4 borda_esq = vec4(0.0);
	vec4 borda_dir = vec4(0.0);
	vec4 borda_cima = vec4(0.0);
	vec4 borda_baixo = vec4(0.0);
	float vy = clamp(v.y, 0.0, 1.0);
	float vx = clamp(v.x, 0.0, 1.0);
	for (int i = -4; i <= 4; i++) {
		float dy = float(i) * 0.014;
		float dx = float(i) * 0.03;
		borda_esq += texture(TEXTURE, vec2(0.012, clamp(vy + dy, 0.0, 1.0)));
		borda_dir += texture(TEXTURE, vec2(0.988, clamp(vy + dy, 0.0, 1.0)));
		borda_cima += texture(TEXTURE, vec2(clamp(vx + dx, 0.0, 1.0), 0.012));
		borda_baixo += texture(TEXTURE, vec2(clamp(vx + dx, 0.0, 1.0), 0.988));
	}
	borda_esq /= 9.0;
	borda_dir /= 9.0;
	borda_cima /= 9.0;
	borda_baixo /= 9.0;
	// Em pé, a borda de baixo do vídeo costuma ter a Lex (pernas), o que
	// viraria listras. Então a parte de baixo usa UMA cor média da borda.
	vec4 media_baixo = vec4(0.0);
	for (int i = 0; i < 8; i++) {
		media_baixo += texture(TEXTURE, vec2((float(i) + 0.5) / 8.0, 0.985));
	}
	media_baixo /= 8.0;
	borda_baixo = mix(borda_baixo, media_baixo, 0.85);

	float pena = 0.06;
	vec4 cor;
	if (v.x < 0.0) {
		cor = borda_esq;
	} else if (v.x > 1.0) {
		cor = borda_dir;
	} else if (v.y < 0.0) {
		cor = borda_cima;
	} else if (v.y > 1.0) {
		cor = borda_baixo;
	} else {
		cor = texture(TEXTURE, v);
		if (deitada && origem.x > 0.0 && v.x < pena) {
			cor = mix(borda_esq, cor, smoothstep(0.0, pena, v.x));
		}
		if (!deitada) {
			if (origem.y > 0.0 && v.y < pena) {
				cor = mix(borda_cima, cor, smoothstep(0.0, pena, v.y));
			}
			if (origem.y + lado < tela.y && v.y > 1.0 - pena) {
				cor = mix(borda_baixo, cor, smoothstep(0.0, pena, 1.0 - v.y));
			}
		}
	}
	COLOR = vec4(cor.rgb, 1.0);
}
