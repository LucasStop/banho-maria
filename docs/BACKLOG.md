# Backlog: Banho-Maria

Fonte das issues iniciais. `~/.claude/templates/criar-issues.sh` lê este arquivo e cria uma issue por bloco `## `. Depois de criadas, a issue no GitHub é a fonte e este arquivo vira histórico.

Formato do bloco: `## título`, linhas de metadado (`id:`, `labels:`, `pai:` vira sub-issue, `depende:` vira "bloqueada por") e corpo em Markdown.

Status: Aprovado em 2026-12-25 (Lucas).

## epic: Fundação
id: fundacao
labels: epic

Base do projeto antes do primeiro dia de spa: esteira, contas externas e projeto vazio.

## epic: MVP
id: mvp
labels: epic
depende: fundacao

Protótipo cinza, primeiros dias completos com arte e lançamento da história de 10 dias.

## epic: Depois do lançamento
id: depois
labels: epic
depende: mvp

Versão em inglês e datas comemorativas. Novas histórias entram aqui.

## chore(ci): esteira de CI e lefthook rodando
id: ci
labels: fundacao
pai: fundacao

Rodar cada passo do CI localmente, `lefthook install`, ligar o CI no GitHub e marcar como obrigatório.

Aceite: PR de teste passa no CI; commit com segredo é barrado pelo hook.

## chore(net): cadastro do jogo na Epic
id: epic-cadastro
labels: fundacao
pai: fundacao

O Lucas cria o produto na Epic e guarda as credenciais fora do git. O repositório recebe só os nomes das variáveis.

Aceite: `.env.example` com os nomes; sala criada em teste local.

## chore(suporte): ligar o jogo ao formulário comum
id: formulario
labels: fundacao
pai: fundacao

O formulário é o mesmo dos seis jogos, criado na issue de suporte do Palco Abaixo. Aqui entra só o nome do jogo e o endereço.

Aceite: resposta de teste chega com Banho-Maria e a versão.

## chore(build): projeto vazio exportado para os três sistemas
id: esqueleto
labels: prototipo
pai: mvp
depende: ci

Criar `project.godot`, pastas, gdUnit4 e `export_presets.cfg`, copiando do Templo Torto o que a arquitetura lista. Conferir de novo as versões do ADR 0001 antes de instalar.

Aceite: os três arquivos saem do CI e abrem em máquina real.

## feat(net): dois jogadores com atraso simulado no mesmo Mac
id: rede-local
labels: prototipo
pai: mvp
depende: us-05

Pegar, largar, entregar e usar com dois jogadores a 100 ms, conforme o ADR 0002.

Aceite: um dia inteiro sem objeto duplicado ou perdido; resultado registrado no ADR 0002.

## test(playtest): protótipo cinza com gente jogando
id: playtest
labels: prototipo
pai: mvp
depende: us-05, us-06, us-07

Roteiro com as perguntas da seção 13 do GDD, sozinho e em dupla.

Aceite: respostas registradas e decisão do Lucas: seguir, mudar ou parar.

## docs(design): prototipar e aprovar as telas
id: telas
labels: fatia-vertical, design
pai: mvp
depende: playtest

Um protótipo por tela de `design/telas.md`, com os tokens do `DESIGN.md`.

Aceite: toda tela do lançamento com protótipo e data de aprovação.

## feat(ui): menu, sala, HUD, obra, fim do dia e pausa
id: interface
labels: fatia-vertical, design
pai: mvp
depende: telas, us-07, us-11, us-12

Telas T01 a T06, T09 e T11 no lugar dos textos e atalhos do protótipo. As outras telas ficam nas próprias histórias.

Aceite: cada tela igual ao protótipo aprovado, usável só com teclado ou só com controle; sala criada e acessada por código sem linha de comando.

## docs(assets): teste de arte da maquete
id: arte
labels: fatia-vertical, design
pai: mvp
depende: playtest

Um primo, um cliente, a banheira e um terreno em obra na Godot, em 360 linhas.

Aceite: capturas em três tamanhos de janela aprovadas pelo Lucas.

## feat(audio): som e música do lançamento
id: audio
labels: lancamento
pai: mvp
depende: us-16, us-17

Água, vapor, passos, clientes e música que acelera no fim do dia, com origem em `docs/ASSETS.md`.

Aceite: toda ação importante tem som e equivalente visual.

## US-01: atender um cliente
id: us-01
labels: feature, prototipo
pai: mvp
depende: esqueleto

Como jogador, quero entender o pedido e entregar o serviço, para ver o cliente sair feliz.

Aceite: Dado um cliente na recepção, quando faço os passos do pedido, então ele paga o preço mais gorjeta conforme a paciência; quando a paciência acaba, então ele sai sem pagar e nada mais é perdido.

## US-02: carregar e entregar
id: us-02
labels: feature, prototipo
pai: mvp
depende: us-01

