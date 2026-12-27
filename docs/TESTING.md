# Estratégia de testes: Banho-Maria

Decisão de quais testes valem para cada parte do projeto. Catálogo de tipos e matriz default: `~/.claude/TESTES.md`. Partes definidas em [ARCHITECTURE.md](ARCHITECTURE.md). Estratégia aprovada pelo Lucas antes da implementação.

Status: aprovada em 2026-12-25 (Lucas). Testes de entrada e capturas acrescentados em 2026-12-26, com aprovação do Lucas.

## 1. Formato da suíte
- Formato: Pirâmide com protótipo jogável
- Por quê: Regras puras concentram o cálculo e são baratas de testar; física e rede pedem teste de cena e de duas instâncias; diversão e sensação de controle só gente jogando valida. Desde 2026-12-26 isso não trava: o agente testa o funcionamento no Mac e no Nitro, e a diversão fica anotada como não testada até o Lucas ou outra pessoa jogar.

## 2. Testes por parte

Tipos possíveis: estático, unitário, componente, integração, API, contrato, E2E, aceitação, visual, desempenho, segurança, acessibilidade, migração.

| Parte | Risco principal | Tipos aplicados | Ferramenta | Roda em | Fora de escopo e motivo |
|---|---|---|---|---|---|
| Regras (`core/`) | Pagamento, paciência, objeto ou dia errados | estático, unitário | gdUnit4 | local, PR | |
| Dados do spa (`data/`) | Obra que tranca o caminho; dívida impossível | unitário | gdUnit4: `obra_test.gd` procura caminho em toda combinação de salas e obra nos 6 terrenos; `divida_test.gd` simula os 10 dias nas 3 dificuldades | local, PR | Confere que dá para pagar; se é divertido, o playtest diz |
| Cenas, personagens e funcionários (`game/`) | Objeto inalcançável, funcionário travado | componente, integração | gdUnit4 scene runner; roteiro automático joga um dia sozinho em cada dificuldade; `cenario_test.gd` confere que o desenho acompanha o estado; `pixel_view_test.gd` confere que o spa inteiro cabe em cada formato de janela | PR | Sensação de correria fica com o playtest |
| Rede e salas (`net/`) | Objeto duplicado, dessincronia, sala que não abre | integração, E2E | duas instâncias da Godot com 100 ms simulados (`tests/e2e/two_players.sh`) e quatro (`two_players.sh four`), com gente entrando no meio do dia (`two_players.sh late`); a sala inteira pelos botões, com três jogos (`rooms.sh`); `tests/net/` confere sala, estado e pacote ruim | PR (local simulado), manual entre redes | Serviço real nunca roda no PR |
| Progresso e opções (`game/save/`) | Perda do arquivo, versão antiga | integração, migração | gdUnit4 com arquivo temporário e saves antigos de `tests/fixtures/` | local, PR | |
| Entradas (`game/controls.gd`) | Ação que só responde em um aparelho, botão preso, controle que some | integração, manual | gdUnit4 com eventos simulados de teclado, mouse e controle (`tests/game/entradas_test.gd`); aparelho real com o roteiro da seção 3 | PR, manual no fim de cada marco | O CI não tem controle ligado; a sensação fica com o playtest |
| Interface (`ui/`) | Divergência do protótipo, controle inacessível | componente, visual, acessibilidade | gdUnit4 scene runner; `tests/visual/capturas.sh` gera a imagem de cada tela, comparada à mão com o aprovado; checagem manual de contraste, teclas e movimento | PR, passada manual antes do lançamento | |
| Suporte | Dado pessoal no endereço, formulário fora do ar | componente, manual | gdUnit4 confere o endereço montado; envio real em janela anônima | PR, manual antes do lançamento | O serviço externo não entra no PR |
| Arte e áudio | Licença ausente, arquivo quebrado, som que falta, repete ou corta a emenda | estático, integração, visual | carga de todos os arquivos; `tests/game/som_test.gd` confere cada som, o par na imagem e um dia inteiro sem repetição; `tests/game/musica_test.gd` confere as faixas, a troca entre dia e menu e a aceleração; `art/music/loop.py --check` mede volume e emenda da música; `tests/visual/capturas.sh` gera os momentos principais, comparados à mão | PR, manual | Gosto fica com gente |
| Desempenho | Queda de quadros | desempenho | monitores da Godot em máquina real | manual | CI não tem placa de vídeo |
| CI e exportação | Build não abre em um dos sistemas | smoke | `tests/export.sh` gera e confere os arquivos; o CI abre o de Linux sem janela | PR (exporta), lançamento (abre em máquina real) | |
| Diversão | Jogo correto e chato | aceitação, exploratório | playtest com roteiro | fim de cada marco | Não automatizável |

"Roda em": local (pré-commit ou sob demanda), PR (CI bloqueante), deploy (smoke pós-deploy), nightly (agendado).

