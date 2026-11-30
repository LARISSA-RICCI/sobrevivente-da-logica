# Proposta: fases novas de Front-End e Banco de Dados

> Só design, ainda sem código. Anotado em 29/11/2026, a partir das 21 artes em pixel art que a Larissa mandou.
>
> As artes propostas para o jogo estão em `assets/referencias_fases_novas/` (o Godot ignora essa pasta). Esta proposta **não muda o jogo**: outros trabalhos (tutorial, abertura, etc.) seguem no checkout principal.

O **Mundo 1** já existe e ensina a lógica de programação: Vila das Variáveis → Trilha até o Lago → Lago das Operações → Laços de Repetição → Castelo do Objetivo Final. As artes novas abrem dois mundos seguintes, no mesmo formato de sempre: **tela de fase com a arte dela** + **pergaminhos de dica** + **arena 3D** (câmera nas costas) ou **plataforma 2D** no meio do caminho. A vitória deixa de ser só “aguentar o tempo”: cada fase nova tem um objetivo que *é* o conceito.

O **FOR vs WHILE** já está no Mundo 1 (Fase 3). Aqui a gente não cria uma fase extra com o mesmo tema: sugere como o chefão dessa fase pode usar a arte nova do guerreiro e do mago.

---

## 1. Onde as fases entram na progressão

```
MUNDO 1 — A Jornada da Lógica          (já no jogo)
  Vila das Variáveis          arena         variáveis e tipos
  Trilha até o Lago           plataforma    sequência
  Lago das Operações          arena         + − × ÷
  Laços de Repetição          arena+chefão  FOR vs WHILE   ← aprimorar, não criar de novo
  Castelo do Objetivo Final   arena         algoritmo (fecha o Mundo 1)

MUNDO 2 — A Web                         (novo, depois do Castelo)
  Oficina do Esqueleto        plataforma    HTML
  Ateliê do Visual            arena         CSS
  Central do Cérebro          arena         JavaScript

MUNDO 3 — O Arquivo                     (novo, depois da Web)
  O Armário Digital           arena         o que é um banco de dados
  A Ponte dos Relacionamentos plataforma    ids, relacionamento e SQL
```

**Por que essa ordem?** No curso, primeiro a gente aprende a pensar (lógica), depois a montar o que a pessoa vê e clica (front-end) e, por último, a memória organizada do sistema (banco de dados). O Castelo continua sendo o “juntando tudo” da lógica; os mundos 2 e 3 são a aventura seguinte. No futuro, um “Castelo 2” pode misturar os três mundos.

**Por que alternar arena e plataforma?** É o ritmo que o jogo já tem e que funciona: uma fase de lado para ensinar com calma (pular, montar, encaixar) e uma arena para aplicar o conceito em movimento, desviando dos bugs.

**Como isso entra no código, quando for a hora:** basta acrescentar os dicionários em `scripts/mundo/dados_fases.gd` (`tipo`, `cena`, `imagem`, `dicas`, `comeca_no_tempo` / `comeca_no_nivel`), no mesmo formato das fases atuais. Nada disso é feito nesta etapa.

---

## 2. As cinco fases novas

### Fase A — Oficina do Esqueleto
**Mundo 2 · plataforma 2D · HTML: a estrutura da página**

A Lex entra numa página ainda vazia, só com o “osso” de um site: blocos com as tags `<h1>`, `<p>`, `<ul>`, `<a>` e `<img>`. Ela pula em cima deles (ou os empurra para o lugar, como nos blocos `{ }` da Trilha) e vai **montando o esqueleto da página**, de cima para baixo: primeiro o cabeçalho, depois os parágrafos, a lista, o link e a imagem. Se ela pular num bloco fora de ordem, a tag fica vermelha e solta uma faísca — a página “quebra” até ela encaixar a tag certa. O mascote é o esqueleto com a lupa das artes dela, apontando para o próximo encaixe.

- **Inimigos:** joaninhas de sempre e um bicho novo, a **Tag Quebrada** (`</` solta), que desfaz um bloco já colocado se encostar nele.
- **Vitória:** a página inteira fica montada (todos os encaixes certos) e o portal `</html>` abre. Tempo e XP viram bônus, não a meta.
- **O que a fase ensina jogando:** HTML não é “enfeite”: ele diz *o que existe* na página e *qual é a função* de cada parte. Sem o esqueleto, não tem site.
- **Paleta e cenário:** céu em degradê azul → laranja, como nas artes de front-end; plataformas no formato de janela de navegador; chão de “código-fonte” com `<html>` e `<body>`.
- **Artes:**
  - Tela de abertura do **Mundo 2:** `frontend_pilares.png` (os três pilares HTML, CSS e JavaScript, sem erro de texto).
  - Tela desta fase: `html_esqueleto.png` (o esqueleto com a lupa e as tags).
  - Pergaminho de dica: recorte do mesmo `html_esqueleto.png` (os blocos Cabeçalhos / Parágrafos / Links e Imagens). Se um dia a `frontend_visao_geral.png` for corrigida, ela vira um segundo pergaminho, mais explicativo.

