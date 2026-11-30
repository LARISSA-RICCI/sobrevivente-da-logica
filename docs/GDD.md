# GDD: Documento de Design do Jogo

> Versão curta e viva. Nome provisório: **Sobrevivente da Lógica**.

## Resumo

Survivor-like **3D em terceira pessoa**, com a câmera atrás da protagonista (a gente vê as costas dela e controla como se fosse ela). A protagonista ataca sozinha; o jogador só se move, desvia dos *bugs*, coleta XP e escolhe upgrades. O mundo ensina **lógica de programação**: cada área e cada upgrade representa um conceito.

### Registro de decisões

| Data | Decisão | Por quê |
| --- | --- | --- |
| 28/11/2026 | Survivor-like 2D visto de cima, pixel art | Primeira ideia: simples de fazer e popular |
| 29/11/2026 | **Mudança para 3D em terceira pessoa** (câmera atrás da personagem) | Pedido da Larissa: no 2D a personagem ficava pequena e não dava para ver as características dela; ela quer controlar "vendo as costas", como em jogos tipo Doom/terceira pessoa |
| 29/11/2026 | **Telas de fase com as artes da Larissa** e gerenciador de fases | Pedido da Larissa: usar as artes dela (barco, baús, FOR vs WHILE, castelo, pergaminhos) como abertura e transição entre fases |
| 29/11/2026 | **Visual TODO em pixel art 16-bit**, no mesmo estilo da personagem | Pedido da Larissa depois de jogar pelo link: o cenário 3D low-poly estava "muito feio, sem cor" e não combinava com ela. Agora chão, céu, árvores, vila, objetos de tecnologia, Bug, projéteis, gemas e HUD são pixel art colorida com contorno escuro, cores quentes e saturadas como nos desenhos dela. A câmera atrás dela (2.5D) e todo o gameplay continuam iguais |
| 29/11/2026 | **Fases mistas: arenas 3D + fases de plataforma 2D** (a primeira é a "Trilha até o Lago", entre a Vila e o Lago) e cenário da arena bem mais cheio | Pedido da Larissa: ela achou o cenário vazio, quis um clima de plataforma clássico (cheio, em camadas, colorido) com **arte 100% própria**, gostou das duas opções (A: plataforma de lado, B: arena com a câmera atrás) e pediu para manter as duas |
| 29/11/2026 | **Personagem em pixel art billboard, estilo Doom (2.5D)** | Pedido da Larissa: o boneco de formas 3D ficou feio; ela aprovou a arte pixel art (frente, lado, costas) e quis usar exatamente essa arte. Mundo 3D continua, a personagem é um sprite 2D que troca de vista conforme o ângulo da câmera |
| 29/11/2026 | **Tipografia mais legível:** Press Start 2P nos títulos e Pixel Operator nos textos corridos | Pedido da Larissa: a Pixelify Sans ficou estranha e difícil de ler. As fontes novas são pixel de verdade, em tamanho de grade, sem suavização, com contorno escuro e sombra por cima do cenário |
| 30/11/2026 | **Nave dos Arrays em 3D padrão** (a geometria continua *Space Invaders*, a estética deixa de ser Atari 2D) | Pedido da Larissa depois de ver a fase 2D: a estrutura pode ser a do fliperama, mas o visual tem que ser o 3D da Vila e da Trilha |

## Pilares

1. **Fácil de começar:** só movimento (teclado ou toque). Partidas curtas.
2. **Aprender jogando:** conceitos de programação viram mecânicas, inimigos e upgrades.
3. **Fofo e colorido:** pixel art 16-bit com cores quentes e saturadas e contorno escuro (o estilo dos desenhos da Larissa), clima acolhedor (cozy), sem violência pesada (os "bugs" são o inimigo).
4. **Multiplataforma:** navegador primeiro, depois celular e PC.

## Protagonista

Programadora com cabelo cacheado castanho volumoso, óculos, headphone azul e blusa roxa com o símbolo `</>`. **Sem itens nas mãos.**

Como a câmera fica atrás dela, o que precisa ser reconhecível **de costas** é: o volume do cabelo cacheado, o arco do headphone azul, a blusa roxa, a calça jeans e o tênis roxo.

**Visual (desde 29/11/2026): pixel art em billboard, estilo Doom.** A arte aprovada (`assets/referencias/personagem-turnaround.jpg`) vira sprites de 108x216 px (`assets/sprites/personagem/`). No jogo ela é um `AnimatedSprite3D` com billboard no eixo Y e filtro *nearest*:

| Ângulo entre ela e a câmera | Vista mostrada |
| --- | --- |
| até 55° (câmera atrás, o normal) | costas |
| 55° a 125° | lado esquerdo ou direito |
| mais de 125° (ela vindo para a câmera) | frente |

