# Ideias de design — anotadas pela Larissa

Ideias para as próximas versões do **Sobrevivente da Lógica**. Anotado em 29/11/2026.

## 1. Zona segura no laguinho da Vila — FEITO (29/11/2026)
- No laguinho da **Vila das Variáveis** (o que já existe no cenário, no ponto `(16, 0, 30)`) tem um **deck de madeira** no meio da água, com pedrinhas guiando até ele.
- A Lex chega **andando na água rasa** (ela não se afoga). As pedrinhas só mostram o caminho, do lado da vila / do começo do jogo.
- Bugs que entram na água **afundam e somem**, com um respinguinho, **sem soltar gema de XP** (para não virar uma fazendinha de pontos). Esse é o limite da zona segura.
- Bugs de treino do tutorial (`dano = 0`) **não afundam**, para o tutorial da primeira partida não quebrar por acidente.
- O spawner nunca cria bugs na água nem no deck.
- Quando ela chega perto, a HUD mostra: *“Zona segura: os bugs não atravessam a água! Eles afundam.”*
- O cenário da Vila é reaproveitado nas outras arenas 3D (Lago, Laços, Castelo), então a zona segura vale nessas fases também.
- Código: `scripts/mundo/zona_segura.gd`, `arena.gd`, `spawner.gd`, `scripts/inimigos/bug.gd`. Teste: `scripts/ferramentas/testar_ilha_segura.gd`. Print: `docs/imagens/ilha-segura.png`.

## 2. Objetivo na primeira fase — FEITO (30/11/2026)
- A meta da **Vila das Variáveis** é **coletar os 4 pergaminhos** de tipos de dados:
  INT, FLOAT, STRING e BOOLEAN (um por tipo, não STRING/BOOLEAN juntos: cada
  tipo ganha o próprio card, igual às 4 barracas da vila e ao texto da fase).
- A Vila **termina quando ela pega os 4**. Tempo (60 s) e nível 4 **não**
  encerram mais a fase: se chegarem antes, a HUD avisa *“Colete os pergaminhos que faltam!”*.
- Ao pegar, o jogo **pausa** e mostra um card curto com a fonte do jogo
  (ex.: `INT: número inteiro. vidas = 3`). Fecha com clique, toque ou Enter.
- Só aparecem na fase da Vila (Lago, Laços e Castelo reaproveitam o cenário, mas sem os pergaminhos).
- Tem um 5º pergaminho **bônus** (CONSTANTE), atrás das casas do oeste: não entra no 0/4 e dá 5 de XP.
- Código: `scripts/mundo/dados_pergaminhos.gd`, `pergaminho.gd`, `gerenciador_pergaminhos.gd`,
  `scripts/ui/card_pergaminho.gd`. Teste: `scripts/ferramentas/testar_pergaminhos.gd`.
  Print: `docs/imagens/pergaminhos-vila.png`.

## 3. A primeira fase com cara de primeira fase — FEITO (30/11/2026)
- Os 4 pergaminhos guiam um caminho: **INT** na entrada da vila (perto da placa),
  **STRING** no caminho do laguinho, **FLOAT** no deck da ilha segura, e
  **BOOLEAN escondido atrás da barraca BOOLEAN** (brilho e faíscas na borda;
  a seta da HUD só aponta para ele depois dos outros 3, ou quando ela chega perto).
  O card do BOOLEAN diz *“Explorar compensa!”*.
- HUD: contador **Pergaminhos 0/4** e uma setinha discreta para o mais próximo.
- Começo mais calmo: nos primeiros ~20 s da Vila (depois do tutorial) o spawner
  fica mais lento (ondas no dobro do intervalo, 1 bug por vez).
- Plaquinhas de madeira na vila: “Variável guarda um valor”, “INT FLOAT / STRING BOOL” e “Explore a vila!”.
- O tutorial da primeira partida não quebra: os pergaminhos só ficam coletáveis depois que ele termina (ou é pulado).

## 4. Lago Loop: água calma ou agitada (IF/ELSE)
- A história do Lago (cutscene já no jogo) ensina **IF/ELSE** com a metáfora da água:
  se estiver calma, a Lex segue em frente; se estiver agitada, escolhe outro caminho.
- **Redemoinhos-d'água** seriam um perigo: um caminho "errado" na condição.
- Ainda não está programado como mecânica (a fase do Lago continua sendo a arena 3D).
  Quando for fazer: a água da arena (ou uma fase de plataforma no lago) muda de estado,
  e a Lex precisa "ler" a condição antes de atravessar.

## 5. A chave condicional
- O pescador entrega a **chave condicional**: "ela se transforma no que você mais precisa,
  em uma espada... ou a chave".
- Hoje ela aparece como **dica/pergaminho** na tela da fase do Lago.
- Ideia para depois: um item que a Lex usa em bifurcação (abre um portão **ou**
  vira arma, conforme a situação — um IF/ELSE jogável).

## 6. Baús e operações no Lago
- A tela antiga do Lago falava de baús que só abrem com a conta certa
  (`4 + 2 = 6`, etc.). Isso pode voltar como um desafio extra no caminho do lago,
  junto com o IF/ELSE, sem trocar o conceito principal da fase.
