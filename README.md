# 🎮 Sobrevivente da Lógica

> Nome provisório. Um **survivor-like 3D em terceira pessoa** (no estilo de *Vampire Survivors*, mas com a câmera atrás da personagem) feito em **Godot 4**, em que cada área do mundo ensina um pedaço da **lógica de programação**.

![Protótipo 3D: a protagonista vista de costas, com cabelo cacheado, headphone azul e blusa roxa, cercada de bugs na Vila das Variáveis](docs/imagens/prototipo-3d.png)

## 💡 O que é o jogo?

Você controla a protagonista (uma programadora de cabelo cacheado volumoso, óculos, headphone azul e blusa roxa com o símbolo `</>`), vendo ela **de costas**, com a câmera logo atrás (terceira pessoa). Ela **ataca sozinha** e o seu trabalho é **se mover** para desviar dos *bugs* que vêm de todos os lados, coletar XP e ficar mais forte.

> 📌 Em 29/11/2026 o jogo mudou de **2D visto de cima** para **3D em terceira pessoa**, a pedido da Larissa. A versão 2D antiga continua no histórico do Git (branch `feature/estrutura-base`).

Quanto mais tempo você sobrevive, mais difícil fica. 🐛

## 🗺️ Tema

O mundo é dividido em áreas inspiradas em conceitos de lógica de programação:

- **Vila das Variáveis**
- **Mercado dos Tipos de Dados**
- **Arena das Operações**
- **Bifurcação Condicional** (se / senão)
- **Lago / Templo dos Laços**
- **Portão de Entrada / Saída**
- **Castelo do Objetivo Final**

Os chefes serão o **FOR** (guerreiro) e o **WHILE** (mago). Veja os planos em [`docs/ROADMAP.md`](docs/ROADMAP.md) e o design do jogo em [`docs/GDD.md`](docs/GDD.md).

## 🕹️ Controles

- **Teclado e mouse:** WASD ou setas para andar (sempre na direção para onde a câmera olha). **Clique** na tela para prender o mouse e **mexa o mouse** para girar a câmera. **Esc** solta o mouse.
- **Celular / tablet:** metade **esquerda** da tela = joystick para andar; metade **direita** = arraste o dedo para girar a câmera.
- O ataque é automático!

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
| `cenas/mundo/principal.tscn` | A cena do jogo: junta arena, jogadora, spawner, luz, céu e HUD |
| `cenas/mundo/arena.tscn` + `scripts/mundo/arena.gd` | Chão com grade, paredes invisíveis e decoração (árvores, Vila das Variáveis) |
| `cenas/jogador/jogador.tscn` + `scripts/jogador/jogador.gd` | Movimento, vida, XP e nível da protagonista |
| `scripts/jogador/camera_ombro.gd` | Câmera em terceira pessoa (mouse e toque) |
| `cenas/jogador/modelo_personagem.tscn` | **Só a aparência** da personagem (formas simples). Dá para trocar por um modelo 3D de verdade depois |
| `cenas/inimigos/` + `scripts/inimigos/bug.gd` | O inimigo Bug |
| `cenas/ui/` + `scripts/ui/` | HUD (vida, XP, tempo, fim de jogo) e joystick virtual |
| `assets/shaders/chao_grade.gdshader` | O "papel quadriculado" do chão |
| `scripts/ferramentas/` | Ferramentas: gerar os modelos de formas simples e tirar screenshot |

## ✍️ Como editar no VS Code

1. Instale o [VS Code](https://code.visualstudio.com/).
2. Instale a extensão **godot-tools** (de *geequlim*) pelo painel de extensões.
3. Abra a pasta do projeto no VS Code (**Arquivo → Abrir Pasta**).
4. Os scripts ficam na pasta `scripts/` e usam **GDScript**, uma linguagem parecida com Python.
5. Para testar, deixe o Godot aberto e aperte **F5** nele depois de salvar no VS Code.

> Dica: para o VS Code ter autocompletar, deixe o Godot aberto com o projeto carregado e configure a extensão para usar o servidor de linguagem do editor (porta 6005).

## 🧪 Como testar

1. Abra o projeto no Godot e aperte **F5**.
2. Ande com **WASD**: a personagem vira para onde anda e a câmera vem atrás.
3. Clique na tela e mexa o mouse: a câmera gira em volta dela. **Esc** solta o mouse.
4. Espere os bugs chegarem: os tiros (diamantes azuis) saem sozinhos; pegue as gemas de XP.
5. Deixe a vida acabar para ver a tela de **Fim de jogo** e clique em **Jogar de novo**.
6. Para testar o toque no PC: exporte para Web e use o "modo celular" das ferramentas de desenvolvedor do navegador (F12).

## ▶️ Como rodar

- **No editor:** abra o projeto e aperte **F5**.
- **No navegador (Web):** menu **Projeto → Exportar…**, escolha o preset **Web** e clique em **Exportar Projeto**. Depois sirva a pasta exportada com um servidor local (por exemplo `python3 -m http.server`) e abra `localhost:8000`.

## 🤝 Como contribuir / fluxo de trabalho

- Cada mudança entra por **Pull Request**.
- Cada commit explica **o que** mudou e **por quê**.
- O histórico de mudanças fica no [CHANGELOG.md](CHANGELOG.md).

## 📄 Licença

[MIT](LICENSE)
