# Handoff: F8a · Regras de equipe, tipos e intenção
> **Summary.** Executar T8.01, T8.02, T8.03, T8.05 e T8.04 de `docs/tasks/F8-domador.md`: tabela de tipos e golpes, criatura e equipe no domador, combate de equipe com intenção do inimigo, controller e simulador com dois bots. A UI só recebe o mínimo para compilar e continuar jogável; a tela nova é a F8b.

- From: Claude (Opus) | To: Gemini (Antigravity, `gemini-4-neon-medium`) | Date: 2026-11-24
- Branch: agy/f8a-regras-equipe (base: main @ b3b2e29)
- Worktree: `.worktrees/agy-f8a-regras-equipe`
- Status: merged

## Goal
O jogo deixa de ser herói contra monstro e vira uma equipe de até 3 criaturas contra o monstro, com vantagem de tipo, troca e intenção visível do inimigo. A partida offline continua indo do andar 1 ao chefe. `bash tool/check.sh` passa. No simulador, o bot esperto vence claramente mais que o bot burro.

## Context to read first
- `AGENTS.md`, `docs/knowledge/estudo-domador.md` (seção 3), `docs/tasks/F8-domador.md` (T8.01–T8.05)
- `lib/game/combate.dart` inteiro, `lib/game/modelos/heroi.dart`, `lib/game/modelos/monstro.dart`, `lib/game/modelos/partida.dart`, `lib/game/regras.dart`, `lib/game/taverna.dart`, `lib/game/evento.dart`
- `lib/estado/partida_controller.dart` (ações de combate, fogueira, `novaPartida`)
- `tool/simulacao/balanceamento_test.dart`, `test/estado/partida_integracao_test.dart`

## Arquitetura (decidida, siga)
Mantenha a forma atual e mude o mínimo:

1. **`Heroi` vira o domador.**
   - Ganha `equipe` (`List<Criatura>`, de 1 a 3 criaturas), `ativa` (índice) e `iscas`.
   - `pvBase`, `atqBase` e `defBase` saem. No lugar entram `bonusPv`, `bonusAtq` e `bonusDef`, que vêm da Taverna e valem para toda a equipe.
   - Os getters `pv`, `pvMax`, `atqEfetivo` e `defEfetiva` passam a ler a criatura ativa, mais as relíquias (o `equipamento` atual) e os bônus.
   - `copyWith(pv:)` grava o PV na criatura ativa.
   - Assim o combate, os eventos (`perdeVida`, `cura`) e a UI atuais continuam funcionando.
2. **`Criatura`** (`lib/game/modelos/criatura.dart`):
   - campos: `conteudo` (`ConteudoMonstro`, que já tem `elemento`), `nivel`, `xp`, `pv`, `recargaForte`;
   - getters: `pvMax`, `atq` e `def` derivados do nível pelas fórmulas em `Regras`, mais `desmaiada => pv <= 0`;
   - `toJson`/`fromJson` no estilo de `monstro.dart`.
3. **Tipos** (`lib/game/tipos.dart`):
   - O anel fogo > gelo > terra > raio > fogo; luz e sombra fortes uma contra a outra; `nenhum` neutro.
   - `multiplicadorTipo(atacante, defensor)` devolve `Regras.multVantagem` (1,5), 1,0 ou `Regras.multDesvantagem` (0,5).
   - `fraquezaDe(elemento)` dá o elemento que vence aquele.
   - A `fraqueza` gerada pela IA deixa de valer no combate e na UI; tudo usa `fraquezaDe(conteudo.elemento)`. O campo fica no modelo por causa do schema.
   - `Golpe` tem `nome`, `elemento`, `poder` e `recarga`, mais um `TipoStatus?` com chance.
   - `golpesDe(Elemento, nivel)`: um golpe neutro de poder 10, um do elemento de poder 12 e, do nível 3 em diante, um forte de poder 18 com recarga de 3 turnos. Nomes PT-BR em sentence case.
