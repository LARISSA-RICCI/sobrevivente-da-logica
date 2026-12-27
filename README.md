# 🎮 Sobrevivente da Lógica

> Nome provisório. Um **survivor-like 3D em terceira pessoa** (no estilo de *Vampire Survivors*, mas com a câmera atrás da personagem) feito em **Godot 4**, em que cada área do mundo ensina um pedaço da **lógica de programação**.

![Protótipo: a protagonista em pixel art vista de costas, com cabelo cacheado, headphone azul e blusa roxa, na Vila das Variáveis com monitor retrô, servidor e chaves { } flutuando](docs/imagens/prototipo-pixel.png)

## ▶️ Jogue agora (no navegador, até no celular)

**👉 https://larissa-ricci.github.io/sobrevivente-da-logica/**

Abra o link no PC ou no celular (de preferência com o celular deitado). No PC: WASD/setas para andar, Espaço para pular, F ou botão direito para chutar, e mouse para girar a câmera. No celular: joystick na esquerda da tela e toque para passar as telas de fase. O primeiro carregamento baixa uns 50 MB, então pode demorar um pouco.

## 📄 Documentação

O documento completo do jogo — fase por fase e criação por criação, com a linha do tempo das decisões, os roteiros e o que ainda falta — está em [docs/documento_do_jogo.md](docs/documento_do_jogo.md). Também há versão em [PDF](docs/documento_do_jogo.pdf) e em [Word](docs/documento_do_jogo.docx).

## 💡 O que é o jogo?

Você controla a protagonista (uma programadora de cabelo cacheado volumoso, óculos, headphone azul e blusa roxa com o símbolo `</>`), vendo ela **de costas**, com a câmera logo atrás (terceira pessoa). Ela **ataca sozinha** e o seu trabalho é **se mover** para desviar dos *bugs* que vêm de todos os lados, coletar XP e ficar mais forte.

> 📌 Em 29/11/2026 o jogo mudou de **2D visto de cima** para **3D em terceira pessoa**, a pedido da Larissa. A versão 2D antiga continua no histórico do Git (branch `feature/estrutura-base`).
>
> 🎨 No mesmo dia a personagem virou **pixel art estilo Doom (2.5D)**: o mundo é 3D, mas ela é uma imagem 2D (a arte aprovada pela Larissa) que sempre vira para a câmera e troca entre **costas, lado e frente** conforme o ângulo.
>
> 🏞️ **Fases mistas (29/11/2026):** além das arenas com a câmera atrás dela, agora tem **fases de plataforma vistas de lado**. A primeira é a **Trilha até o Lago**, entre a Vila e o Lago. Desde 30/11/2026 elas são **3D vistas de lado (2.5D, estilo plataforma antigo)**: blocos com profundidade, montanhas e árvores lá longe, e a Lex correndo e pulando só para os lados. A arena também ficou bem mais cheia: bosques, canteiros, cogumelos, cercas, laguinho, borboletas e colinas no horizonte.
>
> 🌅 E, depois de jogar pelo link, a Larissa pediu **o cenário todo no mesmo estilo dela**: agora chão, céu de pôr do sol, árvores, a Vila das Variáveis, os objetos de tecnologia, o Bug e a HUD são **pixel art 16-bit colorida com contorno escuro**, como nos desenhos dela.

| De costas (o normal) | De lado |
| --- | --- |
| ![de costas](docs/imagens/prototipo-pixel.png) | ![de lado](docs/imagens/prototipo-pixel-lado.png) |
| **Olhando para o campo (bugs chegando)** | **No celular (pelo link)** |
| ![campo com árvores, trilhas e bugs](docs/imagens/cenario-pixel-campo.png) | ![no celular com o joystick](docs/imagens/prototipo-pixel-celular.png) |
| **Vila das Variáveis (reforma de 30/11)** | **O lago grande com a ilha segura** |
| ![vila ao pôr do sol: praça redonda de pedra com poço, barracas listradas INT, STRING, FLOAT e BOOLEAN, casas enxaimel, árvores floridas, computadores retrô e montanhas roxas](docs/imagens/vila-nova.png) | ![lago grande no canto da vila com deck de madeira, pedrinhas até a ilha, taboas e árvores floridas](docs/imagens/vila-nova-lago.png) |
| **Zona segura: o deck no meio do lago** | **Pergaminhos da Vila** |
| ![deck de madeira no laguinho da Vila, com pedrinhas até a ilha](docs/imagens/ilha-segura.png) | ![pergaminho de INT flutuando na entrada da Vila, com o contador na HUD](docs/imagens/pergaminhos-vila.png) |

### 🏘️ A Vila nova (30/11/2026)

A Vila das Variáveis foi **reprojetada a partir da imagem de referência da Larissa** (uma vila ao pôr do sol). Agora ela tem:

