# PRD: Banho-Maria (Spa Heirs)

Jogo para 1 a 4 pessoas, sozinho ou online, em que primos atendem clientes num spa enquanto ele é construído. Regras completas no [GDD](GDD.md).

Status: aprovado em 2026-12-25 (Lucas).

## Problem Statement
Jogos de atender correndo em grupo costumam ficar sem graça para quem está sozinho e repetem fases soltas, sem um lugar que cresce. Os de administrar têm o lugar que cresce, mas deixam quem joga só olhando de cima. Falta um que junte os dois, com história e com cara de Brasil.

## Solution
Um spa só, que começa caindo aos pedaços e cresce com as portas abertas. Quem joga atende com as próprias mãos em dias de 5 a 8 minutos, escolhe a obra e paga a dívida no próprio ritmo. São 10 dias de história, cerca de 1 hora, e depois dias livres.

## User Stories
Cada história tem critério de aceite, que vira teste ([TESTING.md](TESTING.md), Rastreabilidade). História com tela aparece em [../design/telas.md](../design/telas.md).

Marcos: "P" é o protótipo cinza; "V", os primeiros dias completos com arte, com banheira e sauna; "L", o lançamento; "D", depois dele. Os critérios com números são proposta, como no GDD.

| ID | Marco | História | Critério de aceite (dado / quando / então) |
|---|---|---|---|
| US-01 | P | Como jogador, quero entender o pedido e entregar o serviço, para ver o cliente sair feliz | Dado um cliente na recepção, quando faço os passos do pedido, então ele paga o preço mais gorjeta conforme a paciência; quando a paciência acaba, então ele sai sem pagar e nada mais é perdido |
| US-02 | P | Como jogador, quero carregar uma coisa por vez e passar para um colega, para dividir o trabalho | Dado um objeto ao alcance, quando pego, então não posso pegar outro; quando largo ou entrego, então ele fica no lugar ou com o colega; nenhum objeto some nem se duplica |
| US-03 | P | Como jogador, quero preparar a banheira e cuidar das toalhas, para atender o pedido mais básico | Dado uma banheira vazia, quando encho, ponho sais e entrego toalha, então o cliente é atendido; a toalha passa por usada, lavada e seca antes de voltar; se esqueço a torneira, então o chão molha até alguém secar |
| US-04 | P | Como jogador, quero um dia curto com resultado, para saber como fui | Dado um dia aberto, quando o tempo acaba, então ninguém mais entra, quem está dentro tem até 60 segundos para ser atendido e o resultado mostra atendidos, irritados e dinheiro |
| US-05 | P | Como jogador, quero escolher uma obra e atender em volta dela, para o spa crescer sem parar | Dado uma obra em qualquer terreno, com qualquer conjunto de salas, então toda sala, a recepção e a lavanderia continuam alcançáveis; a obra avança só com o spa aberto, continua no dia seguinte e não muda a paciência de ninguém |
| US-06 | P | Como jogador, quero jogar sozinho com um ajudante, para não depender de ninguém | Dado um computador sem internet, sem addon da Epic e sem credencial, quando abro o spa, então o dia começa com um ajudante na lavanderia e pode ser jogado até o fim |
| US-07 | P | Como jogador, quero entrar no spa de um amigo com um código, para atender junto de casas diferentes | Dado dois computadores em redes diferentes, quando um cria a sala e o outro digita o código, então o dia começa sem mexer no roteador; com 100 ms de atraso, um dia inteiro termina sem objeto duplicado ou perdido; quando um convidado cai, então o dia segue; quando quem hospeda sai, então todos veem o aviso em até 10 segundos |
| US-08 | V | Como jogador, quero cuidar da lenha e das pedras, para oferecer sauna | Dado uma sauna pronta, quando ponho lenha, jogo água e entrego toalha, então o cliente é atendido; sem lenha ela esfria e o serviço para, sem perder o que foi feito |
| US-09 | P | Como jogador, quero contratar ajudantes, para automatizar o que mais me atrasa | Dado um contratado, quando a tarefa dele aparece, então ele a faz sozinho e nenhuma outra; ele nunca bloqueia passagem nem segura objeto que alguém precisa por mais de 10 segundos parado |
| US-10 | V | Como jogador, quero clientes com manias diferentes, para cada dia ter surpresa | Dado cada um dos seis tipos, quando ele é atendido, então a mania muda o atendimento como no GDD e aparece em imagem e som antes de pesar |
| US-11 | V | Como jogador, quero pagar a dívida no meu ritmo, para abrir o spa e a história | Dado dinheiro e o dia mínimo, quando pago uma parcela, então abre a parte da história e do spa; sem pagar, nada é perdido e os dias continuam; na conta do GDD, o médio com 70% de atendimento quita no dia 10 |
| US-12 | V | Como jogador, quero fácil, médio e difícil, para ajustar o desafio | Dado a escolha entre dias, quando mudo a dificuldade, então mudam só a paciência e quantos clientes chegam |
| US-13 | V | Como jogador, quero escolher um primo, para me reconhecer na tela | Dado quatro primos, quando escolho um, então só a aparência muda; duas pessoas não ficam com o mesmo; cada um se distingue por cor, símbolo e silhueta em imagem cinza |
| US-14 | V | Como jogador, quero que o spa fique guardado, para continuar no dia seguinte | Dado um dia concluído, quando o jogo fecha no meio da gravação ou abre um arquivo de versão antiga, então o spa anterior continua legível; arquivo de versão mais nova não é sobrescrito; o spa do convidado não muda |
| US-15 | V | Como jogador, quero ajustar som, controles, texto e movimento, para jogar com conforto | Dado as opções, quando mudo algo e reabro o jogo, então a escolha continua valendo; tudo funciona só com teclado ou só com controle, e os ícones de botão acompanham o aparelho em uso |
| US-16 | L | Como jogador, quero acertar o óleo e massagear, para oferecer massagem | Dado uma sala de massagem, quando trago o óleo pedido e completo a ação, então o cliente é atendido; óleo errado só gasta tempo; dá para largar e voltar |
| US-17 | L | Como jogador, quero misturar e aplicar a lama, para oferecer o serviço mais caro | Dado uma sala de lama, quando busco, misturo, aplico e enxáguo na ordem, então o cliente é atendido; passo fora de ordem não é aceito e nada é perdido |
| US-18 | L | Como jogador, quero uma história curta sobre a herança, para querer ver o próximo dia | Dado um spa novo ou cada parcela paga no escritório, quando isso acontece, então vejo uma cena de até 20 segundos, com texto; sozinho posso pular na hora, e em grupo ela pula quando todos aceitam; sem quitar no dia 10, seguem dias extras até o final |
| US-19 | L | Como jogador, quero continuar com meu spa depois da história, para ver até onde ele vai | Dado a dívida quitada, quando abro o spa, então começa um dia livre com tudo que construí |
| US-20 | L | Como quem joga, comprou ou instalou, quero pedir ajuda, avisar de erro ou mandar ideia, para o jogo melhorar | Dado o menu ou a pausa, quando escolho Fale com a gente, então o formulário abre no navegador com jogo e versão, e nada mais, no endereço; o contato é opcional e pede consentimento; sem navegador, a tela mostra o endereço para copiar |
| US-21 | L | Como jogador de Mac, Windows ou Linux, quero baixar e abrir sem ajuda, para jogar com qualquer amigo | Dado um computador limpo de cada sistema, quando sigo as instruções da página, então o jogo abre e entra na mesma sala que os outros dois |
| US-22 | D | Como jogador de fora do Brasil, quero jogar em inglês, para entender a história | Dado a opção de idioma, quando escolho inglês, então todo o texto aparece em inglês, com o nome e o logo Spa Heirs |
| US-23 | D | Como jogador, quero conteúdo de uma data comemorativa, para voltar ao spa | Dado a atualização instalada, quando escolho a data, então há cliente, enfeite e piada próprios, e o spa salvo continua igual depois |