### Fase B — Ateliê do Visual
**Mundo 2 · arena 3D · CSS: o visual do site**

A arena é a **mesma página** que ela acabou de montar, só que “pelada”: cinza, manequim sem roupa, casinhas sem cor, placas sem tipo de letra. Pelo chão rolam potes de tinta (cores), carimbos **Aa** (fontes), réguas (espaçamento) e selos **A+** (tamanho). Ela leva cada um até o ponto certo — um palco, uma vitrine, um letreiro — e o cenário **ganha cor e estilo na hora**, como nas artes: o manequim vira o personagem de boné e óculos, a janela ganha o botão START, o mundo deixa de estar pelado.

- **Inimigos:** **Bugs da Paleta**, que roubam a cor de um canto já pintado e devolvem o cinza. O chute e o tiro automático “fixam” a tinta se ela defender o lugar.
- **Vitória:** todos os pontos de estilo ligados (cor, fonte, espaçamento, tamanho e um canto “responsivo” que se adapta quando ela se aproxima — celular, tablet, computador). A página fica “bonitona”.
- **O que a fase ensina jogando:** CSS não inventa o conteúdo; ele veste o HTML. Sem CSS o site existe, mas está pelado. Com CSS, a mesma estrutura ganha cara, hierarquia e até um recorte para tela pequena.
- **Paleta e cenário:** começa cinza-azulado e termina no degradê azul → laranja das artes, com o personagem estiloso de boné como “vitrine” no centro (pode ser uma zona mais calma, no espírito da ilha segura da Vila).
- **Artes:**
  - Tela desta fase: `css_visual.png` (depois de corrigir o “compuador”; até lá, dá para usar mesmo assim e recortar a faixa “Responsivo” se o erro aparecer grande na tela).
  - Pergaminho de dica: recorte do antes/depois (“Sem CSS, HTML tá pelado” → “Com CSS, HTML tá de outfit”).

### Fase C — Central do Cérebro
**Mundo 2 · arena 3D · JavaScript: a interatividade**

A página já tem esqueleto e roupa, mas ainda está “parada”. Pela arena há **interruptores, botões CLIQUE, sinos de notificação e setas de atualizar**. Quando ela ativa um, o mundo reage: uma porta abre, uma plataforma sobe, um recado aparece, um baú entrega XP *sem ela precisar “recarregar” a fase*. Esse é o conceito: JavaScript é o cérebro que faz o site responder ao que a pessoa faz.

- **Inimigos:** **Listeners Zumbis** (eventos que disparam sozinhos, no lugar errado) e um **Undefined** fujão, que apaga um botão até ela o derrotar. **Chefão:** o cérebro-mascote das artes, só que bugado, com o raio na mão: ele só fica fraco quando ela liga os interruptores certos (“quebra a condição”, no mesmo espírito do mago WHILE).
- **Vitória:** todos os pontos interativos ligados e o chefão derrotado (ou a condição dele desligada). A página “ganha vida”.
- **O que a fase ensina jogando:** HTML estrutura, CSS veste, JavaScript reage a cliques, atualiza o que está na tela e busca dados sem recarregar tudo.
- **Paleta e cenário:** o mesmo degradê azul → laranja, agora com raios, botões brilhando e o mascote do cérebro em placas e no chefão.
- **Artes:**
  - Tela desta fase: `js_cerebro.png` (há um erro feio no texto “patro pai”; o ideal é corrigir ou recortar essa faixa antes de ir para a tela cheia — a arte de cima, com o cérebro e os três exemplos, está ótima).
  - Pergaminho de dica: recorte “Responder a cliques / Atualizar conteúdo / Mostrar notificações”.
  - A `frontend_cartaz.png` pode virar cartaz de corredor ou tela de “você desbloqueou o Mundo 2”, depois de corrigir os erros de texto.

### Fase D — O Armário Digital
**Mundo 3 · arena 3D · Banco de dados: a memória organizada**