- uma **praça redonda de paralelepípedo** logo à frente de onde a Lex começa, com **poço**, canteiros, bancos e lampiões acesos, e **trilhas de terra** saindo para todos os lados;
- as **4 barracas listradas de branco** rodeando a praça, nas mesmas cores da referência: vermelha = **INT**, verde = **STRING**, azul = **FLOAT** e laranja = **BOOLEAN** (os nomes educativos continuam, porque cada barraca ensina um tipo e o pergaminho escondido mora atrás da BOOLEAN);
- **casas enxaimel grandes** (madeira e reboco creme, telhado vermelho/laranja, floreiras nas janelas) logo atrás das barracas e dos lados da praça;
- a placa de madeira **"Vila das Variáveis"** com caixotes empilhados e um pinheiro, **árvores floridas** rosas e laranjas, árvores verdes redondas ao fundo, cercas, pedras e **campos de flores** bem cheios (tremoços rosa e roxos, margaridas, moitas floridas, grama alta);
- **dois computadorzinhos retrô** com terminal `>_` no gramado: a tela brilha e, quando você chega perto, aparece uma dica (`> int vidas = 3` e `> String nome = "Lex"`);
- **céu de pôr do sol** com **montanhas roxas nevadas**, névoa rosada e um tom quente em tudo;
- o **lago ficou bem maior** (34 m x 24 m, antes 14 m x 11 m) e foi para o **canto sudeste**, com a ilha segura no meio.

A área jogável cresceu de **100 m x 100 m para 140 m x 140 m**. As outras arenas 3D (Lago Loop, Laços e Castelo) reaproveitam esse cenário, mas os pergaminhos só aparecem na Vila. Onde fica cada coisa grande: `scripts/mundo/mapa_vila.gd`.

No lago da Vila tem uma **zona segura**: um deck de madeira no meio da água. Você chega andando na água rasa, seguindo as pedrinhas. Os bugs que entram na água **afundam e somem**, e **não soltam gema de XP** (para não virar uma fazendinha de pontos). Quando você se aproxima, a HUD avisa. O mesmo lago aparece nas outras arenas 3D (o cenário da Vila é reaproveitado).

O objetivo da **Vila das Variáveis** é **coletar os 4 pergaminhos** de tipos de dados (INT, FLOAT, STRING e BOOLEAN). Eles flutuam pela vila; uma setinha na HUD aponta para o mais próximo, e o contador mostra **Pergaminhos 0/4**. Ao pegar um, o jogo pausa e um card explica aquele tipo. A fase acaba quando você pega os quatro (sobreviver 60 s ou chegar no nível 4, sozinho, não termina mais a Vila: a HUD pede os que faltam). Um dos pergaminhos está **escondido** atrás de uma barraca — explore! Tem também um pergaminho bônus (CONSTANTE) que dá XP, mas não é obrigatório.

### 🏞️ Fase de plataforma: Trilha até o Lago (3D vista de lado)

| No PC | No celular (botões de toque, pelo link) |
| --- | --- |
| ![fase de plataforma 3D vista de lado: blocos de grama com topo e laterais, blocos de código, plataformas azuis, buraco e montanhas ao fundo](docs/imagens/plataforma-3d.png) | ![a mesma fase no celular com botões de esquerda, direita e pular](docs/imagens/plataforma-3d-celular.png) |

O mundo é **3D de verdade**: o chão é uma trilha de blocos com 3 m de fundo (dá para ver o topo de grama e as laterais de terra), os tijolos e os blocos `{ }` são cubos, e o fundo (árvores, colinas, montanhas e nuvens) fica em painéis **bem longe**, então ele anda mais devagar sozinho, por causa da perspectiva. A Lex continua presa no "trilho" (só esquerda, direita e pulo), com o **mesmo pulo** do 2D (coyote time, buffer de pulo e altura variável), e tem uma sombrinha embaixo para ajudar a mirar o pouso.

Corra e pule até o portal `return;`. Bata nos blocos `{ }` por baixo para ganhar XP, pegue as gemas e as 3 chaves de código e pise nas joaninhas. Se cair num buraco, você volta para a última bandeirinha. A vida, o XP e o nível continuam na arena seguinte.

**Para ir direto para ela:** abra **https://larissa-ricci.github.io/sobrevivente-da-logica/?fase=trilha**, rode `godot --path . -- --fase=trilha` no computador, ou aperte **F9** durante a arena.

### 🚀 Fase Nave dos Arrays (estilo Space Invaders, em 3D)

| No PC | No celular deitado (botões de toque) |
| --- | --- |
| ![fase Nave dos Arrays em 3D: a Lex no cockpit da nave, um raio brilhante, barreiras { } de cubos, bugs da arena com índices [linha][coluna] e um céu com planetas](docs/imagens/nave-arrays.png) | ![a mesma fase no celular deitado, com setas, botão Atirar e o menu de pausa](docs/imagens/nave-arrays-celular.png) |

