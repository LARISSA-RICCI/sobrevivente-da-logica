# Roadmap

Legenda: ✅ feito · 🔜 próximo · 💡 ideia

## Etapa 0: Fundação ✅

- ✅ Repositório, README, CHANGELOG, licença.
- ✅ Projeto Godot 4 configurado (começou em pixel art 2D, 640x360).
- ✅ Jogadora com movimento (teclado + joystick virtual) e vida.
- ✅ Inimigo Bug + spawner, ataque automático, XP e HUD.
- ✅ Preset de exportação Web.

## Etapa 0.5: Virada para 3D em terceira pessoa ✅ (29/11/2026)

> Decisão da Larissa: trocar o 2D visto de cima por 3D com a câmera atrás da personagem.

- ✅ Câmera de ombro (mouse + toque) e movimento relativo à câmera.
- ✅ Personagem provisória de formas simples, reconhecível de costas, com animação de andar.
- ✅ Bug 3D, projéteis, gemas de XP, spawner em anel e HUD funcionando em 3D.
- ✅ Arena com a Vila das Variáveis como decoração (primeiro em low-poly; virou pixel art depois).

## Etapa 1: Polimento do protótipo 🔜

- ✅ Exportar para Web e publicar uma versão jogável no GitHub Pages (29/11/2026).
- ✅ **Visual todo em pixel art 16-bit**, no estilo da personagem e das artes da Larissa: chão, céu, árvores, Vila das Variáveis, tecnologia, Bug, projétil, gema e HUD (29/11/2026).
- 🔜 Testar o toque de verdade no celular (joystick + girar câmera).
- ✅ Protagonista em pixel art billboard estilo Doom (costas/lado/frente + andar), a partir da arte aprovada (29/11/2026).
- ✅ Objetos de tecnologia no cenário (chaves `{ }`, monitor retrô, servidores com luzinhas).
- ✅ Bug em pixel art billboard (4 quadros), combinando com a protagonista.
- ✅ **Cenário da arena cheio**: bosques, arbustos, canteiros, cogumelos, cercas, placas, laguinho animado, borboletas, colinas e nuvens no horizonte, com MultiMesh (75 objetos visuais) (29/11/2026).
- 🔜 Cenário diferente em cada fase (Lago Loop com água, castelo à noite...).
- 🔜 Mais quadros de animação da protagonista: diagonais, dano e vitória.
- 🔜 Seta/indicador de bugs fora da tela (a câmera de trás não mostra tudo em volta).
- 🔜 Sons: tiro, dano, coleta de XP, música.
- 🔜 Tela inicial (menu) e botão de pausa.
- 🔜 Texto e botões adaptados para telas pequenas.

## Etapa 2: Upgrades como "conceitos de programação" 💡

- 💡 Ao subir de nível, escolher 1 entre 3 cartas de upgrade.
- 💡 Cartas: Variável, Laço for, Condicional, Função, Array...
- 💡 Cada carta explica o conceito em linguagem simples.

## Etapa 3: Fases temáticas 💡

- ✅ Telas de fase com as artes da Larissa (título, Vila, Lago das Operações, FOR vs WHILE, Castelo), gerenciador de fases por tempo/nível e nome da fase na HUD (29/11/2026).
- ✅ **Fases mistas**: primeira fase de plataforma 2D, "Trilha até o Lago", entre a Vila e o Lago, com o progresso (vida/XP/tempo) passando entre as cenas (29/11/2026).
- ✅ **Nave dos Arrays**: fase estilo Space Invaders entre os Laços e o Castelo, ensinando arrays e matrizes; visual 3D padrão da Vila/Trilha (geometria do fliperama, estética 3D) (30/11/2026).
- 🔜 Mais fases de plataforma (ex.: "Ponte dos Laços" antes do Castelo), com inimigos novos (formiga `null`, abelha que voa em laço).
- 🔜 Sons de pulo, pisão e coleta na fase de plataforma.
- 🔜 Cada fase mudar de verdade o cenário (cores, decoração) e os inimigos.
- 🔜 Pergaminhos de tipos (INT/FLOAT/STRING/BOOLEAN) como itens coletáveis na Vila das Variáveis.
- 🔜 Artes em resolução maior para a Vila e o Portão (hoje são miniaturas do Instagram).

- 💡 Vila das Variáveis (fase tutorial).
- 💡 Mercado dos Tipos de Dados.
- 💡 Arena das Operações.
- 💡 Bifurcação Condicional (se / senão).
- 💡 Lago / Templo dos Laços.
- 💡 Portão de Entrada / Saída.
- 💡 Castelo do Objetivo Final.
- 💡 Cada área como uma arena 3D própria (ou um mapa grande com regiões).

## Etapa 4: Chefes 💡

- 💡 **FOR** (guerreiro): ataques repetidos em quantidade contada.
- 💡 **WHILE** (mago): ataques "enquanto" houver condição; ponto fraco = quebrar a condição.
- 💡 Mais tipos de inimigos (rápido, tanque, que atira).

## Etapa 5: Progressão 💡

- 💡 Moedas e loja entre partidas.
- 💡 Salvar recordes (tempo e nível).
- 💡 Conquistas ligadas aos conceitos aprendidos.

## Etapa 6: Mobile e PC 💡

- 💡 Exportar para Android (APK/AAB) e iOS.
- 💡 Ajustar controles de toque (tamanho do joystick, vibração).
- 💡 Exportar para Windows, Mac e Linux.
- 💡 Suporte a controle (gamepad).