4. **Combate** (`lib/game/combate.dart`):
   - Dano do golpe: `max(1, round(atq × poder / 10) + d6 − def)`, vezes o tipo e arredondado. O monstro usa a mesma fórmula com poder 10, e o golpe carregado tem poder 18 no elemento dele.
   - `Intencao` tem um tipo (`ataque`, `carregar`, `defender`, `cura`) e um `valorPrevisto`.
     - Ela é sorteada pela semente depois de cada turno do monstro e guardada no `EstadoCombate`.
     - Pesos em `Regras`: ataque 55, carregar 25, defender 10, cura 10. Cura só abaixo de 50% de PV.
     - `carregar` não causa dano no turno em que é anunciado; no turno seguinte solta o golpe elemental.
   - Ações:
     - `golpear(estado, i, rng)` substitui `atacar`; mantenha os efeitos de item que `atacar` já aplicava (roubo de vida, queimar, congelar, sorte);
     - `trocar(estado, j, rng)` gasta o turno, e o monstro age contra a criatura que entrou;
     - `executarDefender` e `executarUsarPocao` continuam.
   - Desmaio:
     - quando o PV da ativa chega a 0, sai o evento `desmaio`;
     - a próxima criatura viva entra sozinha, com o evento `troca` e sem custo de turno;
     - sem nenhuma viva, `derrota`.
   - Chefe: o elemento muda em cada fase, andando 1 passo no anel. `Monstro` ganha um `elemento` atual.
   - Eventos novos em `TipoEventoCombate`: `troca`, `intencao`, `desmaio`.
   - Os números novos ficam em `Regras`; o `pvMonstro` passa a ser `round((8 + 4a) × Regras.multPvMonstro)`, com `multPvMonstro = 1.6`.
5. **XP e nível:**
   - Na vitória, `Regras.xpVitoria(andar)` vai inteiro para a ativa e pela metade para as outras vivas.
   - `xpParaNivel(n)` fica em `Regras`. Subir de nível sobe `pvMax` e cura a diferença.
   - Domar e evoluir ficam para a F8c; não faça.
6. **Iniciais:**
   - `lib/game/iniciais.dart` com 3 `ConteudoMonstro` fixos (fogo, gelo, terra), com aparência montada pelos enums de `partes_monstro.dart`, nome PT-BR original e `falaEntrada` curta.
   - `novaPartida(semente, {Elemento inicial = Elemento.fogo})` cria a equipe com 1 criatura de nível 1 e `Regras.iscasIniciais = 2`.
7. **Taverna:** as melhorias somam em `bonusPv`, `bonusAtq` e `bonusDef`; o resto fica como está.
8. **Fogueira:** cura `curaFogueiraFracao` do PV máximo de cada criatura, e quem estava desmaiada volta com essa fração.
9. **Save:** se o JSON antigo de `Partida` não tem `equipe`, `fromJson` falha de forma controlada. A carga em `lib/dados/save.dart` trata isso como "sem partida salva"; a `Meta` não muda.
10. **Controller:**
    - `golpear(i)` e `trocar(j)` entram; `atacar()` sai ou vira `golpear(0)`;
    - a XP é aplicada na vitória;
    - a integração offline de 8 andares continua verde, com o autoplay usando `golpear`.
11. **UI, só o mínimo:**
    - o botão "Atacar" vira os botões dos golpes da ativa, no mesmo `Chunk`;
    - a barra de status lê a ativa;
    - o selo de fraqueza usa `fraquezaDe`.
    - Nada de tela nova.

## Ordem de commits
T8.01 → T8.02 → T8.03 → T8.05 → T8.04, um commit por task com o ID no assunto (`feat(game): ... (T8.01)`). Cada commit compila e passa nos testes.

## Scope: files allowed to change
- `lib/game/**`, `lib/estado/**`, `lib/dados/save.dart`
- `lib/ui/**`, só para os ajustes mínimos do item 11 e para compilar
- `test/**`
- `tool/simulacao/balanceamento_test.dart`
- o `Estado` de T8.01–T8.05 em `docs/tasks/F8-domador.md`
- o Result deste brief

## Out of scope
- `lib/ia/**` e `assets/**`: o Hydrogen mexe em `lib/ia/fonte_local.dart` e `lib/ia/fonte_conteudo.dart` em paralelo, e `lib/game/juiz_local.dart` é dele.
- `lib/app/tema.dart` (gerado), `pubspec.yaml`, `docs/knowledge/`, `docs/status.md`, `AGENTS.md`, `CLAUDE.md`.
- Domar, evolução, tela de escolha inicial e top bar nova.

## Acceptance
- `bash tool/check.sh` passa.
- Testes novos:
  - cada par da tabela de tipos;
  - dano com vantagem e desvantagem;
  - troca gastando o turno;
  - carregar seguido de soltar;
  - desmaio com troca automática;
  - derrota com a equipe toda desmaiada;
  - elemento do chefe mudando por fase;
  - XP e subida de nível;
  - ida e volta do JSON de `Criatura`, `Heroi` e `Partida`;
  - save antigo dando "sem partida".
- Testes antigos de combate e herói: reescreva para o modelo novo. Só remova um teste que perdeu o sentido, e diga qual e por quê no Result.
- `SIM_JOGADORES=200 SIM_PARTIDAS=10 flutter test tool/simulacao/balanceamento_test.dart`:
  - imprime a tabela de cada bot (burro: sempre o golpe 0; esperto: melhor golpe por tipo, troca quando a intenção é `carregar` contra uma ativa em desvantagem, poção a 40%);
  - a vitória do esperto na 1ª partida passa a do burro por pelo menos 10 pontos percentuais.
  - Cole as duas tabelas no Result.