Depois dos **Laços** e antes do **Castelo**, a Lex pilota uma **nave 3D esculpida** (fuselagem, asas em flecha, motores com chama; ela aparece sentada no assento do cockpit, de costas, atrás do vidro, com as mãos no manche (cabelo cacheado, fone azul e blusa roxa)) e atira nos bugs que avançam em formação, no estilo *Space Invaders*. A câmera é em perspectiva, atrás e um pouco acima da nave, então dá para ver a profundidade — igual ao visual da Vila e da Trilha. A fase ensina **arrays e matrizes**: cada invasor tem o índice `bugs[linha][coluna]` num `Label3D`, e no começo aparece um cartão: *“um array guarda vários valores em fila; os bugs estão em uma matriz”*. Quando um bug cai, aparece `bugs[2][4] = null`.

- **3 ondas**, cada uma mais rápida. Limpar as 3 volta para a arena já no Castelo, com a mesma vida, XP e nível.
- Tem **barreiras** de cubos 3D em forma de `{ }` que vão quebrando (os cubos somem), e de vez em quando um **bug bônus** (disco voador 3D) atravessa o céu.
- A vida é a mesma barra da HUD. Levar um tiro tira 34 de vida; em 0 aparece o **Fim de jogo**.
- Visual 3D padrão do jogo (`gl_compatibility`, leve na Web e no celular): nave montada com primitivas e a Lex em `Sprite3D`, bugs iguais aos da arena (`Sprite3D` + corpinho), tiros em capsulas brilhantes, campo de estrelas em 3 camadas, planetas e nebulosa com paralaxe de verdade, luz direcional e emissão.

**Controles:** A/D ou setas para ir para os lados; **Espaço** ou **clique esquerdo** para atirar. No celular: setas à esquerda, botão **Atirar** à direita, ou **arraste** o dedo para mover a nave. **Esc** ou **P** (e o botão **II**) abrem a pausa com Tutorial, igual na arena.

**Para ir direto para ela:** abra **https://larissa-ricci.github.io/sobrevivente-da-logica/?fase=nave**, rode `godot --path . -- --fase=nave` no computador, ou aperte **F9** na fase dos Laços.

Quanto mais tempo você sobrevive, mais difícil fica. 🐛

## 🎓 Tutorial da primeira partida

Na **primeira vez** que você joga, logo depois da tela da Fase 1, aparece um tutorial curtinho em 5 passos: **andar**, **girar a câmera**, **ataque automático**, **chute** e **gemas de XP**. Cada passo avança sozinho quando você faz a ação (ou clique em **Próximo** / aperte **Enter**). Enquanto ele roda, só aparecem 2 *bugs de treino* lentos que não tiram vida, e o relógio da fase fica parado.

Os textos mudam conforme o aparelho (teclado e mouse ou tela de toque). **Pular tutorial** (canto de cima, à direita) ou **Esc** encerra na hora. Se o mouse estiver preso, o primeiro Esc só solta o mouse e o segundo pula.

Depois de concluído ou pulado, ele não **abre sozinho** de novo: o jogo grava `[tutorial] visto=true` em `user://configuracoes.cfg` (no navegador, isso fica salvo no próprio navegador). Esse aviso só controla a abertura automática; se o arquivo sumir ou estragar, o tutorial volta a abrir sozinho. **Para rever, a qualquer hora:**
- **Tela de título:** botão grande **Tutorial** embaixo, ao lado de **Jogar** (ou a tecla **T**). O tutorial guiado roda logo depois da tela da Fase 1.
- **Durante o jogo:** **Esc** ou **P** (ou o botão **II** no canto de cima, à direita, embaixo do contador de pergaminhos) abre o **menu de pausa**, com **Continuar** e **Tutorial**. O Tutorial mostra os 5 passos como cartões, com o jogo pausado (**Anterior** / **Próximo** / **Fechar**; Enter avança e Esc fecha). Ao fechar, o jogo volta.
- No navegador: **https://larissa-ricci.github.io/sobrevivente-da-logica/?tutorial=1**; no computador: `godot --path . -- --tutorial`.

**Esc sem conflito:** com o tutorial aberto, o Esc pula o tutorial (ou fecha os cartões); no jogo, o Esc abre ou fecha a pausa. No navegador, se o mouse estiver preso, o primeiro Esc é do próprio navegador e só solta o mouse; o **P** pausa direto.

| Capa com o vídeo de apresentação | Menu de pausa (Esc / P / II) |
| --- | --- |
| ![tela de título com o vídeo da Lex, o título Sobrevivente da Lógica e os botões Jogar e Tutorial](docs/imagens/capa-video.png) | ![menu de pausa com os botões Continuar e Tutorial](docs/imagens/tutorial-pausa.png) |