## Implementation Decisions
- Godot 4.7.2 com GDScript tipado, com partes copiadas do Templo Torto: [ADR 0001](adr/0001-stack.md).
- Clientes, salas, objetos e obra são regras puras, decididas por quem hospeda: [ADR 0002](adr/0002-spa-e-rede.md).
- Sem servidor, banco de dados nem cadastro.
- Suporte pelo mesmo formulário dos seis jogos ([ARCHITECTURE](ARCHITECTURE.md)).

## Design Decisions
- Marca, cores e interface: [../DESIGN.md](../DESIGN.md) e [guia de marca](../design/brand/README.md).
- 3D com cara de pixel art, com contorno. O spa é uma maquete sem telhado, e cada sala nova encaixa nela.
- Lançamento só em português. Todo texto já nasce em arquivo de tradução.

## Testing Decisions
- Estratégia por parte: [TESTING.md](TESTING.md).
- Os dois testes mais importantes: nenhuma obra tranca o caminho, em todas as combinações de terreno; e a dívida pode ser paga, simulando os 10 dias.
- Correria boa ou sufoco só se decide com gente jogando.

## Out of Scope
- Do lançamento: duas pessoas no mesmo computador, decorar livremente, outros idiomas, datas comemorativas.
- Proposta: voz, jogar com desconhecidos, ranking, celular e console.

## Medidas de sucesso (proposta)
- **Protótipo:** o agente testa no Mac e no Nitro, sozinho e com as duas máquinas na mesma sala, e tudo funciona. Quando o Lucas joga, o sinal bom é: ele quer mais um dia e a obra é parte boa. Se não, a ideia muda antes da arte. O teste com três pessoas foi adiado em 2026-12-26; o teste do Lucas não trava. A diversão que ninguém testou é um risco aceito.
- **Lançamento:** três pessoas de fora terminam os 10 dias, uma em cada sistema, sem ajuda.

## Further Notes
- **Korean Spa Simulator** sai em 2027-02-02 com ideia parecida: spa velho para recuperar, sozinho ou com até três amigos. A diferença precisa aparecer na primeira imagem da loja: obra com o spa aberto, maquete em pixel e a comédia dos primos.
- O público de jogos de spa é pequeno nos exemplos vistos. A página vende primeiro a correria em grupo, e o spa como cenário.

### Decisões da revisão
Valem desde a aprovação de 2026-12-25:
1. Online, só avança o spa de quem abriu a sala.
2. Quem não quita a dívida no dia 10 continua em dias extras até pagar.
3. A obra ocupa também o corredor em frente, sem nunca trancar o caminho.
4. Funcionário não tem salário: paga-se uma vez, na contratação.
5. A cidade se chama Caldas do Cochilo.
6. O jogo é grátis por enquanto, como os outros cinco.
