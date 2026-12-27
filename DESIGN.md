# Banho-Maria: DESIGN.md

Fonte única da identidade visual e dos padrões de interface. Regras do jogo ficam no [GDD](docs/GDD.md).

Status do design system: aprovado em 2026-12-25 (Lucas).

## 1. Brand
- Produto: jogo cooperativo em que quatro primos atendem e reformam um spa herdado, tudo ao mesmo tempo.
- Público: de 1 a 4 pessoas, no computador, em dias de 5 a 8 minutos.
- Personalidade: acolhedor, irônico, vaporoso.
- Conceito visual: letreiro e azulejo de balneário antigo. O nome fica na parede e a banheira solta vapor.
- Visual do jogo: spa como casinha sem telhado, azulejo e vapor; cada sala nova encaixa na maquete.
- Anti-referências: spa de luxo, bege minimalista, nudez ou piada sobre corpo, parecer simulador realista.
- Logo, ícone, cores, fontes e regras de uso: [design/brand/README.md](design/brand/README.md)

## 2. Princípios
1. Ler o pedido vem antes de enfeitar.
2. A silhueta identifica; a cor confirma.
3. Perigo aparece sempre em som e imagem.
4. O jogo é pixelado; o texto é nítido.

## 3. Imagem do jogo (proposta)

| Item | Regra |
|---|---|
| Altura interna | 360 linhas, ampliadas por número inteiro com `nearest` |
| Janela fora de 16:9 | O fator continua inteiro e a câmera mostra mais cenário; nunca estica nem corta o spa: cabem sempre 640 colunas, o spa e a coluna do HUD |
| Câmera | Ortográfica, oblíqua, fixa, com o spa inteiro na tela. O protótipo confirma se dá para ler os pedidos |
| Contorno | 1 pixel externo na cor `outline` |
| Luz | Manhã, tarde e fim de tarde ao longo do dia, em 4 níveis, sombra de borda dura |
| Formas | Casinha sem telhado, azulejo, cantos arredondados; cada sala encaixa como peça de maquete |
| Obra | Tapume e material em madeira crua, para se destacar do azulejo |

Diferença para os outros jogos do estúdio: interior no lugar de paisagem, verde-água e rosa no lugar de vermelho e amarelo, vapor em tudo.

## 4. Tokens da interface (proposta)
Valores no tema da Godot. Nenhum componente usa valor literal. Tema único, claro.

### 4.1 Cor

| Token | Valor | Uso | Contraste |
|---|---|---|---|
| `background` | `#FFF6E9` | Fundo de tela |  |
| `surface` | `#FFFCF6` | Painel e HUD |  |
| `foreground` | `#5B2333` | Texto | 11,3 |
| `muted` | `#7A4A57` | Texto secundário | 6,6 |
| `outline` | `#5B2333` | Bordas e contorno do jogo | 11,3 |
| `primary` | `#2C6E8F` | Ação principal, com texto branco | 5,6 |
| `highlight` | `#5FB7A8` | Seleção e destaque, com texto `foreground` | 5,0 |
| `danger` | `#B3152B` | Erro e perigo, com texto branco | 6,8 |
| `warning` | `#8A5200` | Atenção | 5,9 |
| `focus-ring` | `#1B5796` | Foco de teclado e controle | 6,8 |

Contraste medido contra `background`, ou contra o texto indicado.

HUD sobre o jogo usa painel opaco, nunca texto solto.

### 4.2 Tipografia
Títulos em Shrikhand, texto e interface em Nunito. As duas têm licença OFL e acentos do português.

| Estilo | Tamanho / linha em 1080p | Fonte | Uso |
|---|---|---|---|
| `display` | 72 / 80 | Shrikhand | Fim do dia |
| `h1` | 48 / 56 | Shrikhand | Título de tela |
| `h2` | 32 / 40 | Shrikhand | Seção |
| `body` | 24 / 32 | Nunito 600 | Texto e botões |
| `caption` | 20 / 28 | Nunito 600 | Dicas e legendas |
| `code` | 40 / 48 | Nunito 700 | Código da sala |

O texto acompanha a altura da janela. A opção de tamanho vai de 100% a 150%.

