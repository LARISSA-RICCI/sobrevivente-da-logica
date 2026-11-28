# 🎮 Sobrevivente da Lógica

> Nome provisório. Um **survivor-like 2D em pixel art** (no estilo de *Vampire Survivors*) feito em **Godot 4**, em que cada área do mundo ensina um pedaço da **lógica de programação**.

## 💡 O que é o jogo?

Você controla a protagonista (uma programadora de cabelo cacheado volumoso, óculos, headphone azul e blusa roxa com o símbolo `</>`). Ela **ataca sozinha** e o seu trabalho é **se mover** para desviar dos *bugs* que vêm de todos os lados, coletar XP e ficar mais forte.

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

- **Teclado:** WASD ou setas para andar. O ataque é automático!
- **Celular / tablet:** encoste o dedo na metade esquerda da tela e arraste (joystick virtual).

## 🚀 Como abrir no Godot 4

1. Baixe o **Godot 4.3 ou mais novo** (versão *Standard*, não precisa da .NET) em <https://godotengine.org/download>.
2. Clone este repositório:
   ```bash
   git clone https://github.com/LARISSA-RICCI/sobrevivente-da-logica.git
   ```
3. Abra o Godot, clique em **Importar** e escolha o arquivo `project.godot` da pasta do projeto.
4. Pressione **F5** para jogar.

## ✍️ Como editar no VS Code

1. Instale o [VS Code](https://code.visualstudio.com/).
2. Instale a extensão **godot-tools** (de *geequlim*) pelo painel de extensões.
3. Abra a pasta do projeto no VS Code (**Arquivo → Abrir Pasta**).
4. Os scripts ficam na pasta `scripts/` e usam **GDScript**, uma linguagem parecida com Python.
5. Para testar, deixe o Godot aberto e aperte **F5** nele depois de salvar no VS Code.

> Dica: para o VS Code ter autocompletar, deixe o Godot aberto com o projeto carregado e configure a extensão para usar o servidor de linguagem do editor (porta 6005).

## ▶️ Como rodar

- **No editor:** abra o projeto e aperte **F5**.
- **No navegador (Web):** menu **Projeto → Exportar…**, escolha o preset **Web** e clique em **Exportar Projeto**. Depois sirva a pasta exportada com um servidor local (por exemplo `python3 -m http.server`) e abra `localhost:8000`.

## 🤝 Como contribuir / fluxo de trabalho

- Cada mudança entra por **Pull Request**.
- Cada commit explica **o que** mudou e **por quê**.
- O histórico de mudanças fica no [CHANGELOG.md](CHANGELOG.md).

## 📄 Licença

[MIT](LICENSE)