Como jogador, quero carregar uma coisa por vez e passar para um colega, para dividir o trabalho.

Aceite: Dado um objeto ao alcance, quando pego, então não posso pegar outro; quando largo ou entrego, então ele fica no lugar ou com o colega; nenhum objeto some nem se duplica.

## US-03: banheira quente e toalhas
id: us-03
labels: feature, prototipo
pai: mvp
depende: us-02

Como jogador, quero preparar a banheira e cuidar das toalhas, para atender o pedido mais básico.

Aceite: Dado uma banheira vazia, quando encho, ponho sais e entrego toalha, então o cliente é atendido; a toalha passa por usada, lavada e seca antes de voltar; se esqueço a torneira, então o chão molha até alguém secar.

## US-04: dia com começo e fim
id: us-04
labels: feature, prototipo
pai: mvp
depende: us-01

Como jogador, quero um dia curto com resultado, para saber como fui.

Aceite: Dado um dia aberto, quando o tempo acaba, então ninguém mais entra, quem está dentro tem até 60 segundos para ser atendido e o resultado mostra atendidos, irritados e dinheiro.

## US-05: construir com o spa aberto
id: us-05
labels: feature, prototipo
pai: mvp
depende: us-03, us-04

Como jogador, quero escolher uma obra e atender em volta dela, para o spa crescer sem parar.

No protótipo, a obra era escolhida por tecla de depuração. Desde a T05, é escolhida na tela.

Aceite: Dado uma obra em qualquer terreno, com qualquer conjunto de salas, então toda sala, a recepção e a lavanderia continuam alcançáveis; a obra avança só com o spa aberto, continua no dia seguinte e não muda a paciência de ninguém.

## US-06: jogar sozinho sem internet
id: us-06
labels: feature, prototipo
pai: mvp
depende: us-04, us-09

Como jogador, quero jogar sozinho com um ajudante, para não depender de ninguém.

No protótipo, o dia abre direto, sem menu.

Aceite: Dado um computador sem internet, sem addon da Epic e sem credencial, quando abro o spa, então o dia começa com um ajudante na lavanderia e pode ser jogado até o fim.

## US-07: jogar com amigos pela internet
id: us-07
labels: feature, prototipo
pai: mvp
depende: rede-local, epic-cadastro

Como jogador, quero entrar no spa de um amigo com um código, para atender junto de casas diferentes.

No protótipo, criar e entrar na sala é por argumento de linha de comando, sem tela. A tela da sala vem na issue `interface`.

Aceite: Dado dois computadores em redes diferentes, quando um cria a sala e o outro digita o código, então o dia começa sem mexer no roteador; com 100 ms de atraso, um dia inteiro termina sem objeto duplicado ou perdido; quando um convidado cai, então o dia segue; quando quem hospeda sai, então todos veem o aviso em até 10 segundos.

## US-08: sauna
id: us-08
labels: feature, fatia-vertical
pai: mvp
depende: us-05

Como jogador, quero cuidar da lenha e das pedras, para oferecer sauna.

Aceite: Dado uma sauna pronta, quando ponho lenha, jogo água e entrego toalha, então o cliente é atendido; sem lenha ela esfria e o serviço para, sem perder o que foi feito.

## US-09: funcionários com uma tarefa
id: us-09
labels: feature, prototipo
pai: mvp
depende: us-03

Como jogador, quero contratar ajudantes, para automatizar o que mais me atrasa.

Aceite: Dado um contratado, quando a tarefa dele aparece, então ele a faz sozinho e nenhuma outra; ele nunca bloqueia passagem nem segura objeto que alguém precisa por mais de 10 segundos parado.

## US-10: clientes com manias
id: us-10
labels: feature, fatia-vertical
pai: mvp
depende: us-01

Como jogador, quero clientes com manias diferentes, para cada dia ter surpresa.

Aceite: Dado cada um dos seis tipos, quando ele é atendido, então a mania muda o atendimento como no GDD e aparece em imagem e som antes de pesar.

## US-11: dívida por parcelas
id: us-11
labels: feature, fatia-vertical
pai: mvp
depende: us-04

Como jogador, quero pagar a dívida no meu ritmo, para abrir o spa e a história.

Aceite: Dado dinheiro e o dia mínimo, quando pago uma parcela, então abre a parte da história e do spa; sem pagar, nada é perdido e os dias continuam; na conta do GDD, o médio com 70% de atendimento quita no dia 10.

## US-12: três dificuldades
id: us-12
labels: feature, fatia-vertical
pai: mvp
depende: us-04

Como jogador, quero fácil, médio e difícil, para ajustar o desafio.

Aceite: Dado a escolha entre dias, quando mudo a dificuldade, então mudam só a paciência e quantos clientes chegam.

## US-13: quatro primos
id: us-13
labels: feature, fatia-vertical
pai: mvp
depende: telas

