# Arquitetura: Banho-Maria

Visão das partes do sistema e de como se conectam. Cada parte aqui ganha uma linha em [TESTING.md](TESTING.md). Decisões difíceis de reverter viram ADR em [adr/](adr/). Telas em [../design/telas.md](../design/telas.md).

Status: aprovado em 2026-12-25 (Lucas).

## 1. Contexto
- **O que o sistema faz:** jogo de atendimento e construção para computador. Sozinho, roda sem internet. Online, uma pessoa hospeda e até três entram. Regras no [GDD](GDD.md).
- **Quem usa e quem integra:** jogadores; Epic Online Services (EOS) para salas; um formulário externo para suporte; loja de jogos.
- **Restrições:** orçamento zero até a Steam, uma pessoa desenvolvendo, repositório público, Mac, Windows e Linux.

## 2. Partes do sistema

| Parte | Responsabilidade | Tecnologia | Pasta | Depende de | Dado sensível? |
|---|---|---|---|---|---|
| Regras | Cliente, objetos, salas, obra, funcionários, dia, dívida | GDScript puro, sem nó de cena | `core/` | nada | não |
| Dados do spa | Salas, passos, preços, dias, manias, terrenos | Recursos `.tres` em texto | `data/` | Regras | não |
| Partida | Maquete, personagens, câmera, efeitos | Cenas da Godot | `game/` | Regras, Dados, Rede | não |
| Rede | Criar e entrar em sala, transportar mensagens, avisar queda | Multiplayer da Godot, netfox, ENet, EOSG | `net/` | EOS | identificador do aparelho, IP |
| Interface | Menu, sala, HUD, obra, fim do dia, cenas, opções | `Control`, textos em `ui/texts.csv` | `ui/` | Rede, Regras, Progresso | não |
| Progresso e opções | Ler e gravar arquivos locais, converter versão antiga | JSON e `ConfigFile` | `game/save/` | Regras | não |
| Suporte | Abrir o formulário no navegador, com jogo e versão | `OS.shell_open` | `ui/` | formulário externo | contato, só se a pessoa quiser |
| Arte e áudio | Originais e arquivos prontos | ver [ASSETS](ASSETS.md) | `art/`, `assets/` | | não |
| CI e exportação | Verificar e gerar os três builds | GitHub Actions | `.github/` | Godot | credenciais em secrets |

Não existem: servidor próprio, API, banco de dados, contas e tarefas agendadas.

### O que vem do Templo Torto
Copiado, sem biblioteca comum: `game/controls.gd`, `game/save/`, `game/pixel_view.gd`, `net/session.gd`, `net/eos.gd`, `ui/ui_kit.gd`, tela de opções, `tests/run.sh` e `tests/export.sh`. Conferir na cópia o que era só do templo.

## 3. Diagrama

```mermaid
flowchart LR
  UI[ui/ menu, sala, HUD, obra] --> G[game/ partida]
  UI --> N[net/ sala e transporte]
  UI -->|abre no navegador| F[Formulário de suporte]
  G --> C[core/ regras puras]
  G --> D[(data/ salas, dias e preços)]
  G --> N
  G --> S[(user:// progresso e opções)]
  N -->|teste local| E[ENet]
  N -->|online| O[EOS]
```

Regra de dependência: `core/` não conhece ninguém. Só `net/` conhece ENet e EOS.

## 4. Fluxos principais

### Sozinho (US-06)
A mesma partida roda com um anfitrião local e nenhum convidado. Nada de `net/eos.gd` é carregado, então falta de internet, de cadastro ou do addon não impede jogar.

### Online: quem decide o quê (US-07)
Quem hospeda decide. Os outros enviam intenção, nunca resultado.

| Dado | Quem calcula | O que trafega |
|---|---|---|
| Movimento do próprio primo | Cada um prevê o seu; quem hospeda corrige | Comandos e posição |
| Pegar, largar, entregar, usar | Quem hospeda, em ordem de chegada | Pedido em mensagem confiável, com verbo e alvo; o resultado volta no estado seguinte |
| Clientes, funcionários, salas, obra | Quem hospeda, com `core/` | Estado inteiro, comprimido, 10 vezes por segundo |
| Dinheiro, dia, parcelas | Quem hospeda, com `core/` | No mesmo estado |
| Vapor, poeira, som | Cada computador (`game/spa_effects.gd`), pela diferença entre dois estados | Nada |
| Música | Cada computador (`game/music.gd`), pela fase e pelo relógio do estado: por isso acelera junto em todos | Nada |