A arena é um arquivo cyber escuro, azul de circuito, com um **armário enorme** no meio: quatro gavetas — **Clientes**, **Produtos**, **Pedidos**, **Pagamentos**. Pelo chão estão espalhados fichários, caixas e papéis (um “João”, um produto, um pedido, um pagamento). Ela pega cada item e leva até a gaveta certa, enquanto os bugs tentam bagunçar tudo. Se ela guardar no lugar errado, a gaveta recusa e o papel voa de volta. Conforme as gavetas enchem, o armário “lembra” e acende; se ela deixar a bagunça vencer, o sistema “esquece” e apaga um canto da arena (a frase das artes: *sem banco de dados, o sistema esquece tudo*).

Do lado de um fichário aberto, um exemplo simples mostra o pulo de dado para informação: `25`, `João`, `01/03/2026` viram “João tem 25 anos” quando entram na gaveta certa.

- **Inimigos:** **Bugs da Bagunça**, que arrancam papéis das gavetas e jogam no chão; **Duplicatas**, que parecem o item certo mas têm o dado trocado; **NULLs** esbranquiçados, que não encaixam em gaveta nenhuma até ela achar o valor que falta. A gaveta já organizada pode ser **zona segura** (os bugs não entram), como a ilha do lago da Vila.
- **Vitória:** as quatro gavetas completas e organizadas (cada tipo no lugar). Tempo e nível são plano B / bônus, no mesmo espírito da ideia dos pergaminhos da Fase 1.
- **O que a fase ensina jogando:** banco de dados é um armário digital. Cada gaveta (tabela) guarda um tipo de informação; linha é um registro, coluna é uma característica. Organizar não é frescura: é o que permite achar rápido e o que impede o sistema de esquecer.
- **Paleta e cenário:** azul cyber escuro, circuitos no chão, faixas laranja nas placas (como o rodapé das artes). O armário é o monumento do centro.
- **Artes:**
  - Tela de abertura do **Mundo 3:** `bd_titulo.png` (cartela ciano “ENTENDENDO BANCO DE DADOS”; a `bd_titulo_laranja.png` fica de reserva).
  - Tela desta fase: `bd_armario_digital.jpg` (o armário com as quatro gavetas).
  - Pergaminhos: `bd_dados_viram_informacao.jpg` (dado isolado vira frase), `bd_tabela_linha_coluna.jpg` (tabela, linha e coluna), `bd_organizacao.jpg` (armário arrumado × bagunçado — o rodapé desta arte está trocado; ver notas). A `bd_processamento.png` vira um quarto pergaminho se a gente recortar o título “Nerd-Minimalist Cyberpunk” e ficar só com a esteira Dado isolado → Processamento → Informação útil.

### Fase E — A Ponte dos Relacionamentos
**Mundo 3 · plataforma 2D · Relacionamentos por id e a conversa em SQL**

Uma ponte sobre um “rio de dados”. De um lado, plataformas-tabela de **Clientes** (Ana id 1, João id 2). Do outro, plataformas-tabela de **Pedidos** (pedido 101, pedido 102). No meio, pontes só abrem quando ela encaixa o **mesmo id_cliente** nos dois lados: o pedido 102 só atravessa com o João (id 2). É o relacionamento virando chão de verdade.

No fim da ponte há um **balcão de atendimento**: um monitor pede (“Quais são os clientes cadastrados?”) e o armário responde (“Ana, João”). Ela escolhe a pergunta certa (um pedacinho de SQL disfarçado de conversa) para abrir o portal. A dica das artes vale ao pé da letra: *banco de dados funciona como uma conversa*.

- **Inimigos:** joaninhas e o **Dado Órfão** (um pedido sem id de cliente), que cai no rio se ela não achar o elo. Não precisa de chefão: o próprio encaixe dos ids é o desafio.
- **Vitória:** todos os pares id_cliente ↔ pedido ligados e a “conversa” final respondida certo. Um recado curto pode mostrar o pulo seguinte, com cuidado (a arte `bd_decisoes.png` tem números trocados; ver notas): dados organizados e relacionados viram base para decisão.
- **O que a fase ensina jogando:** tabelas não vivem sozinhas; elas se conectam por identificadores. O sistema não “adivinha”: ele pede e o banco responde, nessa linguagem chamada SQL.
- **Paleta e cenário:** o mesmo azul cyber da arena anterior, agora visto de lado, com tabelas como plataformas e setas de relacionamento no parallax. Faixa laranja no portal final.
- **Artes:**
  - Tela desta fase: `bd_relacionamentos.png` (as duas tabelas ligadas pela seta; o cabeçalho `id_pedidos` é um detalhe pequeno, dá para usar).
  - Pergaminhos: `bd_conversa_sql.jpg` (o sistema pede, o banco responde) e, depois de uma revisão dos números, `bd_decisoes.png`.

