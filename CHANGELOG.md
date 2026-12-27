# Changelog

Todas as mudanças importantes deste projeto serão documentadas neste arquivo.

O formato é baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/),
e este projeto adere ao [Versionamento Semântico](https://semver.org/lang/pt-BR/).

## [Unreleased]

### Alterado
- **Hand-Painted 2D, segunda leva: mapa, trilha, nave e HUD** (27/12/2026, continuação do pedido da Larissa de levar o visual de pintura digital para o jogo inteiro).
  - **Mapa da Jornada:** o fundo pixel art virou uma pintura de conto de fadas inspirada no "Mapa da Lógica de Programação", com a trilha de terra ligando a Vila das Variáveis, a Trilha até o Lago, o Lago Loop, o Templo dos Laços, a Nave dos Arrays (numa noite estrelada), as ilhas flutuantes dos Ares e o Castelo do Algoritmo no alto. As paradas agora são os próprios desenhos pintados (continuam clicáveis). Título em faixa azul-noite com borda dourada, placas e painel de baixo em pergaminho arredondado com borda dourada, botões arredondados, estrelas e cadeados dourados pintados e letras Lilita One + Poppins.
  - **Trilha até o Lago:** panorama pintado ao fundo (céu de pôr do sol, montanhas, colinas e árvores), chão de grama e terra pintados à mão, pontes de madeira e blocos de pedra pintados, árvores pintadas no cenário e alguns enfeites pintados ao fundo. Pulo, plataformas, joaninhas e portal continuam iguais.
  - **Nave dos Arrays:** céu espacial pintado à mão, com nebulosa, estrelas brilhantes e planetas de conto de fadas, e a grade da pista mais suave. A Lex continua sentada no cockpit e a jogabilidade não mudou.
  - **HUD:** barras de vida e XP com cantos arredondados e borda dourada sobre um painel azul-noite translúcido, caixa de missão e caixa de código do chefe arredondadas com borda dourada, botão de pausa e painel de pausa no mesmo estilo.
  - Arte nova em `assets/cenarios/handpainted/` (`mapa_fundo.png`, `mapa_estrela.png`, `mapa_cadeado.png`, `trilha_fundo.png`, `trilha_tiles.png`, `nave_ceu.png`).

- **Cenários Hand-Painted 2D** (26/12/2026, pedido da Larissa: mudar o visual do jogo inteiro para pintura digital, com texturas artesanais e clima de conto de fadas).
  - **Céu e chão pintados** na Vila das Variáveis, no Lago Loop, nos Laços de Repetição, na Fase dos Ares e no Castelo do Algoritmo. O céu vira um panorama pintado à mão e o chão recebe a textura da fase (`assets/shaders/chao_pintado.gdshader`), repetida sem emenda.
  - **Lago, Laços e Castelo** ganham cenário próprio: a decoração da Vila fica escondida e entram a pintura da fase em pé ao fundo e enfeites pintados (lampiões, juncos, árvores, colunas, tochas e pinheiros). O laguinho da Vila fica desligado nessas fases, para os bugs não afundarem num lago invisível.
  - **Fase dos Ares:** ilhas com grama e rocha pintadas, mar de nuvens pintado, moinho e árvores em pintura. A jogabilidade, as missões e os chefes continuam iguais.
  - Arte em `assets/cenarios/handpainted/`. Código: `scripts/mundo/cenario_pintado.gd`, `scripts/mundo/arena.gd`, `scripts/mundo/zona_segura.gd` e `scripts/ares/fase_ares.gd`. Fotos: `scripts/ferramentas/capturar_pintado.gd`.

- **Capa do jogo em tela inteira e telas de fase renovadas** (26/12/2026, pedido da Larissa: "que capa zoada? Melhora, deixa ela a tela inteira, não precisa usar essas mesmas colorimetrias, essas mesmas letras").
  - **Capa em tela cheia:** o vídeo de apresentação quadrado não fica mais numa caixa no meio com laterais borradas. Ele ocupa a tela toda: no computador fica à direita, e as laterais são continuadas com as próprias cores das bordas do vídeo (shader `assets/shaders/capa_video.gdshader`), sem faixas. No celular em pé, o vídeo ocupa a largura e continua para cima e para baixo. Funciona em 16:9, 20:9 e retrato sem distorcer.
  - **Letras novas:** títulos em **Lilita One** (arredondada e forte) e textos em **Poppins**, com todos os acentos do português: o **Ó** de "LÓGICA" tem a mesma altura e o mesmo peso das outras letras. As fontes vão junto no repositório (`assets/fontes/`, licença OFL).
  - **Cores novas:** "SOBREVIVENTE" branco, "DA LÓGICA" dourado, risquinho ciano embaixo e botões arredondados: **Jogar** rosa-magenta, **Mapa** e **Tutorial** violeta-escuro com borda ciano. O botão **Mapa** do Mapa da Jornada foi mantido.
  - **Telas de fase:** arte de cada fase em tela cheia, degradê escuro embaixo, a mesma tipografia nova, conceito em ciano, lista da **MISSÃO** em dourado e um botão grande **Começar**. No celular em pé, o botão vai para baixo do texto. Corrigido também o cartão da Vila, que ficava largo demais e cortava o começo do título.
  - Prints: `docs/imagens/capa-nova.png`, `docs/imagens/capa-fase-nova.png` e `docs/imagens/telas/`.

### Adicionado
- **Fase dos Ares (POO: classe, encapsulamento, herança e polimorfismo)** (26/12/2026, ideia da Larissa: o episódio "Lex em Loop na Fase dos Ares"). Entra como **Fase 5**, depois da Nave dos Arrays e antes do Castelo do Algoritmo. É uma cena própria, em arena 3D livre com a mesma Lex, câmera e controles da Vila.
  - **Ilhas flutuantes:** ilha central e 4 ilhas em volta, ligadas por pontes de corda, num céu de pôr do sol (azul, lilás e laranja) com sol no horizonte e mar de nuvens. Muretas e corrimãos invisíveis evitam quedas; se a Lex cair mesmo assim, uma rede de vento traz ela de volta.
  - **Vento:** moinhos girando, 8 **Cristais de Vento** ciano, 4 **correntes de ar** em espiral que levam a Lex para cima, rajadas de vento de vez em quando (com riscos de vento), o símbolo do infinito no céu e um **Portal de Vento** que abre quando o Tornadinho cai.
  - **POO de verdade no código:** `class_name InimigoAr` é o molde, com `nome`, `tipo = "Ar"`, `vida`, `atacar()` e `receber_dano(dano)`, que recusa `dano <= 0`. **Brisa** (nuvenzinha brava que solta rajada e empurra a Lex) e **Rajada** (pássaro de vento que voa em zigue-zague e lança pena cortante) herdam dele. Em cima de cada inimigo aparece a etiqueta `Brisa : Inimigo` / `Rajada : Inimigo`.
  - **Missão:** coletar 6 Cristais de Vento, derrotar 12 inimigos do ar e derrotar o chefe **Tornadinho**, que só aparece depois dos outros objetivos.
  - **Tornadinho** (mini tornado com rosto bravo): com o **escudo de cadeado** ligado, o tiro automático é bloqueado (X vermelho e "VALOR INVÁLIDO! (dano <= 0)"); o chute (F / botão direito / Chutar) ou o pisão quebra o cadeado. De tempos em tempos aparece `for inimigo in inimigos: inimigo.atacar()` e ele chama uma Brisa e uma Rajada: cada um ataca do seu jeito (RAJADA!, PENA CORTANTE!, REDEMOINHO!). Também puxa a Lex e solta um redemoinho avisado no chão: pule ou saia do círculo.
  - **Tela de abertura** com a explicação de POO e a missão. **Mapa da Jornada:** nova parada "Fase dos Ares" (ilha flutuante com moinho) entre a Nave e o Castelo; ao vencer o Tornadinho, a Lex anda pelo mapa até o Castelo.
  - Atalhos: `?fase=ares` / `--fase=ares` e `?fase=ares&chefe=1` / `-- --fase=ares --chefe`.
  - Código: `cenas/ares/fase_dos_ares.tscn`, `scripts/ares/` (`inimigo_ar.gd`, `brisa.gd`, `rajada.gd`, `tornadinho.gd`, `fase_ares.gd`). Teste: `scripts/ferramentas/testar_ares.gd`. Prints: `docs/imagens/fase-ares.png`, `docs/imagens/chefe-ares.png`, `docs/imagens/mapa-jornada-ares.png`. O teste da Nave foi ajustado: depois da Nave agora vem a Fase dos Ares.

- **Mapa da Jornada** (26/12/2026, pedido da Larissa: um mapa estilo overworld, como no Mario World, mostrando para onde a Lex vai depois de cada fase). Inspirado na arte "Mapa da Lógica de Programação".
  - Mapa de cima em pixel art: grama, laguinhos, arvorezinhas e uma trilha de terra ligando as 6 paradas, cada uma com seu desenho: **Vila das Variáveis**, **Trilha até o Lago** (placa `return;`), **Lago Loop** (lago com píer e semáforo), **Templo dos Laços**, **Nave dos Arrays** (portal espacial) e o **Castelo do Algoritmo** no alto. Faixa de título "MAPA DA LÓGICA DE PROGRAMAÇÃO" e, embaixo, um cartão com o nome da fase escolhida, o conceito e os botões **Jogar Fase** e **Voltar ao Menu**.
  - Fase concluída ganha estrelinha dourada; a próxima fica liberada com brilho pulsando; as seguintes ficam apagadas, com cadeado.
  - **Entre as fases:** ao terminar uma fase, em vez de pular direto para a próxima, o jogo abre o mapa e a Lex anda pela trilha até a fase nova, com o aviso "Nova fase desbloqueada: ...!". A vida, o XP e o tempo da partida continuam valendo.
  - **No título:** botão **Mapa** (ou tecla M) ao lado de Jogar e Tutorial. Pelo mapa dá para jogar de novo qualquer fase já liberada.
  - **Controles:** clique ou toque numa parada; setas ou A/D passeiam pelas fases liberadas; Enter/Espaço joga; Esc volta ao menu. No celular em pé o mapa é reduzido e centralizado.
  - **Progresso salvo** em `user://configuracoes.cfg` (seção `[jornada]`): fases concluídas e até onde a jornada foi liberada.
  - **Atalho:** `?mapa=1` ou `--mapa` abre o mapa direto; `?mapa=1&desbloqueadas=4` (ou `--desbloqueadas=4`) mostra o mapa com 4 fases liberadas, só para olhar, sem gravar. Os atalhos `?fase=`, `?chefe=1`, `?tutorial=1` e `?historia=1` continuam iguais.
  - Código: `cenas/ui/mapa_jornada.tscn`, `scripts/ui/mapa_jornada.gd`, `scripts/mundo/progresso_jornada.gd`; arte gerada por `scripts/ferramentas/gerar_mapa_jornada.py`. Teste: `scripts/ferramentas/testar_mapa.gd`. Prints: `docs/imagens/mapa-jornada.png`, `mapa-jornada-progresso.png`, `mapa-jornada-celular.png`, `mapa-jornada-titulo.png`.
- **Missões e um chefe por fase** (07/12/2026, pedido da Larissa: quem joga não sabia qual era o objetivo e os conceitos ficavam só nos cartões).
  - **Checklist de MISSÃO na HUD** (canto esquerdo), com 2 a 4 objetivos que se marcam sozinhos. Os mesmos objetivos aparecem na tela de apresentação da fase. Ao cumprir um, sai o aviso *Objetivo cumprido!*. A fase só termina quando tudo estiver feito.
    - **Vila:** pegue os 4 pergaminhos, chegue ao nível 3, derrote o chefe.
    - **Trilha:** chegue ao portal `return;` (as gemas e as 3 chaves são opcionais).
    - **Lago:** sobreviva 45 s, derrote 15 bugs, derrote o chefe.
    - **Laços:** sobreviva 45 s, derrote 20 bugs, derrote o chefe.
    - **Nave:** limpe as 3 ondas, acerte o disco bônus (opcional), destrua a nave-mãe.
    - **Castelo:** sobreviva 40 s, derrote 20 bugs, derrote o chefe final. Ao vencer: *Você venceu!*
  - **Um chefe em cada fase (menos a Trilha)**, chamado quando os outros objetivos acabam, com aviso *CHEFE: nome*, barra de vida grande no topo e um painel embaixo com a regra e o código do momento. Os chefes são joaninhas 3D low-poly grandes, com brilho e escudo, e avisam antes de atacar (faixa vermelha no chão antes da investida). O conceito vira mecânica:
    - **Vila: Bug Sem Tipo** (tipos): o escudo pede um tipo (`int`, `String`, `float`, `bool`). Toque na bolinha com um valor desse tipo (`42`, `"oi"`, `3.14`, `true`...) para abrir o escudo por 6 s. Tipo errado cura o chefe.
    - **Lago: Condicional** (`if/else`): com escudo **verde** (`true`) ele leva chute. Com escudo **vermelho** (`false`), o `else` solta ondas de choque no chão: pule para desviar. Chutar no vermelho devolve dano.
    - **Laços: Loop Infinito** (`for`/`while`): primeiro um `for` chama exatamente 5 clones roxos (`clone[0..4]`) com contador na tela. Derrotados todos, entra o `while`: o chefe fica vulnerável, mas solta anéis de tiros. Na metade da vida, um novo `for` com 3 clones.
    - **Nave: Nave-mãe dos Arrays** (índices): `chefe[0..4]`. Só o segmento do índice pedido leva dano; acertar outro mostra *Índice errado!*. Cada segmento destruído vira `null`.
    - **Castelo: O Algoritmo** (revisão): passa por tipo, `if`, laço e índice (`pilares[i]`), uma etapa a cada quarto da vida.
  - No celular tudo funciona com os botões **Pular** e **Chutar** e o joystick (as bolinhas e pilares se ativam encostando).
  - **Atalho para testar o chefe:** `?chefe=1` (junto com `?fase=`, por exemplo `?fase=lago&chefe=1`) ou `--chefe`. Sem `fase`, vai para o chefe da Vila.
  - Código: `scripts/mundo/dados_missoes.gd`, `gerenciador_missoes.gd`, `scripts/chefes/chefe_arena.gd` e a nave-mãe em `scripts/nave/fase_nave.gd`. Testes novos: `testar_missoes.gd` e `testar_chefes.gd` (`testar_pergaminhos.gd` e `testar_nave.gd` foram atualizados). Prints: `docs/imagens/missoes.png`, `missoes-tela.png`, `chefe-vila.png`, `chefe-lago.png`, `chefe-lago-celular.png`, `chefe-lacos.png`, `chefe-nave.png`, `chefe-castelo.png`.
- **Fase 4: Nave dos Arrays** (30/11/2026, pedido da Larissa): um *Space Invaders* em pixel art, no estilo Atari, entre os Laços e o Castelo. Ensina **arrays e matrizes**.
  - A Lex pilota uma navezinha (ela aparece no cockpit) e atira nos bugs que descem em uma grade 5×8. Cada invasor tem o índice `bugs[linha][coluna]`. No começo, um cartão explica: *um array guarda vários valores em fila; os bugs estão em uma matriz*. Ao acertar, aparece `bugs[2][4] = null`.
  - **Controles:** A/D ou setas para os lados; **Espaço** ou **clique esquerdo** para atirar (ação `atirar`). No celular: setas, botão **Atirar** e arrasto. **Esc** / **P** / **II** abrem a pausa com Tutorial.
  - 3 ondas cada vez mais rápidas, barreiras de blocos `{ }` que se quebram, um *bug bônus* (disco) de vez em quando, pontos na HUD e a mesma barra de vida (34 de dano por tiro; em 0, Fim de jogo). Ao limpar as 3 ondas, a partida volta para a arena já no Castelo, com vida/XP/nível.
  - Visual: paleta curta, pixels quadradões, céu com estrelas em parallax e *scanlines* leves.
  - Arte gerada em `scripts/ferramentas/gerar_nave.py`. Código: `scripts/nave/fase_nave.gd`, `estrelas.gd`. Atalho: `?fase=nave` / `--fase=nave`. Teste: `testar_nave.gd`. Prints: `docs/imagens/nave-arrays.png` e `nave-arrays-celular.png`.

### Alterado
- **História do Lago avança com toque e clique** (07/12/2026): o fundo da cena de história segurava o clique/toque, e no celular não dava para passar os quadros (só pelo botão Pular). Agora um toque em qualquer lugar avança (`cenas/ui/cena_historia.tscn`).
- **Lex sentada de verdade no cockpit** (05/12/2026, pedido da Larissa: no close-up ela parecia em pé dentro da capota). A nave ganhou um assento de piloto 3D (encosto, apoio de cabeça e laterais na paleta roxo e dourado) e um painel à frente, com telas brilhantes e manche. A Lex passou a usar um sprite novo, vista de costas e só do busto — cabeça, ombros, tronco e braços no manche; as pernas ficam atrás do encosto (`assets/sprites/nave/lex_piloto.png`, gerado em `gerar_lex_piloto.py` a partir da arte oficial `costas.png`, na mesma densidade de pixel). Ela se inclina junto com a nave. Prints atualizados: `docs/imagens/nave-modelo.png`, `nave-arrays.png`, `nave-arrays-celular.png`. A arte da TelaDeFase (`fase_nave_dos_arrays.png` e `docs/imagens/telas/5_nave.png`) foi refeita com a Lex sentada.
- **Modelo 3D da nave da Lex** (05/12/2026, pedido da Larissa: a caracterização da nave estava feia, feita de caixas roxas). A geometria do *Space Invaders* continua, mas a nave passou a ser um modelo low-poly esculpido (fuselagem loftada, asas em flecha, canards, deriva, bolha de vidro, bocais com chama), na paleta da Lex (roxo, dourado e ciano). A Lex aparece sentada no cockpit, vista de costas e coberta em parte pelo vidro. A nave se inclina ao ir para os lados, flutua um pouco e os motores pulsam. A arte da TelaDeFase (`fase_nave_dos_arrays.png`) foi refeita a partir de um render 3D da cena (no lugar da ilustração Atari 2D). Close-up: `docs/imagens/nave-modelo.png`. Gerador: `scripts/ferramentas/gerar_modelo_nave.py`.
- **Nave dos Arrays em 3D** (30/11/2026, pedido da Larissa: a geometria pode ser a do *Space Invaders*, mas a estética tem que ser o 3D padrão da Vila e da Trilha, não o Atari 2D). A jogabilidade, os controles, o HUD, o cartão de arrays, as 3 ondas, o fluxo de vitória/derrota, a ordem das fases, o atalho `?fase=nave` e o menu de pausa continuam iguais.
  - A fase passou de `Node2D` para `Node3D`, com câmera em perspectiva atrás/acima da nave. A nave é um modelo de primitivas com a Lex visível no cockpit (`Sprite3D`, a mesma arte da arena). Os bugs são os da arena (`Sprite3D` + volume baixo-poli) com o índice `bugs[linha][coluna]` em `Label3D`. As barreiras `{ }` são cubos 3D que somem ao levar tiro. Os tiros são cápsulas brilhantes (emissão). O fundo tem campo de estrelas em 3 camadas, planetas e nebulosa, com luz direcional e emissão.
  - Saíram as *scanlines* e o céu 2D. Código: `scripts/nave/fase_nave.gd`, `estrelas.gd`. Teste: `testar_nave.gd` (agora confere `Node3D` / `Area3D`). Prints atualizados: `docs/imagens/nave-arrays.png` e `nave-arrays-celular.png`.
- **Capa com o vídeo de apresentação da Lex** (30/11/2026, a pedido da Larissa): a tela de título deixou de ser o avatar ampliado e passou a usar o vídeo de apresentação (42 s, em loop).
  - O vídeo entra **inteiro**, em quadrado, sem esticar (modo "contain"). Nas laterais (16:9 e 20:9) fica uma versão desfocada e escurecida do pôr do sol.
  - Por cima: título grande **SOBREVIVENTE DA LÓGICA**, subtítulo, e botões grandes **Jogar** e **Tutorial** (fáceis de tocar no celular deitado). **Jogar**, **Enter** ou um toque começam; **Tutorial** ou a tecla **T** pedem o tutorial.
  - Formato **Ogg Theora** (`.ogv`, o único que o `VideoStreamPlayer` do Godot toca), 720×720 a 12 fps, **sem áudio** (~4,3 MB). A voz da Lex fica no MP4 original (arquivo privado); a capa roda muda porque os navegadores bloqueiam autoplay com som e o vídeo entra em loop. Não havia música de terceiros.
  - Se o vídeo não carregar, a capa mostra o primeiro quadro no mesmo encaixe.
  - Arquivos: `assets/video/apresentacao_lex.ogv`, `fundo_capa.jpg`, `capa_poster.jpg`. Conversão: `scripts/ferramentas/gerar_video_capa.sh`. Prints: `docs/imagens/capa-video.png` (16:9) e `docs/imagens/capa-video-celular.png` (20:9).

### Adicionado
- **Pulo e pisão na arena 3D** (30/11/2026, a pedido da Larissa): na Vila (e nas outras arenas) a Lex **não pulava** — o pulo existia só nas fases de plataforma, e a tecla Espaço estava no mesmo mapeamento que o W (andar para frente).
  - Pulo com a ação nova **`pular_arena`** (só o **Espaço**). O W e a seta para cima continuam só andando. Nas fases de plataforma o pulo segue na ação `pular` (Espaço, W ou ↑).
  - Altura de uns **1,35 m**, com gravidade, sem pulo duplo. Funciona também na água rasa e no deck do laguinho.
  - **Pisão:** caindo em cima de um bug, ele leva **3 de dano** (o bug comum cai) e ela dá um pulinho, com faísca e o texto *PISÃO!*.
  - No celular, botão de toque **Pular** ao lado do **Chutar** (embaixo à direita).
  - Teste: `scripts/ferramentas/testar_pulo.gd`. Print: `docs/imagens/pulo-lex.png`.

### Alterado
- **Chute da arena mais visível e mais útil** (30/11/2026): o alcance foi de 1,5 m para **2,5 m** e o dano de 2 para **3** (um chute derruba o bug comum). A Lex se agacha e avança, sai um arco de faíscas, o texto *CHUTE!* flutua no acerto e uma barrinha (ou o botão escurecido, no celular) mostra a recarga de 0,5 s.
  - A dica da HUD embaixo da tela (e outros textos da interface) deixou de “comer” o botão direito do mouse (`mouse_filter` ignore).
  - O tutorial e a dica da HUD agora ensinam **Espaço: pular**.
  - Teste atualizado: `testar_chute.gd`. Print: `docs/imagens/chute-lex.png`.
- **Fases de plataforma agora são 3D vistas de lado (2.5D, estilo plataforma antigo)** (30/11/2026, a pedido da Larissa). A Trilha até o Lago foi convertida, com o **mesmo mapa**, as mesmas gemas, chaves, blocos `{ }`, joaninhas, checkpoints e portal, e o mesmo fluxo (tela da fase antes; no portal, volta para a arena já no Lago Loop com vida, XP e nível).
  - **Mundo 3D:** chão com 3 m de fundo (topo de grama, frente e laterais de terra), tijolos e blocos `{ }` como cubos, plataformas `=` como pontes finas. Todos os blocos viram **uma malha só** (1 desenho na placa de vídeo), com a textura pixel art em filtro *nearest* e uma "luz" simples pintada em cada face (topo mais claro, lateral mais escura), sem sombras em tempo real: fica leve no navegador e no celular.
  - **Fundo em profundidade:** nuvens, montanhas, colinas e árvores ficam em painéis a 36 m, 59 m, 119 m e 223 m da câmera, e o parallax sai da própria perspectiva (mesma velocidade do parallax 2D antigo). Enfeites (árvores, arbustos, flores, tufos, a placa "Lago") ficam espalhados na profundidade da trilha, na frente e atrás da Lex.
  - **Jogadora:** `CharacterBody3D` travada no plano X/Y, com os **mesmos números** do 2D convertidos para metros (32 px = 1 m): mesma velocidade, gravidade, altura de pulo (~3,5 blocos), coyote time, buffer de pulo e altura variável. A Lex é a mesma folha de pixel art (parada, andando, pulando, caindo) em `Sprite3D`, virando para o lado em que anda, com sombra no chão.
  - **Plataformas finas `=`:** como o 3D do Godot não tem colisão "de mão única", a jogadora só enxerga essas plataformas quando está caindo e por cima delas.
  - **Câmera:** perspectiva com lente fechada (35°), a ~18 m, olhando 9° de cima, seguindo suave com zona morta na vertical e sem passar das pontas do mapa.
  - **Controles iguais:** setas/A/D, Espaço/W/↑ e os botões de toque.
  - As cenas e os scripts 2D foram **substituídos** (os mesmos arquivos agora são 3D); a versão 2D continua no histórico do Git.
  - Teste novo: `scripts/ferramentas/testar_plataforma.gd` (pulo, plataforma fina, buraco/checkpoint e robô até o portal). Print: `docs/imagens/plataforma-3d.png` e `docs/imagens/plataforma-3d-celular.png`. Atlas novo: `assets/sprites/plataforma/tiles_3d.png` (`gerar_plataforma_3d.py`).
- **Vila das Variáveis reprojetada a partir da referência da Larissa** (30/11/2026): vila ao pôr do sol, maior e mais cheia, fiel à imagem que ela mandou.
  - **Área jogável maior:** 140 m x 140 m (antes 100 m x 100 m). Paredes em ±69,5 m, spawner até 66 m, borda de árvores e chão acompanhando.
  - **Praça redonda de paralelepípedo** à frente do começo, com poço (sólido), canteiros, bancos e lampiões acesos; **trilhas de terra** ramificando (entrada, oeste, leste, lago, sudoeste e atrás das casas).
  - **Barracas** com toldo listrado de branco, maiores e rodeando a praça (sem cerca na frente). Mantivemos os nomes educativos, nas cores da referência: vermelha = INT (Potions), verde = STRING (Goods), azul = FLOAT, laranja = BOOLEAN (Provisions).
  - **Casas enxaimel maiores e mais perto** (14 no total), com floreiras, vasos e lampiãozinho; 3 modelos novos (`casa_larga_*`, `casa_vermelha`). Casas, barracas e poço têm colisão.
  - **Computadores retrô** com terminal `>_` no gramado: brilho verde pulsando e dica de código quando a Lex chega perto (`> int vidas = 3`, `> String nome = "Lex"`). Os servidores e monitores antigos saíram da vila; os símbolos `{ }` ficam só nos campos de fora.
  - **Natureza:** árvores floridas grandes (rosas e laranjas) em lugares fixos, pinheiro na placa de entrada, fileira de árvores redondas atrás das casas, **campos de flores densos** (tremoços, margaridas, moitas floridas) e grama alta nas bordas das trilhas — tudo em MultiMesh (~7.400 cópias em 44 lotes, só ~130 nós no cenário).
  - **Chão com variação:** manchas grandes de tom, grama mais escura em manchas e **borda suave** (quadriculada) entre grama e terra; o paralelepípedo mantém o contorno. Mapa novo de 192 m (`mapa_chao.png`) e terra mais quente.
  - **Pôr do sol:** montanhas roxas nevadas no horizonte, névoa rosada, colinas e nuvens tingidas, tom quente em todas as artes (`LUZ_POR_DO_SOL`) e halos nos lampiões. O céu, a névoa e um sol baixo passaram para `arena.tscn`, então **o editor do Godot também mostra o clima da Vila** (conferido no 4.5.1).
  - **Lago ampliado** no canto sudeste: elipse de 17 m x 12 m (antes 7 m x 5,5 m), centro em (34, 26), deck com raio 2,6 m, trilha de 9 pedrinhas, taboas, flores, árvores em volta, banco, lampião e placa. Brilhos rosados do céu na água. A ilha segura e a regra de afogar continuam iguais.
  - **Pergaminhos reposicionados:** INT na entrada (perto da placa), STRING na trilha da praça até o lago, FLOAT no deck, BOOLEAN escondido atrás da barraca BOOLEAN (pista na borda leste) e o bônus CONSTANTE atrás da casa do canto oeste.
  - O spawner agora também evita nascer dentro de casas, barracas e do poço.
  - Arquivos novos: `scripts/mundo/mapa_vila.gd`, `scripts/ferramentas/gerar_vila_nova.py`, `capturar_vila.gd`, `testar_vila_nova.gd`. Prints: `docs/imagens/vila-nova.png`, `vila-nova-lago.png`, `vila-nova-jogo.png`.

### Adicionado
- **Tutorial sempre acessível + menu de pausa** (30/11/2026, pedido da Larissa).
  - **Tela de título:** botão **Tutorial** (ou tecla T); roda o tutorial guiado depois da tela da Fase 1. Desde 30/11/2026 o botão fica grande, ao lado de **Jogar**, na capa com o vídeo.
  - **Menu de pausa** na arena (`scripts/ui/menu_pausa.gd`): **Esc** ou **P**, ou o botão **II** no canto de cima, à direita. Tem **Continuar** e **Tutorial**; o Tutorial mostra os 5 passos como cartões com o jogo pausado (Anterior / Próximo / Fechar) e, ao fechar, volta para o jogo.
  - O aviso `visto` em `user://configuracoes.cfg` agora só decide a abertura **automática**; os botões funcionam sempre. Um arquivo que falta ou está estragado conta como "não viu".
  - **Esc:** no tutorial pula (ou fecha os cartões); no jogo solta o mouse e abre ou fecha a pausa. A dica da HUD foi atualizada ("Esc ou P: pausa (solta o mouse) e Tutorial"; no celular, "II: pausa e Tutorial"). A pausa não abre por cima das telas de fase, das histórias, dos cards, do tutorial nem do Fim de jogo.
  - `testar_tutorial.gd` agora também testa a pausa (Esc/P, relógio parado), os cartões com `visto=true` e com o arquivo estragado, e o botão do título.
- **Pergaminhos de tipos de variáveis como objetivo da Vila** (30/11/2026, a pedido da Larissa): a Fase 1 termina quando ela coleta os 4 pergaminhos (INT, FLOAT, STRING e BOOLEAN), não mais aos 60 s ou no nível 4.
  - Cada um é um Sprite3D em pixel art que flutua, gira e brilha. Ao pegar, o jogo pausa e mostra um card curto com a fonte do jogo (ex.: `INT: número inteiro. vidas = 3`). Fecha com clique, toque ou Enter.
  - A HUD ganha o contador **Pergaminhos 0/4** e uma setinha discreta apontando para o mais próximo.
  - **Onde ficam:** INT na entrada da vila (perto da placa); STRING no caminho do laguinho; FLOAT no deck da ilha segura; BOOLEAN escondido atrás da barraca BOOLEAN, com brilho e faíscas na borda. A seta só aponta para o escondido depois dos outros 3 (ou quando ela chega a 10 m). O card dele diz *“Explorar compensa!”*.
  - Se o tempo ou o nível da Trilha chegarem antes, a HUD avisa *“Colete os pergaminhos que faltam!”* e a fase continua.
  - Só aparecem na fase da Vila (as outras arenas reaproveitam o cenário, mas sem os pergaminhos). Não atrapalham o tutorial: só ficam coletáveis depois que ele termina.
  - Começo mais calmo: nos primeiros ~20 s da Vila (depois do tutorial) o spawner fica mais lento.
  - Pergaminho **bônus CONSTANTE** atrás das casas do oeste: não entra no 0/4 e dá 5 de XP. Plaquinhas de dica na vila (“Variável guarda um valor”, tipos, “Explore a vila!”).
  - Arte gerada em `scripts/ferramentas/gerar_pergaminhos.py`. Código: `dados_pergaminhos.gd`, `pergaminho.gd`, `gerenciador_pergaminhos.gd`, `card_pergaminho.gd`. Teste: `testar_pergaminhos.gd`. Print: `docs/imagens/pergaminhos-vila.png`.
  - Para ir direto à Vila: `?fase=vila` no link ou `godot --path . -- --fase=vila`.

- **Zona segura no laguinho da Vila** (29/11/2026, a pedido da Larissa): no meio do lago que já existia no cenário da Vila das Variáveis tem um **deck de madeira**, com pedrinhas guiando até ele.
  - A Lex anda na **água rasa** (não se afoga) e se esconde no deck.
  - Bugs que entram na água **afundam e somem** (descem, encolhem e ficam transparentes, com um respingo), **sem soltar gema de XP** (para não virar farm). Bugs de treino do tutorial (`dano = 0`) não afundam.
  - O spawner nunca cria bugs na água nem no deck.
  - Aviso na HUD quando ela se aproxima: *“Zona segura: os bugs não atravessam a água! Eles afundam.”*
  - O cenário da Vila é reaproveitado nas outras arenas 3D (Lago, Laços, Castelo), então a zona segura vale nessas fases também.
  - `scripts/mundo/zona_segura.gd`; mudanças em `arena.gd`, `spawner.gd`, `bug.gd` e `hud.gd`. Arte: `assets/sprites/cenario/deck_madeira.png` (gerada em `gerar_pixel_art.py`).
  - Teste: `scripts/ferramentas/testar_ilha_segura.gd`. Print: `docs/imagens/ilha-segura.png`.
  - Para ir direto à Vila (e caminhar até o lago): `?fase=vila` no link ou `godot --path . -- --fase=vila`.

### Alterado
- **Textos mais legíveis** (29/11/2026, a pedido da Larissa: a tipografia antiga era estranha e difícil de ler). Trocamos a Pixelify Sans por um par de fontes pixel nítidas, sem suavização, em tamanhos inteiros da grade, com contorno escuro e sombra:
  - **Títulos:** Press Start 2P (SIL OFL 1.1), nos tamanhos 16, 24 e 32 — relógio, nome da fase, avisos da Trilha e "Fim de jogo!".
  - **Corpo:** Pixel Operator (CC0 1.0, Jayvee Enaguas), no tamanho 16 (32 no resumo do fim de jogo) — HUD, dicas, descrições das telas de fase, botões e textos flutuantes.
  - O tema global `assets/tema_pixel.tres` passa a ter as variações `Titulo` e `TituloGrande`. As licenças ficam em `assets/fontes/`.
  - As placas e os letreiros do cenário (Vila das Variáveis, barracas INT/STRING/FLOAT/BOOLEAN, setas Lago/Vila, plaquinhas de código) foram reescritos com as fontes novas.
  - Prints de antes e depois: `docs/imagens/tipografia-antes-*.png` e `docs/imagens/tipografia-depois-*.png`.

### Adicionado
- **Cenas de história do Lago Loop** (29/11/2026, artes da Larissa): cutscene em quadros (estilo HQ) que pausa o jogo, avança com clique/toque/Enter/espaço e tem botão **Pular** (ou Esc).
  - Ao chegar no Lago: 4 quadros (a placa, o lago, a chave condicional e a lição do IF/ELSE). Os balões já desenhados nas artes 03 e 04 não são repetidos por cima.
  - Ao sair do Lago (antes dos Laços): 2 quadros da travessia noturna até o portão do castelo.
  - Antes do Castelo: o quadro "já está ficando tarde..." (texto na própria arte) e um cartão com o resumo do que foi aprendido (variáveis, operadores e IF/ELSE).
  - Cada cena aparece **uma vez** (`user://configuracoes.cfg`, seção `[historia]`). Para rever: `?historia=1` ou `-- --historia`.
  - A fase 2 passa a se chamar **Lago Loop** e ensina IF/ELSE; a chave condicional aparece como dica na tela da fase.
  - `cenas/ui/cena_historia.tscn`, `scripts/ui/cena_historia.gd`, `scripts/mundo/dados_historias.gd`, artes em `assets/historia/lago_loop/`. Notas do vídeo e ideias de mecânica em `docs/historia_lago_loop.md` e `docs/ideias_design.md`.
  - Testes: `scripts/ferramentas/testar_historia.gd` e `capturar_historia.gd`.

- **Tutorial na primeira partida** (29/11/2026): aparece logo depois da tela da Fase 1 (Vila). São 5 passos curtos (andar, girar a câmera, ataque automático, chute e gemas de XP) e cada um avança sozinho quando ela faz a ação; **Próximo** / Enter também avança.
  - Os textos e ícones mudam conforme o aparelho (teclado ou toque). No celular a caixa fica 1,35x maior.
  - **Pular tutorial** está sempre visível no canto de cima, à direita; **Esc** também pula.
  - Enquanto ele roda, o spawner fica pausado e só aparecem 2 bugs de treino (lentos, dano 0); o relógio da fase não anda. No passo do chute, o ataque automático descansa.
  - Só aparece uma vez: grava `visto` em `user://configuracoes.cfg` (ConfigFile). Para rever: `?tutorial=1` no link ou `-- --tutorial` no computador.
  - Visual pixel art: caixa roxa com contorno escuro, teclas desenhadas (fonte Press Start 2P do tema) e ícones novos de mouse, joystick e dedo arrastando (`scripts/ferramentas/gerar_icones_tutorial.py`).
  - `scripts/ui/tutorial.gd`; `bug.gd` não dá dano quando o dano é 0.
  - Testes: `scripts/ferramentas/testar_tutorial.gd` (um robô faz os 5 passos e confere o aviso gravado ao concluir e ao pular). Prints: `capturar_tutorial.gd`.
- **Chute manual na arena 3D** (29/11/2026, pedido da Larissa): tecla **F** ou **botão direito do mouse**, e no celular o botão de toque **Chutar** (embaixo à direita).
  - Acerta os bugs a até 1,5 m, tira 2 de vida (o tiro automático tira 1) e empurra o bug para longe (*knockback*). Recarga de 0,5 s.
  - Feedback: a personagem dá um tranco na direção do bug e sai uma faísca no ponto do chute.
  - `scripts/jogador/chute.gd` (nó `Chute` na cena da jogadora); `bug.gd` ganhou `empurrar()`, um empurrão que vai perdendo força.
  - `scripts/ferramentas/testar_chute.gd`: teste automático que confere o dano, o empurrão, a recarga e o alcance.
- **Fases mistas: arena 3D + plataforma 2D** (29/11/2026, a Larissa gostou das duas opções e quis manter as duas). A ordem agora é Vila (arena) → **Trilha até o Lago (plataforma 2D)** → Lago (arena) → Laços → Castelo.
  - **Fase de plataforma "Trilha até o Lago"** (`cenas/plataforma/`, `scripts/plataforma/`), vista de lado. Ela corre e pula com altura variável, *coyote time* e *buffer* de pulo.
    - Tem blocos de código `{ }` que dão XP quando ela bate por baixo, gemas, 3 chaves de código, joaninhas (pisão amassa, encostão tira vida), buracos, 2 checkpoints e o portal `return;` no fim.
    - Parallax com 5 camadas (céu, nuvens, montanhas, colinas e árvores coloridas), câmera suave com limites, a mesma HUD e botões de toque no celular.
    - A fase é montada a partir de um **mapa de texto** (cada letra = 1 tile); a legenda está em `fase_plataforma.gd`.
  - `scripts/mundo/progresso.gd`: guarda vida, XP, nível e tempo quando o jogo troca de cena.
  - Fases em `dados_fases.gd` ganham `id`, `tipo` (`arena`/`plataforma`) e `cena`, e há um passo a passo de como criar novas fases de plataforma.
  - **Atalhos de teste:** **F9** na arena, `?fase=trilha` no link e `-- --fase=trilha` na linha de comando.
  - `scripts/ferramentas/gerar_plataforma.py` (arte da fase 2D, toda original) e `gerar_tela_trilha.py` (arte da tela de fase).
  - `scripts/ferramentas/testar_plataforma.gd`: um robô joga a Trilha até o portal e confere se a arena volta no Lago com o mesmo nível.
- **Cenário da arena bem mais cheio** (29/11/2026, a pedido da Larissa): bosques, arbustos em grupos, canteiros, cogumelos de desenho próprio, cercas, placas com código (`x += 10`, `if`, `while`, setas), mais casas e lampiões, 3 fileiras de árvores na borda.
  - **Laguinho** com água pixel animada (`agua_pixel.gdshader`), taboas e vitórias-régias.
  - **Colinas e montanhas em camadas** no horizonte e **nuvens andando**.
  - **Borboletas e pontinhos de luz** (partículas).
- `capturar_tela.gd` aceita um 5º valor: a posição da jogadora (`x,z`).

### Alterado
- A arena usa **MultiMesh** para tudo que se repete: caiu de ~749 para **75 objetos visuais**, mesmo com muito mais decoração (mais leve no celular).
- Nova ação de controle `pular` (Espaço, W, ↑).

### Alterado
- **Visual todo em pixel art 16-bit, no estilo da personagem** (29/11/2026, a pedido da Larissa: o 3D low-poly estava "muito feio, sem cor"). Cores quentes e saturadas, contorno escuro e luz de cima/esquerda, como nos desenhos dela. A câmera atrás dela e o gameplay não mudaram.
  - **Chão:** grama vibrante com manchas de grama clara e florzinhas, praça e caminho de paralelepípedo, trilhas de terra com contorno. É o shader `chao_pixel.gdshader`, com filtro *nearest* e sem grade.
  - **Céu:** panorama do pôr do sol em faixas, com nuvens pixel, sol listrado e, no horizonte, montanhas, floresta e o castelo. Também tem uma névoa leve cor de pôr do sol. Saíram o sol e as sombras 3D: tudo é *unshaded*, com sombrinhas ovais.
  - **Cenário em sprites billboard** (Y-billboard, *nearest*, recorte *alpha cut*): 5 tipos de árvore, 2 pinheiros, arbustos, flores, tufos, pedras, a Vila das Variáveis, a placa da vila, os símbolos `{ } </> ( ) [ ]` flutuando, monitores retrô e servidores com luzes piscando.
    - Na vila há barracas INT, STRING, FLOAT e BOOLEAN, casinhas de enxaimel, barris, caixotes e lampiões.
  - **Bug:** joaninha vermelha brava em pixel art com 4 quadros de animação e um flash claro ao levar dano. O **projétil** virou uma faísca de código e a **gema de XP**, um diamante com brilho.
  - **HUD:** fonte pixel Pixelify Sans (OFL), barras quadradas com contorno grosso, ícones de coração e gema, e botão "Jogar de novo" no estilo pixel. Valem também para as telas de fase. O joystick ganhou contorno e cores do jogo.
  - Menos objetos na cena (~750 contra ~1100), o que deixa o jogo mais leve no celular.
- `scripts/ferramentas/capturar_tela.gd` aceita um 4º valor: o giro da câmera em graus.

### Removido
- Modelo do Bug em formas 3D (`cenas/inimigos/modelo_bug.tscn`) e o gerador `scripts/ferramentas/gerar_modelos_3d.gd`.
- Shader do chão quadriculado (`chao_grade.gdshader`), árvores, pedras e casinhas low-poly.

### Adicionado
- `scripts/ferramentas/gerar_pixel_art.py`: gera toda a pixel art do cenário por código (paleta fixa, contorno, *dithering*), sempre igual (semente fixa).
- Fonte `assets/fontes/PixelifySans.ttf` (licença SIL OFL 1.1) e tema `assets/tema_pixel.tres`.

### Adicionado
- **Jogo jogável no navegador, inclusive no celular** (29/11/2026, a pedido da Larissa): https://larissa-ricci.github.io/sobrevivente-da-logica/. O workflow `.github/workflows/publicar-web.yml` exporta o preset Web (sem threads) e publica na branch `gh-pages` a cada push em `feature/3d-terceira-pessoa`.
- Seção "Jogue agora" e explicação da versão Web no README, com prints do jogo no navegador.

### Corrigido
- **Web: o 3D não aparecia (só o céu).** Era um bug do Godot 4.3 sem threads com mais de ~1000 objetos 3D. Corrigido com `threaded_cull_minimum_instances.web` alto; o MSAA fica desligado só na Web.
- **Celular: o joystick girava a câmera junto.** A câmera agora ignora os eventos de mouse emulados que o Godot cria a partir dos toques.
- Sprites da personagem nunca usam compressão de VRAM, para ficarem nítidos e funcionarem em qualquer navegador de celular.

### Alterado
- **Telas de fase e de título com a arte na TELA TODA** (29/11/2026, escolha da Larissa): saiu a arte pequena no meio com a cópia borrada atrás. Agora a arte cobre os 1280x720 mantendo a proporção (modo "cover", o excesso é cortado, nada distorce), com um ponto de **foco** por fase em `dados_fases.gd` para escolher a parte que aparece, e um **filtro** por fase (`"pixel"` para miniaturas de pixel art ampliadas). O texto fica sobre um gradiente escuro só na parte de baixo, com contorno nas letras.
- **A protagonista virou pixel art em billboard, estilo Doom / 2.5D** (29/11/2026, a pedido da Larissa): o boneco de formas 3D saiu e entrou a arte aprovada por ela (frente, lado e costas). O mundo continua 3D e a câmera continua atrás dela. A imagem troca sozinha entre costas, lado e frente conforme o ângulo da câmera, com animação de andar em 4 quadros e sombra "bolha" no chão.
- Câmera de ombro mais perto (braço de 4,2 m para 3,3 m), para a personagem aparecer grande na tela.
- `scripts/ferramentas/gerar_modelos_3d.gd` agora só gera o modelo do Bug.
- `scripts/ferramentas/capturar_tela.gd` aceita a ação segurada no fim (ex.: `mover_direita`).
- **O jogo virou 3D em terceira pessoa** (29/11/2026, a pedido da Larissa): câmera atrás da personagem, que agora é vista de costas. Antes era 2D visto de cima.
- Projeto configurado para 3D: resolução 1280x720, camadas de física 3D (mundo, jogador, inimigos) e clique do mouse não vira mais toque.
- Jogadora, Bug, projétil, gema de XP, spawner e ataque automático reescritos em 3D, mantendo a mesma lógica da versão 2D.
- HUD e joystick virtual ajustados para a nova resolução; dica de controles na parte de baixo da tela.

### Adicionado
- **Telas de fase com as artes da Larissa** (abertura e transição): cena reutilizável `cenas/ui/tela_de_fase.tscn` (arte cobrindo a tela toda sem distorcer, título, conceito de lógica, texto curto, fade in/out e "toque ou aperte uma tecla para continuar"; o jogo pausa enquanto ela está aberta).
- **Tela de título** com o avatar (livro e notebook), mostrada uma vez ao abrir o jogo.
- **Gerenciador de fases** (`scripts/mundo/gerenciador_fases.gd`) com os dados num dicionário fácil de editar (`scripts/mundo/dados_fases.gd`): Fase 1 Vila das Variáveis (com os pergaminhos INT/FLOAT/STRING/BOOLEAN como dica) → Fase 2 Lago das Operações (60 s ou nível 4) → Fase 3 Laços FOR vs WHILE (120 s ou nível 7) → Final Castelo (180 s ou nível 10).
- Nome da fase atual na HUD, embaixo do relógio.
- Artes recortadas em `assets/telas_de_fase/` (sem barra de status, botões e ícones dos apps) e o script `scripts/ferramentas/recortar_telas_de_fase.py`; prints originais em `assets/referencias/telas_de_fase/`.
- Ferramenta `scripts/ferramentas/capturar_telas_de_fase.gd` e os prints em `docs/imagens/telas/`.
- Sprites pixel art da protagonista em `assets/sprites/personagem/` (paradas e andando, para costas, frente, lado esquerdo e lado direito) e o `personagem_quadros.tres` com as animações.
- Script `scripts/ferramentas/recortar_personagem.py` (Python + Pillow) que gera esses sprites a partir da arte original em `assets/referencias/`.
- Objetos de tecnologia na arena, inspirados num vídeo da Larissa: chaves `{ }` flutuando, monitores retrô com teclado e blocos de servidor/chip com luzinhas que piscam.
- Screenshots `docs/imagens/prototipo-pixel.png` (de costas) e `docs/imagens/prototipo-pixel-lado.png` (de lado).
- Câmera de ombro (`SpringArm3D`) que segue a personagem com suavidade; gira com o mouse (clique prende, Esc solta) ou arrastando o dedo na metade direita da tela.
- Modelo provisório da protagonista feito com formas simples (cabelo cacheado volumoso, óculos, headphone azul, blusa roxa com `</>`, calça e tênis) com animação de andar por código, em `cenas/jogador/modelo_personagem.tscn`.
- Modelo 3D do Bug (besourinho verde com olhões e antenas).
- Arena 3D low-poly: chão com grade de "papel quadriculado", céu pastel, sol com sombras, árvores, pedras, flores e a **Vila das Variáveis** (casinhas com `vidas = 3`, `nome = "Larissa"`, `feliz = true`).
- Ferramentas `scripts/ferramentas/gerar_modelos_3d.gd` (gera os modelos de formas simples) e `scripts/ferramentas/capturar_tela.gd` (tira screenshot do jogo).
- Screenshot `docs/imagens/prototipo-3d.png`.

### Removido
- Modelo da protagonista feito com formas simples (esferas e cápsulas) e as funções que o montavam no gerador.
- Sprites 2D provisórios (`assets/sprites/`), a cena `chao.tscn` e o gerador `gerar_sprites.py`, que não são mais usados na versão 3D.

### Adicionado (protótipo 2D, antes da mudança para 3D)
- Projeto Godot 4 configurado para pixel art (filtro nearest, viewport 640x360) e estrutura de pastas (`cenas/`, `scripts/`, `assets/`, `docs/`).
- Sprites provisórios gerados por script Python (protagonista, bug, projétil, gema de XP e chão).
- Jogadora com movimento por WASD/setas e joystick virtual de toque, com vida, XP e nível.
- Câmera que segue a jogadora e chão de grama repetido.
- Inimigo **Bug** que persegue a jogadora e spawner que cria inimigos ao longo do tempo, ficando mais difícil.
- Ataque automático: projétil no inimigo mais próximo; inimigos soltam gemas de XP.
- HUD com vida, XP, nível e tempo, e tela de fim de jogo com botão de reiniciar.
- Preset de exportação Web (`export_presets.cfg`).
- Documentos `docs/GDD.md` e `docs/ROADMAP.md`.
- Estrutura inicial do repositório: README, CHANGELOG, .gitignore, .gitattributes e licença MIT.
