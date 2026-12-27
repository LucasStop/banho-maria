# ADR 0002: Spa em grade e rede

- Status: aceita, aprovada em 2026-12-25 (Lucas)
- Data: 2026-12-25

## Contexto
Dezenas de coisas mudam ao mesmo tempo: clientes, toalhas, salas, funcionários e obra. Tudo isso acontece online e precisa ser guardado de um dia para o outro. A construção muda o caminho com gente andando.

## Decisão
1. O spa é uma grade. Terreno, sala, tapume e corredor ocupam casas inteiras; pessoas andam livres por cima.
2. Cliente, objeto, sala, funcionário, obra, dia e dívida são regras de `core/`, em passo fixo, sem cena.
3. Quem hospeda decide tudo. Cada um prevê só o próprio andar.
4. Todo objeto tem número e um dono por vez.
5. Pessoas, clientes e funcionários não se bloqueiam.
6. O mesmo estado serve para enviar a quem entra no meio e para testar. O arquivo do spa guarda só o que muda de um dia para o outro, com nome em cada campo, porque o estado da rede é posicional e mudaria a cada versão.

## Alternativas consideradas
- **Construção livre, sem grade:** mais liberdade, mas caminho e rede ficam muito mais difíceis, e decorar livremente está fora do lançamento.
- **Navegação pronta da engine:** pede recalcular a malha a cada obra; a grade já resolve e pode ser testada sem cena.
- **Personagens que se bloqueiam:** daria mais confusão em corredor estreito, mas um funcionário parado trancaria o spa.

## Como confirmar
Protótipo cinza com uma banheira, a lavanderia, uma obra e dois jogadores a 100 ms. Aprovado quando um dia inteiro termina sem objeto duplicado ou perdido e o próprio andar não salta mais de 0,5 m.

**Resultado em 2026-12-27: aprovado no mesmo Mac.** Dois robôs, um em cada instância da Godot, com 100 ms de ida e volta somados no caminho (`tests/e2e/two_players.sh day`):

| Medida | Resultado |
|---|---|
| Dia 1 inteiro | terminou, 8 atendidos e 0 irritados, com o mesmo dinheiro e os mesmos objetos nos dois lados |
| Objeto duplicado ou perdido | nenhum; conferido a cada passo nos dois lados |
| Pior salto na tela | 0,20 m (0,44 m antes de suavizar) |
| Maior estado enviado | 515 bytes; 931 bytes num spa com 6 salas (3 saunas), 4 pessoas e 4 ajudantes |
| Quem hospeda cai | o convidado vê o aviso em até 5 s |

O medidor foi provado com um deslocamento proposital de 3 m ou mais, que ele reprova. O teste também leva uma obra e uma contratação pedidas pelo convidado com o dia aberto. Quatro robôs num dia curto também terminam iguais, com pior salto de 0,22 m (`two_players.sh four`).

**Resultado em 2026-12-27: aprovado pela internet.** Um robô no Mac e outro num Windows em outra rede, na mesma sala pela Epic, sem mexer no roteador (`tests/e2e/online.py`):

| Rodada | Resultado |
|---|---|
| Dia 1 inteiro, Mac hospeda | 8 atendidos, 0 irritados, R$ 237 e os mesmos objetos nos dois; pior salto 0,15 m; 72 ms de ida e volta |
| Dia curto, Mac hospeda | igual nos dois lados; pior salto 0,14 m |
| Dia curto, Windows hospeda | igual nos dois lados; pior salto 0,15 m |
| Entrar no meio: o dia do Mac já corria havia 9 s, dois dias jogados | mesmo resultado nos dois dias; pior salto de 0,30 m |
| Quedas, 3 de cada | o dia segue quando o convidado cai; quem hospeda cai e o aviso chega em 4,9 a 5,3 s |

Ainda não testado: três ou quatro computadores pela internet, e a retransmissão da Epic (`relay`).

## Consequências
- **Positivas:** regras testáveis sem abrir cena; entrar no meio e testar usam o mesmo estado.
- **Negativas:** a maquete fica quadrada; a arte precisa disfarçar a grade.
- **Previsão com dado de agora:** o andar depende do chão molhado e do que está na mão, e a rede repete passos antigos com o valor atual. Ao pegar lenha ou balde a 100 ms, a diferença é de cerca de 0,1 m, escondida pela suavização.
