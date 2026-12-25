# Guia de marca: Banho-Maria

Status: aprovada em 2026-12-25 (Lucas).

Em português: **Banho-Maria**. Em inglês: **Spa Heirs**. Estúdio: **Draft Take**.

## Conceito
- **Produto:** jogo cooperativo em que quatro primos atendem e reformam um spa herdado, tudo ao mesmo tempo.
- **Público:** de 1 a 4 pessoas, no computador, em dias de 5 a 8 minutos.
- **Personalidade:** acolhedor, irônico, vaporoso.
- **Ideia central:** letreiro e azulejo de balneário antigo. O nome fica na parede e a banheira solta vapor.
- **Visual do jogo:** spa como casinha sem telhado, azulejo e vapor; cada sala nova encaixa na maquete.
- **Evitar:** spa de luxo, bege minimalista, nudez ou piada sobre corpo, parecer simulador realista.

## Logo

| Arquivo | Uso |
|---|---|
| `logo-pt.svg`, `logo-pt.png` | Versão completa em português |
| `logo-en.svg`, `logo-en.png` | Versão completa em inglês, com o mesmo desenho |
| `logo-pt-uma-cor.svg`, `logo-en-uma-cor.svg` (e PNG) | Uma cor só: impressão, carimbo, marca d'água |
| `icone.svg`, `icone.png`, `icone-32.png` | Versão reduzida: banheira com vapor. Aplicativo, avatar, janela |

- **Regra própria:** Em português o hífen é obrigatório, no logo e no texto. Em inglês não há hífen.
- **Área livre:** 5% da largura do logo em todos os lados.
- **Tamanho mínimo:** logo completo com 240 px de largura; abaixo disso, usar o ícone.
- **Fundos:** creme, branco ou verde-água bem claro. Não usar sobre rosa, vinho ou verde-água da marca. Sobre cena do jogo ou fundo escuro, pôr uma chapa clara atrás.
- **Dentro do jogo:** usar o PNG. A Godot pode não desenhar os filtros e recortes do SVG.
- **Origem:** gerado por `draft-take/ferramentas/`, fora deste repositório. O SVG daqui é o mestre.

## Cores

| Nome | Cor | Função |
|---|---|---|
| verde-água | `#5FB7A8` | primeira palavra, água e superfícies |
| rosa | `#F2A7B0` | azulejo, banheira, fundo do ícone |
| azul | `#2C6E8F` | apoio: botões e água funda; não aparece no logo |
| creme | `#FFF6E9` | letras, vapor e fundo claro |
| vinho | `#5B2333` | contorno e texto |

Contraste medido. Texto pequeno pede pelo menos 4,5; texto grande e ícone, 3.

| Texto | Fundo | Contraste | Uso |
|---|---|---|---|
| vinho | creme | 11,3 | qualquer texto |
| vinho | rosa | 6,3 | qualquer texto |
| vinho | verde-água | 5,0 | qualquer texto |
| creme | azul | 5,2 | qualquer texto |

## Fontes
- **Título e logo:** Shrikhand, em `fonte/Shrikhand-Regular.ttf`, licença OFL em `fonte/OFL.txt`. Tem os acentos do português. Só em títulos curtos.
- **Texto e interface:** Nunito (proposta), licença OFL, a mesma do Templo Torto. Entra em `assets/fonts/` quando a interface começar.

## Tom de voz
Frases curtas, em português do Brasil, com "você". Humor na situação, nunca contra quem joga. Erro diz o que houve e o próximo passo.

| Momento | Exemplo |
|---|---|
| Fim do dia | Doze clientes felizes. Um dormiu na sauna. |
| Dívida | O banco ligou. Dissemos que era engano. |
| Cliente irritado | Foi embora sem pagar. A toalha também foi. |

## Usos proibidos
- Esticar, girar, trocar cores ou refazer o nome com outra fonte.
- Acrescentar brilho, degradê ou sombra que não esteja no desenho.
- Usar a versão completa em tamanho de ícone.
- Misturar o nome em português com o desenho em inglês, ou o contrário.

## Loja
Capas e imagens da Steam e do itch.io dependem de cenas do jogo e ficam para uma issue própria. O logo vai sobre arte do jogo, sem frase de propaganda. A capa pequena usa logo grande e, no máximo, um personagem.

## Uso de IA
Logo e ícone foram desenhados por IA (Claude, em SVG) e escolhidos por Lucas Stopinski. Isso entra em `docs/ASSETS.md` e na declaração da Steam.
