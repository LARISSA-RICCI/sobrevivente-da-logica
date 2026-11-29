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
| 29/11/2026 | **Personagem em pixel art billboard, estilo Doom (2.5D)** | Pedido da Larissa: o boneco de formas 3D ficou feio; ela aprovou a arte pixel art (frente, lado, costas) e quis usar exatamente essa arte. Mundo 3D continua, a personagem é um sprite 2D que troca de vista conforme o ângulo da câmera |

## Pilares

1. **Fácil de começar:** só movimento (teclado ou toque). Partidas curtas.
2. **Aprender jogando:** conceitos de programação viram mecânicas, inimigos e upgrades.
3. **Fofo e colorido:** 3D low-poly alegre, cores pastel, clima acolhedor (cozy), sem violência pesada (os "bugs" são o inimigo).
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
| 2 | Lago das Operações | + − × ÷ (baús 4+2, 6−1, 3×2) | barco e baús no pôr do sol | 60 s ou nível 4 |
| 3 | Laços de Repetição | FOR (guerreiro) vs WHILE (mago) | cartão FOR vs WHILE | 120 s ou nível 7 |
| Final | Castelo do Objetivo Final | Algoritmo | barco indo ao castelo à noite | 180 s ou nível 10 |

Os dados ficam em `scripts/mundo/dados_fases.gd`. A arte de cada tela cobre a tela inteira (modo "cover"); o campo `foco` escolhe que parte da arte fica no centro e `filtro` escolhe entre `"suave"` e `"pixel"`. Hoje a fase muda a tela de abertura e o nome na HUD; a arena e os inimigos ainda são os mesmos.

## Inimigos

- **Bug** (já no protótipo): persegue a jogadora. Versões futuras: *Bug Veloz*, *Bug Tanque*, *Loop Infinito* (que nunca para de aparecer).
- **Chefe FOR** (guerreiro): ataca em ondas contadas ("repete 5 vezes").
- **Chefe WHILE** (mago): ataca "enquanto" uma condição for verdadeira; dá para quebrar a condição para vencer.

## Upgrades: "conceitos de programação"

Exemplos: **Variável** (+ vida máxima), **Laço for** (dispara N projéteis seguidos), **Condicional** (dano extra em inimigo com pouca vida), **Função** (habilidade ativa reutilizável), **Array** (vários projéteis em leque). Cada upgrade traz uma explicação curta do conceito.

## Arte e som

- Mundo 3D low-poly colorido (estilo cozy), céu pastel, chão com grade de "papel quadriculado".
- Personagens em **pixel art billboard** (estilo Doom / 2.5D). A protagonista já está assim; o Bug ainda é um modelo de formas simples (`scripts/ferramentas/gerar_modelos_3d.gd`) e pode virar pixel art também.
- Objetos de tecnologia como decoração (inspirados num vídeo da Larissa): chaves `{ }` flutuando, monitor retrô com teclado, servidores/chips com luzinhas laranja, azul e verde.
- Renderizador **Compatibilidade** (OpenGL), para funcionar no navegador e em celulares mais simples.
- Sons e música: a definir (`assets/sons/`).

## Plataformas

Web (HTML5) primeiro; depois Android/iOS e PC (Windows, Mac, Linux), todos com o mesmo código Godot.