Andar = 4 quadros por vista (pernas que sobem/abrem como tesoura e o tronco descendo 1 px no apoio, sem deformar o rosto). Sombra "bolha" no chão. Altura ~2 m no mundo.

## Controles

| Plataforma | Movimento | Câmera |
| --- | --- | --- |
| Teclado e mouse | WASD ou setas (relativo à câmera) | Clique prende o mouse; mexer o mouse gira; Esc solta |
| Celular / tablet | Joystick virtual (metade esquerda da tela) | Arrastar o dedo na metade direita da tela |

O ataque é **automático**: o projétil sai sozinho em direção ao inimigo mais próximo.

**Fase de plataforma (2D, de lado):** ←/→ ou A/D andam; Espaço, W ou ↑ pulam (segurar = pulo mais alto). No celular aparecem botões de toque (esquerda/direita embaixo à esquerda e pular embaixo à direita).

## Loop de jogo

1. Sobreviver enquanto ondas de **Bugs** surgem em volta.
2. Os projéteis derrotam os bugs, que soltam **gemas de XP**.
3. Ao juntar XP, sobe de **nível** (vida maior, ataque mais rápido).
4. No futuro: a cada nível escolhe um **conceito de programação** como upgrade.
5. Se a vida chegar a zero, fim de jogo: mostra tempo e nível, e dá para jogar de novo.

## Mundo e áreas temáticas

| Área | Conceito | Ideia de mecânica |
| --- | --- | --- |
| Vila das Variáveis | Variáveis | Itens guardam valores (ex.: "caixas" com números que mudam) |
| Mercado dos Tipos de Dados | Tipos (inteiro, texto, booleano...) | Inimigos de tipos diferentes têm fraquezas diferentes |
| Arena das Operações | Operadores (+ − × ÷) | Combate com números; upgrades somam/multiplicam dano |
| Bifurcação Condicional | se / senão | Caminhos que mudam conforme uma condição (ex.: vida baixa) |
| Lago / Templo dos Laços | for / while | Ataques e inimigos que se repetem em ciclos |
| Portão de Entrada / Saída | Entrada e saída de dados | Portais, menu e transição entre fases |
| Castelo do Objetivo Final | Algoritmo completo | Fase final com todos os conceitos juntos |

### Fases (implementado como telas + marcos)

| Ordem | Fase | Conceito | Arte | Começa |
| --- | --- | --- | --- | --- |
| 0 | Título | Apresentação | avatar com livro e notebook | ao abrir o jogo (só 1 vez) |
| 1 | Vila das Variáveis | Variáveis e tipos (pergaminhos INT, FLOAT, STRING, BOOLEAN como dica) | miniatura da Vila | logo depois do título |
| 1.5 | **Trilha até o Lago** (plataforma 2D) | Sequência: um passo depois do outro | montada com a própria arte da fase | 60 s ou nível 4 |
| 2 | Lago das Operações | + − × ÷ (baús 4+2, 6−1, 3×2) | barco e baús no pôr do sol | logo depois da Trilha |
| 3 | Laços de Repetição | FOR (guerreiro) vs WHILE (mago) | cartão FOR vs WHILE | 120 s ou nível 7 |
| 4 | **Nave dos Arrays** (Space Invaders 3D) | Arrays e matrizes | gerada (`gerar_nave.py`) + cena 3D | 180 s ou nível 10 (depois dos Laços) |
| Final | Castelo do Objetivo Final | Algoritmo | barco indo ao castelo à noite | logo depois das 3 ondas da Nave |

Os dados ficam em `scripts/mundo/dados_fases.gd`. A arte de cada tela cobre a tela inteira (modo "cover"); o campo `foco` escolhe que parte da arte fica no centro e `filtro` escolhe entre `"suave"` e `"pixel"`. Hoje a fase muda a tela de abertura e o nome na HUD; a arena e os inimigos ainda são os mesmos.

### Fases de plataforma 2D (desde 29/11/2026)

Entre as arenas entram fases curtas de plataforma, vistas de lado (`"tipo": "plataforma"` em `dados_fases.gd`). Quando chega a vez dela, o jogo guarda vida, XP, nível e tempo (`Progresso`), abre a cena 2D e, no portal do fim (`return;`), volta para a arena já na fase seguinte.

### Nave dos Arrays (desde 30/11/2026)

Entre os Laços e o Castelo entra um minigame no estilo *Space Invaders* (`"tipo": "nave"`), em **3D** no mesmo visual da Vila e da Trilha (câmera em perspectiva atrás/acima da nave, modelo da nave com a Lex no cockpit, bugs como os da arena, barreiras de cubos, tiros brilhantes e céu com estrelas/planetas). A geometria do jogo (formação, tiros, barreiras, 3 ondas) é a do fliperama. O fluxo é o mesmo da Trilha: `Progresso` guarda vida/XP/tempo, a cena `cenas/nave/nave_dos_arrays.tscn` roda, e ao limpar 3 ondas o jogo volta para a arena já no Castelo. O conceito é **array/matriz**: a grade de invasores é `bugs[linha][coluna]`.