### Aprimoramento (não é fase nova) — Laços de Repetição, o chefão

A Fase 3 do Mundo 1 já existe na lista, com a arte do guerreiro FOR e do mago WHILE, mas hoje só troca a tela e o nome na HUD: a arena e os inimigos ainda são os mesmos. Quando for a hora, o chefão fica assim, como o GDD já sonha:

- **Guerreiro FOR:** ataca um número *contado* de vezes (“repete 5 vezes”). Ela aguenta as cinco investidas, ou rebate na quinta.
- **Mago WHILE:** ataca *enquanto* a tocha dele estiver acesa. Ela apaga a tocha (quebra a condição) e o laço termina.

A arte nova `for_vs_while.png` (e a referência antiga, já usada em `assets/telas_de_fase/fase_lacos_for_while.png`) serve de tela e de cartaz do chefão. Paleta: céu azul, chão de terra laranja, como no cartaz. Isso entra na ordem de implementação depois das fases novas, ou no meio se a Larissa quiser ver o chefão logo — o desenho já está pronto há mais tempo.

---

## 3. Tabela-resumo e ordem de implementação

| Ordem no jogo | Fase | Conceito | Tipo | Vitória | Tela de fase | Pergaminhos / dicas |
| --- | --- | --- | --- | --- | --- | --- |
| Mundo 2, 1ª | Oficina do Esqueleto | HTML, a estrutura | plataforma | montar o esqueleto da página | `html_esqueleto.png` (abertura do mundo: `frontend_pilares.png`) | recorte das tags; depois, `frontend_visao_geral.png` corrigida |
| Mundo 2, 2ª | Ateliê do Visual | CSS, o visual | arena | pintar e vestir a página toda | `css_visual.png` | recorte “HTML tá pelado” → “outfit cheio de estilo” |
| Mundo 2, 3ª | Central do Cérebro | JavaScript, a interatividade | arena + chefão | ligar os interruptores e vencer o cérebro bugado | `js_cerebro.png` (recortada ou corrigida) | recorte dos três exemplos (clique, atualizar, notificação) |
| Mundo 3, 1ª | O Armário Digital | banco de dados, tabelas | arena | guardar cada item na gaveta certa | `bd_armario_digital.jpg` (abertura do mundo: `bd_titulo.png`) | `bd_dados_viram_informacao.jpg`, `bd_tabela_linha_coluna.jpg`, `bd_organizacao.jpg`, `bd_processamento.png` recortada |
| Mundo 3, 2ª | A Ponte dos Relacionamentos | ids, relacionamento, SQL | plataforma | ligar cliente ↔ pedido e “conversar” com o banco | `bd_relacionamentos.png` | `bd_conversa_sql.jpg`, `bd_decisoes.png` (depois de revisar) |
| Mundo 1, Fase 3 (já existe) | Laços de Repetição | FOR vs WHILE | arena + chefão | vencer o guerreiro (contado) e o mago (apagar a condição) | arte já no jogo + `for_vs_while.png` | a própria tela já explica os dois laços |

### O que fazer primeiro

A estimativa é em “ciclos” simples (um ciclo = uma sessão de implementação + a tela de fase ligada em `dados_fases.gd`). Nada disso começa agora.

1. **Oficina do Esqueleto (pequeno / médio, 1 ciclo)** — primeiro, porque a fase de plataforma já existe (`fase_plataforma.gd` + mapa de texto). É só um mapa novo, tiles das tags e a tela com a arte dela. O visual aparece logo no jogo e ensina muito claro.
2. **Ateliê do Visual (médio, 1–2 ciclos)** — reaproveita a “página” da fase anterior, agora como arena que muda de cor. A mecânica de “levar item ao ponto certo” também serve de ensaio para o Armário.
3. **O Armário Digital (médio, 2 ciclos)** — a arena mais emblemática das artes novas (o armário de quatro gavetas). Vale logo depois do CSS porque a mecânica de classificar itens é prima-irmã de “levar a tinta ao palco”, e o Mundo 3 ganha cara cedo.
4. **Central do Cérebro (médio / grande, 2 ciclos)** — pede interruptores, reações no cenário e um chefão com condição. Melhor fazer quando o ritmo arena-com-objetivo já estiver redondo.
5. **A Ponte dos Relacionamentos (médio / grande, 2 ciclos)** — por último: mistura plataforma com um mini-puzzle de ids e uma “conversa” no fim. Fica mais fácil quando o Armário já tiver ensinado tabela e gaveta.
6. **Chefão FOR vs WHILE (médio, 1–2 ciclos)** — pode furar a fila se a Larissa quiser ver o Mundo 1 completo antes de abrir o Mundo 2. O design já está no GDD; falta virar combate de verdade.