O estado (`net/link.gd`) não tem garantia de entrega: o próximo corrige o que se perdeu, e o que chega fora de ordem é descartado pelo número do passo. Vai em partes de até 1000 bytes, porque a Epic aceita 1170 por pacote. O pedido do convidado espera a volta do relógio, para quem hospeda já saber onde ele está. Leva também o que a pessoa via na mão: se já mudou, é um toque repetido e não vale, senão devolveria o que o primeiro pegou. Quem pediu vê o objeto na mão depois de uma ida e volta; se o playtest achar lento, a mão passa a mostrar na hora.

A sala pela internet (`net/eos.gd`) é achada por um código de 5 letras e números, sem 0, O, 1, I e L. Se a Epic não responder, faltar chave ou o código estiver errado, o formulário diz o motivo e o jogo sozinho continua à mão. Ao fechar, o jogo espera até 3 s a Epic apagar a sala.

Todo objeto tem um número e um só dono por vez: o chão, uma mão, um posto (tanque, varal, prateleira, balcão, pilha de lenha, bica, tina de lama) ou uma sala. O dono fica só no objeto; o que a pessoa carrega é uma pergunta a `Spa`, nunca um segundo registro. `Spa.problem()` confere isso, e os testes perguntam a cada passo. É o que impede toalha duplicada. Motivos no [ADR 0002](adr/0002-spa-e-rede.md).

Cada tipo de sala é um arquivo que estende `core/room.gd` (`bath.gd`, `sauna.gd`, `massage.gd`, `mud.gd`) e responde às mesmas perguntas: o que falta (`need`), se o serviço anda (`is_working`), o que apertar Usar faz (`use`) e o que segurar Usar faz (`labor`). `Spa` não conhece os tipos. Sala nova entra em `Room.make`, que também refaz a sala certa a partir do estado que chega da rede.

### Dia (US-01 a US-05)
1. O dia carrega a lista de clientes, a dificuldade e o número de pessoas.
2. A cada passo fixo, quem hospeda avança paciência, serviços, funcionários e obra em `core/`.
3. Acaba o tempo: a porta fecha e quem está dentro é atendido.
   `Spa.pack()` devolve o estado inteiro em tipos simples: o mesmo valor viaja e testa. O arquivo guarda só o que passa de um dia para o outro (`game/save/spa_file.gd`).
   A obra e a demolição ficam em `core/works.gd`; as manias, em `core/habits.gd`; parcela, dificuldade e abrir o dia, em `core/office.gd`.
4. O resultado é mostrado, o spa é gravado no computador de quem hospeda, e vem a escolha de parcela, contratação e obra.

### Desenho
`Arena` lê o estado de `Spa` a cada quadro e o repassa: `House` é a maquete parada, montada da planta; `RoomView` é uma sala, com água ou fogo; `WorkView` é a obra; `Body` é uma pessoa, com pose e direção. Nenhum deles guarda regra. Os modelos ficam na memória desde o começo do dia, porque ler do disco no meio dele atrasa o quadro.

### Entrar no meio do dia (US-07)
`GameLobby` (`game/lobby.gd`) guarda quem está na sala, o primo de cada um, a dificuldade e em que tela quem hospeda está. Quem hospeda é o dono da lista e a manda inteira a cada mudança; o convidado só pede o próprio primo, e o pedido de um primo já confirmado por outra pessoa é recusado. Quem chega recebe o primeiro primo livre como sugestão, e ela cede a quem o escolher antes.

A cena da história aberta (`GameLobby.tale`) e os votos para pular vão junto com essa lista, também sozinho, quando ela está vazia. A cena não muda `place`: quem chega no meio entra no spa e cai nela. Enquanto há cena, o spa fica parado em todos os computadores, e quem hospeda a encerra aos 20 s. A cena não é gravada: a parcela já está paga no arquivo, e fechar o jogo no meio só perde o resto do texto.

A sala nunca fecha a porta: até a quarta pessoa, quem chega entra na hora. Quando o relógio dela acerta, quem hospeda manda o spa inteiro com as pessoas no lugar, em partes e com garantia de entrega (`Link.send_first`), e só depois o aviso de começo. Os outros recebem só "entrou fulano". O começo do dia usa o mesmo caminho.

