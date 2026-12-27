# Inventário de telas: Banho-Maria

Fluxo e regras em [README.md](README.md). Tela só vai para desenvolvimento com status `aprovada`, e nenhuma tela é prototipada antes da B00 (identidade visual) estar `aprovada`.

| ID | Tela / fluxo | História (PRD) | Estados prototipados | Protótipo | Status | Aprovada em | Notas |
|---|---|---|---|---|---|---|---|
| B00 | Identidade visual: logo ou ícone, paleta e tipografia (`DESIGN.md` §1 e `brand/`) | todas | n/a | brand/ | aprovada | 2026-12-25 | Aprovar antes da primeira tela |
| T00 | Licença, só na primeira abertura | US-07 | padrão | [telas.html](prototypes/telas.html) | aprovada | 2026-12-27 | Exigida pelo acordo da Epic, como no Palco Abaixo |
| T01 | Menu inicial | US-06, US-20 | novo, com spa salvo, apagar o spa | [telas.html](prototypes/telas.html) | aprovada | 2026-12-27 | Falta "Abrir opções" e "Falar com a gente", que entram com as telas deles |
| T02 | Escolha de primo e dificuldade | US-12, US-13 | sozinho, em grupo, primo ocupado, esperando a turma | [telas.html](prototypes/telas.html) | implementada | 2026-12-27 | Nomes dos primos aprovados junto. Em grupo, em tela 4:3 com texto a 150%, a linha "Só a aparência muda" some para tudo caber |
| T03 | Criar e entrar em sala | US-07 | escolher, código digitado, criando, procurando, sala vazia, copiado, em grupo, queda, convidado, entrada no meio do dia, nove erros | [telas.html](prototypes/telas.html) | implementada | 2026-12-27 | |
| T04 | HUD do dia | US-01, US-03, US-04 | normal, dicas de teclado e controle, impaciente, irritado, pagou, último minuto, porta fechada, transbordou, obra (em curso, sem lugar, pronta), lugar apontado, alguém entrou | [telas.html](prototypes/telas.html) | implementada | 2026-12-27 | |
| T05 | Escolher obra | US-05 | disponível, sem dinheiro, em obra, bloqueadas, ocupado, com cliente, demolir, convidado | [telas.html](prototypes/telas.html) | implementada | 2026-12-27 | Só aparecem as salas que já existem no jogo; massagem e lama entram com as histórias delas |
| T06 | Fim do dia | US-04, US-09, US-11 | resultado (normal, sem irritados, ruim, convidado), escritório (parcela disponível, cedo demais, sem dinheiro, dia extra, quitado, convidado) | [telas.html](prototypes/telas.html) | implementada | 2026-12-27 | Se o spa não pôde ser guardado, esse aviso toma o lugar do aviso de dia extra |
| T07 | Cena da história | US-18 | sozinho, em grupo, esperando o grupo pular, todos os textos | [telas.html](prototypes/telas.html) | aprovada | 2026-12-27 | |
| T08 | Opções | US-15 | som, jogo, teclado, ouvindo tecla, conflito, controle, sobre | [telas.html](prototypes/telas.html) | aprovada | 2026-12-27 | |
| T09 | Pausa | US-07, US-20 | sozinho, online, três confirmações de saída | [telas.html](prototypes/telas.html) | aprovada | 2026-12-27 | Falta "Opções" e "Falar com a gente", que entram com as telas deles |
| T10 | Fale com a gente | US-20 | navegador abriu, navegador não abriu | [telas.html](prototypes/telas.html) | aprovada | 2026-12-27 | |
| T11 | Avisos de conexão | US-07 | convidado saiu, quem criou saiu, conexão caiu | [telas.html](prototypes/telas.html) | implementada | 2026-12-27 | "Convidado saiu" é um aviso do HUD |

Estados: padrão, vazio, carregando, erro (marcar os que se aplicam e foram prototipados).
Status: rascunho, em revisão, aprovada, implementada.

## Fluxos

| Fluxo | Telas | Protótipo navegável | Status |
|---|---|---|---|
| Jogar sozinho | T01, T02, T07, T04, T05, T06 | [telas.html](prototypes/telas.html) | aprovada |
| Jogar com amigos | T01, T03, T02, T07, T04, T05, T06, T11 | [telas.html](prototypes/telas.html) | aprovada |

## Como ver e conferir
Abrir `prototypes/telas.html` no Chrome: os botões, o teclado e a barra do topo levam de uma tela a outra. O fundo é a cena do teste de arte (`tests/visual/art_test.tscn`).

`node design/prototypes/capturar.mjs PASTA` fotografa todos os estados em 16:9 e 4:3, com texto a 100% e 150%, e falha se algo cortar, se sobrepor ou tiver contraste menor que 4,5:1. `tests/visual/capturas.sh PASTA` faz o mesmo com as telas do jogo, com os mesmos nomes de estado.
