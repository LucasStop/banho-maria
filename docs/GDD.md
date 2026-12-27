# GDD: Banho-Maria (Spa Heirs)

Documento de design do jogo: regras, conteúdo e sensação. Histórias e aceite ficam no [PRD](PRD.md); visual no [DESIGN](../DESIGN.md); origem dos arquivos em [ASSETS](ASSETS.md).

Status: aprovado em 2026-12-25 (Lucas).

Como ler: o que não tem marca foi decidido pelo Lucas em 2026-12-25. O que tem **(proposta)** foi sugerido por IA e aceito como ponto de partida nessa aprovação; pode mudar com o protótipo.

## 1. Resumo
- **Em uma frase:** quatro primos herdam um spa caindo aos pedaços e precisam atender os clientes enquanto os pedreiros constroem em volta.
- **Gênero, câmera e jogadores:** atendimento correndo com construção e administração, em 3D com pixel art. De 1 a 4 pessoas, sozinho ou online. Câmera oblíqua fixa que mostra o spa inteiro (proposta).
- **Duração:** dias de 5 a 8 minutos. História de 10 dias, cerca de 1 hora. Depois dá para continuar.
- **Clima:** engraçado.
- **Pilares**, em ordem de desempate (proposta):
  1. Dá para entender olhando. O que o cliente quer e o que falta aparecem na cena, não numa planilha.
  2. A obra muda o caminho. Construir com o spa aberto é o que faz este jogo ser outro.
  3. Errar custa dinheiro, nunca o jogo.

### Parentes próximos e o que muda

| Jogo | Em comum | O que muda aqui |
|---|---|---|
| Overcooked, PlateUp! | Carregar e preparar contra o tempo, em grupo | O lugar cresce com o serviço aberto; há história |
| Two Point Hospital | Salas, clientes com manias, humor | Quem joga atende com as próprias mãos |
| Korean Spa Simulator (previsto para 2027-02-02) | Recuperar um spa velho, até 4 pessoas | Comédia dos primos, maquete em pixel, obra com o spa aberto, Brasil |

O terceiro é o parente mais perigoso: a ideia de partida é quase a mesma. Por isso a obra entra já no protótipo.

## 2. Ciclo de jogo
- **A cada segundo:** ver o pedido, buscar, preparar, entregar, desviar da obra.
- **A cada dia:** receber clientes, decidir quem atender primeiro, encaixar obra e limpeza, ver o resultado.
- **Entre dias:** cena curta, pagar a parcela se quiser, contratar, mudar a dificuldade. A obra é escolhida com o spa aberto.

## 3. Regras

### Cliente
1. Entra, senta na recepção e mostra um pedido em figura.
2. Quer de 1 a 2 serviços, um por vez (proposta).
3. Tem paciência, que só gasta enquanto espera. Ser atendido devolve metade (proposta).
4. Satisfeito, paga o preço mais uma gorjeta conforme a paciência que sobrou.
   - Quem espera vai sozinho para a sala assim que ela fica pronta, por ordem de chegada. A toalha é entregue lá, depois do banho (proposta).
   - Com dois serviços, cada um é pago na hora, e a pessoa volta à recepção entre um e outro (proposta).
5. Paciência no fim: sai irritado e não paga. Se já estava na sala, a água fica usada e a toalha não (proposta). É o único castigo. O spa nunca fecha.
6. Ninguém tem nudez nem piada sobre corpo: cliente usa roupão, touca e roupa de banho antiga.

### Carregar e preparar
Cada pessoa leva **uma coisa por vez** (proposta). Dá para deixar no chão, no balcão ou entregar na mão de um colega (proposta).

| Sala | Passos (proposta) | Depois do uso |
|---|---|---|
| Banheira quente | Encher, pôr os sais, entregar toalha | Esvaziar |
| Sauna | Pôr lenha, jogar água nas pedras, entregar toalha | Varrer cinza |
| Massagem | Buscar o óleo certo, massagear, entregar toalha | Trocar o lençol |
| Máscara de lama | Buscar lama, misturar, aplicar, enxaguar | Lavar a bacia |

- **Banheira (proposta):** Usar abre a torneira, que enche sozinha em 6 s; Usar de novo fecha. Fechar antes da hora guarda a água que já entrou. Os sais só entram com a banheira cheia. Depois do banho, Usar abre o ralo, que esvazia sozinho.
- **Sauna (proposta):**
  - A lenha vem de uma pilha que não acaba, no meio do spa. O balde fica na bica, no canto da direita, e já volta cheio.
  - Cada lenha dá 45 s de fogo, e a sauna guarda até 90 s. A água só vale com o fogo aceso, uma vez por cliente.
  - Se o fogo apaga com alguém dentro, o serviço para onde estava e a paciência volta a correr. Com lenha nova, ele continua.
  - Depois do uso, varre-se a cinza segurando Usar por 3 s, sem buscar nada. Dá para largar e voltar.