### Telas
`Interface` (`ui/interface.gd`) é a única dona de qual tela e qual diálogo estão abertos. Cada tela é um arquivo em `ui/screens/`, desenhado para 1080 linhas e escalado inteiro. Com menu ou diálogo por cima, `PlayerInput.blocked` para o personagem; sozinho, `Main.hold` para o jogo também. O botão que fecha um diálogo só volta a agir no spa depois de solto. Atrás do menu fica o spa guardado, parado e sem ninguém. `--host`, `--join`, `--online` e `--code` abrem a sala direto, sem menu, para os testes, pelo mesmo caminho dos botões (`Main.create_room` e `Main.join_room`). `--enet` mantém o menu e abre a sala dele na rede local, com o código `TESTE`.

### HUD do dia (T04)
O HUD só lê o estado que todos os lados têm. `HudSigns` escreve os balões por cima do spa e `HudScreen` cuida dos painéis, avisos e legendas. O que aconteceu (pagou, foi embora, transbordou) não viaja pela rede: `News` compara o estado de agora com o da última olhada, em quem hospeda e no convidado. Se um estado se perder, o aviso perde só o detalhe do preço e da gorjeta.

Apontar um lugar é o único aviso com mensagem própria. `Pings` pede a quem hospeda, que recusa quem não joga, lugar fora do spa e repetição rápida, e repassa aos outros. Não muda o estado do jogo.

### Obra, resultado e escritório (T05 e T06)
Qualquer pessoa pede obra ou demolição, e quem hospeda confere (`Arena.order`). Quem hospeda age na hora, sem esperar o passo, porque sozinho o jogo está parado enquanto a tela está aberta. Pagar, contratar, mudar a dificuldade e abrir o dia são só de quem hospeda: as telas chamam as regras direto, e a rede não aceita esses pedidos.

A tela segue a fase do dia: o fim leva ao resultado, e um dia aberto leva ao HUD, em todos os lados. A passagem do resultado ao escritório não muda o spa, então viaja como aviso de quem hospeda (`Main.open_office`). Quem chega com o dia fechado, ou continua um spa guardado, cai direto no escritório.

### Licença, opções e contato (T00, T08 e T10)
O menu só abre depois da licença aceita, porque o acordo da Epic pede isso para entregar a biblioteca dela. `LicenseScreen.VERSION` sobe quando o texto muda, e o jogo pergunta de novo. Os caminhos por argumento, usados pelos testes, não passam por ela. O texto completo e os avisos de terceiros ficam em `ui/legal/` e vão no pacote; `tests/notices.sh` refaz os avisos e precisa rodar quando um addon, uma fonte ou a Godot muda.

Cada opção vale e é gravada na hora em `user://options.cfg`. Opções e contato abrem do menu ou da pausa e voltam para onde a pessoa estava. Com "Um toque liga, outro desliga", quem guarda o estado de usar é o `PlayerInput` de quem joga: para a rede é o mesmo comando segurado. Pegar, largar e abrir um menu desligam.

### Caminho livre (US-05)
A maquete é uma grade de casas de 1,5 m (`data/plan.tres`): um corredor em anel, os 6 terrenos por fora e lavanderia, balcões e recepção no meio. Como só se anda em quatro direções entre casas, toda passagem tem a largura mínima. O material de uma obra fecha só a casa do meio em frente ao terreno, e o anel deixa dar a volta. `obra_test.gd` prova isso nas 256 combinações de salas e obra, então o jogo não precisa conferir na hora. Clientes e funcionários usam a mesma grade para andar.

### Suporte (US-20)
1. O botão "Fale com a gente" fica no menu e na pausa.
2. Ele abre o formulário no navegador. O endereço leva só o nome do jogo e a versão.
3. O formulário pede tipo (ajuda, erro ou ideia) e mensagem. Contato é opcional, com caixa de consentimento.
4. Se o navegador não abrir, a tela mostra o endereço para copiar.

