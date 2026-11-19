# F2 · Regras do jogo (Dart puro)

> **Summary.** Todo o motor do jogo em `lib/game/`, sem importar Flutter, com testes: Rng com semente, constantes, modelos, combate com status, chefe com fases, mapa, loot, efeitos de item e de evento, Taverna. Depois, controllers Riverpod e um combate jogável com monstro fixo. Faixa 20–37%. Dia D2 (sex 20/11).

Regra para toda a fase: nenhum número mágico fora de `lib/game/regras.dart`; toda aleatoriedade recebe o `Rng` como parâmetro.

### T2.01 · Rng com semente
- Estado: pendente
- Progresso ao concluir: 20%
- Tamanho: P
- Executor: agente
- Depende de: T0.07
- Requisitos: RNF-03
- Ler antes: [game-design.md](../knowledge/game-design.md#aleatoriedade)
- Arquivos: `lib/game/rng.dart`, `test/game/rng_test.dart`
- Fazer:
  - `class Rng { Rng(int semente, {int avancos = 0}); int get semente; int get avancos; int d6(); int d20(); int inteiro(int min, int maxInclusivo); double fracao(); bool chance(double p); T escolher<T>(List<T>); T ponderado<T>(Map<T, int> pesos); }`.
  - Implementado sobre `Random(semente)`; `avancos` conta sorteios para retomar o estado (recria e avança N vezes).
- Aceite:
  - Mesma semente → mesma sequência; `Rng(s, avancos: n)` continua de onde `Rng(s)` parou após n sorteios.
  - `ponderado` com 10.000 sorteios respeita os pesos (±2 pp).
- Verificar: `bash tool/check.sh`

### T2.02 · regras.dart com constantes
- Estado: pendente
- Progresso ao concluir: 21%
- Tamanho: P
- Executor: agente
- Depende de: T0.07
- Requisitos: RNF-03
- Ler antes: [game-design.md](../knowledge/game-design.md), [feitico-livre.md](../knowledge/feitico-livre.md#do-veredito-aos-números), [decisoes.md](../knowledge/decisoes.md)
- Arquivos: `lib/game/regras.dart`
- Fazer:
  - `abstract final class Regras` com todas as constantes de `game-design.md` e `feitico-livre.md`: herói inicial, fórmulas do monstro (como funções puras `pvMonstro(andar)`, `atqMonstro(andar)`, `defMonstro(andar)`), chefe (multiplicadores, limiares 0.6/0.25, bônus por fase), pesos de sala, raridades (chance, faixa de bônus), efeitos de item, tabela de eventos, custos da Taverna, poção, fogueira 0.4, ouro por monstro, chance de item, feitiço (`poderBase`, multiplicadores de potência, crítico 1.5, ouro de criatividade), limites de texto (120), intervalo entre feitiços (2 s), mochila (6), poções máx. (3).
  - Comentário curto em cada valor provisório: `// provisório D-NN`.
- Aceite:
  - Nenhuma outra classe em `lib/game/` define número de balanceamento.
- Verificar: `bash tool/check.sh`

### T2.03 · Modelos do jogo
- Estado: pendente
- Progresso ao concluir: 23%
- Tamanho: M
- Executor: agente
- Depende de: T2.02, T0.06
- Requisitos: RNF-03, RF-09
- Ler antes: [arquitetura.md](../knowledge/arquitetura.md#modelos-imutáveis-tojsonfromjson)
- Arquivos: `lib/game/modelos/{heroi,monstro,item,sala,partida,meta,status,conteudo}.dart`, `test/game/modelos_test.dart`
- Fazer:
  - Classes imutáveis com `copyWith`, `toJson`, `fromJson`, `==`/`hashCode` (escrever à mão ou com records; sem build_runner).
  - Enums: `Slot`, `Raridade`, `EfeitoItem`, `TipoSala`, `Elemento`, `TipoStatus`, `EfeitoFeitico`, `Potencia`, `EfeitoEvento`, `Intensidade`.
  - `conteudo.dart`: `ConteudoMonstro` (nome, descrição, personalidade, aparência com os enums de `partes_monstro.dart`, elemento, fraqueza, falas), `ConteudoEvento`, `OpcaoEvento`, `ConteudoChefe`, `NomeItem`, `Veredito`.
  - `Heroi` calcula atributos efetivos (base + Taverna + equipamento + maldições) num getter.
- Aceite:
  - Ida e volta JSON de cada modelo preserva igualdade (teste).
- Verificar: `bash tool/check.sh`

### T2.04 · Combate: ações, status, turno do monstro
- Estado: pendente
- Progresso ao concluir: 25%
- Tamanho: G
- Executor: agente
- Depende de: T2.01, T2.03
- Requisitos: RF-02
- Ler antes: [game-design.md](../knowledge/game-design.md#combate)
- Arquivos: `lib/game/combate.dart`, `test/game/combate_test.dart`
- Fazer:
  - `EstadoCombate` imutável (herói, monstro, turno, log de eventos, resultado: emAndamento | vitoria | derrota | fuga, defendendo, feitiçosRestantes).
  - Funções puras: `atacar(estado, rng)`, `defender(estado)`, `usarPocao(estado)`, `turnoMonstro(estado, rng)` (aplica queimando, pula se atordoado, considera enfraquecido, escudo e defesa), `aplicarStatus(...)`.
  - Cada ação devolve o novo estado e uma lista de `EventoCombate` (dano, crítico, cura, status aplicado, status expirou, morte) que a UI anima depois.
  - O herói age, depois o monstro responde (se vivo e não atordoado).
- Aceite (testes):
  - Dano mínimo 1 mesmo com DEF alta.
  - Defender: próximo golpe cai pela metade e cura 1 PV; vale só para um golpe.
  - Queimar: 3 ticks e expira.
  - Atordoado pula 1 turno (2 com forte).
  - Poção cura 50% do máximo, não passa do máximo, e some do inventário.
  - Com semente fixa, um combate completo é reproduzível.
- Verificar: `bash tool/check.sh`

### T2.05 · Chefe com 3 fases
- Estado: pendente
- Progresso ao concluir: 26%
- Tamanho: M
- Executor: agente
- Depende de: T2.04
- Requisitos: RF-08
- Ler antes: [game-design.md](../knowledge/game-design.md#combate)
- Arquivos: `lib/game/combate.dart`, `test/game/chefe_test.dart`
- Fazer:
  - `criarChefe(ConteudoChefe, andar 8)`: PV × 2,5, ATQ + 2.
  - Ao cruzar 60% e 25% da vida, emite `EventoCombate.trocaFase(n)` uma vez só e aplica o bônus da fase.
  - Fugir contra chefe é recusado (tratado em T4.06, aqui só a flag `ehChefe`).
- Aceite (testes):
  - Um golpe que leva de 70% a 20% emite as duas trocas de fase em ordem.
  - Fase nunca volta (cura do chefe não existe; teste garante que a fase é monotônica).
- Verificar: `bash tool/check.sh`

### T2.06 · Gerador de mapa
- Estado: pendente
- Progresso ao concluir: 29%
- Tamanho: G
- Executor: agente
- Depende de: T2.01, T2.03
- Requisitos: RF-01
- Ler antes: [game-design.md](../knowledge/game-design.md#mapa)
- Arquivos: `lib/game/mapa.dart`, `test/game/mapa_test.dart`
- Fazer:
  - `Mapa gerarMapa(Rng rng)`: 8 andares × 3 colunas; andares 1–7 com 2 ou 3 salas; andar 8 com 1 sala (chefe, coluna do meio).
  - Ligações para o andar seguinte só em colunas iguais ou adjacentes; toda sala tem ≥ 1 saída e toda sala dos andares 2–8 tem ≥ 1 entrada; caminhos não se cruzam (opcional, se simples).
  - Tipos por peso (combate 50, evento 20, baú 15, fogueira 15); andar 1 só combate; andar 7 com ≥ 1 fogueira; evitar duas fogueiras seguidas no mesmo caminho se der.
  - `salasAlcancaveis(mapa, salaAtual)`.
- Aceite (testes com 1.000 sementes):
  - Caminho até o chefe a partir de qualquer sala.
  - Andar 7 com fogueira; andar 1 só combate; 2–3 salas por andar.
  - Proporção global de tipos dentro de ±5 pp dos pesos (andares 2–7).
- Verificar: `bash tool/check.sh`

### T2.07 · Loot: raridade, slot, bônus
- Estado: pendente
- Progresso ao concluir: 30%
- Tamanho: M
- Executor: agente
- Depende de: T2.01, T2.03
- Requisitos: RF-06
- Ler antes: [game-design.md](../knowledge/game-design.md#itens-e-raridade)
- Arquivos: `lib/game/loot.dart`, `test/game/loot_test.dart`
- Fazer:
  - `ItemSorteado sortearItem(Rng, {bool deBau = false, Raridade? minima, bool sorte = false})`: sorteia slot, raridade (baú: só raro/épico/lendário com pesos 15:8:2), bônus na faixa e, se épico+, um `EfeitoItem` provisório (a IA pode trocar por outro da lista em `batizarItem`).
  - `bool caiItem(Rng, {bool sorte})` para a chance pós-combate.
- Aceite (testes, 10.000 sorteios): distribuição de raridade ±2 pp; bônus sempre na faixa; comum/incomum/raro nunca têm efeito.
- Verificar: `bash tool/check.sh`

### T2.08 · Efeitos especiais de item no combate
- Estado: pendente
- Progresso ao concluir: 32%
- Tamanho: M
- Executor: agente
- Depende de: T2.04, T2.07
- Requisitos: RF-06
- Ler antes: tabela "Efeitos especiais de item" em [game-design.md](../knowledge/game-design.md)
- Arquivos: `lib/game/combate.dart`, `test/game/efeitos_item_test.dart`
- Fazer:
  - Ganchos em `atacar` (queimar, congelar, roubo_vida, sorte) e em `turnoMonstro` (espinhos) lendo o equipamento do herói.
  - `segunda_chance`: quando o herói chegaria a 0 PV, volta com 30% uma vez por partida (flag no `Heroi`) e emite evento.
- Aceite: um teste por efeito com semente fixa mostrando o efeito acontecer.
- Verificar: `bash tool/check.sh`

### T2.09 · Efeitos de evento
- Estado: pendente
- Progresso ao concluir: 32%
- Tamanho: P
- Executor: agente
- Depende de: T2.03
- Requisitos: RF-04
- Ler antes: [game-design.md](../knowledge/game-design.md#eventos)
- Arquivos: `lib/game/evento.dart`, `test/game/evento_test.dart`
- Fazer:
  - `ResultadoEvento aplicarOpcao(Partida, OpcaoEvento, Rng)`: aplica efeito × intensidade da tabela; `ganha_item` devolve um `ItemSorteado` com a raridade mínima da intensidade; `perde_vida` nunca deixa abaixo de 1 PV; maldição nunca deixa ATQ/DEF abaixo de 1/0.
- Aceite: teste para cada combinação efeito × intensidade (18 casos).
- Verificar: `bash tool/check.sh`

### T2.10 · Taverna e meta
- Estado: pendente
- Progresso ao concluir: 34%
- Tamanho: M
- Executor: agente
- Depende de: T2.03
- Requisitos: RF-07
- Ler antes: [game-design.md](../knowledge/game-design.md#taverna-meta-progressão)
- Arquivos: `lib/game/taverna.dart`, `test/game/taverna_test.dart`
- Fazer:
  - `enum Melhoria { coracaoDePedra, bracoForte, peleGrossa, segundaFaisca, mochilaVelha }` com nome, descrição e custos por nível.
  - `int? custoProximo(Meta, Melhoria)` (null = máximo), `Meta comprar(Meta, Melhoria)` (lança `StateError` se não pode), `int faltam(Meta, Melhoria)`.
  - `Heroi heroiInicial(Meta)`: aplica todas as melhorias; `feitiçosPorCombate(Meta)`.
  - `Meta registrarOuro(Meta, int)`, `Meta registrarLendario(Meta, Item)`, `Meta registrarFim(Meta, ResumoFim)` (recorde, estatísticas).
- Aceite (testes): custos 20/40/80 etc.; comprar sem ouro falha; nível máximo; herói inicial com todas as melhorias = 45 PV, 8 ATQ, 4 DEF, 2 feitiços, 1 poção.
- Verificar: `bash tool/check.sh`

### T2.11 · Controllers Riverpod
- Estado: pendente
- Progresso ao concluir: 35%
- Tamanho: M
- Executor: agente
- Depende de: T2.04, T2.06, T2.10
- Requisitos: RF-02, RF-07
- Ler antes: [arquitetura.md](../knowledge/arquitetura.md#estado-riverpod)
- Arquivos: `lib/estado/partida_controller.dart`, `lib/estado/meta_controller.dart`, `lib/estado/config_controller.dart`, `lib/main.dart` (ProviderScope), `test/estado/partida_test.dart`
- Fazer:
  - `MetaController extends Notifier<Meta>` (em memória por enquanto; save em T5.11).
  - `PartidaController extends Notifier<Partida?>`: `novaPartida(semente)`, `entrarSala(sala)`, `atacar()`, `defender()`, `usarPocao()`, `resolverSala()`, `terminar()`. Usa as funções de `game/`. Expõe a última lista de `EventoCombate` para a UI animar.
  - Conteúdo de monstro vem de um `Monstro` fixo por enquanto (substituído pela FonteConteudo em T3.08).
  - `ConfigController`: reduzirMovimento, som, vibração, voz.
- Aceite: teste de `partida_test` joga com semente fixa até vitória ou derrota em combate só com Atacar, sem Flutter na tela (ProviderContainer).
- Verificar: `bash tool/check.sh`

### T2.12 · Combate jogável v0 com monstro fixo
- Estado: pendente
- Progresso ao concluir: 37%
- Tamanho: M
- Executor: agente
- Depende de: T2.11, T1.02, T1.05
- Requisitos: RF-02
- Ler antes: [telas.md](../knowledge/telas.md#combate-combate)
- Arquivos: `lib/ui/telas/combate/tela_combate.dart` (versão inicial)
- Fazer:
  - Tela com FundoMasmorra, nome do monstro, placeholder do monstro (círculo colorido), BarraStatus do monstro e do herói, card de narração simples com o último evento, botões Chunk Atacar/Defender/Item.
  - Vitória ou derrota mostram um diálogo e voltam ao início.
  - Acessível por botão de debug na tela inicial.
- Aceite: é possível vencer e perder um combate no emulador; nenhuma regra dentro do widget.
- Verificar: `bash tool/check.sh` e teste manual.