- **Massagem (proposta):**
  - Quem deita pede um de dois óleos, alecrim ou lavanda. Cada um mora num balcão, não acaba, e muda na forma e no ícone, não só na cor. O óleo errado não entra: só gastou a viagem.
  - Com o óleo certo, massageia-se segurando Usar por 5 s. Enquanto ninguém massageia, a paciência corre.
  - Depois do uso, troca-se o lençol segurando Usar por 3 s, sem buscar nada.
- **Máscara de lama (proposta):**
  - A lama fica numa tina no quintal, à direita, e não acaba. Põe-se na bacia e mistura-se segurando Usar por 5 s, antes de o cliente chegar.
  - Com o cliente sentado, aplica-se segurando Usar por 3 s. A máscara descansa 12 s sozinha e sai com o balde da bica. O enxágue já é o fim: não leva toalha, e por isso o economista só vem para a lama se pedir outro serviço depois.
  - Passo fora de ordem não é aceito, e nada se perde. Depois do uso, lava-se a bacia segurando Usar por 3 s.
- Misturar e massagear pedem ficar no lugar por alguns segundos. Dá para largar e voltar, sem perder o que foi feito (proposta).
- **Toalha:** limpa, usada, lavada, seca. A quantidade é limitada, então faltar toalha é o engarrafamento de todos os dias (proposta).
- **Lavanderia (proposta):** toalha usada vai ao tanque (2 lugares), depois ao varal (4 lugares); seca, já conta como limpa e pode ir direto para o cliente ou para a prateleira.
- **Sais e pano (proposta):** há um pote de sais e um pano, que não acabam. Quem usa leva na mão e precisa largar para pegar outra coisa.
- **Esquecer ligado:** banheira transborda e molha o chão, que escorrega até alguém secar. Ninguém se machuca (proposta).

### Obra com o spa aberto
1. Quem joga escolhe a sala e o terreno. Pedreiros contratados constroem aos poucos, durante o dia.
2. A obra ocupa espaço: tapume no terreno e material no corredor em frente. É preciso dar a volta.
3. Obra não faz barulho nem incomoda os clientes.
4. São 6 terrenos na maquete. O spa começa com uma banheira quente em um deles (proposta).
5. Uma obra por vez, com 4 minutos de spa aberto. O que faltar continua no dia seguinte (proposta).
   - Paga-se ao escolher. O material só desce quando não há ninguém na casa em frente; objeto caído ali vai para a casa ao lado (proposta).
   - Sala pronta traz 2 toalhas limpas na prateleira e recebe cliente na hora (proposta).
   - Tab ou Y abre a tela de obra. Sozinho, o jogo espera; em grupo, o dia segue, e qualquer pessoa pode construir ou demolir.
6. Sala repetida é permitida; cada uma vale por si (proposta).
7. **Nenhum caminho sem saída (proposta):** com qualquer obra em qualquer terreno, toda sala, a recepção e a lavanderia continuam alcançáveis, com passagem de pelo menos 1,5 m. Um teste confere todas as combinações.
8. Não dá para demolir sala com cliente dentro. Demolir devolve metade do preço (proposta).
   - Também não dá com cliente a caminho dela, nem quando é a única sala (proposta).
   - O que estava na sala vai para o corredor, e quem estava nela sai andando. As toalhas ficam, e refazer a sala não traz outras (proposta).
   - Cliente que esperava um tipo de sala que deixou de existir aceita outro (proposta).

### Funcionários
1. Cada contratado faz **uma tarefa só**, sozinho e sem parar. O resto é de quem joga.
2. Tarefas (proposta): lavar toalhas, encher banheiras, buscar lenha, limpar.
3. Contrata-se uma vez, sem salário por dia (proposta). No máximo um por tarefa.
4. Sozinho, já há um ajudante no começo, na lavanderia (a tarefa é proposta), e chegam menos clientes.
5. Se mais gente entra, o ajudante inicial fica (proposta).
6. O que cada um faz (proposta):
   - **Lavanderia:** leva a toalha usada ao tanque, ao varal e à prateleira. Só pega o que já tem lugar para pôr.
   - **Banheiras:** esvazia, abre a torneira e espera ao lado para fechar. Sais e toalha ficam com quem joga.
   - **Limpeza:** pega o pano, seca o chão e devolve o pano. Se o pano está com alguém, espera.
   - **Lenha:** leva lenha para a sauna de fogo mais baixo, sempre que cabe. Só pode ser contratado com uma sauna pronta. Água e cinza ficam com quem joga.
