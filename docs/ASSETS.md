# Assets: Banho-Maria

Lista de produção e registro de origem. Arquivo sem linha aqui não entra no jogo. A coluna IA alimenta a declaração exigida por itch.io e Steam.

Regra: só entra em repositório público o que permite redistribuição do arquivo.

## Onde cada coisa é feita

| Tipo | Ferramenta | Original | No jogo |
|---|---|---|---|
| Personagens, objetos e salas | Blockbench | `art/models/*.bbmodel` | `assets/models/*.glb` |
| Paleta e peças da interface | Pixelorama | `art/ui/*.pxo` | `assets/ui/*.png` |
| Montagem da maquete | Editor da Godot | `game/spa/*.tscn` | o mesmo arquivo |
| Efeitos sonoros | A decidir na issue de áudio; o Templo Torto usa Earshot | `art/audio/` | `assets/audio/sfx/` |
| Música | A decidir na issue de áudio; o Templo Torto usa ACE-Step | pedido em texto, anotado aqui | `assets/audio/music/` |
| Logo e ícone | SVG gerado por script | `design/brand/` | `assets/ui/` |

## Lista de produção
Status: aprovado em 2026-12-25 (Lucas).

| ID | Nome | Tipo | Marco | Estado |
|---|---|---|---|---|
| A01 | Quatro primos | personagem | fatia | modelos prontos, fora do jogo |
| A02 | Seis clientes | personagem | fatia | modelos prontos, fora do jogo |
| A03 | Funcionários e pedreiros | personagem | fatia | modelos prontos, fora do jogo |
| A04 | Maquete, recepção e lavanderia | cenário | fatia | a fazer |
| A05 | Banheira quente | sala | fatia | a fazer |
| A06 | Sauna | sala | fatia | a fazer |
| A07 | Tapume e material de obra | objeto | fatia | a fazer |
| A08 | Toalhas, baldes, sais e lenha | objeto | fatia | a fazer |
| A09 | Massagem e óleos | sala | lançamento | a fazer |
| A10 | Máscara de lama | sala | lançamento | a fazer |
| A11 | Cenas da história | ilustração | lançamento | a fazer |

## Origem e licença

| Arquivo | Autor / fonte | Licença | IA | Alterações |
|---|---|---|---|---|
| `design/brand/logo-*`, `design/brand/icone*` | Claude (IA), escolha de Lucas Stopinski | reservada, ver `LICENSE-ASSETS.md` | sim | nenhuma |
| `design/brand/fonte/Shrikhand-Regular.ttf` | Shrikhand, Google Fonts | SIL OFL 1.1 | não | nenhuma |
| `addons/netfox`, `addons/netfox.internals` | Gálffy Tamás e colaboradores | MIT, no `LICENSE` de cada pasta | não | nenhuma |
| `addons/gdUnit4` | Mike Schulze | MIT, no `LICENSE` da pasta; fora dos builds | não | nenhuma |
| `art/models/`, `assets/models/` | Claude (IA), por `art/generator/` no Blockbench | reservada, ver `LICENSE-ASSETS.md` | sim | nenhuma |
| `assets/textures/` | Claude (IA), por `art/textures/generate.gd` | reservada, ver `LICENSE-ASSETS.md` | sim | nenhuma |
| `assets/fonts/Nunito.ttf` | Nunito, Google Fonts | SIL OFL 1.1, em `assets/fonts/OFL-Nunito.txt` | não | nenhuma |
| `design/prototypes/icones.js` | Claude (IA) | reservada, ver `LICENSE-ASSETS.md` | sim | nenhuma |
| `design/prototypes/cena*.png`, `design/screenshots/teste-de-arte/`, `design/screenshots/pessoas/` | capturas de `tests/visual/` | reservada, ver `LICENSE-ASSETS.md` | sim | as de `prototypes/` reduzidas ao tamanho interno |

`art/generator/generate.sh` refaz os modelos com o Blockbench aberto por script. Teste de arte (#12): uma prima, um cliente, a banheira, os balcões, os objetos e a obra; estilo aprovado em 2026-12-27 (Lucas). `tests/visual/people_test.tscn` mostra todas as pessoas lado a lado, de frente e de costas; com `-- PASTA` grava parado, carregando e no banho.
