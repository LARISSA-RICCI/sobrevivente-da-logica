# Changelog

Todas as mudanças importantes deste projeto serão documentadas neste arquivo.

O formato é baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/),
e este projeto adere ao [Versionamento Semântico](https://semver.org/lang/pt-BR/).

## [Unreleased]

### Adicionado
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
