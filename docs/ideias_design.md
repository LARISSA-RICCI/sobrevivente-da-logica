# Ideias de design — anotadas pela Larissa

Ideias para as próximas versões do **Sobrevivente da Lógica**. Ainda não foram feitas:
é a lista do que vem por aí. Anotado em 29/11/2026.

## 1. Zona segura na Vila
- Uma **ilha no meio do lago** onde os bugs não conseguem entrar.
- Serve para respirar um pouco, ler as dicas e planejar o próximo passo.
- Ideia técnica: os bugs não atravessam a água (colisão ou área proibida no spawner e no movimento deles).

## 2. Objetivo na primeira fase
- Em vez de só sobreviver 60 segundos, a meta é **coletar os pergaminhos** de tipos de dados:
  INT, FLOAT e STRING/BOOLEAN.
- A fase termina quando ela pega todos os pergaminhos. O tempo e o nível viram bônus ou plano B.
- Cada pergaminho coletado mostra a explicação daquele tipo (os pergaminhos já existem em `assets/telas_de_fase/`).

## 3. A primeira fase com cara de primeira fase
- Mais **guiada**: os pergaminhos ficam espalhados num caminho que guia o olhar
  e dá motivo pra explorar, em vez de um campo aberto sem direção.
- Começa mais calma (menos bugs, ondas mais espaçadas) e vai apertando aos poucos.
- Pode ter setas, placas ou um brilho apontando para o próximo pergaminho.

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