---

## 4. Notas sobre as artes (erros de texto, duplicatas, o que usar)

Várias artes têm uns errinhos típicos de texto gerado por IA. A ilustração está linda; o que atrapalha é a letra. Abaixo, o que eu vi em cada uma e a recomendação. O nome amigável é o arquivo já copiado para `assets/referencias_fases_novas/`; o código longo entre parênteses é o nome original do envio.

### Vale corrigir (ou recortar) antes de ir para a tela cheia

| Arquivo | O que tem de errado | Dá para usar? |
| --- | --- | --- |
| `css_visual.png` (`dcbb371c…png`) | **“compuador”** no lugar de “computador”, na faixa “Responsivo: celular, tablet, compuador”. | Sim, a arte é a melhor do CSS. O ideal é corrigir a palavra. Enquanto isso, a tela pode focar a parte de cima e o antes/depois do manequim, recortando a faixa. “HTML tá pelado” / “tá de outfit” é gíria de propósito, combina com o tom do jogo — isso eu não trataria como erro. |
| `js_cerebro.png` (`e12448d8…png`) | **“JavaScript manda no patro pai”** (provavelmente “padrão” ou “elemento pai”). É o erro mais estranho, bem no rodapé. | A parte de cima (cérebro, CLIQUE, atualizar, notificação) está ótima e pode ir para a tela *recortando* essa frase. Melhor ainda: corrigir o texto e usar a arte inteira. |
| `frontend_visao_geral.png` (`ecea7823…png`) | **“paràgrafos”** (o certo é “parágrafos”); **“qual è a função”** e **“È o esqueleto”** (é / É com acento agudo, não grave). | Boa como pergaminho *depois* da correção. Até lá, preferir `frontend_pilares.png` e `html_esqueleto.png`, que estão corretas. |
| `frontend_cartaz.png` (`e5588778…png`) | **“còm o que ele pode interagir”** (é “com”); **“e permitê que o usuário interaja”** (é “permite”). A mesma frase dos três pilares aparece duas vezes. “Agradável” nesta arte está certo. | Dá para usar como cartaz de corredor depois de corrigir. Não precisa ser tela de fase: `frontend_pilares.png` já cobre esse papel, e sem erro. |

### Dá para usar, com um asterisco

| Arquivo | O que observar | Dá para usar? |
| --- | --- | --- |
| `bd_organizacao.jpg` (`0c3c2064…jpg`) | O rodapé laranja está **trocado**: a arte fala de armário arrumado × bagunçado, mas o rodapé diz “Banco de dados funciona como uma conversa” (frase da arte de SQL). | Sim, como pergaminho, **recortando o rodapé**. Se der para trocar a faixa por algo como “Organização é o que permite buscar rápido”, fica perfeito. |
| `bd_processamento.png` (`90b532…png`) | O título é **“Nerd-Minimalist Cyberpunk — Um tema para amarrar os conceitos”**: parece resto de prompt de estilo, não uma frase para quem joga. A esteira de baixo (Dado isolado → Processamento → Informação útil) está clara e sem erro. | Sim, **recortando o título** e deixando a esteira + o rodapé “Organização é o que permite buscar rápido.” |
| `bd_relacionamentos.png` (`1e519e84…png`) | A chave da tabela Pedidos se chama **`id_pedidos`** (o mais comum é `id_pedido`, no singular). A seta e a explicação “João (id 2) fez o pedido 102” estão corretas. | Sim, na tela da Ponte. Se um dia reexportar, vale o ajuste do nome da coluna. |
| `bd_decisoes.png` (`a94bfb8b…png`) | Os **números não fecham** com o texto: João aparece como VIP nos dados brutos e como “No” no contexto; Ana gastou 200 e João 150, mas o texto diz que João “gasta muito”; o `ticket_medio` dela é 2,5 e o dele é 150. Mistura inglês (*Facts*, *Insights*, *No*) e falta acento em “frequencia”. | Usar só **depois de revisar os números e o texto**. Até lá, não vai para a tela nem para o pergaminho — ensinaria o conceito certo com um exemplo torto. |
| `for_vs_while.png` (`b4ab0281…png`) | Arte nova, limpa, sem erro de texto. O jogo **já tem** outra recorte do guerreiro e do mago em `assets/telas_de_fase/fase_lacos_for_while.png` (a partir da referência vertical antiga). | Sim, como variação ou cartaz do chefão. Não precisa trocar a tela atual se a Larissa preferir a que já está no jogo. |