7. Ajudante anda a 3 m/s, não escorrega e ninguém esbarra nele. Parado 5 s com algo na mão, larga no chão (proposta).
8. Contrata-se no escritório, entre os dias, e só quem abriu a sala contrata.

### Dívida
1. São 5 parcelas (proposta). Paga-se quando quiser, entre os dias, sem prazo nem castigo.
2. Cada parcela paga abre um pedaço da história e do spa. A sala que ela abre não pode ser construída antes.
   - Só quem hospeda paga, muda a dificuldade e abre o dia seguinte (proposta, como na T06).
3. A ameaça do banco é piada: o gerente aparece, ameaça e acaba pedindo um banho.
4. **10 dias e ritmo próprio (proposta):** cada parcela só pode ser paga a partir de um certo dia. Quem chega ao dia 10 sem quitar ganha dias extras, com clientes do dia 10, até pagar. O final vem com a última parcela.

### Fim do dia
A porta fecha quando o tempo acaba. Quem já está dentro pode ser atendido, sem gastar paciência, por até 60 segundos (proposta). Quem ainda não foi atendido depois disso sai e conta como irritado (proposta). O resultado mostra atendidos, irritados, dinheiro e a melhor confusão do dia.

### Dificuldade
Escolhida ao abrir o spa; dá para mudar entre dias (proposta). Muda só a paciência e quantos chegam.

| (proposta) | Fácil | Médio | Difícil |
|---|---|---|---|
| Paciência | 90 s | 60 s | 45 s |
| Clientes por dia | 0,8 vez | 1 vez | 1,25 vez |

### Número de pessoas (proposta)

| Pessoas | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Clientes por dia | 1 vez | 1,5 vez | 2 vezes | 2,4 vezes |

Dívida e preços não mudam com o grupo. Grupo ganha mais e gasta em mais salas; o dia mínimo de cada parcela impede que a história acabe cedo demais.

### Casos de borda (proposta)
- **Entrar no meio do dia:** entra na hora, pela porta. O número de clientes muda no dia seguinte.
- **Alguém cai da conexão:** o que levava cai no chão e a tarefa pode ser retomada.
- **Quem abriu a sala sai:** o dia termina sem valer. Volta-se ao começo dele.
- **Dois pegam a mesma coisa:** fica com quem o anfitrião viu primeiro.
- **Pausa sozinho:** o jogo para. **Pausa online:** só abre o menu de quem pausou.

## 4. Números de balanceamento
Todos são proposta e moram em um arquivo de dados.

| Número | Valor inicial |
|---|---|
| Velocidade | 4,5 m/s; 3,5 carregando balde ou lenha |
| Encher banheira | 6 s; transborda 2 s depois de cheia e molha uma casa a cada 1,5 s, até 8 |
| Esvaziar banheira | 3 s |
| Banho | 10 s |
| Sauna | 12 s; uma lenha dá 45 s de fogo, até 90 s |
| Máscara de lama no rosto | 12 s |
| Varrer a cinza, trocar o lençol, lavar a bacia | 3 s |
| Secar uma casa molhada | 1,5 s |
| Lavar e secar toalha | 5 s e 8 s |
| Correr | 8 m/s por 0,25 s, uma vez por segundo |
| Andar do cliente | 2,5 m/s |
| Chegada dos clientes | espalhada do segundo 5 até 60 s antes de fechar |
| Massagear, misturar lama | 5 s |
| Aplicar a máscara | 3 s |
| Toalhas no começo | 4; mais 2 por sala nova |
| Gorjeta | até 50% do preço, conforme a paciência que sobrou |
| Preço | banheira 20, sauna 25, massagem 30, lama 40 |
| Obra | sauna 80, massagem 120, lama 160, outra banheira 60 |
| Contratar | 80 cada |

### Dias da história, uma pessoa, no médio

