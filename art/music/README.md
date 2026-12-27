# Música

Gerada no Mac com o ACE-Step 1.5 (licença MIT, código `v0.1.8` de `ACE-Music/ACE-Step-1.5`, modelos de `ACE-Music/Ace-Step1.5`, revisão `19671f406d603126926c1b7e2adc169acbcade22`). O programa e os modelos ocupam cerca de 11 GB e não ficam no repositório.

Para gerar de novo, dentro da pasta do ACE-Step instalada com `uv sync` e os modelos em `checkpoints/`:

```
PYTHONPATH=. .venv/bin/python <repo>/art/music/generate.py . saida dia 23
.venv/bin/python <repo>/art/music/loop.py saida/dia_23.wav dia.ogg 108
.venv/bin/python <repo>/art/music/loop.py --check dia.ogg
```

| Faixa | Semente | Batidas por minuto | Encaixe da repetição | Tentativas |
|---|---|---|---|---|
| `menu` | 23 | 92 | 0,90 | 3 |
| `dia` | 23 | 108 | 0,81 | 7 |

`generate.py` guarda os pedidos. `loop.py` acha o trecho que se repete melhor e faz a emenda. A semente foi escolhida pelo encaixe da repetição, que vai de 0 a 1: é medida, não gosto. O `.import` de cada faixa precisa de `loop=true`.