### Sem erro de texto, pode ir direto

- `frontend_pilares.png` — abertura do Mundo 2.
- `html_esqueleto.png` — tela da Oficina (acentos certos: “É o esqueleto…”).
- `bd_titulo.png` e `bd_titulo_laranja.png` — cartelas “ENTENDENDO BANCO DE DADOS” (a ciano é a preferida; a laranja é reserva).
- `bd_armario_digital.jpg` — tela do Armário.
- `bd_dados_viram_informacao.jpg` e `bd_tabela_linha_coluna.jpg` — pergaminhos.
- `bd_conversa_sql.jpg` — pergaminho da Ponte.

### O que não copiei (e por quê)

- Dois arquivos eram **cópia idêntica** de outro: `1488ea9f…png` = `bd_titulo_laranja.png`, e `71398309…png` = a versão pixelada do esqueleto HTML (ver abaixo).
- `3531c13b…png` (e a cópia `71398309…png`) é o **mesmo desenho** de `html_esqueleto.png`, só que mais “esfarelado”, com a letra menos nítida. Fiquei com a versão limpa.
- `2364a6e4…jpg` é um take mais chapado do armário (fundo azul liso, sem circuito). Fiquei com `bd_armario_digital.jpg`, que combina com o resto da série cyber.

Quando a Larissa puder reexportar as artes com o texto corrigido, a gente só substitui o arquivo na pasta: o nome amigável continua o mesmo e o jogo (quando essas telas existirem) não precisa mudar de caminho.

---

## 5. Mapa dos arquivos

| Nome em `assets/referencias_fases_novas/` | Arquivo original do envio | Uso proposto |
| --- | --- | --- |
| `frontend_pilares.png` | `31bfecd1…png` | Tela de abertura do Mundo 2 |
| `html_esqueleto.png` | `9e0ef1f8…png` | Tela da Oficina do Esqueleto |
| `css_visual.png` | `dcbb371c…png` | Tela do Ateliê do Visual (corrigir “compuador”) |
| `js_cerebro.png` | `e12448d8…png` | Tela da Central do Cérebro (corrigir ou recortar “patro pai”) |
| `frontend_visao_geral.png` | `ecea7823…png` | Pergaminho extra, depois de corrigir acentos |
| `frontend_cartaz.png` | `e5588778…png` | Cartaz, depois de corrigir “còm” e “permitê” |
| `bd_titulo.png` | `3b17ecd1…png` | Tela de abertura do Mundo 3 |
| `bd_titulo_laranja.png` | `0aaec3c8…png` | Reserva da cartela de título |
| `bd_armario_digital.jpg` | `75f1d45e…jpg` | Tela do Armário Digital |
| `bd_dados_viram_informacao.jpg` | `4f955f09…jpg` | Pergaminho |
| `bd_tabela_linha_coluna.jpg` | `f1c094e8…jpg` | Pergaminho |
| `bd_organizacao.jpg` | `0c3c2064…jpg` | Pergaminho (recortar rodapé trocado) |
| `bd_processamento.png` | `90b532fd…png` | Pergaminho (recortar o título de prompt) |
| `bd_relacionamentos.png` | `1e519e84…png` | Tela da Ponte dos Relacionamentos |
| `bd_conversa_sql.jpg` | `8633a21c…jpg` | Pergaminho |
| `bd_decisoes.png` | `a94bfb8b…png` | Pergaminho, só depois de revisar os números |
| `for_vs_while.png` | `b4ab0281…png` | Cartaz / variação da tela do chefão do Mundo 1 |

---

## 6. O que esta etapa não faz

- Não mexe em cena, script, HUD nem em `dados_fases.gd`.
- Não abre o Mundo 2 no jogo e não publica nada no site.
- Não faz merge com `main`.

Quando a Larissa topar a proposta (ou pedir para trocar um nome, uma ordem, um tipo de fase), aí sim começa a implementação, na ordem da seção 3, numa sessão só para isso.