| Elemento | Como funciona |
| --- | --- |
| Pulo | altura variável (soltar o botão corta o pulo), *coyote time* 0,1 s, *buffer* 0,12 s |
| Bloco de código `{ }` | bater por baixo = +3 XP e uma gema sai pulando; vira um bloco cinza com `;` |
| Gema / chave de código | +1 XP / +5 XP (3 chaves na Trilha) |
| Joaninha | anda e vira na parede ou na beirada; pisão = +2 XP; encostão = −10 de vida e empurrão |
| Buraco | −15 de vida e volta para o último checkpoint |
| Vida zerada | não perde a partida: volta para o checkpoint com metade da vida |
| Portal `return;` | fim da fase (em programação, `return` = "terminei, volta") |

A fase é um **mapa de texto** (cada letra = um tile de 32 px). A legenda está no começo de `scripts/plataforma/fase_plataforma.gd`. Visual: céu azul de tarde, 5 camadas de parallax, tiles de grama/terra, plataformas de "placa de circuito" e tijolos de bits `0`/`1`. Todos os desenhos são próprios: nada de personagens, blocos, canos ou cenários de outros jogos.

## Inimigos

- **Bug** (já no protótipo): persegue a jogadora. Versões futuras: *Bug Veloz*, *Bug Tanque*, *Loop Infinito* (que nunca para de aparecer).
- **Chefe FOR** (guerreiro): ataca em ondas contadas ("repete 5 vezes").
- **Chefe WHILE** (mago): ataca "enquanto" uma condição for verdadeira; dá para quebrar a condição para vencer.

## Upgrades: "conceitos de programação"

Exemplos: **Variável** (+ vida máxima), **Laço for** (dispara N projéteis seguidos), **Condicional** (dano extra em inimigo com pouca vida), **Função** (habilidade ativa reutilizável), **Array** (vários projéteis em leque). Cada upgrade traz uma explicação curta do conceito.

## Arte e som

- **Tudo em pixel art 16-bit** (decisão de 29/11/2026): o mundo é 3D só por baixo (chão plano e câmera atrás dela, estilo Doom / 2.5D); tudo que se vê é pixel art.
  - **Regras do estilo:** contorno escuro (`#26161f`) em volta de cada objeto, luz vindo de cima/esquerda, rampas de 4–5 tons por cor com *dithering* nas passagens, cores quentes e saturadas.
  - **Escala:** 1 pixel da arte = 2 cm no mundo (a personagem usa 0,95 cm por pixel da imagem, mas cada "pixel desenhado" dela tem ~2 pixels, então os pixels ficam do mesmo tamanho na tela).
  - **Sem luz 3D:** tudo é *unshaded* (cores iguais às da arte) com sombrinhas ovais no chão e uma névoa cor de pôr do sol ao longe.
- **Chão:** grama vibrante com manchas de grama clara e florzinhas, praça e caminho de paralelepípedo, trilhas de terra com contorno escuro (shader `chao_pixel.gdshader`).
- **Céu:** pôr do sol em faixas (amarelo, laranja, rosa, roxo) com nuvens pixel, sol listrado, montanhas, floresta e o castelo no horizonte.
- **Vila das Variáveis** como nos desenhos dela: barracas com toldo colorido (INT vermelho, STRING verde, FLOAT azul, BOOLEAN laranja), casinhas de enxaimel com telhado laranja, barris, caixotes e lampiões.
- **Bug:** joaninha vermelha brava (vermelho = "erro"), 4 quadros de animação. Projétil = faísca de código ciano; XP = gema azul brilhando.
- Objetos de tecnologia como decoração (inspirados num vídeo da Larissa): símbolos `{ }`, `</>`, `( )`, `[ ]` flutuando, monitor retrô com teclado e servidores/chips com luzinhas piscando.
- **HUD** com o par de fontes pixel **Press Start 2P** (títulos, SIL OFL) e **Pixel Operator** (textos corridos, CC0), barras quadradas com contorno grosso e ícones de coração e gema. Tamanhos inteiros da grade, sem suavização, com contorno escuro e sombra para contrastar com o cenário.
- Toda a arte do cenário é gerada por código em `scripts/ferramentas/gerar_pixel_art.py` (paleta no começo do arquivo).
- Renderizador **Compatibilidade** (OpenGL), para funcionar no navegador e em celulares mais simples.
- Sons e música: a definir (`assets/sons/`).

## Plataformas

Web (HTML5) primeiro; depois Android/iOS e PC (Windows, Mac, Linux), todos com o mesmo código Godot.