| Passo 1: andar (PC) | Passo 4: chute (PC) | No celular |
| --- | --- | --- |
| ![caixa do tutorial com as teclas W A S D e as setas desenhadas como teclas](docs/imagens/tutorial-andar.png) | ![passo do chute com a tecla F e um bug de treino chegando](docs/imagens/tutorial-chute.png) | ![tutorial no celular mostrando o botão Chutar](docs/imagens/tutorial-celular.png) |

## 🖼️ Telas de fase

O jogo abre com uma **tela de título**: o **vídeo de apresentação da Lex** roda em loop, mudo, no fundo (quadrado, sem esticar; as laterais ficam com o pôr do sol desfocado). Por cima aparecem o título **Sobrevivente da Lógica** e os botões grandes **Jogar** e **Tutorial**. **Jogar**, **Enter** ou um toque na tela começam o jogo; **Tutorial** ou a tecla **T** pedem o tutorial. Cada fase começa com uma **tela de abertura** feita com as artes da Larissa, explicando o conceito de lógica da fase. O jogo pausa; toque na tela ou aperte uma tecla para continuar.

| Capa no PC (16:9) | Capa no celular deitado (20:9) |
| --- | --- |
| ![capa no desktop com o vídeo da Lex e os botões Jogar e Tutorial](docs/imagens/capa-video.png) | ![capa no enquadramento de celular, com faixas laterais do pôr do sol desfocado](docs/imagens/capa-video-celular.png) |

| Título | Fase 1: Vila das Variáveis | Trilha até o Lago (plataforma) |
| --- | --- | --- |
| ![título](docs/imagens/telas/0_titulo.png) | ![fase 1](docs/imagens/telas/1_vila.png) | ![trilha](docs/imagens/telas/2_trilha.png) |
| **Fase 2: Lago Loop** | **Fase 3: Laços FOR vs WHILE** | **Fase 4: Nave dos Arrays** |
| ![fase 2](docs/imagens/telas/3_lago.png) | ![fase 3](docs/imagens/telas/4_lacos.png) | ![nave](docs/imagens/telas/5_nave.png) |
| **Final: Castelo** |  |  |
| ![final](docs/imagens/telas/5_castelo.png) |  |  |

Para mudar textos, imagens ou quando cada fase começa, edite só `scripts/mundo/dados_fases.gd`.

## 📖 História do Lago Loop

Antes de algumas telas de fase, aparece uma **cena de história em quadros** (estilo HQ), com as artes da Larissa. O jogo pausa. Clique, toque, **Enter** ou **espaço** avançam; **Pular** (ou **Esc**) encerra.

- Ao chegar no **Lago Loop**: a Lex segue a placa, encontra o pescador, ganha a *chave condicional* e aprende **IF/ELSE**.
- Ao sair do Lago: ela atravessa o lago à noite e chega ao portão do castelo.
- Antes do **Castelo**: uma pausa para refletir (o texto já está na arte) e um cartão com o resumo — variáveis, operadores e IF/ELSE.

Cada cena aparece **uma vez**. **Para rever:** `?historia=1` no link ou `-- --historia` no computador. Detalhes em [`docs/historia_lago_loop.md`](docs/historia_lago_loop.md).

![A Lex de costas na vila, com a placa Lago Loop e a legenda da cutscene](docs/imagens/historia-lago-loop.png)

## 🗺️ Tema

O mundo é dividido em áreas inspiradas em conceitos de lógica de programação:

- **Vila das Variáveis**
- **Mercado dos Tipos de Dados**
- **Arena das Operações**
- **Bifurcação Condicional** (se / senão)
- **Lago / Templo dos Laços**
- **Nave dos Arrays** (vetores e matrizes, estilo Space Invaders em 3D)
- **Portão de Entrada / Saída**
- **Castelo do Objetivo Final**

Os chefes serão o **FOR** (guerreiro) e o **WHILE** (mago). Veja os planos em [`docs/ROADMAP.md`](docs/ROADMAP.md) e o design do jogo em [`docs/GDD.md`](docs/GDD.md).

## 🕹️ Controles

