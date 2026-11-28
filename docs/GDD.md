# GDD: Documento de Design do Jogo

> Versão curta e viva. Nome provisório: **Sobrevivente da Lógica**.

## Resumo

Survivor-like 2D, visto de cima, em pixel art. A protagonista ataca sozinha; o jogador só se move, desvia dos *bugs*, coleta XP e escolhe upgrades. O mundo ensina **lógica de programação**: cada área e cada upgrade representa um conceito.

## Pilares

1. **Fácil de começar:** só movimento (teclado ou toque). Partidas curtas.
2. **Aprender jogando:** conceitos de programação viram mecânicas, inimigos e upgrades.
3. **Fofo e colorido:** pixel art alegre, clima acolhedor, sem violência pesada (os "bugs" são o inimigo).
4. **Multiplataforma:** navegador primeiro, depois celular e PC.

## Protagonista

Programadora com cabelo cacheado castanho volumoso, óculos, headphone azul e blusa roxa com o símbolo `</>`. **Sem itens nas mãos.**

## Controles

| Plataforma | Movimento |
| --- | --- |
| Teclado | WASD ou setas |
| Celular / tablet | Joystick virtual (toque na metade esquerda da tela) |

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

## Inimigos

- **Bug** (já no protótipo): persegue a jogadora. Versões futuras: *Bug Veloz*, *Bug Tanque*, *Loop Infinito* (que nunca para de aparecer).
- **Chefe FOR** (guerreiro): ataca em ondas contadas ("repete 5 vezes").
- **Chefe WHILE** (mago): ataca "enquanto" uma condição for verdadeira; dá para quebrar a condição para vencer.

## Upgrades: "conceitos de programação"

Exemplos: **Variável** (+ vida máxima), **Laço for** (dispara N projéteis seguidos), **Condicional** (dano extra em inimigo com pouca vida), **Função** (habilidade ativa reutilizável), **Array** (vários projéteis em leque). Cada upgrade traz uma explicação curta do conceito.

## Arte e som

- Pixel art colorida, sprites pequenos (jogadora 24x32, inimigos 16x16).
- Sprites atuais são provisórios (`scripts/ferramentas/gerar_sprites.py`).
- Sons e música: a definir (`assets/sons/`).

## Plataformas

Web (HTML5) primeiro; depois Android/iOS e PC (Windows, Mac, Linux), todos com o mesmo código Godot.