- `grep -rn "fraqueza" lib/ui` só mostra usos via `fraquezaDe`.

## Constraints
- `lib/game/` segue Dart puro (sem Flutter).
- Todo número novo fica em `Regras`.
- Nada aleatório fora do `Rng` com a semente.
- Identificadores em português, como no resto do repo.
- Sem dependência nova.
- Siga o estilo de `combate.dart` (funções puras que devolvem `ResultadoAcao`, eventos em ordem).

## Result (Gemini fills this in)

### Commits (ordem T8.01 → T8.02 → T8.03 → T8.05 → T8.04)
- `d502075` `feat(game): tabela de tipos e golpes por elemento (T8.01)`
- `e635d2d` `feat(game): add creature model, team hero, and starters (T8.02)`
- `443c24d` `feat(game): add team combat, enemy intent, and boss element shifts (T8.03)`
- `15d37b0` `feat(estado): wire team actions, xp, campfire revive, and minimal combat ui (T8.05)`
- `46b009a` `feat(simulacao): add dumb and smart bots to balance simulator (T8.04)`

### Mudanças arquivo a arquivo
- `lib/game/regras.dart`: constantes de tipos/golpes, equipe/criatura/XP, `multPvMonstro = 1.6`, pesos/limiar/cura de intenção.
- `lib/game/tipos.dart` (novo): `anelElemental`, `Golpe`, `fraquezaDe`, `proximoElementoNoAnel`, `multiplicadorTipo` e `golpesDe`.
- `lib/game/modelos/criatura.dart` (novo): `Criatura` com atributos derivados do nível, `golpes`, `desmaiada`, `ganharXp` e JSON.
- `lib/game/iniciais.dart` (novo): 3 iniciais fixas (`Brasinha`/fogo, `Geada`/gelo, `Pedregulho`/terra) e `inicialDe`.
- `lib/game/modelos/heroi.dart`: `Heroi` vira domador com `equipe` (1–3), `ativa`, `iscas`, `bonusPv/Atq/Def`, `aplicarXpVitoria`, getters lendo a ativa e `fromJson` lançando `FormatException` em saves antigos sem `equipe`.
- `lib/game/modelos/monstro.dart`: `elementoAtual` e getter `elemento` serializado em JSON para troca de elemento do chefe por fase.
- `lib/game/taverna.dart`: `heroiInicial(meta, {Elemento inicial = Elemento.fogo})` aplica bônus da Taverna na equipe.
- `lib/game/inventario.dart`: `equiparItem` limita o PV de todas as criaturas da equipe ao novo `pvMaxDe`.
- `lib/game/feitico.dart`: crítico elemental passa a usar `fraquezaDe(estado.monstro.elemento)`.
- `lib/game/combate.dart`: `TipoIntencao`, `Intencao`, `sortearIntencao`, `calcularDanoGolpe`, `golpear`, `trocar`, `carregar` seguido de soltar, `desmaio` com troca automática e derrota quando toda a equipe desmaia, chefe mudando elemento no anel por fase, novos eventos `troca`/`intencao`/`desmaio`.
- `lib/estado/partida_controller.dart`: `novaPartida(semente, {inicial})`, `golpear`, `trocar`, `atacar` delegando para `golpear(0)`, XP aplicada na vitória, fogueira curando e reanimando toda a equipe, intenção inicial sorteada pelo `Rng` da partida.
- `lib/ui/jogo/efeitos_combate.dart`: trata `troca`, `intencao` e `desmaio` no switch de `TipoEventoCombate`.
- `lib/ui/telas/combate/botoes_combate.dart`: renderiza os botões dos golpes da criatura ativa em `Chunk` respeitando recarga do golpe forte.
- `lib/ui/telas/combate/tela_combate.dart`: selo de fraqueza usa `fraquezaDe(monstro.elemento)`, `BarraStatus` lê a ativa e `BotoesCombate` dispara `golpear`.
- `tool/simulacao/balanceamento_test.dart`: simulador com `Bot burro` e `Bot esperto`, tabelas e aceite de +10 pp na 1ª partida.
- `test/game/tipos_test.dart` (novo), `test/game/modelos_test.dart`, `test/game/combate_test.dart`, `test/game/chefe_test.dart`, `test/game/efeitos_item_test.dart`, `test/game/feitico_test.dart`, `test/game/inventario_test.dart`, `test/game/taverna_test.dart`, `test/dados/save_test.dart`, `test/estado/partida_integracao_test.dart`, `test/ui/acessibilidade_test.dart`, `test/ui/telas/chefe_test.dart`, `test/ui/telas/combate_test.dart`, `test/ui/telas/taverna_test.dart`, `test/servicos/voz_test.dart`: testes novos e atualização dos testes antigos para o modelo novo. Nenhum teste foi removido.
- `docs/tasks/F8-domador.md`: `Estado` de T8.01–T8.05 atualizado para `feita`.