## 3. Testes do projeto inteiro
- Estático: gdlint + gdformat + avisos de tipagem da Godot + gitleaks, no `lefthook.yml` e no CI. `tests/hook_secret.sh` prova, num clone descartável, que o hook barra um token falso; rodar ao mudar o `lefthook.yml`.
- Smoke: o projeto importa sem erro e a cena principal abre sem janela, no CI. Antes do lançamento, o build abre em máquina real nos três sistemas.
- Regressão: a suíte completa roda em todo PR. Bug corrigido entra com teste que falha antes da correção, no mesmo PR.
- Aceitação: cada história do `PRD.md` tem ao menos um teste (ou checagem manual descrita) ligado ao critério de aceite. Mapa em [Rastreabilidade](#5-rastreabilidade).
- Entradas, em todo PR: cada ação da seção 5 do [GDD](GDD.md) responde no teclado e no controle; trocar uma tecla vale na hora e depois de reabrir; trocar de aparelho no meio da partida muda os ícones; desligar o controle solta todos os botões, e religar volta a funcionar.
- Entradas, em aparelho real: no fim de cada marco, uma partida inteira só no teclado e outra só no controle, no Mac e no Windows, desligando e religando o controle no meio. Anotar o modelo do controle, o sistema e o resultado na issue do marco.
- Capturas: `tests/visual/capturas.sh` abre o jogo em janela real e salva cada tela e cada momento principal em três tamanhos de janela, com o texto normal e o maior. Toda mudança visual refaz as capturas afetadas, confere uma a uma e anota o resultado no PR. O CI não roda, porque não tem placa de vídeo.
- Exploratório: sessão de 30 a 60 minutos no Mac e no Nitro, feita pelo agente no fim de cada marco, com as perguntas da seção 13 do [GDD](GDD.md).
- Não funcionais: desempenho (monitores da Godot em máquina real; meta de 60 quadros por segundo no Mac M4 Pro e no Nitro), segurança (gitleaks + versão fixa e leitura de todo addon), acessibilidade (checagem manual: contraste, remapear teclas, reduzir movimento), compatibilidade (macOS Apple Silicon, Windows 11 e Linux x86_64).

## 4. Regras
- Cada teste no nível mais baixo que pega o defeito; sem repetir caso de borda entre níveis.
- Teste de regra de negócio nasce antes ou junto do código (TDD, `/tdd`).
- Dependência externa nunca é real nos testes automatizados de PR: usar fake, stub ou servidor de teste. Produção nunca.
- Dados de teste: arquivos fixos em `tests/fixtures/`, sem dado pessoal real.
- Flaky: corrigir ou quarentenar com issue em até 1 semana; nunca reexecutar até passar.
- Cobertura: todo arquivo de `core/` tem teste próprio (a Godot não mede linhas cobertas nesta stack). Cobertura é alarme, não meta.
- Teste visual/E2E de tela referencia o protótipo aprovado em `design/telas.md`.

## 5. Rastreabilidade

Critério completo no [PRD](PRD.md). Os arquivos dos marcos V, L e D são planejados e ainda não existem.

| História (PRD) | Assunto | Teste(s) | Nível |
|---|---|---|---|
| US-01 | Atender um cliente | `tests/core/cliente_test.gd`; `Worker` (`tests/support/`) atende só com os comandos de uma pessoa | unitário |
| US-02 | Carregar e entregar | `tests/core/objetos_test.gd`, `tests/game/carregar_test.gd` | unitário e integração |
| US-03 | Banheira quente e toalhas | `tests/core/salas_test.gd`; `tests/ui/hud_test.gd` (todo botão com efeito tem texto, e o convidado lê o mesmo que quem hospeda) | unitário e componente |
| US-04 | Dia com começo e fim | `tests/core/dia_test.gd`: os 10 dias jogados pelo robô; `tests/game/news_test.gd` (avisos iguais dos dois lados num dia inteiro); `tests/ui/escritorio_test.gd` (do resultado ao dia seguinte) | unitário e integração |
| US-05 | Construir com o spa aberto e demolir | `tests/core/obra_test.gd`; `tests/ui/escritorio_test.gd` (construir e demolir, só com teclado e só com controle) | unitário e componente |
| US-06 | Jogar sozinho sem internet | `tests/ui/telas_test.gd` (do menu ao dia e de volta, só com teclado e só com controle), `tests/game/solo_test.gd`, os 10 dias pelo robô nas regras, e um dia curto até o fim em janela com a rede bloqueada pelo sistema | integração |
| US-07 | Jogar com amigos pela internet | `tests/e2e/rooms.sh` (criar, código errado e certo, primo, chegar com o dia aberto, obra pedida pelo convidado, resultado, escritório e dia 2, sair e abrir outra sala, só com teclado e só com controle), `tests/game/lobby_test.gd`, `tests/ui/telas_test.gd`, `tests/e2e/two_players.sh`, `tests/game/pings_test.gd` (apontar), `tests/net/eos_test.gd` e, entre dois computadores, `tests/e2e/online.py` | E2E e manual |
| US-08 | Sauna | `tests/core/sauna_test.gd`, com dias inteiros jogados pelo robô; `two_players.sh` constrói uma pela rede | unitário e E2E |
| US-09 | Funcionários com uma tarefa | `tests/core/funcionario_test.gd`, `tests/game/funcionario_test.gd` | unitário e integração |
| US-10 | Clientes com manias | `tests/core/manias_test.gd`; som na porta e quando pesa em `tests/game/som_test.gd`; nome no balão em `tests/ui/hud_test.gd` | unitário, integração e componente |
| US-11 | Dívida por parcelas | `tests/core/divida_test.gd`, que também faz a conta do GDD; `tests/ui/escritorio_test.gd` (pagar, guardar, sair e voltar) | unitário e componente |
| US-12 | Três dificuldades | `tests/core/dificuldade_test.gd` | unitário |
| US-13 | Quatro primos | `tests/ui/primos_test.gd`, `tests/game/lobby_test.gd` (dois nunca ficam com o mesmo) e revisão manual | componente e manual |
| US-14 | Spa guardado | `tests/game/save_test.gd`; `tests/ui/telas_test.gd` continua e recomeça pelos botões | integração e migração |
| US-15 | Opções e acessibilidade | `tests/game/options_test.gd`, `tests/game/entradas_test.gd`, `tests/ui/options_test.gd`, licença em `tests/ui/telas_test.gd` | integração e componente |
| US-16 | Massagem | `tests/core/massagem_test.gd`; pose em `tests/game/cenario_test.gd`, som em `tests/game/som_test.gd` e botões em `tests/ui/hud_test.gd` | unitário, integração e componente |
| US-17 | Máscara de lama | `tests/core/lama_test.gd`, com dias das quatro salas jogados pelo robô; cena, som e botões como na US-16 | unitário, integração e componente |
| US-18 | História de 10 dias | `tests/ui/cenas_test.gd` (cada cena, 20 s, dias extras até a última), `tests/game/lobby_test.gd` (pular só com todos), `tests/e2e/rooms.sh` (dois votos pela rede) e `tests/core/divida_test.gd` | unitário, componente e E2E |
| US-19 | Continuar depois do fim | `tests/ui/cenas_test.gd` (spa quitado, guardado e aberto de novo) | componente |
| US-20 | Falar com a gente | `tests/ui/suporte_test.gd` e roteiro manual | componente e manual |
| US-21 | Baixar e abrir | roteiro manual | manual |
| US-22 | Versão em inglês | `tests/ui/texts_test.gd` | componente |
| US-23 | Primeira data comemorativa | a definir com a atualização | a definir |

## 6. Comandos

```bash
tests/run.sh                # unitário + componente + integração
tests/hook_secret.sh        # o hook de commit barra segredo (local, precisa de lefthook e gitleaks)
godot --path . res://tests/support/shots.tscn -- <pasta> 40 1   # robô em janela real, com imagens e quadros por segundo
tests/e2e/two_players.sh    # dois robôs a 100 ms num dia curto; objeto, resultado igual e salto (1 min)
tests/e2e/rooms.sh          # três jogos sem janela, do menu à sala e ao spa, só pelos botões (30 s)
tests/e2e/two_players.sh day      # o dia 1 inteiro (6 min); rodar ao mudar regra ou rede
tests/e2e/two_players.sh four     # quatro robôs num dia curto (2 min); rodar ao mudar a rede
tests/e2e/two_players.sh late     # o segundo e o terceiro entram com o dia aberto, e jogam dois dias (1 min e meio); rodar ao mudar a rede
tests/e2e/two_players.sh jump     # prova que o medidor pega um salto proposital
tests/e2e/two_players.sh drops    # cai o convidado, depois cai quem hospeda
tests/epic_keys.sh          # só o Lucas, porque lê o .env; guarda as chaves em .export/
tests/online_build.sh       # pacotes de teste para Mac e Windows com as chaves e o robô; não distribuir
tests/release_build.sh      # os três pacotes de lançamento em build/release/, com licença e avisos; não publica
tests/e2e/online.py USUARIO@WINDOWS cross   # sala pela Epic entre dois computadores; `swap`, `day` e `drops`
godot --path . --resolution 1920x1080 res://tests/visual/art_test.tscn -- <pasta>   # teste de arte: uma captura por pose
tests/visual/capturas.sh PASTA [NOME]   # cada tela em 3 janelas e 2 tamanhos de texto; falha se algo sair da tela (10 s)
gdlint core net game ui tests && gdformat --check core net game ui tests    # estático
```

## 7. Pronto (Definition of Done) para PR
- [ ] Testes novos ou alterados cobrem a mudança no nível certo
- [ ] Suíte completa verde no CI
- [ ] Bug corrigido tem teste de regressão
- [ ] Ação nova ou alterada tem teste no teclado e no controle
- [ ] Mudança visual tem as capturas refeitas e conferidas
- [ ] Tela nova ou alterada tem protótipo aprovado e teste (E2E/visual/a11y) conforme a tabela da seção 2
- [ ] Este arquivo atualizado se a estratégia mudou
