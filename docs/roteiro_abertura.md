# Roteiro da abertura — Lex apresenta o Sobrevivente da Lógica

Roteiro limpo da apresentação em vídeo, montado a partir dos takes da Lex
(voz e avatar originais em pixel art, sem dublagem nova). Anotado em 29/11/2026.

O vídeo final fica em `/workspace/videos-larissa/apresentacao-lex-sobrevivente.mp4`
(cerca de 41,8 s, 1080×1080). O MP4 e os clipes **não entram no repositório**:
são arquivos privados da Larissa.

A tela de título do jogo usa uma cópia em **Ogg Theora**, muda, em
`assets/video/apresentacao_lex.ogv` (720×720, 12 fps, ~4,3 MB, sem faixa de
áudio). A conversão está em `scripts/ferramentas/gerar_video_capa.sh`. A capa
roda em loop e muda porque os navegadores bloqueiam autoplay com som; a voz
original da Lex permanece só no MP4. Não há música de terceiros no arquivo.


Ordem: clip10 (cortado) → take2 (cortado) → clip3 → clip4 → clip6 → clip5 → take1 → clip7 → cartela final.
O clip8 (outtake de dança em inglês) não entra. O clip9 é cópia exata do take1 e foi ignorado.

## 1. Apresentação — 3,28 s (00:00–00:03)

**Fala:** «Oi, eu sou a Lex[…], mas pode me chamar só de Lex.»

**Na tela:** a Lex em close, no fundo de pôr do sol, acenando e falando.

**Corte:** o clip10 original seguia com «venha ver o que eu aprendo no curso de ADS».
Essa frase foi retirada, a pedido da Larissa. O corte entra no silêncio aos **3,28 s**
do arquivo (a fala termina por volta de 3,02 s; o silêncio vai de ~3,20 s a ~3,31 s,
e o «venha» começa logo depois). O corte ficou limpo, então o clip10 entra nesta
versão curta.

> **Nota — confirmar o nome.** No começo do clip10 a Lex diz o nome completo
> além de «Lex». Uma transcrição ouviu «Lex em loop»; pode ser **Lexin Lu**.
> Precisa confirmar com a Larissa antes de legendarmos ou de usarmos o nome
> por escrito em tela.

## 2. Convite aos conceitos — 3,77 s (00:03–00:07)

**Fala:** «Bora relembrar os conceitos básicos da lógica da programação.»

**Na tela:** fundo escuro, a Lex no canto inferior esquerdo, e o título animado
«CONCEITOS DA LÓGICA DA PROGRAMAÇÃO» (amarelo, azul e vermelho).

**Corte:** o take2 original começava com «Oi pessoal, aqui é a Lex.» Como o
clip10 já abre com «Oi», esse cumprimento foi cortado. O take2 entra em **1,66 s**
(silêncio entre 1,56 s e 1,81 s; o «Bora relembrar» começa em 1,81 s) e vai até
**5,43 s**. O corte de áudio ficou limpo. A primeira linha do título («CONCEITOS DA»)
já está na tela quando o clipe começa; «LÓGICA DA PROGRAMAÇÃO» continua animando
em seguida.

## 3. Algoritmo — 6,04 s (00:07–00:13)

**Fala:** a Lex explica o que é um algoritmo.

**Na tela:** a lista «1. Definir problema / 2. Criar passos / 3. Testar solução»,
depois os exemplos «receita», «rotina» e «manual», e de novo a lista ao lado de
um computador.

**Observação:** a partir de ~3,75 s do clipe, o texto «Definir problema» aparece
cortado («Definir prot»), encostado no ícone. A fala ainda não tinha terminado
(segue até o fim do arquivo), então o trecho não foi encurtado.

## 4. Variáveis — 4,90 s (00:13–00:18)

**Fala:** a Lex explica o que são variáveis.

**Na tela:** três blocos no estilo de tipos de dados — o número «10», a palavra
«Oi» e um visto.

## 5. Entrada e saída — 5,08 s (00:18–00:23)

**Fala:** a Lex explica entrada e saída.

**Na tela:** um teclado (entrada) apontando para um computador e um gabinete (saída).

## 6. Operadores — 4,60 s (00:23–00:28)

**Fala:** a Lex explica os operadores.

**Na tela:** os símbolos «+ − ×» acima da Lex.

## 7. Convite a acompanhar — 5,13 s (00:28–00:33)

**Fala:** «Se você é uma pessoa curiosa e não sabe por onde começar nesse mundo
tech, me segue para ficar por dentro das dicas.»

**Na tela:** a Lex no fundo de pôr do sol, cercada de notebooks e celulares, fazendo
um gesto de convite.

Este trecho funciona melhor num post do que dentro do jogo. Se a mesma montagem
virar cutscene de abertura, dá para trocar depois por um convite para jogar.

## 8. Tchau — 5,85 s (00:33–00:39)

**Fala:** «Tchau galera! Até a próxima, parte dois.»

**Na tela:** a Lex acenando, com ícones de programação ao redor («if», «variable» e
outros).

## 9. Cartela final — 3,00 s (00:39–00:42)

**Fala:** silêncio (sem música).

**Na tela:** cartela quadrada, com o cenário da Vila das Variáveis ao fundo
(print `docs/imagens/cenario-cheio-vila.png`, recortado em quadrado e escurecido).
No alto, «SOBREVIVENTE DA LÓGICA» na fonte Press Start 2P. Embaixo, o link
`larissa-ricci.github.io/sobrevivente-da-logica`.

## Pontos de corte (nos arquivos originais)

| Clipe   | Entrada | Saída  | O que foi feito |
|---------|---------|--------|-----------------|
| clip10  | 0,00 s  | 3,28 s | Tirou o «venha ver… curso de ADS» |
| take2   | 1,66 s  | 5,43 s | Tirou o «Oi pessoal, aqui é a Lex.» |
| clip3   | 0,00 s  | 6,04 s | Inteiro (a fala vai até o fim) |
| clip4   | 0,00 s  | 4,90 s | Silêncio final aparado |
| clip6   | 0,00 s  | 5,08 s | Silêncio final aparado |
| clip5   | 0,36 s  | 4,96 s | Silêncio no começo e no fim aparado |
| take1   | 0,33 s  | 5,46 s | Silêncio no começo e no fim aparado |
| clip7   | 0,00 s  | 5,85 s | Ponta final aparada |
| cartela | —       | 3,00 s | Gerada para o vídeo, fora do repo |

Os silêncios foram medidos com o `silencedetect` do ffmpeg. Em cada ponta
sobraram cerca de 0,15 s de folga, para o corte não mastigar a última sílaba.