**Ferramenta: [Tally](https://tally.so).** Vale para os seis jogos, com um formulário só. Conferido em 2026-12-25 nas páginas da empresa:

| Critério | Tally, plano grátis | Google Forms |
|---|---|---|
| Quem responde precisa de conta | Não; resposta enviada sem login em 2026-12-26 | Relatos de pedido de login; anexo exige conta Google |
| Limite de respostas | Sem limite no [uso normal](https://tally.so/help/fair-use-policy) (referência: 50 mil por mês) | não conferido |
| Jogo e versão pelo endereço | [Campo oculto, grátis](https://tally.so/help/hidden-fields) | não conferido |
| Exportar e apagar | [Sim, à mão](https://tally.so/help/gdpr); apagar sozinho por prazo só no plano pago | não conferido |
| Onde ficam os dados | Europa, criptografados | não conferido |

**Endereço:** `https://tally.so/r/OQ0x98?game=spa-heirs&version=<versão>`. Os campos ocultos são `game` (sempre `spa-heirs`) e `version` (a versão do jogo, por exemplo `1.0.0`).

O formulário está na conta do Lucas. O endereço fica em um único lugar do código, para trocar de ferramenta sem mexer no resto.

## 5. Dados

| Dado | Onde | Observação |
|---|---|---|
| Partida em andamento | Memória de quem hospeda | Some ao fim |
| Progresso | `user://spa.json` | Número de versão; dia, dinheiro, parcelas, salas, obra e funcionários |
| Opções | `user://options.cfg` | Valor inválido volta ao padrão |
| Salas | EOS | Somem quando esvaziam |
| Mensagens de suporte | Ferramenta do formulário | Fora do jogo |

- **Gravação segura:** arquivo temporário, cópia `.bak`, troca. Se o principal não abrir, usa a cópia.
- **Versão:** mudança de formato leva função de conversão e teste com arquivo antigo.

## 6. Segurança e privacidade
- **Autenticação:** sem cadastro. A EOS usa um identificador anônimo do aparelho, só no modo online.
- **Mensagem da rede não é confiável:** quem hospeda valida remetente, tipo, tamanho e limites. Nenhum objeto da Godot é lido da rede.
- **Segredos:** nomes em `.env.example`, valores fora do git. O que vai dentro do jogo pode ser extraído, então a política do cliente na EOS recebe só o necessário para salas. Este jogo tem cadastro próprio na Epic, feito pelo Lucas.
- **LGPD, no suporte:** contato opcional, usado só para responder; aviso de privacidade no formulário; apagar a pedido e, à mão, depois de 12 meses. Não pedir idade, documento, nome completo nem anexo.
- **LGPD, no online:** a página do jogo informa que o IP e o identificador do aparelho passam pela Epic e que, em conexão direta, participantes da sala podem descobrir o IP uns dos outros.
- **Addons:** versão fixa e leitura antes de instalar.

## 7. Ambientes e deploy
- **Ambientes:** local com ENet, teste com EOS, lançamento. Não há servidor web nem porta local fixa.
- **Distribuição:** grátis por enquanto; a loja é definida na issue `loja`. Voltar atrás é publicar de novo a versão anterior.
- **Mac e Windows:** sem assinatura paga, o sistema avisa ao abrir. As instruções ficam na página.

## 8. Qualidade e operação
- **Testes:** [TESTING.md](TESTING.md).
- **Diagnóstico:** log local, sem envio automático, sem código de sala nem IP.
- **Metas:** 60 quadros por segundo no Mac M4 Pro e no Nitro; jogável com 100 ms de atraso; build de até 300 MB.

## 9. Riscos

| Risco | Impacto | Resposta |
|---|---|---|
| Parecer cópia de Korean Spa Simulator | Ninguém repara no jogo | Obra com o spa aberto já no protótipo; primeira imagem da loja mostra isso |
| Obra atrapalhar mais do que divertir | A ideia central cai | Segunda pergunta do playtest; tirar o material do corredor antes de mexer em mais nada |
| Dois pegam o mesmo objeto, com atraso | Toalha some da mão | Um dono por objeto, decidido por quem hospeda; medir com 100 ms |
| Funcionário travar no caminho | Spa para | Pessoas não se bloqueiam; teste de caminho em todas as combinações |
| Spa inteiro na tela ficar pequeno demais | Não dá para ler o pedido | Quinta pergunta do playtest; pedido em figura grande; câmera pode aproximar |
| História, solo e online no primeiro dia | Prazo longo | Banheira e sauna completas antes das outras duas salas |
| Serviço da Epic mudar ou cair | Online para | Solo não depende dele; `net/` isolado |

## 10. Decisões (ADR)

| ADR | Decisão | Status |
|---|---|---|
| [0001](adr/0001-stack.md) | Godot 4.7.2 e as ferramentas do Templo Torto | aceita |
| [0002](adr/0002-spa-e-rede.md) | Spa em grade e regras puras, decididas por quem hospeda | aceita |
