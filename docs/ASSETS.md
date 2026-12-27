# Assets: Banho-Maria

Lista de produção e registro de origem. Arquivo sem linha aqui não entra no jogo. A coluna IA alimenta a declaração exigida por itch.io e Steam.

Regra: só entra em repositório público o que permite redistribuição do arquivo.

## Onde cada coisa é feita

| Tipo | Ferramenta | Original | No jogo |
|---|---|---|---|
| Personagens, objetos e salas | Blockbench | `art/models/*.bbmodel` | `assets/models/*.glb` |
| Ícones da interface | Desenhados em texto; `node art/generator/icons.mjs` exporta | `design/prototypes/icones.js` | `assets/ui/icons/*.png` |
| Tema da interface | Godot | `ui/theme.tres` | o mesmo arquivo |
| Montagem da maquete | Código, a partir da planta `data/plan.tres` | `game/house.gd`, `game/room_view.gd`, `game/work_view.gd` | o mesmo arquivo |
| Efeitos sonoros | Earshot 1.0.0; voz e assobio somados no próprio script | `art/audio/generate.py` | `assets/audio/sfx/*.wav` |
| Música | ACE-Step 1.5 | `art/music/generate.py` | `assets/audio/music/*.ogg` |
| Logo e ícone | SVG gerado por script | `design/brand/` | `assets/ui/` |

## Lista de produção
Status: aprovado em 2026-12-25 (Lucas).

| ID | Nome | Tipo | Marco | Estado |
|---|---|---|---|---|
| A01 | Quatro primos | personagem | fatia | no jogo |
| A02 | Seis clientes | personagem | fatia | no jogo |
| A03 | Funcionários e pedreiros | personagem | fatia | no jogo |
| A04 | Maquete, recepção e lavanderia | cenário | fatia | no jogo |
| A05 | Banheira quente | sala | fatia | no jogo |
| A06 | Sauna | sala | fatia | no jogo |
| A07 | Tapume e material de obra | objeto | fatia | no jogo |
| A08 | Toalhas, baldes, sais e lenha | objeto | fatia | no jogo |
| A09 | Massagem e óleos | sala | lançamento | no jogo |
| A10 | Máscara de lama | sala | lançamento | no jogo |
| A11 | Cenas da história | cena no próprio spa, sem arte nova | lançamento | no jogo |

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
| `assets/fonts/Shrikhand-Regular.ttf` | Shrikhand, Google Fonts | SIL OFL 1.1, em `assets/fonts/OFL-Shrikhand.txt` | não | cópia da fonte da marca |
| `assets/ui/logo-pt.png` | Claude (IA), escolha de Lucas Stopinski | reservada, ver `LICENSE-ASSETS.md` | sim | cópia do logo da marca |
| `assets/ui/icons/*.png` | Claude (IA), desenhados em `design/prototypes/icones.js` | reservada, ver `LICENSE-ASSETS.md` | sim | exportados em PNG por `art/generator/icons.mjs` |
| `assets/ui/icons/{key,xbox,ps,switch,pad}_*.png`, `mouse_middle.png` | Claude (IA), copiados do Templo Torto, do mesmo autor | reservada, ver `LICENSE-ASSETS.md` | sim | contorno trocado para a cor `outline` deste jogo |
| `assets/ui/check.svg` | Claude (IA) | reservada, ver `LICENSE-ASSETS.md` | sim | nenhuma |
| `assets/audio/sfx/*.wav`, `art/audio/generate.py` | Projeto, gerado com o [Earshot](https://github.com/Leonxlnx/earshot) 1.0.0 (código MIT). As falas e o assobio (`hello_singer`, `hello_fickle`, `fickle`, `sing_loop`, `whistle_loop`) são ondas somadas pelo script, com melodias próprias | reservada, ver `LICENSE-ASSETS.md`; o que o Earshot gera é de quem gerou, e as gravações de origem são CC0 | sim: pedidos e receitas escritos pelo Claude; nenhum modelo gera áudio | corte, volume e emenda pelo script |
| `assets/audio/music/*.ogg`, `art/music/*.py` | Projeto, gerado com o ACE-Step 1.5 | reservada, ver `LICENSE-ASSETS.md`; programa e modelos com licença MIT | sim: a música é gerada por modelo; pedidos escritos pelo Claude, sementes em `art/music/README.md` | corte em repetição, volume e emenda por `art/music/loop.py` |
| `design/prototypes/icones.js` | Claude (IA) | reservada, ver `LICENSE-ASSETS.md` | sim | nenhuma |
| `design/prototypes/cena*.png`, `design/screenshots/teste-de-arte/`, `design/screenshots/pessoas/` | capturas de `tests/visual/` | reservada, ver `LICENSE-ASSETS.md` | sim | as de `prototypes/` reduzidas ao tamanho interno |
| `design/store/*.png` | capturas do jogo 1.0.0 (estados `loja-*`, `t05`, `t06` e `t07` de `tests/visual/capturas.gd`); capa e banner montados pelo Claude (IA) com o logo sobre `tests/visual/art_test.tscn` | reservada, ver `LICENSE-ASSETS.md` | sim | capa e banner: recorte com o logo |
| `design/store/gifs/*.gif` | gravações do jogo 1.0.0 com o robô de teste | reservada, ver `LICENSE-ASSETS.md` | sim | corte, 640x360 e 12 quadros por segundo pelo ffmpeg |

`python3 art/audio/generate.py [nome ...]` refaz os sons; o que termina em `_loop` precisa de `edit/loop_mode=2` no `.import`.

`art/generator/generate.sh` refaz os modelos com o Blockbench aberto por script. Estilo aprovado em 2026-12-27 (Lucas) no teste de arte (#12). `tests/visual/art_test.tscn` mostra o spa do jogo num instante montado de propósito, com todas as manias, a sauna e a obra; com `-- PASTA` grava a imagem. `tests/visual/people_test.tscn` mostra todas as pessoas lado a lado, de frente e de costas; com `-- PASTA` grava parado, carregando e no banho.
