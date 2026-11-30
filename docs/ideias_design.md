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