Como jogador, quero escolher um primo, para me reconhecer na tela.

Aceite: Dado quatro primos, quando escolho um, então só a aparência muda; duas pessoas não ficam com o mesmo; cada um se distingue por cor, símbolo e silhueta em imagem cinza.

## US-14: spa guardado
id: us-14
labels: feature, fatia-vertical
pai: mvp
depende: us-05, us-11

Como jogador, quero que o spa fique guardado, para continuar no dia seguinte.

Aceite: Dado um dia concluído, quando o jogo fecha no meio da gravação ou abre um arquivo de versão antiga, então o spa anterior continua legível; arquivo de versão mais nova não é sobrescrito; o spa do convidado não muda.

## US-15: opções e acessibilidade
id: us-15
labels: feature, fatia-vertical
pai: mvp
depende: telas

Como jogador, quero ajustar som, controles, texto e movimento, para jogar com conforto.

Aceite: Dado as opções, quando mudo algo e reabro o jogo, então a escolha continua valendo; tudo funciona só com teclado ou só com controle, e os ícones de botão acompanham o aparelho em uso.

## US-16: massagem
id: us-16
labels: feature, lancamento
pai: mvp
depende: us-08

Como jogador, quero acertar o óleo e massagear, para oferecer massagem.

Aceite: Dado uma sala de massagem, quando trago o óleo pedido e completo a ação, então o cliente é atendido; óleo errado só gasta tempo; dá para largar e voltar.

## US-17: máscara de lama
id: us-17
labels: feature, lancamento
pai: mvp
depende: us-08

Como jogador, quero misturar e aplicar a lama, para oferecer o serviço mais caro.

Aceite: Dado uma sala de lama, quando busco, misturo, aplico e enxáguo na ordem, então o cliente é atendido; passo fora de ordem não é aceito e nada é perdido.

## US-18: história de 10 dias
id: us-18
labels: feature, lancamento
pai: mvp
depende: us-16, us-17, telas

Como jogador, quero uma história curta sobre a herança, para querer ver o próximo dia.

Aceite: Dado cada parcela paga, quando o dia começa, então vejo uma cena de até 20 segundos, com texto; sozinho posso pular na hora, e em grupo ela pula quando todos aceitam; sem quitar no dia 10, seguem dias extras até o final.

## US-19: continuar depois do fim
id: us-19
labels: feature, lancamento
pai: mvp
depende: us-18

Como jogador, quero continuar com meu spa depois da história, para ver até onde ele vai.

Aceite: Dado a dívida quitada, quando abro o spa, então começa um dia livre com tudo que construí.

## US-20: falar com a gente
id: us-20
labels: feature, lancamento
pai: mvp
depende: telas, formulario

Como quem joga, comprou ou instalou, quero pedir ajuda, avisar de erro ou mandar ideia, para o jogo melhorar.

Aceite: Dado o menu ou a pausa, quando escolho Fale com a gente, então o formulário abre no navegador com jogo e versão, e nada mais, no endereço; o contato é opcional e pede consentimento; sem navegador, a tela mostra o endereço para copiar.

## US-21: baixar e abrir
id: us-21
labels: feature, lancamento
pai: mvp
depende: us-07, us-10, us-12, us-13, us-14, us-15, us-18, us-19, us-20, interface, audio, loja

Como jogador de Mac, Windows ou Linux, quero baixar e abrir sem ajuda, para jogar com qualquer amigo.

Aceite: Dado um computador limpo de cada sistema, quando sigo as instruções da página, então o jogo abre e entra na mesma sala que os outros dois.

## US-22: versão em inglês
id: us-22
labels: feature, depois-do-lancamento
pai: depois
depende: us-21

Como jogador de fora do Brasil, quero jogar em inglês, para entender a história.

Aceite: Dado a opção de idioma, quando escolho inglês, então todo o texto aparece em inglês, com o nome e o logo Spa Heirs.

## US-23: primeira data comemorativa
id: us-23
labels: feature, depois-do-lancamento
pai: depois
depende: us-21

Como jogador, quero conteúdo de uma data comemorativa, para voltar ao spa.

Aceite: Dado a atualização instalada, quando escolho a data, então há cliente, enfeite e piada próprios, e o spa salvo continua igual depois.

## docs(loja): página, capa e imagens da loja
id: loja
labels: lancamento, design
pai: mvp
depende: us-18, arte

Capa com o logo sobre arte do jogo, imagem com obra e atendimento juntos, texto da página, instruções para abrir, aviso de privacidade e declaração de uso de IA.

Aceite: página completa em rascunho, aprovada pelo Lucas antes de publicar.

Mídia e divulgação (GIFs, banner, trailer, miniatura, devlog e conferência) seguem `docs/PUBLISH.md` da pasta `draft-take` do estúdio, fora deste repositório.