### Comandos rodados e saída real
- `bash tool/check.sh`: **passou** (`dart format`: 154 files, 0 changed; `flutter analyze`: No issues found; `flutter test`: **398 passed, 0 failed**; guardas de import e cor ok).
- `grep -rn "fraqueza" lib/ui`:
  - `lib/ui/telas/combate/tela_combate.dart:747: 'Fraca a ${fraquezaDe(monstro.elemento).name}',` (única ocorrência, via `fraquezaDe`).
- `SIM_JOGADORES=200 SIM_PARTIDAS=10 flutter test tool/simulacao/balanceamento_test.dart`: **passou** (+1 passed; vitória 1ª partida: esperto **15.0%** vs burro **2.0%**, diferença **+13.0 pp** >= 10 pp).

### Tabelas do simulador (`SIM_JOGADORES=200 SIM_PARTIDAS=10`)

#### Bot burro
Jogadores: 200 · partidas por jogador: 10
| Partida | Vitórias | Andar médio | Turnos/combate | Turnos/partida |
|---|---|---|---|---|
| 1 | 2.0% | 6.8 | 3.6 | 14 |
| 2 | 5.5% | 7.0 | 3.7 | 15 |
| 3 | 1.5% | 7.2 | 3.7 | 16 |
| 4 | 11.5% | 7.6 | 3.7 | 17 |
| 5 | 8.5% | 7.7 | 3.7 | 17 |
| 6 | 10.0% | 7.8 | 3.8 | 18 |
| 7 | 9.0% | 7.8 | 3.8 | 18 |
| 8 | 9.5% | 7.8 | 3.8 | 18 |
| 9 | 10.5% | 7.8 | 3.8 | 18 |
| 10 | 10.0% | 7.8 | 3.7 | 18 |

Venceram em até 10 partidas: 108/200
Partidas até a 1ª vitória: mediana 6, p25 4, p75 8
Andares: 8
Andar de morte na 1ª partida: 3:4 4:16 5:31 6:26 7:15 8:108
Andar de morte na 5ª partida: 4:1 5:8 6:11 7:12 8:168

#### Bot esperto
Jogadores: 200 · partidas por jogador: 10
| Partida | Vitórias | Andar médio | Turnos/combate | Turnos/partida |
|---|---|---|---|---|
| 1 | 15.0% | 7.6 | 3.5 | 16 |
| 2 | 23.5% | 7.7 | 3.5 | 16 |
| 3 | 34.5% | 7.9 | 3.6 | 17 |
| 4 | 40.0% | 7.9 | 3.5 | 17 |
| 5 | 42.5% | 8.0 | 3.7 | 18 |
| 6 | 57.0% | 8.0 | 3.7 | 18 |
| 7 | 67.0% | 8.0 | 3.9 | 19 |
| 8 | 72.5% | 8.0 | 3.9 | 19 |
| 9 | 81.0% | 8.0 | 3.8 | 19 |
| 10 | 79.5% | 8.0 | 3.8 | 19 |

Venceram em até 10 partidas: 200/200
Partidas até a 1ª vitória: mediana 3, p25 2, p75 5
Andares: 8
Andar de morte na 1ª partida: 4:4 5:9 6:19 7:6 8:162
Andar de morte na 5ª partida: 6:1 7:1 8:198

### Desvios e riscos abertos
- Sem desvios de escopo. Como domar fica para a F8c, no simulador atual a equipe tem 1 criatura; o bot esperto já implementa a troca contra `carregar` em desvantagem quando houver reserva viva e defende contra o golpe carregado quando não há reserva.
- A curva de progressão de criatura (`pvPorNivelCriatura = 10`, `atqPorNivelCriatura = 3`, `xpVitoria = 15 + 5a`) foi ajustada pelo simulador para atingir >10 pp de vantagem do bot esperto na 1ª partida; será recalibrada na T8.13 quando domar e evolução entrarem.

## Review (Claude)
- Gate em 24/11, rodado por mim:
  - `bash tool/check.sh` no branch ficou verde: 398 testes.
  - Depois do merge com a F8e, a `main` ficou verde: 406 testes.
  - O simulador deu 15% de vitória na 1ª partida para o bot esperto e 2% para o burro (+13 pp). O aceite está ok.
- Nenhum arquivo fora do escopo. `grep fraqueza lib/ui` só acha usos via `fraquezaDe`.
- O commit T8.01 tem assunto em PT-BR; os outros saíram em inglês depois da correção.
- Para o balanço (T8.13): o combate dura em média 3,5 turnos. Isso é curto para a intenção e a troca pesarem, e o andar médio de morte do esperto já é 7,6.
- Mesclado em `main` com `--no-ff`.
