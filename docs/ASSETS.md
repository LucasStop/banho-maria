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
| A01 | Quatro primos | personagem | fatia | a fazer |
| A02 | Seis clientes | personagem | fatia | a fazer |
| A03 | Funcionários e pedreiros | personagem | fatia | a fazer |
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
