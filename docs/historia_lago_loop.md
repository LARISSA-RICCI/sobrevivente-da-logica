# História do Lago Loop

Cenas de história (cutscene em quadros, estilo HQ) feitas com as artes da Larissa.
Elas ensinam **IF/ELSE** e fecham a viagem até o castelo.

A cena reutilizável é `cenas/ui/cena_historia.tscn`. Os textos e o ordem dos
quadros ficam em `scripts/mundo/dados_historias.gd`. As artes (já recortadas,
sem o botão de som do Instagram, no máximo 1280 px de largura) estão em
`assets/historia/lago_loop/`.

## Quando cada cena aparece

Cada uma roda **uma vez**, com o jogo pausado, **antes** da tela de fase.
Depois de vista ou pulada, o jogo grava a chave em `user://configuracoes.cfg`
(seção `[historia]`).

| id | Quando | Quadros |
| --- | --- | --- |
| `lago_inicio` | Ao chegar no Lago (depois da Trilha) | 01 a 04: a Lex segue a placa, encontra o pescador, ganha a chave condicional e anota o IF/ELSE |
| `lago_fim` | Ao sair do Lago, antes da tela dos Laços | 05 e 06: a Lex rema até o castelo à noite e chega ao portão com o baú |
| `pausa_castelo` | Antes da tela do Castelo | 07 (o texto já está na arte) + um cartão com o resumo: variáveis, operadores e IF/ELSE |

**Para rever:** `?historia=1` no link ou `-- --historia` no computador.
Dá para pular com o botão **Pular** ou **Esc**. Clique, toque, Enter ou espaço avançam o quadro.

Atalho para testar o Lago direto: `?fase=lago` (a história de abertura roda se ainda não foi vista, ou se você pediu para rever).

## Sobre o vídeo que a Larissa mandou

O arquivo era um vertical de **32,45 s** (1080×1920, 30 fps), feito no **Pippit AI**,
com marca d'água do Instagram `@IDEALIZE_STUDIO_` e a faixa
**"Main Theme (Delicious in Dungeon)"**. Não é a narração falada dos 7 quadros
da história: é um clipe cinematográfico (pôr do sol, a Lex no barco com a
espada dourada, um dragão vermelho sobre o castelo) com **legendas na tela**
no ritmo da música.

O áudio é contínuo, no estilo de trilha (e no fim tem um "stinger" alto).
**Não deu para transcrever a fala com Whisper** (o pacote não estava
instalado neste computador). Também **não colocamos o áudio no jogo**: a faixa
marcada no clipe é tema de outra obra, e encaixar o vídeo 9:16 na cutscene
não ficava simples nem limpo. Próximo passo possível, se a Larissa quiser:
uma narração original dela por cima dos quadros, ou um clipe sem trilha
com direito de uso.

### Legendas visíveis no vídeo (transcrição das legendas na tela, não inventadas)

Ordem em que as frases aparecem, de 0 s a ~28 s (depois o clipe escurece
com o logo do Instagram e a última frase ainda aparece fraca):

> ÀS MARGENS DO SONHO, SOL SE DESPEDE EM LARANJA... LAGO, MAGIA ESPERA POR QUEM OUSA SINAIS ANTIGOS GUIAM MEU CAMINHO NESTA JORNADA ETÉREA. NO HORIZONTE, O CASTELO ESPERA - ONDE SONHOS SE TORNAM REALIDADE. NO SILÊNCIO DO AMANHECER, A TERRA DESPERTA PARA UM SEGREDO ANTIGO. ENTRE AS TORRES VERDES, UM GUARDIÃO ETÉREO REVELA. NO OLHAR DELE, O FOGO DA LENDA DESPERTA.

A palavra **OUSA** (~7,0 s) aparece bem no corte de cena e sai um pouco
borrada, mas as quatro letras se leem.

## Testes

```bash
godot --headless --path . --script res://scripts/ferramentas/testar_historia.gd

# Foto de um quadro (em servidor sem tela, use xvfb-run):
godot --path . --script res://scripts/ferramentas/capturar_historia.gd -- \
      docs/imagens/historia-lago-loop.png lago_inicio 1
```