| Dia | Minutos | Clientes | Serviços por cliente, em média | Mãos (s) | Novidade |
|---|---|---|---|---|---|
| 1 | 5 | 5 | 1 | 60 |  |
| 2 | 5 | 6 | 1 | 50 | parcela de 100 liberada |
| 3 | 5,5 | 7 | 1 | 47 | obra da sauna |
| 4 | 6 | 8 | 1,5 | 30 | parcela de 200 liberada |
| 5 | 6 | 9 | 1,5 | 27 | obra da massagem |
| 6 | 6,5 | 10 | 1,5 | 26 | parcela de 350 liberada |
| 7 | 7 | 10 | 1,5 | 28 | obra da lama |
| 8 | 7 | 11 | 1,5 | 25 | parcela de 550 liberada |
| 9 | 7,5 | 11 | 1,5 | 27 |  |
| 10 | 8 | 12 | 1,5 | 27 | parcela de 700 liberada |

"Mãos" é o tempo do dia dividido pelo número de serviços. Um serviço ocupa de 20 a 30 segundos de alguém, então a partir do dia 4 fica apertado sem ajudantes. É a hipótese que o protótipo mede.

### Conta da dívida
Dinheiro no fim de cada dia, antes de pagar. A conta é feita por `tests/core/divida_test.gd`, com as regras e os preços do jogo. Ela supõe:
- parcela paga e obra começada assim que dá, sem contratar ajudante nem repetir sala;
- gorjeta média de 25%;
- serviços divididos por igual entre os tipos de sala prontos. No dia da obra, a sala nova só atende depois dos 4 minutos.

| Caso | D1 | D2 | D3 | D4 | D5 | D6 | D7 | D8 | D9 |
|---|---|---|---|---|---|---|---|---|---|
| Fácil, atende 85% | 85 | 191 | 143 | 358 | 298 | 617 | 446 | 858 | 720 |
| Médio, atende 70% | 88 | 193 | 140 | 376 | 332 | 660 | 499 | 914 | 779 |
| Difícil, atende 55% | 83 | 193 | 141 | 373 | 318 | 653 | 500 | 915 | 780 |

Nos três casos a última parcela é paga no escritório, antes de abrir o dia 10. Ajudantes saem de uma sobra de 20 a 80: contratar cedo pode empurrar uma parcela para o dia seguinte. Quem atende só 40% no médio quita antes de abrir o dia 15.

## 5. Controles (proposta)

| Ação | Teclado e mouse | Controle |
|---|---|---|
| Andar | WASD | Analógico esquerdo |
| Pegar, largar, entregar | E | A / Cruz |
| Usar (encher, misturar, massagear) | Espaço, segurar | X / Quadrado, segurar |
| Correr um instante | Shift | B / Círculo |
| Apontar um lugar | Botão do meio | Direcional para cima |
| Escolher obra | Tab | Y / Triângulo |
| Pausar | Esc | Start |

Toda tecla pode ser trocada. Não há voz no jogo.

## 6. Personagens

### Os primos
Quatro primos herdeiros. Só a aparência muda; todos fazem tudo. Cada um tem cor, símbolo e silhueta (proposta): a prima de prancheta, o primo de bermuda, a prima de galocha e o primo de terno emprestado. Duas pessoas não usam o mesmo primo (proposta).

### Clientes
Pessoas comuns exageradas, com manias engraçadas. A mania muda um pouco o atendimento (proposta).

| Cliente (proposta) | Mania | O que muda |
|---|---|---|
| Seresteiro | Canta na sauna | Quem espera a até 7 m perde metade da paciência por segundo |
| Apressada | Cronometra tudo | 60% da paciência, gorjeta em dobro |
| Friorento | Nunca está quente o bastante | No meio do serviço para e pede mais um balde. Na sauna, lenha também serve |
| Indecisa | Troca de pedido uma vez | Pensa por 6 s na recepção, sem perder paciência. O segundo pedido é o que vale |
| Economista | Leva a toalha embora | Disfarça 4 s na porta, e quem pegar a toalha a traz de volta. Se ele sair, ela volta limpa no dia seguinte |
| Dorminhoco | Dorme no fim do serviço | Ocupa a sala, sem perder paciência, até alguém apertar Usar |

Regras das manias (proposta):
- Começam no dia 2, para o primeiro dia ensinar só o básico. Cerca de metade dos clientes tem uma, numa ordem fixa.
- A mania se anuncia na porta, antes de pesar: o nome aparece no balão até a pessoa se sentar, com um som próprio (o seresteiro afina a voz, a apressada aciona o cronômetro, o friorento bate os dentes, a indecisa faz "hum", o economista deixa cair uma moeda, o dorminhoco boceja).
- Mania que não cabe no spa não vem: sem sauna não há seresteiro, e com um só tipo de sala não há indecisa.
- Ajudante não cuida de mania. Acordar, levar o balde e parar o economista é com os primos.
- Toalha levada nunca se perde de vez: cliente irritado continua sendo o único castigo.

