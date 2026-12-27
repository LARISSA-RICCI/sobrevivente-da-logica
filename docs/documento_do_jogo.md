---
title: "Sobrevivente da Lógica"
subtitle: "Documento do jogo — fase por fase, criação por criação"
author: "Larissa S. Ricci"
institute: "Análise e Desenvolvimento de Sistemas — Universidade Cruzeiro do Sul"
date: "30 de novembro de 2026"
lang: pt-BR
---

# Sobrevivente da Lógica

**Documento do jogo — fase por fase, criação por criação**

Larissa S. Ricci  
Análise e Desenvolvimento de Sistemas (ADS) — Universidade Cruzeiro do Sul  
30 de novembro de 2026

Jogo jogável: [https://larissa-ricci.github.io/sobrevivente-da-logica/](https://larissa-ricci.github.io/sobrevivente-da-logica/)  
Repositório: [https://github.com/LARISSA-RICCI/sobrevivente-da-logica](https://github.com/LARISSA-RICCI/sobrevivente-da-logica)  
Branch atual: `feature/3d-terceira-pessoa` (Pull Request nº 2, ainda sem merge)

> Este documento reúne o que o jogo é hoje, como cada fase e cada sistema foram construídos, os roteiros e as mudanças de rumo no caminho. Ele foi escrito a partir do código, do histórico Git, do CHANGELOG, do README e dos textos em `docs/`. Não descreve funcionalidade que ainda não existe no código.

---

## Sumário

1. [Visão geral](#1-visão-geral)
2. [Linha do tempo das decisões](#2-linha-do-tempo-das-decisões)
3. [Fase por fase](#3-fase-por-fase)
4. [Criação por criação: os sistemas do jogo](#4-criação-por-criação-os-sistemas-do-jogo)
5. [Artes e referências da Larissa](#5-artes-e-referências-da-larissa)
6. [Como rodar e testar](#6-como-rodar-e-testar)
7. [O que falta e os próximos passos](#7-o-que-falta-e-os-próximos-passos)
8. [Glossário](#8-glossário)
9. [Fontes deste documento](#9-fontes-deste-documento)

---

## 1. Visão geral

### O que é o jogo

**Sobrevivente da Lógica** (nome ainda provisório) é um jogo educativo no estilo *survivor-like* — no espírito de *Vampire Survivors*, em que a personagem ataca sozinha e a pessoa jogadora se move, desvia e fica mais forte. A diferença é o tema: cada fase ensina um pedaço da **lógica de programação**.

Hoje o jogo é **3D em terceira pessoa**. A câmera fica atrás da protagonista, a Lex. O mundo tem profundidade, mas o que se vê é **pixel art**: a Lex, os bugs, as casas, as árvores e a interface são imagens 2D nítidas, com contorno escuro e cores quentes, no estilo dos desenhos da autora. Essa mistura (mundo 3D + sprite 2D que sempre olha para a câmera) é o chamado **2.5D**, no espírito de jogos clássicos como *Doom*.

Há dois jeitos de jogar, que se alternam na mesma partida:

- **Arenas 3D**, com a câmera atrás da Lex, bugs vindo de vários lados, tiro automático, pulo, chute e pisão.
- **Fases de plataforma vistas de lado**, também em 3D (blocos com volume e fundo com profundidade), em que a Lex corre e pula até um portal.
- **A Nave dos Arrays**, um minigame no estilo *Space Invaders*, entre os Laços e o Castelo, agora com o **visual 3D** da Vila e da Trilha (a geometria do fliperama ficou; o jeito de jogar não mudou).

O primeiro “mundo” do jogo — a Jornada da Lógica — já está no ar, nesta ordem:

1. **Vila das Variáveis** (arena) — variáveis e tipos de dados
2. **Trilha até o Lago** (plataforma) — sequência
3. **Lago Loop** (arena) — IF/ELSE
4. **Laços de Repetição** (arena) — FOR versus WHILE
5. **Nave dos Arrays** (minigame 3D no ritmo de *Space Invaders*) — arrays e matrizes
6. **Castelo do Objetivo Final** (arena) — algoritmo, juntando tudo

A Vila já tem objetivo próprio (coletar pergaminhos), ilha segura, cenário grande e tutorial. A Trilha é uma fase de plataforma completa. O Lago tem cutscenes com as artes da autora. A Nave dos Arrays já está no jogo, em 3D, com 3 ondas e um cartão que ensina arrays. As fases de Laços e do Castelo já abrem com tela e nome próprios, mas ainda reaproveitam o cenário da Vila: o visual exclusivo de cada uma e os chefes ainda não foram implementados.

### A personagem: Lex

A Lex é uma programadora de cabelo cacheado castanho volumoso, óculos, headphone azul, blusa roxa com o símbolo `</>`, calça jeans e tênis roxo. Ela **não segura itens nas mãos**. O que precisa ser reconhecível **de costas** — porque a câmera fica atrás dela — é o volume do cabelo, o arco do headphone, a blusa roxa e o tênis.

Os sprites dela saíram de uma arte de *turnaround* aprovada pela autora (`assets/referencias/personagem-turnaround.jpg`), recortada em vistas de costas, lado e frente, com animação de andar em 4 quadros por vista.

O nome que o jogo usa é **Lex**. No vídeo de apresentação, ela diz o nome completo além de “Lex”; uma transcrição ouviu “Lexin Lu”. Isso ainda precisa ser confirmado antes de o nome completo aparecer escrito na tela.

### Para quem é

O jogo é pensado para quem está começando a estudar lógica de programação — inclusive no curso de ADS — e quer aprender jogando, com linguagem simples e um visual acolhedor, sem violência pesada. Os inimigos são **bugs** (joaninhas vermelhas “bravas”: vermelho como cor de erro).

### Plataforma e motor

- **Motor:** Godot 4 (o projeto está configurado para a versão **4.3**, com o renderizador *GL Compatibility*, que funciona no navegador e em celulares mais simples). A autora testa localmente no **Godot 4.5.1**.
- **Linguagem:** GDScript (parecida com Python).
- **Onde jogar:** no navegador, no computador ou no celular, pelo link [https://larissa-ricci.github.io/sobrevivente-da-logica/](https://larissa-ricci.github.io/sobrevivente-da-logica/). O primeiro carregamento baixa uns 50 MB.
- **Publicação:** a cada *push* na branch `feature/3d-terceira-pessoa`, um workflow do GitHub Actions exporta o jogo e publica na branch `gh-pages`.
- **Licença:** MIT.

### Estado do repositório (30/11/2026)

O trabalho está em duas *pull requests* abertas, **sem merge** (nada foi para a `main` além da estrutura inicial do repositório):

| PR | Branch | O que é | Situação |
| --- | --- | --- | --- |
| [nº 1](https://github.com/LARISSA-RICCI/sobrevivente-da-logica/pull/1) | `feature/estrutura-base` | Protótipo 2D visto de cima (28/11/2026) | Aberta |
| [nº 2](https://github.com/LARISSA-RICCI/sobrevivente-da-logica/pull/2) | `feature/3d-terceira-pessoa` | Jogo atual, em 3D / 2.5D | Aberta |

A `main` ainda só tem o commit inicial do repositório. A versão jogável no site é a da branch 3D.

![A Vila das Variáveis reprojetada: praça, barracas listradas, casas enxaimel e pôr do sol.](imagens/vila-nova.png)

*A Vila das Variáveis, no estado atual do jogo (30/11/2026).*

---

## 2. Linha do tempo das decisões

O jogo nasceu e mudou de rumo várias vezes em poucos dias, sempre a pedido da autora, depois de ela jogar, olhar e dizer o que não estava certo. Esta seção conta essa história em ordem, com as datas e os commits. As “interrupções” — as viradas de direção — estão marcadas no texto. As horas estão no fuso **America/Sao_Paulo** (UTC−3).

### 28/11/2026 — O protótipo 2D

No mesmo dia em que o repositório foi criado (`50b891f`), o projeto Godot nasceu como um **survivor-like 2D visto de cima**, em pixel art, com viewport de 640×360 (`e1d0c58` e os commits seguintes, até `b411fe2`).

Nesse primeiro dia já existiam:

- a jogadora com movimento em WASD ou setas e um joystick virtual para toque;
- o inimigo Bug e um *spawner* que vai ficando mais difícil;
- o ataque automático, os projéteis e as gemas de XP;
- a HUD (vida, XP, nível e tempo) e a tela de fim de jogo;
- o preset de exportação para a Web;
- o GDD e o ROADMAP.

A ideia era simples e popular: visto de cima, fácil de fazer, fácil de entender. Essa versão ficou na branch `feature/estrutura-base` e é o conteúdo da PR nº 1. Os sprites dessa fase eram provisórios, gerados por um script Python.

![O primeiro protótipo, ainda em 2D visto de cima.](imagens/prototipo.png)

*Protótipo 2D de 28/11/2026.*

### 29/11/2026, de manhã — Primeira interrupção: de 2D para 3D em terceira pessoa

A autora pediu a mudança porque, no 2D visto de cima, a personagem ficava pequena e não dava para ver as características dela. Ela queria controlar “vendo as costas”, como em jogos de terceira pessoa.

Uma sequência de commits no início da tarde (`f876d48` até `c01d4df`, por volta das 13h06) trocou o projeto para 3D:

- a jogadora virou um `CharacterBody3D` com **câmera de ombro** (`SpringArm3D`);
- o Bug, o *spawner*, o projétil e a gema de XP também foram para 3D;
- nasceu a primeira **Vila das Variáveis** em low-poly, com casinhas e um chão quadriculado;
- a personagem e o Bug ganharam um **modelo 3D provisório**, feito de formas simples (esferas e cápsulas): cabelo cacheado, óculos, headphone azul, blusa roxa com `</>`.

Os arquivos 2D que não eram mais usados foram removidos (`66c65ad`), mas o histórico 2D permanece na branch `feature/estrutura-base`.

![O protótipo 3D com o boneco de formas simples e a vila low-poly.](imagens/prototipo-3d.png)

*Primeira versão 3D, ainda com o modelo provisório de formas geométricas.*

### 29/11/2026, à tarde — Segunda interrupção: o boneco 3D sai, entra o sprite pixel art

O modelo de formas simples não agradou: ficou feio. A autora aprovou uma arte pixel art da Lex (frente, lado e costas) e pediu para usar **exatamente essa arte**.

O mundo continuou 3D, mas a Lex virou um `AnimatedSprite3D` em **billboard** (a imagem sempre vira para a câmera) e troca de vista conforme o ângulo: costas no jogo normal, lado quando a câmera está de lado, frente quando ela vem em direção à câmera (`1aaba48`, `3963799`, `7efa040`). A câmera também foi aproximada, para a personagem ocupar melhor a tela.

![A Lex em pixel art, vista de costas, já no estilo que permanece no jogo.](imagens/prototipo-pixel.png)

*A Lex em pixel art, de costas — o visual que ficou.*

### 29/11/2026, à tarde — Telas de fase com as artes da autora

No mesmo dia, as artes dela (Vila, barco e baús, FOR versus WHILE, castelo, pergaminhos, avatar) entraram como **telas de abertura e transição** (`e6daedf`, `fa2e113`, `e34d343`). Nasceu o gerenciador de fases (`gerenciador_fases.gd` + `dados_fases.gd`) e o nome da fase passou a aparecer na HUD. Cada tela cobre a tela inteira, com título, conceito e um texto curto; o jogo pausa até a pessoa tocar ou apertar uma tecla.

### 29/11/2026, à noite — O jogo vai para o navegador

A pedido da autora, o jogo passou a ser publicado automaticamente no GitHub Pages (`f03e1ee`, por volta das 20h37). O link público é o que está no começo deste documento.

Dois consertos importantes acompanharam essa publicação:

- no Godot 4.3 **sem threads**, cenas com muitos objetos 3D ficavam só com o céu visível (bug conhecido do motor). O ajuste `threaded_cull_minimum_instances.web` resolveu isso;
- no celular, o joystick girava a câmera junto, porque o Godot emula um “mouse de mentira” a partir do toque. A câmera passou a ignorar esses eventos.

### 29/11/2026, à noite — Terceira interrupção: o cenário low-poly estava “muito feio, sem cor”

Depois de jogar pelo link, a autora pediu **o cenário todo no mesmo estilo dela**. O chão quadriculado, as casinhas low-poly e o Bug 3D saíram. No lugar, tudo virou pixel art 16-bit colorida, com contorno escuro, cores quentes e céu de pôr do sol (`ff8b5be`, `1c279e6`, `edd527e`, `8bcc960`). A câmera e o jeito de jogar não mudaram; mudou o que se vê.

Ainda nessa noite o cenário da arena foi **enchido**: bosques, canteiros, cogumelos, cercas, laguinho, borboletas e horizonte (`fab65b3`, `95ebc30`). A autora tinha achado o cenário vazio.

### 29/11/2026, à noite — Quarta interrupção: fases mistas (arena + plataforma)

A autora gostou das duas ideias — plataforma vista de lado **e** arena com a câmera atrás — e pediu para **manter as duas**. Entre a Vila e o Lago nasceu a **Trilha até o Lago**, primeiro como fase de plataforma **2D** (`954321c`, `96207eb`, `052ffaa`). A vida, o XP e o nível passam de uma cena para a outra.

### 29/11/2026, no fim da noite — Tipografia, chute, ideias e tutorial

Ainda no dia 29:

- a fonte Pixelify Sans foi trocada por **Press Start 2P** (títulos) e **Pixel Operator** (textos), porque a anterior estava estranha e difícil de ler (`69db7b5`);
- a Lex ganhou um **chute manual** no F ou no botão direito, para quando um bug está perto (`a34848d`) — nessa primeira versão o alcance era de 1,5 m e o efeito era discreto;
- foram anotadas ideias de design da autora para a Vila (`2e5bb14`) e o roteiro do vídeo de abertura (`ad00f8a`);
- uma proposta de fases novas de Front-End e Banco de Dados, com 21 artes dela, entrou só como documento, sem mudar o jogo (`c077669`);
- o **tutorial da primeira partida** foi implementado: 5 passos, com botão de pular, bugs de treino e um aviso gravado em `configuracoes.cfg` (`e321121`);
- as **cenas de história do Lago Loop**, com as artes dela, entraram no jogo (`ac2bcea`).

### 30/11/2026, de madrugada — Ilha segura, pergaminhos, plataforma 3D e Vila nova

No começo de 30/11, várias pedras grandes entraram no lugar:

1. **Ilha segura no lago da Vila** (`de39bde`, 00h02). A zona segura não foi para a fase do Lago: a autora deixou claro que ela fica **dentro do lago da Fase 1**. Os bugs que entram na água afundam e não soltam XP.
2. **Pergaminhos como objetivo da Vila** (`33215fa`, 00h20). A Fase 1 deixa de acabar só pelo relógio: termina quando a Lex coleta os 4 pergaminhos de tipos (INT, FLOAT, STRING e BOOLEAN). Um deles fica escondido atrás de uma barraca.
3. **Quinta interrupção: a plataforma 2D vira 3D vista de lado** (`647efc6`, 00h37). A autora pediu para converter de verdade, no estilo de um plataforma clássico. O mapa, o pulo e os itens permaneceram; os blocos viraram cubos e o fundo ganhou profundidade.
4. **Sexta interrupção: a Vila estava “zoada”** (`274177a` e `f369d2a`, 00h45). Depois de ver a Vila no editor, a autora pediu uma vila maior, com lago maior, fiel a uma imagem de referência que ela mandou (vila ao pôr do sol). A área passou de 100×100 m para 140×140 m, o lago cresceu, e surgiram a praça com poço, as barracas listradas, 14 casas enxaimel e dois computadores retrô.

### 30/11/2026, ainda de madrugada — Tutorial sempre acessível; pulo e chute na arena

A autora pediu que qualquer pessoa, a qualquer momento, pudesse ver o tutorial de novo. Ele deixou de sumir de vez depois da primeira vez: ganhou botão na tela inicial, menu de pausa no meio do jogo (Esc, P ou o botão II) e o arquivo de configuração passou a decidir **somente** se o tutorial abre sozinho na primeira partida (`a16252c`, 00h47).

Em seguida veio o relato de que a Lex **não pulava nem chutava**. A investigação no código mostrou que:

- na arena 3D **não existia pulo** — ele só estava nas fases de plataforma;
- a ação de pulo também estava ligada à tecla **W**, que na Vila é andar para frente;
- o chute existia e estava mapeado no F e no botão direito, mas alcançava só 1,5 m e quase não tinha animação, então parecia que nada acontecia;
- o tutorial, pelo código, não era o que bloqueava o controle.

A correção (`44635af`, 00h51) colocou o pulo no Espaço, o pisão que machuca o bug, o chute com 2,5 m de alcance, animação, o texto “CHUTE!” e um botão Pular no celular.

### 30/11/2026, de manhã — Sétima interrupção: a capa feia vira o vídeo da Lex

A tela de título usava o avatar da Lex ampliado e ficou estourada, feia. A autora pediu que a capa fosse o **vídeo de apresentação**. O commit `eae303e` (08h28) colocou o vídeo em loop no fundo, mudo (os navegadores bloqueiam som automático), com o título e os botões grandes **Jogar** e **Tutorial** por cima.

![A capa atual: o vídeo da Lex, o título e os botões Jogar e Tutorial.](imagens/capa-video.png)

*Capa atual do jogo, com o vídeo de apresentação ao fundo.*

### 30/11/2026, no fim da manhã — A Nave dos Arrays

Às **10h33**, a autora teve a ideia de uma **fase estelar**: a Lex numa nave que atira, no estilo dos jogos antigos de Atari. Entre as opções, ela escolheu o ritmo de *Space Invaders* e gostou do nome **Nave dos Arrays**.

A fase entrou no jogo no mesmo dia (`3fafe6a`, 11h09): um minigame 2D, no clima Atari, entre os Laços e o Castelo, com uma grade `bugs[linha][coluna]`, 3 ondas, barreiras `{ }` e um bug bônus. O atalho é `?fase=nave`.

**Oitava interrupção (11h16–11h34).** Pouco depois de a fase ir para o GitHub, a autora pediu para o **visual** ficar **3D**, no mesmo padrão do resto do jogo: a geometria podia continuar a do *Space Invaders*, mas a estética não podia ficar no Atari 2D. A conversão entrou no commit `e9a73ec` (11h32) e foi publicada por volta das **11h34**. O jeito de jogar não mudou. Os prints deste documento já são da versão 3D. A tela de abertura da fase (`TelaDeFase`) ainda usa a arte 2D antiga, no estilo Atari.

### O que essa linha do tempo mostra

Em três dias o jogo saiu de um protótipo 2D visto de cima para um 3D em pixel art, com fases mistas, tutorial, história, objetivo na Vila, a Nave dos Arrays, publicação na Web e a capa com o próprio vídeo da personagem. Quase toda virada veio de um teste da autora: ela jogava, apontava o que estava feio, faltando ou confuso, e o rumo mudava. O histórico Git guarda essas decisões, uma por uma.

---

## 3. Fase por fase

A ordem abaixo é a ordem real do jogo, lida de `scripts/mundo/dados_fases.gd`. Cada fase tem o conceito que ensina, o que a pessoa jogadora faz, o cenário, o roteiro (quando existe), como aquela fase foi construída e as mudanças de rumo no caminho.

Para pular direto a uma fase no navegador, acrescente `?fase=vila`, `?fase=trilha`, `?fase=lago`, `?fase=lacos`, `?fase=nave` ou `?fase=castelo` no link. No computador: `godot --path . -- --fase=nave` (ou outro id). A tecla **F9**, na arena, pula para a próxima fase com cena própria: na Vila vai para a Trilha; nos Laços, para a Nave.

### 3.1 Tela de título (a capa)

A capa não é uma “fase” de jogo, mas é a primeira coisa que aparece e também tem uma história de criação.

**O que se vê hoje.** O vídeo de apresentação da Lex roda em loop, em quadrado, sem esticar (modo *contain*). Nas laterais da tela larga (16:9 no computador, 20:9 em muitos celulares) fica uma versão desfocada e escurecida do pôr do sol. Por cima: o título **SOBREVIVENTE DA LÓGICA**, um subtítulo, e dois botões laranja grandes, **Jogar** e **Tutorial**. Jogar, Enter ou um toque começam o jogo; Tutorial ou a tecla **T** pedem o tutorial guiado.

O vídeo está em Ogg Theora (`.ogv`, o formato que o `VideoStreamPlayer` do Godot toca), 720×720 a 12 fps, **sem áudio**, com cerca de 4,3 MB. Se o vídeo não carregar, a capa mostra o primeiro quadro no mesmo encaixe.

**Por que está mudo.** Os navegadores bloqueiam vídeo com som que começa sozinho. A voz original da Lex permanece no MP4 de apresentação (arquivo privado, fora do repositório). Não há música de terceiros na capa.

**Como foi construída.** Primeiro existiu só o avatar da Lex com livro e notebook como arte de título (`titulo_avatar.png`), recortado dos prints da autora e usado nas telas de fase desde 29/11 (`e6daedf`, `e34d343`). No dia 30/11, depois de ver essa capa ampliada e achar feia, a autora pediu o vídeo no lugar. O roteiro do vídeo já existia desde a véspera (`ad00f8a`); a integração na tela de título é o commit `eae303e`.

**Um detalhe da tipografia.** No print da capa, o “Ó” de LÓGICA pode aparecer menor ou estranho, porque a fonte do título (Press Start 2P) não tem o Ó maiúsculo. É um ponto em aberto, se a autora quiser trocar a fonte do título.

![A mesma capa no enquadramento de celular, com faixas laterais do pôr do sol.](imagens/capa-video-celular.png)

*Capa no enquadramento largo de celular.*

#### Roteiro do vídeo de apresentação

O vídeo tem cerca de 42 segundos, montado a partir dos takes da Lex (voz e avatar originais em pixel art, sem dublagem nova). A ordem dos clipes e os cortes estão em `docs/roteiro_abertura.md`. O clipe de dança em inglês (clip8) não entra.

| Trecho | Tempo | Fala (resumo) | Na tela |
| --- | --- | --- | --- |
| Apresentação | 0–3 s | «Oi, eu sou a Lex[…], mas pode me chamar só de Lex.» | Close, fundo de pôr do sol, acenando |
| Convite | 3–7 s | «Bora relembrar os conceitos básicos da lógica da programação.» | Título animado “Conceitos da lógica da programação” |
| Algoritmo | 7–13 s | A Lex explica o que é um algoritmo | Lista “definir problema / criar passos / testar solução” e exemplos (receita, rotina, manual) |
| Variáveis | 13–18 s | A Lex explica o que são variáveis | Blocos no estilo de tipos: o número 10, a palavra “Oi” e um visto |
| Entrada e saída | 18–23 s | A Lex explica entrada e saída | Teclado (entrada) apontando para um computador (saída) |
| Operadores | 23–28 s | A Lex explica os operadores | Símbolos + − × |
| Convite a acompanhar | 28–33 s | Convite para quem está começando no mundo tech | Lex no pôr do sol, cercada de notebooks e celulares |
| Tchau | 33–39 s | «Tchau galera! Até a próxima, parte dois.» | Lex acenando, ícones de programação ao redor |
| Cartela final | 39–42 s | Silêncio | Título do jogo e o link, com a Vila ao fundo |

Dois cortes foram feitos a pedido da autora ou para não repetir saudação: saiu a frase «venha ver o que eu aprendo no curso de ADS» e o «Oi pessoal, aqui é a Lex.» do segundo take, porque o vídeo já abre com «Oi».

O trecho do convite para seguir funciona melhor num post do que dentro do jogo. Se a mesma montagem virar cutscene de abertura com som, dá para trocar depois por um convite para jogar.

### 3.2 O tutorial (logo depois da tela da Fase 1)

O tutorial não é uma fase da lista, mas acontece na Vila, na primeira partida, e pode ser reaberto a qualquer momento.

**O que ensina, na prática.** São 5 passos curtos, com textos diferentes no teclado e no toque:

1. **Andar** — WASD ou setas; Espaço para pular. No celular, o joystick no lado esquerdo e o botão Pular.
2. **Girar a câmera** — clique e mouse; no celular, arrastar o dedo no lado direito.
3. **Ataque automático** — a faísca de código sai sozinha no bug mais perto. Não precisa apertar nada.
4. **Chute** — F ou botão direito (ou o botão Chutar no celular).
5. **Gemas de XP** — bugs derrotados soltam gemas; passar perto enche a barra azul e sobe o nível.

Cada passo do tutorial **guiado** avança sozinho quando a pessoa faz a ação (ou com Próximo / Enter). **Pular tutorial** ou **Esc** encerra. Enquanto ele roda, o *spawner* fica pausado, só aparecem dois bugs de treino lentos que **não tiram vida**, e o relógio da fase não anda. No passo do chute, o ataque automático descansa, para o treino não “roubar” o bug.

**Como foi construído.** A primeira versão (`e321121`, 29/11) abria **só na primeira partida**, depois da tela da Fase 1, e gravava `visto` em `user://configuracoes.cfg`. Para rever, só com o atalho `?tutorial=1` ou `-- --tutorial`.

**Interrupção.** A autora pediu que o tutorial ficasse **sempre acessível**: qualquer pessoa, em qualquer momento, tinha que conseguir ver de novo. Ele não podia mais ser “apagado para sempre” pelo arquivo de configuração, mas deveria **continuar abrindo sozinho na primeira vez**.

A correção (`a16252c`, 30/11) fez o seguinte:

- na tela de título, o botão **Tutorial** (ou a tecla T) roda o tutorial guiado, mesmo se ele já foi visto;
- no meio do jogo, **Esc** ou **P** (ou o botão **II** no canto superior direito) abre o **menu de pausa**, com **Continuar** e **Tutorial**;
- no menu, o Tutorial mostra os 5 passos como **cartões**, com o jogo parado (Anterior / Próximo / Fechar);
- o `configuracoes.cfg` só decide se o tutorial abre sozinho na primeira vez. Se o arquivo não existir ou estiver estragado, o tutorial abre automaticamente;
- Esc, dentro do tutorial guiado, continua **pulando** o tutorial, sem abrir o menu de pausa.

**Onde o botão fica.**

- Tela inicial: botão **Tutorial**, grande, ao lado de **Jogar** (depois da troca da capa; antes ele ficava no canto superior direito).
- Durante a arena: botão **II** no canto de cima, à direita (embaixo do contador de pergaminhos, quando ele aparece), e as teclas Esc ou P.
- Atalhos de teste: `?tutorial=1` no link ou `-- --tutorial` no computador.

**O que ainda falta no tutorial / pausa.** No navegador, se o jogo prendeu o mouse, o primeiro Esc só solta o mouse; o **P** pausa direto. O menu de pausa existe na **arena 3D** e na **Nave dos Arrays**; ainda não na fase de plataforma.

![Menu de pausa da arena, com os botões Continuar e Tutorial.](imagens/tutorial-pausa.png)

*O menu de pausa, no meio de uma partida na Vila.*

![Passo 1 do tutorial no computador: andar com WASD e pulo no Espaço.](imagens/tutorial-andar.png)

*Um dos cinco passos do tutorial guiado.*

### 3.3 Fase 1 — Vila das Variáveis

- **Id de teste:** `vila`
- **Tipo:** arena 3D, câmera atrás da Lex
- **Conceito:** variáveis e tipos de dados
- **Texto da tela de fase:** “Uma variável é uma caixinha com nome que guarda um valor, tipo vidas = 3. Colete os 4 pergaminhos — INT, FLOAT, STRING e BOOLEAN — para aprender cada tipo e seguir em frente.”
- **Arte da tela:** `assets/telas_de_fase/mini_vila_das_variaveis.png` (miniatura da vila, arte da autora)

#### Objetivo

Coletar os **4 pergaminhos obrigatórios**: INT, FLOAT, STRING e BOOLEAN. A HUD mostra **Pergaminhos 0/4** e uma setinha aponta para o mais próximo (o BOOLEAN escondido só entra na seta depois dos outros três, ou quando a Lex chega perto). Ao pegar um pergaminho, o jogo pausa e um card explica aquele tipo. Fecha com clique, toque ou Enter.

O relógio (60 s) e o nível 4 **não terminam mais a Vila**. Se chegarem antes, a HUD avisa: “Colete os pergaminhos que faltam!”.

Há um quinto pergaminho, **bônus**, de CONSTANTE, atrás das casas do oeste. Ele não conta no 0/4 e dá 5 de XP.

Onde cada um fica (posições atuais em `scripts/mundo/dados_pergaminhos.gd`, depois da Vila nova):

| Tipo | O que o card ensina | Onde está |
| --- | --- | --- |
| INT | Número inteiro, sem vírgula. `vidas = 3` | Entrada da vila, perto da placa |
| STRING | Texto, sempre entre aspas. `nome = "Lex"` | Trilha da praça até o lago |
| FLOAT | Número com vírgula (ponto no código). `altura = 1.70` | No deck de madeira da ilha segura |
| BOOLEAN (escondido) | Verdadeiro ou falso. `feliz = true`. O card diz “Explorar compensa!” | Atrás da barraca BOOLEAN, com brilho e faíscas na borda |
| CONSTANTE (bônus) | Valor que não muda. `PI = 3.14` | Atrás da casa do canto oeste |

Nos primeiros ~20 segundos depois do tutorial, o *spawner* fica mais lento (ondas no dobro do intervalo, 1 bug por vez), para a primeira fase ter cara de primeira fase. Há plaquinhas de madeira: “Variável guarda um valor”, “INT FLOAT / STRING BOOL” e “Explore a vila!”. Os pergaminhos só ficam coletáveis depois que o tutorial termina ou é pulado.

#### Cenário atual

A Vila foi reprojetada a partir da imagem de referência da autora (uma vila ao pôr do sol):

- área jogável de **140×140 m** (antes 100×100 m);
- praça redonda de paralelepípedo, com poço, bancos, canteiros e lampiões;
- quatro **barracas listradas de branco** ao redor da praça: vermelha = INT, verde = STRING, azul = FLOAT, laranja = BOOLEAN;
- **14 casas enxaimel** (madeira e reboco creme, telhado vermelho ou laranja, floreiras);
- dois **computadores retrô** com terminal `>_`: a tela brilha e, chegando perto, aparece uma dica (`> int vidas = 3` e `> String nome = "Lex"`);
- árvores floridas rosas e laranjas, campos de flores, pinheiro na placa de entrada, montanhas roxas nevadas, névoa rosada e céu de pôr do sol;
- o **lago no canto sudeste**, agora bem maior (elipse de 17 m × 12 m; a água visível fica na casa dos 34 m × 24 m), com deck, pedrinhas, taboas e flores.

O mapa grande está em `scripts/mundo/mapa_vila.gd`. As outras arenas 3D (Lago, Laços e Castelo) **reaproveitam esse cenário**, mas os pergaminhos só aparecem na Vila.

#### A ilha segura

No meio do lago há um **deck de madeira**. A Lex chega andando na água rasa, seguindo as pedrinhas: ela não se afoga. Os bugs que entram na água **afundam e somem** (descem, encolhem e ficam transparentes, com um respingo) e **não soltam gema de XP**, para a ilha não virar uma “fazendinha” de pontos. Os bugs de treino do tutorial não afundam. O *spawner* nunca cria bugs na água nem no deck. Quando a Lex se aproxima, a HUD avisa: “Zona segura: os bugs não atravessam a água! Eles afundam.”

Como o cenário da Vila é reaproveitado, a zona segura também vale nas outras arenas 3D.

![O lago grande da Vila, com o deck de madeira no meio.](imagens/vila-nova-lago.png)

*O lago da Vila, já ampliado, com a ilha segura no centro.*

![Deck de madeira no lago: a zona segura.](imagens/ilha-segura.png)

*A zona segura de perto.*

![Pergaminho de INT flutuando na entrada, com o contador na HUD.](imagens/pergaminhos-vila.png)

*Os pergaminhos na Vila, com o contador 0/4 na interface.*

#### Como a Vila foi construída (o processo)

A Vila começou como **decoração** da arena low-poly, no dia 29/11: casinhas com exemplos do tipo `vidas = 3`, `nome = "Larissa"`, `feliz = true`. Depois virou pixel art, ganhou objetos de tecnologia (chaves `{ }`, monitor retrô, servidores) e, à noite, foi “enchida” com bosques, flores, laguinho e horizonte.

No fim do dia 29, a autora anotou duas ideias que viraram o coração da Fase 1: uma **zona segura no laguinho** e um **objetivo de verdade** (os pergaminhos), em vez de só aguentar o relógio.

A zona segura foi implementada de verdade no começo do dia 30 (`de39bde`). Um ponto importante de rumo: a ideia chegou a ser associada à fase do Lago, mas a autora corrigiu — **não era para anotar e deixar para depois, e não era no Lago**. A zona segura é no lago da **Fase 1 (Vila)**, e os bugs que entram na água devem morrer e afundar. Foi isso que entrou no código.

Os pergaminhos vieram em seguida (`33215fa`), já com o BOOLEAN escondido atrás da barraca, a seta na HUD, o bônus CONSTANTE e o começo mais calmo.

**Interrupção — a Vila “zoada”.** Depois de atualizar o projeto e ver a Vila no editor, a autora achou o resultado zoado e mandou uma imagem de referência (vila ao pôr do sol, área grande, lago grande, barracas, casas, flores). A Vila foi então **refeita** (`274177a`, `f369d2a`): maior, mais fiel à referência, com o lago ampliado e os pergaminhos reposicionados. O BOOLEAN continuou escondido atrás da barraca dele; o FLOAT foi para o deck novo.

Um limite honesto dessa reforma: os bugs ainda andam em linha reta e, às vezes, enroscam nas casas. Isso ainda não foi resolvido.

#### Roteiro e narrativa da Vila

Não há cutscene própria da Vila. A “história” dela é jogável: chegar na placa, ler as plaquinhas, explorar as barracas, achar o pergaminho escondido, atravessar a água rasa até o deck e, nos computadores retrô, ler uma linha de código. A tela de fase e os quatro cards dos pergaminhos são o texto didático da fase. O vídeo de apresentação, que roda na capa, já antecipa o tema das variáveis.

### 3.4 Trilha até o Lago

- **Id de teste:** `trilha` (também dá para apertar **F9** durante a arena)
- **Tipo:** plataforma 3D vista de lado (2.5D)
- **Conceito:** sequência — um passo depois do outro
- **Texto da tela de fase:** “Um programa é uma sequência de passos. Ande, pule e bata nos blocos { } para ganhar XP. Pise nas joaninhas e chegue ao portal return; para voltar à arena!”
- **Arte da tela:** `assets/telas_de_fase/fase_trilha_ate_o_lago.png` (arte gerada para essa fase)

A Trilha entra depois que a Vila termina (quando os 4 pergaminhos foram coletados). No portal do fim, a Lex volta para a arena já no **Lago Loop**, com a mesma vida, o mesmo XP e o mesmo nível.

#### Mecânicas

A Lex corre e pula só para os lados (esquerda e direita), presa num “trilho”. Os controles são: setas ou A/D para andar; **Espaço, W ou ↑** para pular. Segurar o pulo faz ela pular mais alto. No celular há botões de esquerda, direita e pular.

O pulo tem os mesmos números da versão 2D, convertidos para metros (32 pixels = 1 metro): altura de uns 3,5 blocos, *coyote time* (uma folguinha de 0,1 s depois de sair da beirada) e *buffer* de pulo (0,12 s: se a pessoa aperta um pouquinho antes de encostar no chão, o pulo vale). Uma sombrinha no chão ajuda a mirar o pouso.

| Elemento | O que acontece |
| --- | --- |
| Bloco de código `{ }` | Bater por baixo dá +3 XP e solta uma gema; o bloco vira cinza com `;` |
| Gema | +1 XP |
| Chave de código | +5 XP (são 3 na Trilha) |
| Joaninha | Anda e vira na parede ou na beirada; pisão = +2 XP; encostar = −10 de vida e um empurrão |
| Plataforma fina `=` | Só segura a Lex quando ela está caindo e por cima (no 3D do Godot não existe colisão “de mão única”, então isso foi simulado no código) |
| Buraco | −15 de vida e volta para a última bandeirinha (checkpoint) |
| Vida zerada | Não termina a partida: volta para o checkpoint com metade da vida |
| Portal `return;` | Fim da fase. Em programação, `return` quer dizer “terminei, volta” |

O mapa é desenhado com letras num arquivo de texto (cada letra é um bloco). A legenda está no começo de `scripts/plataforma/fase_plataforma.gd`. O gerador da Trilha é `scripts/plataforma/trilha_ate_o_lago.gd`.

#### Cenário

O mundo é 3D de verdade: o chão é uma trilha de blocos com 3 m de fundo (topo de grama, laterais de terra), os tijolos e os blocos `{ }` são cubos, e o fundo (nuvens, montanhas, colinas, árvores) fica em painéis bem longe (36 m, 59 m, 119 m e 223 m). O *parallax* — o fundo andando mais devagar — sai da própria perspectiva. Enfeites (árvores, arbustos, flores, a placa “Lago”) ficam na frente e atrás da Lex. A câmera usa uma lente mais fechada (35°), a uns 18 m de distância, olhando um pouco de cima.

Toda a arte da fase é própria: não há personagens, blocos, canos ou cenários copiados de outros jogos.

![A Trilha até o Lago em 3D visto de lado.](imagens/plataforma-3d.png)

*A fase de plataforma, já convertida para 3D visto de lado.*

![A mesma fase no celular, com os botões de toque.](imagens/plataforma-3d-celular.png)

*A Trilha no enquadramento de celular.*

#### Como a Trilha foi construída

Ela nasceu no fim do dia 29/11 como fase de **plataforma 2D**, para preencher o caminho entre a Vila e o Lago e para o jogo ter os dois ritmos que a autora gostou: um de lado, mais calmo, e um de arena, mais agitado. A arte 2D foi gerada por `gerar_plataforma.py`; a tela de fase, por `gerar_tela_trilha.py`. Um teste automático já fazia um “robô” jogar até o portal e conferir a volta para o Lago.

**Interrupção.** No dia 30/11 a autora pediu para converter as fases de plataforma para **3D visto de lado**, de verdade, no estilo de um plataforma clássico. O commit `647efc6` substituiu as cenas e os scripts 2D pelos 3D, **sem mudar o mapa nem o pulo**. A versão 2D permanece no histórico Git. Os testes automáticos foram refeitos para o 3D (altura do pulo, plataforma fina, buraco/checkpoint e o robô até o portal).

A Trilha ainda **não tem menu de pausa**. Isso vale só para a arena, por enquanto.

#### Roteiro e narrativa da Trilha

Não há cutscene. A narrativa é o próprio caminho: sair da Vila, atravessar a trilha passo a passo e chegar ao portal que devolve a Lex à arena, já na beira do Lago Loop. A tela de fase é o texto que explica o conceito de sequência.

### 3.5 Fase 2 — Lago Loop

- **Id de teste:** `lago`
- **Tipo:** arena 3D (ainda reaproveita o cenário da Vila)
- **Conceito atual no código:** IF/ELSE (condicionais)
- **Texto da tela de fase:** “Se a água estiver calma, você segue em frente. Se estiver agitada, escolhe outro caminho. É assim que funciona o IF/ELSE: uma decisão com dois caminhos.”
- **Arte da tela:** `assets/telas_de_fase/fase_lago_operacoes.png` (barco e baús no pôr do sol, arte da autora)
- **Dica na tela:** a imagem da chave condicional (`assets/historia/lago_loop/dica_chave_condicional.jpg`)

A fase começa depois do portal da Trilha. Na arena, o jeito de jogar é o mesmo da Vila (andar, câmera, tiro automático, pulo, chute, pisão, ilha segura no lago). O que muda de verdade, hoje, é a **tela de abertura** e, principalmente, as **cenas de história**.

Um esclarecimento importante: no GDD mais antigo a fase ainda aparece como “Lago das Operações”, com contas do tipo `4 + 2`. No código atual (`dados_fases.gd`) o nome é **Lago Loop** e o conceito é **IF/ELSE**. A arte da tela ainda é a do barco e dos baús. As operações com baús e os redemoinhos na água são ideias anotadas, **ainda não programadas** como mecânica.

#### Roteiro: as cutscenes do Lago Loop

As cenas são uma cutscene em quadros, estilo história em quadrinhos, feita com as artes da autora. A cena reutilizável é `cenas/ui/cena_historia.tscn`. Os textos e a ordem dos quadros ficam em `scripts/mundo/dados_historias.gd`. Elas rodam **uma vez**, com o jogo pausado, **antes** da tela de fase. Depois de vistas ou puladas, o jogo grava a chave em `user://configuracoes.cfg`, na seção `[historia]`. Dá para pular com **Pular** ou **Esc**. Clique, toque, Enter ou espaço avançam o quadro. Para rever: `?historia=1` no link ou `-- --historia` no computador.

**Abertura do Lago (`lago_inicio`), ao chegar no Lago, depois da Trilha:**

1. “A Lex segue a placa rumo ao Lago Loop.”
2. “À beira do lago, um velho pescador observa a Lex.”
3. “O pescador entrega a chave condicional.” (o balão com a fala já está desenhado na arte)
4. “A lição do IF/ELSE.”

A ideia da chave, anotada em `docs/ideias_design.md`, é que ela “se transforma no que você mais precisa, em uma espada… ou a chave”. Hoje ela aparece como dica na tela da fase. Virar um item jogável (abrir um portão **ou** virar arma, conforme a situação) ainda é ideia para depois.

**Saída do Lago (`lago_fim`), antes da tela dos Laços:**

5. “A Lex atravessa o lago até o castelo…”
6. “No portão, a Lex e o guarda se encontram diante do baú de ouro.”

Esses dois quadros fecham a viagem do lago e abrem o caminho até o castelo. A cutscene de pausa e resumo, que vem mais tarde, está descrita na fase do Castelo.

![Um dos quadros da história do Lago Loop, com as artes da autora.](imagens/historia-lago-loop.png)

*Cutscene do Lago Loop.*

#### Um vídeo que não entrou no jogo

A autora também mandou um clipe vertical de 32 segundos, feito no Pippit AI, com marca d’água do Instagram e a faixa “Main Theme (Delicious in Dungeon)”. Não é a narração falada dos 7 quadros: é um clipe cinematográfico (pôr do sol, a Lex no barco, um dragão sobre o castelo) com legendas na tela. O áudio é tema de outra obra, então **não foi colocado no jogo**. As legendas visíveis no clipe, transcritas do que aparece na tela, estão em `docs/historia_lago_loop.md`. Se no futuro houver uma narração original da autora, ou um clipe sem trilha com direito de uso, essa porta continua aberta.

#### Como o Lago foi construído

A tela de fase com o barco e os baús entrou no dia 29/11, junto com o gerenciador. No mesmo dia as artes da jornada (placa, pescador, chave, IF/ELSE, barco, portão, noite) foram recortadas e viraram a cutscene (`ac2bcea`). A arena em si ainda é a da Vila: não há um cenário próprio de lago com água calma ou agitada.

As ideias que ainda não saíram do papel para esta fase: redemoinhos como “caminho errado” da condição, a chave condicional como item, e os baús que só abrem com a conta certa — um possível desafio extra, sem trocar o conceito principal de IF/ELSE.

### 3.6 Fase 3 — Laços de Repetição

- **Id de teste:** `lacos`
- **Tipo:** arena 3D (reaproveita o cenário da Vila)
- **Conceito:** FOR (guerreiro) versus WHILE (mago)
- **Texto da tela de fase:** “Use FOR quando você SABE quantas vezes vai repetir (‘repita 5 vezes’). Use WHILE quando NÃO sabe: ele repete ENQUANTO a condição for verdadeira.”
- **Arte da tela:** `assets/telas_de_fase/fase_lacos_for_while.png` (cartão com o guerreiro e o mago, arte da autora)
- **Quando começa:** aos 120 segundos de partida ou no nível 7, o que vier primeiro (depois da saída do Lago e da cutscene `lago_fim`)

**O que existe hoje.** A tela de abertura, o nome na HUD e a arena padrão. Os chefes FOR e WHILE — o guerreiro que ataca um número contado de vezes e o mago que ataca enquanto uma condição for verdadeira — estão no GDD e no ROADMAP, **ainda não implementados**. Uma arte mais nova do guerreiro e do mago (`assets/referencias_fases_novas/for_vs_while.png`) foi proposta como cartaz ou variação da tela do chefão, sem trocar a tela atual se a autora preferir a que já está no jogo.

Não há cutscene própria desta fase, além da saída do Lago, que roda imediatamente antes da tela dos Laços.

### 3.7 Fase 4 — Nave dos Arrays

- **Id de teste:** `nave` (também dá para apertar **F9** durante a fase dos Laços)
- **Tipo:** minigame 3D no ritmo de *Space Invaders* (`"tipo": "nave"` em `dados_fases.gd`; a cena é um `Node3D`). A geometria é a do fliperama; o visual é o 3D padrão da Vila e da Trilha.
- **Conceito:** arrays e matrizes
- **Texto da tela de fase:** “Um array guarda vários valores em fila, cada um com um índice: bugs[0], bugs[1], bugs[2]... Os invasores estão em uma matriz (um array de arrays): bugs[linha][coluna]. Derrube as 3 ondas para seguir em frente!”
- **Arte da tela:** `assets/telas_de_fase/fase_nave_dos_arrays.png` (ainda a arte 2D no estilo Atari, gerada por `scripts/ferramentas/gerar_nave.py`; a cena em si já é 3D)
- **Quando começa:** quando a fase dos Laços chega a 180 segundos de partida ou ao nível 10, o que vier primeiro. Ao limpar as 3 ondas, a Lex volta para a arena já no **Castelo**, com a mesma vida, o mesmo XP e o mesmo nível.

#### O que se joga

A Lex pilota uma nave na parte de baixo da tela (mais perto da câmera). Ela aparece no cockpit: cabelo cacheado, fone azul e blusa roxa, no mesmo sprite da arena. Anda só para os lados e atira nos bugs que avançam em formação, como num *Space Invaders*. Só sai **um tiro por vez**, no estilo do fliperama: o próximo dispara quando o anterior some.

Os invasores formam uma **matriz de 5 linhas por 8 colunas** (40 bugs). Cada um leva o índice num `Label3D`, no formato `[linha][coluna]`. O da ponta esquerda, em cima, é o `bugs[0][0]`. Quando um tiro acerta, aparece o texto flutuante `bugs[2][4] = null` (com a linha e a coluna daquele bug) e os pontos daquela linha (30, 30, 20, 20 ou 10, de cima para baixo). Cada invasor dá 1 de XP.

Há **3 ondas**, cada uma mais rápida do que a anterior (o passo da formação e os tiros dos bugs aceleram; a formação também fica mais rápida conforme restam menos bugs). Ao zerar uma onda, aparece “Matriz zerada!” e a seguinte começa. Limpar as três mostra “Nave concluída! Arrays zerados — seguimos para o Castelo!” e devolve a partida à arena.

Outros elementos:

- **Barreiras:** quatro muralhas de **cubos 3D** no formato de chaves `{ }`. Cada tiro (da Lex ou dos bugs) remove um cubo, e a barreira vai se erodindo.
- **Bug bônus:** de vez em quando um disco voador 3D atravessa o céu, com o rótulo “BÔNUS”. Acertar vale 100 pontos e 5 de XP, com o texto “BUG BÔNUS!”.
- **Vida:** é a **mesma barra** da HUD da partida. Levar um tiro tira **34 de vida** (depois a nave fica 1,5 s sem tomar dano de novo). Em 0 aparece o **Fim de jogo**; “Jogar de novo” recomeça a partida do início, não só esta fase.
- **Derrota também** se a formação descer até a altura da nave: “Os bugs chegaram na nave!”.
- Só o invasor da frente de cada coluna atira de volta.

**Controles.** No computador: **A/D** ou **setas** para os lados; **Espaço** ou **clique esquerdo** para atirar (ação `atirar`). No celular: setas à esquerda, botão **Atirar** à direita, ou **arraste** o dedo para mover a nave. **Esc**, **P** ou o botão **II** abrem o menu de pausa com Tutorial, igual na arena.

**Visual de hoje (3D).** A cena é um `Node3D`, com câmera em perspectiva atrás e um pouco acima da nave (abertura de 50°), no mesmo espírito da Vila e da Trilha. A nave é um modelo de primitivas roxas (casco, asas, nariz e canhão dourado, capota de vidro e motores brilhantes), com a Lex em `Sprite3D` no cockpit, usando a arte de frente da arena. Os invasores são as joaninhas da arena (`Sprite3D` + um corpinho 3D baixo-poli) e o índice aparece em `Label3D`. Os tiros são cápsulas com emissão (ciano os da Lex, rosa os dos bugs). O chão é uma grade ciano semitransparente, com trilhos laterais. O céu tem um campo de estrelas em 3 camadas (`MultiMesh`, 220 + 140 + 80 cópias), três planetas (um deles com anel) e manchas de nebulosa. Há luz direcional, uma luz de preenchimento roxa, névoa e emissão; as *scanlines* 2D saíram. O renderizador continua o *GL Compatibility*, pensado para a Web e o celular.

O código está em `scripts/nave/fase_nave.gd` e `estrelas.gd`. A cena é `cenas/nave/nave_dos_arrays.tscn`. A tela de abertura da fase ainda é a arte 2D antiga, no estilo Atari (`fase_nave_dos_arrays.png`).

![A Nave dos Arrays em 3D: a Lex no cockpit, um raio brilhante, barreiras de cubos, bugs com índices e um céu com planetas.](imagens/nave-arrays.png)

*A fase no PC, já no visual 3D (prints de 30/11/2026, depois do commit `e9a73ec`).*

![A mesma fase no celular, com setas, botão Atirar e o menu de pausa.](imagens/nave-arrays-celular.png)

*A Nave no enquadramento de celular.*

#### Roteiro e o que a fase ensina

Não há cutscene em quadros. O “roteiro” é o próprio minigame, aberto por um **cartão de introdução** (título **ARRAYS**), que aparece antes da primeira onda. O texto, no código, é este:

> Um array guarda vários valores em fila.  
> Cada um tem um índice: bugs[0], bugs[1], bugs[2]...  
>  
> Os bugs estão em uma MATRIZ (um array de arrays):  
> bugs[linha][coluna]  
>  
> O da ponta esquerda, em cima, é o bugs[0][0].  
> Derrube as 3 ondas para seguir em frente!

O cartão fecha com o botão **Entendi! (Enter)**, com Enter, espaço, Esc, um clique ou um toque. Aí começa a onda 1, com o aviso “atire nos bugs[linha][coluna]!”.

#### Como a Nave foi construída

A ideia nasceu no dia 30/11, às **10h33** (America/Sao_Paulo): a autora pediu uma **fase estelar**, com a Lex numa nave que dá tiro, no estilo Atari. Entre os caminhos possíveis, ela escolheu o de *Space Invaders* e gostou do nome **Nave dos Arrays**.

A fase foi implementada de verdade no mesmo dia e entrou na branch no commit `3fafe6a` (11h09): tipo `"nave"` no gerenciador (o mesmo fluxo da Trilha: guarda vida, XP e tempo em `Progresso` e, no fim, volta à arena já na fase seguinte), cartão de arrays, matriz 5×8, 3 ondas, barreiras, bug bônus, pausa com Tutorial e os atalhos `?fase=nave` / `--fase=nave`. O teste automático `testar_nave.gd` confere o movimento, um tiro que zera um invasor, a troca de ondas até a volta ao Castelo e a perda de vida.

**Mudança de rumo (11h16) e conversão (11h32–11h34).** Depois de ver a fase 2D, a autora pediu para o visual ficar **3D como o resto do jogo**: a estrutura podia continuar a do fliperama, mas a estética tinha que ser a da Vila e da Trilha, não o Atari 2D. O jeito de jogar (formação, tiros, barreiras, 3 ondas, cartão, HUD, pausa e atalhos) permaneceu o mesmo. A conversão saiu no commit `e9a73ec` (11h32) e foi publicada por volta das **11h34**. O teste automático `testar_nave.gd` passou a conferir `Node3D` e `Area3D`. A tela de abertura (`TelaDeFase`) ainda não foi trocada: continua com a arte 2D no estilo Atari.

### 3.8 Fase final — Castelo do Objetivo Final

- **Id de teste:** `castelo`
- **Tipo:** arena 3D (reaproveita o cenário da Vila)
- **Conceito:** algoritmo — juntando tudo
- **Texto da tela de fase:** “Um algoritmo é uma sequência de passos para resolver um problema. Variáveis, operações e laços juntos: agora é com você!”
- **Arte da tela:** `assets/telas_de_fase/fase_castelo_final.png` (barco indo ao castelo à noite, arte da autora)
- **Dica na tela:** `pergaminho_algoritmo.png`
- **Quando começa:** logo depois das 3 ondas da Nave dos Arrays (os 180 segundos ou o nível 10, que antes abriam o Castelo, agora abrem primeiro a Nave)

**O que existe hoje.** A tela de abertura, o pergaminho de algoritmo como dica, o nome na HUD e a arena padrão. Ainda não há um cenário próprio de castelo à noite, nem um desafio final que junte todas as mecânicas novas.

#### Roteiro: a pausa antes do Castelo

Antes da tela do Castelo roda a cutscene `pausa_castelo`:

7. A arte da noite, com o texto já desenhado — a ideia é que chegou a hora de pausar, organizar as ideias e refletir. A legenda no código fica vazia para não repetir o texto da imagem.
8. O mesmo quadro, agora com um **cartão de resumo** por cima, intitulado “O que a Lex aprendeu até agora”:
   - Variáveis: caixinhas com nome e tipo (INT, FLOAT, STRING, BOOLEAN).
   - Operadores: somar, subtrair, multiplicar e dividir.
   - IF/ELSE: se a água está calma, siga; senão, escolha outro caminho.

É o fechamento narrativo do Mundo 1, do jeito que está no jogo hoje.

---

## 4. Criação por criação: os sistemas do jogo

Esta seção explica as peças que atravessam as fases: como cada uma foi criada, o que ela faz e, quando houve, a mudança de rumo.

### 4.1 Controles da arena 3D

| Ação | Computador | Celular |
| --- | --- | --- |
| Andar | WASD ou setas (o movimento é relativo à câmera: W é “para onde a câmera olha”) | Joystick virtual no lado esquerdo da tela |
| Girar a câmera | Clique prende o mouse; mexer o mouse gira | Arrastar o dedo no lado direito |
| Pular | **Espaço** (ação `pular_arena`) | Botão **Pular**, embaixo à direita, ao lado do Chutar |
| Chutar | **F** ou **botão direito do mouse** | Botão **Chutar** |
| Pausar | **Esc** ou **P** | Botão **II** no canto superior direito |
| Soltar o mouse | Esc (no navegador, o primeiro Esc pode só soltar o mouse) | — |

Na arena, W e as setas **só andam**. O pulo da plataforma (Trilha) continua em Espaço, W ou ↑, na ação `pular`.

A Lex anda a 5,5 m/s. A vida começa em 100. Depois de levar um golpe, ela fica 0,5 s sem tomar dano de novo. Ao subir de nível, a vida máxima aumenta 10, a vida enche de novo, o ataque fica uns 8% mais rápido e o XP necessário para o próximo nível cresce.

### 4.2 Câmera de ombro

A câmera é um `SpringArm3D` atrás da Lex, no estilo “câmera de ombro”. Foi uma das primeiras peças da virada para 3D (`01481ca`). Depois ela foi aproximada, para a personagem aparecer maior (`7efa040`). No celular, a câmera ignora o mouse emulado pelos toques, para o joystick não girar a vista (`838031d`).

O sprite da Lex troca de vista conforme o ângulo entre ela e a câmera: até 55° mostra as costas (o normal do jogo); de 55° a 125°, o lado; mais de 125°, a frente.

### 4.3 Ataque automático

Desde o protótipo 2D a Lex **ataca sozinha**: um projétil (uma faísca de código ciano) vai no inimigo mais próximo. A pessoa jogadora não precisa apertar nada para atirar. Isso é o coração do *survivor-like*. O script é `scripts/jogador/ataque_automatico.gd`. No dia 29/11 o projétil deixou de ser um modelo 3D e virou pixel art, combinando com a Lex.

### 4.4 Pulo, pisão e chute na arena

**Pulo.** Altura de uns 1,35 m, com gravidade, sem pulo duplo. Funciona também na água rasa e no deck. Cair em cima de um bug é um **pisão**: o bug leva 3 de dano (o bug comum cai), aparece o texto *PISÃO!* com uma faísca, e a Lex dá um pulinho para cima (recuo de 5,5 m/s). O alcance horizontal do pisão é de 0,85 m.

**Chute.** Alcance de **2,5 m**, dano **3** (um chute derruba o bug comum), empurrão e recarga de 0,5 s. A Lex se agacha e avança, sai um arco de faíscas, o texto *CHUTE!* flutua no acerto e uma barrinha (ou o botão escurecido, no celular) mostra a recarga. A dica da HUD embaixo da tela deixou de “comer” o botão direito do mouse (`mouse_filter` ignore).

**Como surgiu e o que atrasou.** O chute manual entrou em 29/11 (`a34848d`), ainda curto e pouco visível. O pulo da arena só entrou em 30/11, depois do relato de que “nada acontecia”. A causa e a correção estão na linha do tempo e no commit `44635af`.

![A Lex pulando na arena 3D.](imagens/pulo-lex.png)

*Pulo na Vila.*

![O chute, com faíscas e o texto na tela.](imagens/chute-lex.png)

*Chute na Vila, já com alcance maior e efeito visível.*

### 4.5 Inimigos, *spawner* e gemas de XP

O inimigo atual é o **Bug**, uma joaninha vermelha brava em pixel art (4 quadros), que persegue a Lex. Quando é derrotado, solta uma gema de XP azul. Se morre afogado na água da Vila, **não** solta gema.

O *spawner* cria bugs ao redor, cada vez mais puxado com o tempo. Ele evita a água e o deck, e fica mais calmo nos primeiros segundos da Vila. Versões futuras anotadas no GDD (Bug Veloz, Bug Tanque, Loop Infinito) ainda não existem no código.

### 4.6 HUD, telas de fase e fim de jogo

A HUD mostra vida (coração e barra), XP (gema e barra), nível, relógio, o nome da fase e, na Vila, o contador de pergaminhos com a seta. Há uma dica de controles embaixo da tela. Quando a vida chega a zero na arena, aparece a tela de **fim de jogo** com o tempo, o nível e o botão “Jogar de novo”.

As **telas de fase** (`tela_de_fase.tscn`) usam a arte da autora cobrindo a tela toda, sem distorcer (modo *cover*), com um ponto de *foco* para escolher que parte da arte fica no centro. Têm título, conceito, texto curto e, às vezes, miniaturas de pergaminhos como dica.

A tipografia atual é o par **Press Start 2P** (títulos) e **Pixel Operator** (textos corridos), com contorno escuro e sombra, depois da troca da Pixelify Sans (`69db7b5`). Prints de antes e depois ficam em `docs/imagens/tipografia-antes-*.png` e `tipografia-depois-*.png`.

![A HUD na arena, já com a tipografia nova.](imagens/tipografia-depois-hud-arena.png)

*Interface na arena, com a fonte pixel nítida.*

### 4.7 Gerenciador de fases e progresso

O cérebro da progressão é `scripts/mundo/gerenciador_fases.gd`, com todos os textos e imagens em `dados_fases.gd`. Ele mostra a capa, as cutscenes, as telas de fase e o tutorial na hora certa, e troca a cena quando chega uma fase com cena própria: a **Trilha** (`tipo: plataforma`) ou a **Nave dos Arrays** (`tipo: nave`). A vida, o XP, o nível e o tempo ficam em `Progresso`, para atravessar essas fases e voltar à arena sem resetar a partida.

Atalhos de teste aceitos pelo gerenciador:

- no link: `?fase=…`, `?tutorial=1`, `?historia=1`
- no computador: `-- --fase=…`, `-- --tutorial`, `-- --historia`
- tecla **F9** na arena, para ir à próxima fase com cena própria (Trilha, a partir da Vila; Nave dos Arrays, a partir dos Laços)

### 4.8 Publicação automática na Web

O arquivo `.github/workflows/publicar-web.yml` roda sozinho a cada *push* em `feature/3d-terceira-pessoa` (também dá para disparar na aba Actions). Uma máquina temporária com Godot 4.3 exporta o preset **Web**, sem threads — o GitHub Pages não deixa configurar os cabeçalhos COOP/COEP que a versão com threads exigiria. O resultado vai para a branch `gh-pages`, que não deve ser editada à mão: ela é apagada e recriada a cada publicação.

O export vira `index.html`, `index.js`, `index.wasm` (o motor) e `index.pck` (cenas, scripts e imagens). Não precisa instalar nada para jogar. Quando o jogo for para a `main`, basta trocar o nome da branch no workflow.

Para exportar no computador: no Godot, *Projeto → Exportar → Web*. Os arquivos vão para `export/web/`. Para testar, rode `python3 -m http.server` dentro dessa pasta. Abrir o `index.html` com dois cliques não funciona.

### 4.9 Testes automáticos

Há uma bateria de scripts em `scripts/ferramentas/`, rodados com o Godot em modo *headless* (sem abrir a janela). Eles existem para conferir de verdade o pulo, o chute, a ilha, os pergaminhos, o tutorial, a história, a Trilha e a Nave, inclusive com um “robô” que joga até o portal ou até o fim das ondas.

| Script | O que confere |
| --- | --- |
| `testar_tutorial.gd` | Os 5 passos, o aviso gravado, pular, a pausa (Esc/P), os cartões e o arquivo de configuração |
| `testar_pulo.gd` | Pulo e pisão na arena |
| `testar_chute.gd` | Alcance, dano e recarga do chute |
| `testar_ilha_segura.gd` | Deck, água, bugs afundando e bugs de treino imunes |
| `testar_pergaminhos.gd` | Os 4 obrigatórios, o bônus e o aviso de “faltam pergaminhos” |
| `testar_plataforma.gd` | Pulo da Trilha, plataforma fina, buraco/checkpoint e o robô até o portal |
| `testar_historia.gd` | As cutscenes do Lago Loop |
| `testar_vila_nova.gd` | O mapa novo da Vila (tamanho, lago, elementos principais) |
| `testar_nave.gd` | Movimento da nave, um tiro que zera um invasor, as 3 ondas e a volta ao Castelo, e a perda de vida |

Também há ferramentas de captura de tela (`capturar_*.gd`) usadas para gerar os prints em `docs/imagens/`.

---

## 5. Artes e referências da Larissa

Quase tudo que o jogo tem de “cara” começa numa arte da autora, ou no estilo dos desenhos dela. Esta seção registra **o que foi usado onde**. As pastas `assets/referencias/` e `assets/referencias_fases_novas/` são ignoradas pelo Godot (não entram no jogo automaticamente); as imagens que de fato aparecem foram recortadas ou convertidas para as pastas de uso.

### No jogo hoje

| Arte da autora | Onde aparece |
| --- | --- |
| Turnaround da Lex (`assets/referencias/personagem-turnaround.jpg`) | Sprites da personagem (costas, lado, frente e andar), em `assets/sprites/personagem/` |
| Avatar com livro e notebook | Foi a capa antiga; o arquivo `titulo_avatar.png` permanece no projeto, mas a tela de título agora usa o vídeo |
| Miniatura da Vila das Variáveis | Tela da Fase 1 |
| Arte da Trilha | Tela da fase de plataforma (gerada no estilo do jogo; a fase em si também é pixel art própria) |
| Barco e baús no pôr do sol | Tela do Lago Loop |
| Guerreiro FOR e mago WHILE | Tela dos Laços de Repetição |
| Barco indo ao castelo à noite | Tela do Castelo |
| Pergaminhos desenhados (INT, FLOAT, STRING, BOOLEAN, algoritmo) | Dicas nas telas de fase; os pergaminhos coletáveis da Vila são pixel art gerada no mesmo espírito (`gerar_pergaminhos.py`) |
| Série do Lago Loop (7 quadros + dica da chave) | Cutscenes e dica da tela do Lago, em `assets/historia/lago_loop/` |
| Vídeo de apresentação da Lex (takes originais) | Capa do jogo (`assets/video/apresentacao_lex.ogv`), a partir do roteiro em `docs/roteiro_abertura.md` |
| Imagem de referência da vila ao pôr do sol (enviada pela autora) | Base da reforma da Vila em 30/11 (praça, barracas listradas, casas enxaimel, flores, lago maior, montanhas) |

A **tela de abertura** da Nave dos Arrays ainda é a pixel art 2D no estilo Atari, gerada por `scripts/ferramentas/gerar_nave.py`. Na cena 3D, a Lex do cockpit reaproveita o sprite de frente da arena, e os invasores reaproveitam a joaninha da arena; o resto (nave de primitivas, cubos das barreiras, tiros, estrelas, planetas e piso em grade) é montado em 3D pelo código da fase.

O cenário da arena (chão, céu, árvores, casas, barracas, flores, Bug, projétil, gema, ícones) é pixel art gerada por código (`scripts/ferramentas/gerar_pixel_art.py` e geradores vizinhos), seguindo as regras do estilo dela: contorno escuro, cores quentes e saturadas, luz de cima e da esquerda. Os objetos de tecnologia (chaves `{ }`, monitores, servidores) nasceram inspirados num vídeo da autora; na Vila nova, os monitores e servidores antigos saíram da praça e entraram os computadores retrô com dica de código.

### Artes propostas, ainda fora do jogo

Em 29/11 a autora mandou 21 artes de Front-End e Banco de Dados. Elas foram organizadas em `assets/referencias_fases_novas/` e descritas em `docs/fases_novas.md`. **Não mudam o jogo ainda.** Algumas têm erro de digitação que convém corrigir antes de usar na tela: “compuador”, “patro pai”, “còm”, “permitê” e alguns acentos. A proposta de uso de cada arquivo (tela de fase, pergaminho, cartaz) está na seção 5 daquele documento.

### O que não entrou (e por quê)

- O clipe cinematográfico do Lago Loop, por causa da trilha de outra obra e da marca d’água, como já explicado na Fase 2.
- O MP4 original da apresentação, com a voz da Lex: fica fora do repositório (arquivo privado). A capa usa só a cópia muda em `.ogv`.

---

## 6. Como rodar e testar

### Atualizar o projeto no computador

A autora trabalha no Ubuntu, com o projeto em `/home/ricci/sobrevivente-da-logica`, no Godot **4.5.1**. A branch de trabalho é `feature/3d-terceira-pessoa`.

Se houver mudanças locais que o Git não deve jogar fora:

```bash
cd /home/ricci/sobrevivente-da-logica
git stash
git pull
```

Depois, `git log -1 --oneline` deve mostrar um commit recente da branch (a partir de `eae303e`, ou outro mais novo). Para abrir: no Godot, importe `project.godot` e aperte **F5**.

O Godot 4.3 ou mais novo (versão *Standard*, não precisa da .NET) pode ser baixado em [https://godotengine.org/download](https://godotengine.org/download). Os testes automáticos deste repositório foram rodados no 4.3 e também conferidos no 4.5.1.

### Jogar no navegador

Abra [https://larissa-ricci.github.io/sobrevivente-da-logica/](https://larissa-ricci.github.io/sobrevivente-da-logica/). No celular, o jogo fica melhor deitado. Se a capa antiga ainda aparecer, recarregue a página (o site leva cerca de dois minutos para atualizar depois de um *push*).

### Atalhos úteis

| O que testar | No navegador | No computador |
| --- | --- | --- |
| Vila | `?fase=vila` | `-- --fase=vila` |
| Trilha | `?fase=trilha` | `-- --fase=trilha` ou F9 na arena |
| Lago (com história, se ainda não foi vista ou se pediu para rever) | `?fase=lago` | `-- --fase=lago` |
| Laços | `?fase=lacos` | `-- --fase=lacos` |
| Nave dos Arrays | `?fase=nave` | `-- --fase=nave` ou F9 nos Laços |
| Castelo | `?fase=castelo` | `-- --fase=castelo` |
| Rever o tutorial | `?tutorial=1` | `-- --tutorial` |
| Rever as histórias | `?historia=1` | `-- --historia` |

Exemplo no computador:

```bash
godot --path . -- --fase=trilha
```

### Testes automáticos (exemplos)

```bash
godot --headless --fixed-fps 60 --path . --script res://scripts/ferramentas/testar_plataforma.gd
godot --headless --fixed-fps 60 --path . --script res://scripts/ferramentas/testar_pulo.gd
godot --headless --path . --script res://scripts/ferramentas/testar_chute.gd
godot --headless --path . --script res://scripts/ferramentas/testar_tutorial.gd
godot --headless --path . --script res://scripts/ferramentas/testar_ilha_segura.gd
godot --headless --path . --script res://scripts/ferramentas/testar_pergaminhos.gd
godot --headless --path . --script res://scripts/ferramentas/testar_historia.gd
godot --headless --fixed-fps 60 --path . --script res://scripts/ferramentas/testar_nave.gd
```

Se estiver tudo certo, o terminal imprime uma mensagem do tipo `TESTE PASSOU`.

### Testar no celular de verdade

Abra o link no aparelho (a autora testa num Samsung), deitado, e confira os botões **Pular**, **Chutar** e **II**, o joystick e o girar a câmera com o dedo no lado direito. Esse teste em aparelho real ainda está no ROADMAP como ponto a acompanhar de perto.

---

## 7. O que falta e os próximos passos

Nada desta seção está pronto no código, salvo quando o texto disser o contrário. É o mapa do que ainda dá para fazer.

### Já identificado no jogo atual

- **Sons e música.** A pasta `assets/sons/` existe, mas está vazia. Não há efeito de pulo, chute, tiro, coleta, afogamento nem trilha.
- **Vídeo de abertura com voz, dentro do jogo.** A capa usa o vídeo mudo em loop. O MP4 com a voz da Lex existe à parte, fora do repositório, e ainda não roda como cutscene com som (o navegador também bloqueia autoplay com áudio).
- **Cenário próprio para o Lago, os Laços e o Castelo.** Hoje essas arenas reaproveitam a Vila. O ROADMAP pede, por exemplo, Lago com água e Castelo à noite.
- **Chefes FOR e WHILE**, e inimigos novos (formiga `null`, abelha que voa em laço, Bug Veloz, Bug Tanque…).
- **Mecânica jogável de IF/ELSE no Lago** (água calma ou agitada, redemoinhos, chave condicional como item, baús com contas).
- **Upgrades ao subir de nível**, em forma de cartas-conceito (Variável, Laço, Condicional, Função, Array…), já descritos no GDD e ainda não programados.
- **Menu de pausa na fase de plataforma.** (Na Nave dos Arrays a pausa já existe.)
- **Tela de abertura da Nave dos Arrays.** A cena já está em 3D, mas a `TelaDeFase` ainda usa a arte 2D antiga, no estilo Atari.
- **Bugs que enroscam nas casas** da Vila (eles ainda andam em linha reta).
- **Tipografia do título:** o Ó de LÓGICA na fonte Press Start 2P.
- **Confirmação do nome completo** da Lex, para legendas e créditos.
- **Teste prolongado num celular de verdade**, e mais tarde exportação para Android, iOS e PC.
- **Merge das PRs.** Só acontece com o ok da autora. Até lá, o jogo ao vivo é o da branch `feature/3d-terceira-pessoa`.

### Proposta de Mundos 2 e 3 (ainda sem código)

Anotada em 29/11 em `docs/fases_novas.md`, a partir das 21 artes da autora. A vitória deixaria de ser só “aguentar o tempo”: cada fase nova teria um objetivo que *é* o conceito. A implementação **espera o ok** da autora. A ordem sugerida, alinhada ao curso (primeiro a lógica, depois o que a pessoa vê e clica, depois a memória organizada do sistema), é:

**Mundo 2 — A Web** (depois do Castelo)

- **Oficina do Esqueleto** (plataforma) — HTML: montar o esqueleto da página com tags (`<h1>`, `<p>`, `<ul>`, `<a>`, `<img>`). Inimigo proposto: a Tag Quebrada. Portal de saída: `</html>`.
- **Ateliê do Visual** (arena) — CSS: vestir a página pelada com cor, fonte, espaçamento e um canto responsivo.
- **Central do Cérebro** (arena) — JavaScript: interruptores e botões que fazem o mundo reagir.

**Mundo 3 — O Arquivo**

- **O Armário Digital** (arena) — o que é um banco de dados.
- **A Ponte dos Relacionamentos** (plataforma) — ids, relacionamento e SQL.

A sugestão de começo, quando houver ok, é a **Oficina do Esqueleto**. Antes de algumas artes irem para a tela, convém corrigir os erros de digitação já apontados.

### Outras ideias do ROADMAP

Moedas e loja entre partidas, recordes, conquistas ligadas aos conceitos, mais fases de plataforma (por exemplo uma “Ponte dos Laços”), seta para bugs fora da tela, mais quadros de animação da Lex (diagonais, dano, vitória) e suporte a controle (gamepad). Tudo isso ainda é ideia.

---

## 8. Glossário

Palavras que aparecem neste documento e no dia a dia do projeto, em linguagem simples.

| Termo | O que significa aqui |
| --- | --- |
| **2.5D** | O mundo é 3D, mas o que se vê são imagens 2D (sprites) no espaço. É o caso da Lex e da Trilha vista de lado. |
| **ADS** | Análise e Desenvolvimento de Sistemas, o curso da autora. |
| **Arena** | Fase em que a Lex se move em todas as direções, com a câmera atrás dela, e os bugs vêm de vários lados. |
| **Billboard** | Truque em que um sprite 2D sempre vira para olhar para a câmera, como um cartaz de estrada. |
| **Branch** | Uma linha de trabalho no Git. Este jogo tem, entre outras, a `main`, a `feature/estrutura-base` (2D) e a `feature/3d-terceira-pessoa` (versão atual). |
| **Buffer de pulo** | Se a pessoa aperta pulo um pouquinho antes de encostar no chão, o jogo ainda conta o pulo. |
| **Commit** | Uma “fotografia” das mudanças no código, com uma mensagem dizendo o que mudou. Cada commit tem um código (hash), como `eae303e`. |
| **Cutscene** | Cena de história em que a pessoa assiste (aqui, em quadros, como uma HQ), em geral com o jogo pausado. |
| **Coyote time** | Uma folguinha de fração de segundo depois de sair da beirada, em que o pulo ainda funciona. O nome vem do Coiote dos desenhos, que só cai quando percebe o abismo. |
| **GDScript** | A linguagem de programação do Godot, parecida com Python. |
| **GDD** | Game Design Document, o documento de design do jogo (`docs/GDD.md`). |
| **Git** | O sistema que guarda o histórico do projeto: quem mudou o quê, e quando. |
| **GitHub Actions / workflow** | Robô do GitHub que, a cada envio de código, exporta o jogo e publica no site. |
| **GitHub Pages** | Serviço que publica um site a partir de uma branch do repositório. Aqui, a branch `gh-pages`. |
| **Godot** | O motor (programa) usado para criar o jogo. |
| **Hash** | O código curto de um commit (por exemplo `44635af`), usado para apontar exatamente aquela versão. |
| **HUD** | Heads-Up Display: a interface na tela durante o jogo (vida, XP, relógio, nome da fase). |
| **Headless** | Rodar o Godot sem abrir a janela, para testes automáticos. |
| **Merge** | Juntar uma branch em outra (por exemplo, trazer a branch 3D para a `main`). Neste projeto, merge só com o ok da autora. |
| **MultiMesh** | Técnica do Godot para desenhar muitas cópias da mesma coisa (flores, árvores) de uma vez só, sem deixar o jogo pesado. |
| **Pixel art** | Desenho feito pixel a pixel, com pouca resolução e muito carinho no contorno e nas cores. |
| **Plataforma (fase de)** | Fase vista de lado, em que a personagem corre e pula em blocos, buracos e inimigos no caminho. |
| **PR (Pull Request)** | Um pedido formal para revisar e, se estiver tudo certo, juntar uma branch. As PRs nº 1 e nº 2 deste jogo estão abertas. |
| **Preset de exportação** | Configuração pronta do Godot para gerar o jogo para uma plataforma (aqui, a Web). |
| **Push** | Enviar os commits locais para o GitHub. |
| **Renderizador / GL Compatibility** | O jeito que o Godot desenha o 3D. A opção Compatibility (OpenGL) funciona melhor no navegador e em celulares mais simples. |
| **Repositório (repo)** | A “pasta” do projeto no GitHub, com o código e o histórico. |
| **ROADMAP** | A lista de etapas feitas, próximas e ideias (`docs/ROADMAP.md`). |
| **Spawner** | O sistema que vai criando inimigos ao longo do tempo. |
| **Sprite** | Uma imagem 2D usada como personagem, item ou enfeite. |
| **Survivor-like** | Gênero em que a personagem aguenta ondas de inimigos, em geral atacando sozinha, enquanto a pessoa jogadora se move e coleta melhorias. |
| **Viewport** | A área de desenho do jogo. O protótipo 2D usava 640×360; o jogo 3D usa 1280×720. |
| **Worktree** | Uma cópia de trabalho extra do mesmo repositório, para duas pessoas (ou dois agentes) mexerem em coisas diferentes sem atrapalhar uma à outra. |

---

## 9. Fontes deste documento

Tudo o que está aqui pode ser conferido nestes lugares do repositório e do GitHub. As horas citadas estão no fuso **America/Sao_Paulo** (UTC−3), que é o da autora. O commit da publicação em `gh-pages` é gravado em UTC.

- Código das fases e dos textos: `scripts/mundo/dados_fases.gd`, `dados_historias.gd`, `dados_pergaminhos.gd`, `gerenciador_fases.gd`, `zona_segura.gd`, `mapa_vila.gd`
- Jogadora e combate: `scripts/jogador/jogador.gd`, `chute.gd`, `ataque_automatico.gd`, `camera_ombro.gd`
- Tutorial e pausa: `scripts/ui/tutorial.gd`, `menu_pausa.gd`, `hud.gd`, `tela_de_fase.gd`, `cena_historia.gd`
- Plataforma: `scripts/plataforma/fase_plataforma.gd`, `trilha_ate_o_lago.gd`, `jogadora_plataforma.gd`
- Nave dos Arrays: `scripts/nave/fase_nave.gd`, `estrelas.gd`, `scripts/ferramentas/gerar_nave.py`, `testar_nave.gd`
- Documentos do próprio projeto: `README.md`, `CHANGELOG.md`, `docs/GDD.md`, `docs/ROADMAP.md`, `docs/roteiro_abertura.md`, `docs/historia_lago_loop.md`, `docs/ideias_design.md`, `docs/fases_novas.md`
- Histórico Git das branches `feature/3d-terceira-pessoa` e `feature/estrutura-base`, e as pull requests [nº 1](https://github.com/LARISSA-RICCI/sobrevivente-da-logica/pull/1) e [nº 2](https://github.com/LARISSA-RICCI/sobrevivente-da-logica/pull/2)
- Prints em `docs/imagens/`
- Publicação: `.github/workflows/publicar-web.yml`

Último commit considerado neste texto: **`e9a73ec`** (30/11/2026, 11h32, America/Sao_Paulo) — “Converte a Nave dos Arrays para o visual 3D padrão do jogo”, publicado no site por volta das 11h34. Se a branch tiver andado depois disso, o CHANGELOG e o `git log` são o complemento natural deste documento.

---

*Documento preparado para uso em portfólio e na faculdade, em linguagem simples, a partir do que o jogo realmente faz hoje.*