- **Teclado e mouse:** WASD ou setas para andar (sempre na direção para onde a câmera olha). **Espaço** pula (uns 1,35 m; pise nos bugs para derrubá-los). **Clique** na tela para prender o mouse e **mexa o mouse** para girar a câmera. **Esc** solta o mouse.
- **Celular / tablet:** metade **esquerda** da tela = joystick para andar; metade **direita** = arraste o dedo para girar a câmera. Embaixo à direita ficam os botões **Pular** e **Chutar**.
- O ataque é automático!
- **Chute (arena 3D):** aperte **F** ou o **botão direito do mouse** (no celular, o botão roxo **Chutar**, embaixo à direita, ao lado do Pular). Ele acerta os bugs a até **2,5 m** dela: tira **3 de vida** (o bug comum cai num chute) e empurra o bug para longe. Recarga de **0,5 s**, com o texto *CHUTE!* e uma barrinha de recarga.
- **Zona segura (laguinho da Vila):** no meio do lago tem um deck de madeira. Ande na água rasa até ele (as pedrinhas mostram o caminho). Os bugs que entram na água afundam e não soltam XP. Para ir direto à Vila: `?fase=vila` no link ou `godot --path . -- --fase=vila`.
- **Pergaminhos (Vila das Variáveis):** pegue os 4 (INT, FLOAT, STRING, BOOLEAN) para terminar a fase. O card fecha com **clique**, **toque** ou **Enter**. A setinha da HUD aponta para o mais próximo (o escondido atrás da barraca só entra na seta depois dos outros, ou quando você chega perto).
- **Pausa:** **Esc** ou **P** (no celular, o botão **II** no canto de cima, à direita): Continuar ou Tutorial. Também funciona na Nave dos Arrays.
- **Nave dos Arrays:** A/D ou setas para mover; **Espaço** ou **clique esquerdo** para atirar. No celular, setas + botão **Atirar**, ou arraste o dedo. Para ir direto: `?fase=nave` ou `godot --path . -- --fase=nave`.
- **Tutorial:** **Enter** = próximo passo; **Esc** = pular. Na tela de título, **T** ou o botão **Tutorial**. Para rever: `?tutorial=1` no link ou `-- --tutorial` no computador (veja [Tutorial](#-tutorial-da-primeira-partida)).
- **Cenas de história:** **Enter** / **espaço** / clique = próximo quadro; **Esc** ou **Pular** = pular a cena. Para rever: `?historia=1` ou `-- --historia` (veja [História do Lago Loop](#-história-do-lago-loop)).
- **Fase de plataforma:** setas ou A/D andam; **Espaço**, W ou ↑ pulam (segure para pular mais alto). No celular aparecem botões: esquerda e direita embaixo à esquerda, pular embaixo à direita.

## 🚀 Como abrir no Godot 4

1. Baixe o **Godot 4.3 ou mais novo** (versão *Standard*, não precisa da .NET) em <https://godotengine.org/download>.
2. Clone este repositório:
   ```bash
   git clone https://github.com/LARISSA-RICCI/sobrevivente-da-logica.git
   ```
3. Abra o Godot, clique em **Importar** e escolha o arquivo `project.godot` da pasta do projeto.
4. Pressione **F5** para jogar.

## 🗂️ Onde fica cada coisa

| Pasta / arquivo | O que tem |
| --- | --- |
| `cenas/mundo/principal.tscn` | A cena do jogo: junta arena, jogadora, spawner, céu, névoa e HUD |
| `cenas/mundo/arena.tscn` + `scripts/mundo/arena.gd` | Chão pixel art, céu de pôr do sol, paredes invisíveis e todos os sprites do cenário (árvores, Vila das Variáveis, tecnologia) |
| `scripts/mundo/mapa_vila.gd` | Mapa da Vila: tamanho da arena, posição das casas, barracas, poço e computadores (e a colisão delas para o spawner) |
| `scripts/mundo/zona_segura.gd` | Medidas do laguinho e do deck (zona segura): quem está na água, no deck, ou é lugar proibido para o spawner |
| `scripts/mundo/dados_pergaminhos.gd` + `pergaminho.gd` + `gerenciador_pergaminhos.gd` | Pergaminhos coletáveis da Vila (posições, cards, objetivo da fase 1) |
| `scripts/ui/card_pergaminho.gd` | Card didático que pausa o jogo ao pegar um pergaminho |
| `cenas/jogador/jogador.tscn` + `scripts/jogador/jogador.gd` | Movimento, vida, XP e nível da protagonista |
| `scripts/jogador/camera_ombro.gd` | Câmera em terceira pessoa (mouse e toque) |
| `cenas/jogador/modelo_personagem.tscn` + `scripts/jogador/modelo_personagem.gd` | **Só a aparência** da personagem: o sprite pixel art (billboard) que escolhe costas/lado/frente, e a sombra |
| `assets/sprites/personagem/` | Os PNGs da personagem e as animações (`personagem_quadros.tres`) |
| `assets/referencias/` | A arte original aprovada (o Godot ignora esta pasta) |
| `cenas/inimigos/` + `scripts/inimigos/bug.gd` | O inimigo Bug |
| `scripts/mundo/dados_fases.gd` | **Os dados de cada fase** (nome, conceito, texto, arte, dicas e quando começa) |
| `scripts/mundo/dados_historias.gd` | Quadros e legendas das cenas de história (Lago Loop e pausa do Castelo) |
| `cenas/ui/cena_historia.tscn` + `scripts/ui/cena_historia.gd` | Cutscene em quadros (pausa o jogo, avança com clique/Enter, botão Pular) |
| `assets/historia/lago_loop/` | Artes da história do Lago Loop (e a dica da chave condicional) |
| `scripts/mundo/gerenciador_fases.gd` | Mostra o título, as cenas de história e a tela de cada fase na hora certa e troca para as fases com cena própria (Trilha e Nave dos Arrays; atalhos F9 e `?fase=`) |
| `scripts/mundo/progresso.gd` | Guarda vida, XP, nível e tempo quando o jogo troca de cena (arena ↔ plataforma) |
| `cenas/plataforma/` + `scripts/plataforma/` | **Fases de plataforma 3D vistas de lado**: `fase_plataforma.gd` (monta a fase 3D a partir do mapa de texto: blocos numa malha só, colisões, fundo em profundidade e câmera lateral), `trilha_ate_o_lago.gd` (o mapa), jogadora (CharacterBody3D travada no plano X/Y), joaninha, bloco `{ }`, gemas/chaves, checkpoint e portal |
| `assets/sprites/plataforma/` | Pixel art da fase de plataforma (tiles, `tiles_3d.png` com os topos dos blocos, personagem pequena, joaninha, camadas do fundo, botões de toque) |
| `cenas/ui/tela_de_fase.tscn` + `scripts/ui/tela_de_fase.gd` | A tela de fase (arte, textos, fade, "toque para continuar") |
| `assets/telas_de_fase/` | As artes da Larissa já recortadas (telas, pergaminhos, miniaturas) |
| `cenas/ui/` + `scripts/ui/` | HUD (vida, XP, tempo, fim de jogo) e joystick virtual |
| `assets/shaders/chao_pixel.gdshader` | O chão em pixel art (grama, paralelepípedo e terra, lendo `assets/texturas/chao/mapa_chao.png`) |
| `assets/sprites/cenario/`, `inimigos/`, `itens/` | Sprites pixel art do cenário, do Bug, do projétil, da gema e dos ícones da HUD |
| `assets/texturas/` | Texturas do chão e o céu panorâmico do pôr do sol |
| `assets/tema_pixel.tres` + `assets/fontes/` | Tema da interface: **Press Start 2P** nos títulos (SIL OFL, `OFL-PressStart2P.txt`) e **Pixel Operator** nos textos corridos (CC0, `CC0-PixelOperator.txt`). Tamanhos da grade, sem suavização, com contorno e sombra. Prints de antes e depois em `docs/imagens/tipografia-antes-*.png` e `tipografia-depois-*.png`. |
| `scripts/ferramentas/` | Ferramentas: **gerar toda a pixel art do cenário** (`gerar_pixel_art.py`), os pergaminhos (`gerar_pergaminhos.py`), recortar os sprites da personagem (`recortar_personagem.py`) e as artes das telas (`recortar_telas_de_fase.py`) o modelo 3D da nave (`gerar_modelo_nave.py`), o sprite da Lex piloto (`gerar_lex_piloto.py`) e a arte da fase (`gerar_nave.py`) e tirar screenshots (`capturar_tela.gd`, `capturar_telas_de_fase.gd`, `capturar_plataforma.gd`, `capturar_nave.gd`) |

### 🌳 Como mudar a pixel art do cenário

Toda a arte do cenário (árvores, barracas, casas, chão, céu, Bug...) é **desenhada por código**, pixel a pixel, em `scripts/ferramentas/gerar_pixel_art.py` (as peças da Vila nova — casas largas, barracas listradas, computador retrô, poço, flores, montanhas roxas e o mapa do chão — ficam em `scripts/ferramentas/gerar_vila_nova.py`, que roda **depois** dele):

1. Mude o que quiser no script: as **cores** ficam no começo (a "PALETA"), e cada objeto tem sua função (`arvore_redonda`, `barraca`, `casa`, `bug`, `ceu`...). Os textos das barracas (`vidas = 3`...) ficam no fim, em `main()`.
2. Rode `python3 scripts/ferramentas/gerar_pixel_art.py` (precisa de `pip install pillow numpy`).
3. Abra o Godot: ele importa as imagens novas sozinho.
4. Onde cada coisa fica e quantas aparecem: `scripts/mundo/arena.gd` (por exemplo `grupos_de_arvores`, `quantidade_flores`). O que se repete muito vira **MultiMesh** (uma cópia da imagem desenhada centenas de vezes de uma vez só), por isso dá para encher o cenário sem pesar.

### 🏞️ Como criar ou mudar uma fase de plataforma

1. O mapa da Trilha fica em `scripts/plataforma/trilha_ate_o_lago.gd`. Cada letra é um bloco de 1 m no mundo 3D (32 px da arte): `#` chão, `=` plataforma, `B` bloco `{ }`, `T` tijolo, `G` gema, `K` chave, `J` joaninha, `C` checkpoint, `P` início, `F` portal. Letras minúsculas são enfeites. A legenda completa fica no começo de `fase_plataforma.gd`. Todas as linhas precisam ter o mesmo tamanho.
2. Para uma fase **nova**: copie `trilha_ate_o_lago.gd` e `cenas/plataforma/trilha_ate_o_lago.tscn` com outro nome, troque o script na cena e coloque a fase na lista de `scripts/mundo/dados_fases.gd` com `"tipo": "plataforma"` e `"cena": "res://cenas/plataforma/<nova>.tscn"`.
3. Teste rápido: `?fase=<id>` no link, `godot --path . -- --fase=<id>`, ou F6 com a cena aberta no editor.
4. A pixel art sai de `python3 scripts/ferramentas/gerar_plataforma.py`; os topos dos blocos 3D (`tiles_3d.png`) saem de `python3 scripts/ferramentas/gerar_plataforma_3d.py`.
5. Todas as fases com `"tipo": "plataforma"` usam o mesmo gerador 3D (`fase_plataforma.gd`), então uma fase nova já nasce em 3D só com o mapa.

### 🎨 Como trocar ou ajustar a arte da personagem

1. Troque `assets/referencias/personagem-turnaround.jpg` (frente, lado e costas lado a lado, fundo cinza liso).
2. Rode `python3 scripts/ferramentas/recortar_personagem.py` (precisa de `pip install pillow numpy`).
3. Abra o Godot: ele importa os PNGs novos sozinho.
4. Para mudar o **tamanho** dela no jogo, mude `pixel_size` do nó `Sprite` em `cenas/jogador/modelo_personagem.tscn`.

## ✍️ Como editar no VS Code

1. Instale o [VS Code](https://code.visualstudio.com/).
2. Instale a extensão **godot-tools** (de *geequlim*) pelo painel de extensões.
3. Abra a pasta do projeto no VS Code (**Arquivo → Abrir Pasta**).
4. Os scripts ficam na pasta `scripts/` e usam **GDScript**, uma linguagem parecida com Python.
5. Para testar, deixe o Godot aberto e aperte **F5** nele depois de salvar no VS Code.

> Dica: para o VS Code ter autocompletar, deixe o Godot aberto com o projeto carregado e configure a extensão para usar o servidor de linguagem do editor (porta 6005).

## 🧪 Como testar

1. Abra o projeto no Godot e aperte **F5**. Aparece a tela de título (o vídeo da Lex, com **Jogar** e **Tutorial**): aperte **Jogar**, **Enter** ou toque para continuar, e depois a tela da Fase 1.
2. Ande com **WASD**: com **W** você vê as costas dela; com **A**/**D** aparece o lado; com **S** ela vem para a câmera e aparece a frente. **Espaço** pula; **F** ou o botão direito chuta os bugs (ou pise neles no pulo).
3. Clique na tela e mexa o mouse: a câmera gira em volta dela. **Esc** solta o mouse.
4. Espere os bugs chegarem: os tiros (diamantes azuis) saem sozinhos; pegue as gemas de XP.
5. Na Vila, pegue os **4 pergaminhos** (o contador no canto mostra 0/4) para ir à Trilha. Se o relógio chegar a 1 minuto ou você chegar ao nível 4 antes, a HUD avisa para coletar os que faltam. Para testar rápido, use `?fase=trilha` ou F9.
6. Deixe a vida acabar para ver a tela de **Fim de jogo** e clique em **Jogar de novo**.
7. **Fase de plataforma:** aperte **F9** na arena (ou use `?fase=trilha` no link) e chegue ao portal: o jogo volta para a arena já na Fase 2 (Lago Loop), com o mesmo nível. Antes da tela da fase, roda a cena de história (se ainda não foi vista).
7b. **Nave dos Arrays:** `?fase=nave` no link ou `godot --path . -- --fase=nave`. Derrube as 3 ondas para ir ao Castelo. No celular, teste o botão **Atirar** e o arrasto.
8. **Teste automático da plataforma 3D**: `godot --headless --fixed-fps 60 --path . --script res://scripts/ferramentas/testar_plataforma.gd` (com `--fixed-fps 60` roda em ~1 s). Ele confere a altura do pulo (igual à do 2D), a plataforma fina `=` (atravessa por baixo e fica em cima), o buraco (tira vida e volta para o checkpoint) e um robô joga a fase até o portal e volta para a arena. Tem que aparecer `TESTE PASSOU`. Print: `xvfb-run godot --path . --script res://scripts/ferramentas/capturar_plataforma.gd -- docs/imagens/plataforma-3d.png 48` (o último número é onde a Lex aparece, em blocos).
8b. **Teste automático dos pergaminhos da Vila**: `godot --headless --path . --script res://scripts/ferramentas/testar_pergaminhos.gd`. Tem que aparecer `TESTE PERGAMINHOS PASSOU`.
8c. **Teste automático da Vila nova**: `godot --headless --path . --script res://scripts/ferramentas/testar_vila_nova.gd` (tamanho da arena, colisão das casas, spawner fora das casas, computadores com dica). Tem que aparecer `TESTE VILA NOVA PASSOU`. Para tirar uma foto da Vila de um ponto de vista livre: `godot --path . --script res://scripts/ferramentas/capturar_vila.gd -- docs/imagens/vila-nova.png 0,6.8,6 0,0,-22 62 0,-0.5`.
8d. **Teste automático do pulo e do pisão na arena**: `godot --headless --fixed-fps 60 --path . --script res://scripts/ferramentas/testar_pulo.gd`. Tem que aparecer `TESTE PULO PASSOU`. Print: `xvfb-run godot --path . --script res://scripts/ferramentas/capturar_pulo_chute.gd -- pulo docs/imagens/pulo-lex.png`.
8e. **Teste automático do chute**: `godot --headless --path . --script res://scripts/ferramentas/testar_chute.gd`. Tem que aparecer `TESTE CHUTE PASSOU`. Print: `xvfb-run godot --path . --script res://scripts/ferramentas/capturar_pulo_chute.gd -- chute docs/imagens/chute-lex.png`.
8f. **Teste automático da Nave dos Arrays**: `godot --headless --fixed-fps 60 --path . --script res://scripts/ferramentas/testar_nave.gd`. Ele confere o movimento da nave, o tiro que derruba um invasor, a troca de onda e a volta para o Castelo, e que levar um tiro tira vida (em 0 aparece o Fim de jogo). Tem que aparecer `TESTE PASSOU`. Print: `xvfb-run godot --path . --script res://scripts/ferramentas/capturar_nave.gd -- docs/imagens/nave-arrays.png`.
9. Para testar o toque no PC: exporte para Web e use o "modo celular" das ferramentas de desenvolvedor do navegador (F12).

## ▶️ Como rodar

- **No editor:** abra o projeto e aperte **F5**.
- **No navegador (Web):** menu **Projeto → Exportar…**, escolha o preset **Web** e clique em **Exportar Projeto**. Depois sirva a pasta exportada com um servidor local (por exemplo `python3 -m http.server`) e abra `localhost:8000`.

## 🌐 Versão para navegador (Web) e GitHub Pages

| Tela de título no navegador | Jogando no celular (joystick à esquerda) |
| --- | --- |
| ![título no navegador](docs/imagens/jogo-no-navegador-titulo.png) | ![jogo no celular](docs/imagens/jogo-no-navegador-celular.png) |

- **O que é o export Web:** o Godot transforma o jogo em arquivos que o navegador entende: `index.html` (a página), `index.js` + `index.wasm` (o motor do Godot compilado para WebAssembly) e `index.pck` (as cenas, scripts e imagens do jogo). Não precisa instalar nada para jogar.
- **Por que "sem threads":** a versão Web com threads exige que o servidor envie os cabeçalhos especiais COOP/COEP, e o GitHub Pages não deixa configurar isso. O preset `Web` do `export_presets.cfg` usa `thread_support=false`, que roda em qualquer navegador e no GitHub Pages.
- **Ajuste só para a Web** (`project.godot`, linhas com `.web`): no Godot 4.3 sem threads, cenas com mais de ~1000 objetos 3D ficavam sem desenhar nada (bug conhecido, issue #96968). Por isso `threaded_cull_minimum_instances.web` está bem alto. O MSAA também fica desligado na Web, para ficar mais leve no celular.
- **Como a publicação funciona:** o workflow `.github/workflows/publicar-web.yml` roda sozinho a cada `git push` na branch `feature/3d-terceira-pessoa`. Ele exporta o jogo numa máquina do GitHub e coloca o resultado na branch `gh-pages`, que o GitHub Pages mostra no link acima. Leva uns 2 minutos; dá para acompanhar na aba **Actions** do repositório. Quando o jogo for para a `main`, é só trocar o nome da branch no workflow.
- **Para exportar no seu PC:** no Godot, vá em *Projeto → Exportar → Web → Exportar Projeto*. Os arquivos vão para `export/web/`, que o Git ignora. Para testar, rode `python3 -m http.server` dentro dessa pasta e abra `http://localhost:8000`. Abrir o `index.html` direto com dois cliques não funciona.
- **A branch `gh-pages` não deve ser editada à mão:** ela é apagada e recriada a cada publicação.

## 🤝 Como contribuir / fluxo de trabalho

- Cada mudança entra por **Pull Request**.
- Cada commit explica **o que** mudou e **por quê**.
- O histórico de mudanças fica no [CHANGELOG.md](CHANGELOG.md).

## 📄 Licença

[MIT](LICENSE)