A graça está na mania, nunca em corpo, sotaque ou origem.

## 7. História
A herança quebrada. A turma herda um spa cheio de dívidas e precisa salvá-lo antes que o banco tome. Fica numa cidadezinha inventada de águas termais, no interior do Brasil: Caldas do Cochilo (proposta).

Cenas curtas, de até 20 segundos, com texto, que podem ser puladas quando todos concordam (proposta). A primeira vem antes de abrir um spa novo, e o relógio do dia espera por ela; as outras vêm na hora em que a parcela é paga, no escritório. Cada um vira as próprias páginas, que também viram sozinhas.

Sem quitar no dia 10, seguem dias extras, iguais ao dia 10, até a última parcela. Depois dela o spa continua em dias livres, com tudo o que foi construído.

| Momento (proposta) | O que acontece |
|---|---|
| Dia 1 | Os primos chegam. O testamento deixa o spa, a dívida e uma toalha |
| 1ª parcela | A cidade volta a aparecer. Abre o terreno da sauna |
| 2ª parcela | Acham o caderno de receitas da avó. Abre a massagem |
| 3ª parcela | O gerente do banco vem cobrar e pede um banho. Abre a lama |
| 4ª parcela | Descobrem por que o spa faliu: a avó nunca cobrava de ninguém |
| 5ª parcela | Spa quitado, festa na banheira. O gerente pede emprego |

## 8. Conteúdo do lançamento
- Um spa, em maquete com 6 terrenos (proposta), que cresce e continua no dia seguinte.
- Quatro salas: banheira quente, sauna, massagem e máscara de lama.
- 10 dias de história e, depois, dias livres sem fim.
- 4 primos, 6 tipos de cliente (proposta), 4 funcionários (proposta).

### Depois do lançamento
Uma atualização para cada data comemorativa (Halloween, Natal, Ano-Novo, Dia dos Namorados, São Patrício e outras), com conteúdo próprio.

## 9. Som e música (proposta)
- Água, vapor e madeira avisam antes de transbordar ou esfriar, junto com sinal na imagem.
- Obra aparece em poeira e movimento, sem barulho: a piada é o pedreiro na ponta dos pés.
- A banheira cheia com a torneira aberta toca um alerta antes de transbordar. O fogo que vai acabar antes do banho estala fraco nos últimos 12 s, com um balão pedindo lenha.
- Aviso toca igual em qualquer lugar do spa. Passo e trabalho ficam mais baixos com a distância.
- Música de rádio antigo: um choro com o spa aberto, que acelera aos poucos no último minuto do dia, e um bolero no menu, nas cenas e no escritório.
- Toda ação importante responde em som e imagem, sem mudar o estado do jogo.

## 10. Progressão
- O spa é salvo ao fim de cada dia e a cada escolha feita no escritório. Quem fecha o jogo no meio de um dia volta ao começo dele.
- Todo dia abre arrumado: toalhas limpas na prateleira, objetos no lugar, chão seco e salas vazias (proposta). Assim, continuar jogando e abrir o spa guardado dão no mesmo.
- Online, o spa é de quem abriu a sala. Quem visita joga tudo, mas o próprio spa não avança (proposta).
- Começar outro spa pede confirmação, e o antigo só é apagado quando o novo começa. O primo escolhido fica nas opções do computador, e continuar o spa usa o último (proposta).
- Guarda (proposta): dia, dinheiro, parcelas, salas e terrenos, obra em andamento, funcionários.

## 11. Acessibilidade (proposta)
- Teclas e botões configuráveis; segurar ou alternar para usar. Alternando, pegar, largar ou abrir um menu desliga.
- Pedido em figura e nome; paciência em forma e número, nunca só em cor.
- Reduzir movimento, tamanho do texto, legendas para sons importantes.
- O fácil serve para jogar com calma.

## 12. Fora do primeiro lançamento
Duas pessoas no mesmo computador, decorar livremente, outros idiomas e datas comemorativas. Também ficam fora (proposta): voz, jogar com desconhecidos, ranking, celular e console.

## 13. Perguntas do protótipo e do playtest
1. A pessoa entende o pedido sem ler instrução?
2. A obra no caminho diverte ou só atrapalha?
3. Sozinho com um ajudante dá correria boa ou sufoco?
4. Em grupo, as pessoas combinam quem faz o quê?
5. Dá para ver tudo com a câmera mostrando o spa inteiro?
6. Pedem para jogar mais um dia?