### 4.3 Espaço, forma e movimento
- Escala em 1080p: 8, 16, 24, 32, 48, 64. Margem de segurança: 48.
- Raio de 8 em botão e 16 em painel. Borda de 3. Elevação é faixa sólida de 4, sem desfoque.
- Resposta de botão em 100 ms, painel em 200 ms, resultado em 400 ms.
- Com "reduzir movimento", a câmera não treme e o painel aparece sem deslizar.

### 4.4 Ícones
PNG de 16 × 16 ampliado por número inteiro, com contorno. O ícone de botão muda conforme teclado ou controle.

## 5. Componentes
Estados obrigatórios: padrão, foco, pressionado e desabilitado; carregando e erro quando houver rede.

| Componente | Variantes | Telas |
|---|---|---|
| Botão | primário, secundário, perigo | todas |
| Cartão de primo | livre, ocupado, escolhido | T02 |
| Seletor de dificuldade | fácil, médio, difícil | T02 |
| Campo de código | vazio, preenchido, erro | T03 |
| Balão (`Balloon`) | serviço, nome da mania na porta, passo que falta, paciência em forma e número, obra, lugar apontado, o que os botões fazem agora | T04 |
| Aviso do HUD | passageiro (5 s), enquanto durar, dica com botão, legenda de som | T04, T11 |
| Botão desenhado (`Prompt`) | tecla, mouse, Xbox, PlayStation, Switch, genérico | T04 |
| Relógio do dia | aberto, último minuto, fechado | T04 |
| Dinheiro | normal, ganhou, gastou | T04, T05, T06 |
| Cartão de sala (`ItemCard`) | disponível, escolhida, sem dinheiro, bloqueada | T05 |
| Terreno do mapa (`ItemCard` em pé) | livre, com sala, em obra, escolhido | T05 |
| Nas mãos | vazio, com objeto | T04 |
| Linha de resultado | atendidos, irritados, dinheiro | T06 |
| Parcela da dívida | bloqueada, disponível, paga | T06 |
| Cartão de funcionário (`ItemCard`) | disponível, sem dinheiro, bloqueado, contratado | T06 |
| Quadro de cena | texto, avançar, pular | T07 |
| Linha de tecla | normal, ouvindo, conflito | T08 |
| Diálogo e aviso | confirmação, informação, erro | todas |

## 6. Padrões
- Tudo funciona só com teclado ou só com controle. O foco começa na ação principal.
- Um botão primário por tela.
- Escolha entre poucos marca a escolhida com cor e com um sinal, desenhado em imagem: a fonte não tem o sinal.
- O HUD do dia fica numa coluna à direita, fora do chão jogável; por isso o spa aparece um pouco à esquerda do centro.
- Balão fica em cima do que ele fala. Quando dois se cobrem, o segundo sobe. Só aparece botão que faz algo agora.
- O cliente fala do serviço que quer; a sala fala do passo que falta.
- Painel tem uma faixa de azulejo rosa e verde-água em cima.
- Espera de rede mostra texto depois de 300 ms, sempre com opção de cancelar.
- Só sair no meio do dia, demolir sala e apagar o spa guardado pedem confirmação.

## 7. Acessibilidade
- Contraste mínimo de 4,5:1 em texto e 3:1 em ícone.
- Teclas configuráveis, texto ajustável, legendas, reduzir movimento.
- Paciência aparece em número e em forma, nunca só em cor.
- Conferência manual com teclado, controle, imagem em cinza e som desligado.

## 8. Texto
- Português do Brasil, "você", frases curtas. Botão começa com verbo: "Criar sala".
- Erro diz o que houve e o que fazer: "Sala não encontrada. Confira o código com quem criou."
- Texto mora em `ui/texts.csv`, nunca na cena. O inglês entra depois, na mesma tabela.

## 9. Regras
Nenhuma tela é prototipada antes da B00 aprovada, nem implementada sem protótipo aprovado ([design/telas.md](design/telas.md)). Mudança em token ou componente atualiza este arquivo no mesmo PR.

## Histórico
- 2026-12-25: marca escolhida pelo Lucas; primeira versão deste documento.
- 2026-12-27: largura mínima de 640 colunas na imagem do jogo; HUD em coluna à direita; faixa de azulejo nos painéis.
- 2026-12-27: tokens e componentes passam para o jogo em `ui/theme.tres` e `ui/components/`.
