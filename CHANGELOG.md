# Changelog

Todas as mudanças importantes deste projeto serão documentadas neste arquivo.

O formato é baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/),
e este projeto adere ao [Versionamento Semântico](https://semver.org/lang/pt-BR/).

## [Unreleased]

### Alterado
- **O jogo virou 3D em terceira pessoa** (29/11/2026, a pedido da Larissa): câmera atrás da personagem, que agora é vista de costas. Antes era 2D visto de cima.
- Projeto configurado para 3D: resolução 1280x720, camadas de física 3D (mundo, jogador, inimigos) e clique do mouse não vira mais toque.
- Jogadora, Bug, projétil, gema de XP, spawner e ataque automático reescritos em 3D, mantendo a mesma lógica da versão 2D.
- HUD e joystick virtual ajustados para a nova resolução; dica de controles na parte de baixo da tela.

### Adicionado
- Câmera de ombro (`SpringArm3D`) que segue a personagem com suavidade; gira com o mouse (clique prende, Esc solta) ou arrastando o dedo na metade direita da tela.
- Modelo provisório da protagonista feito com formas simples (cabelo cacheado volumoso, óculos, headphone azul, blusa roxa com `</>`, calça e tênis) com animação de andar por código, em `cenas/jogador/modelo_personagem.tscn`.
- Modelo 3D do Bug (besourinho verde com olhões e antenas).
- Arena 3D low-poly: chão com grade de "papel quadriculado", céu pastel, sol com sombras, árvores, pedras, flores e a **Vila das Variáveis** (casinhas com `vidas = 3`, `nome = "Larissa"`, `feliz = true`).
- Ferramentas `scripts/ferramentas/gerar_modelos_3d.gd` (gera os modelos de formas simples) e `scripts/ferramentas/capturar_tela.gd` (tira screenshot do jogo).
- Screenshot `docs/imagens/prototipo-3d.png`.

### Removido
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
