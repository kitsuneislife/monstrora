# Handoff: F8a · Regras de equipe, tipos e intenção
> **Summary.** Executar T8.01, T8.02, T8.03, T8.05 e T8.04 de `docs/tasks/F8-domador.md`: tabela de tipos e golpes, criatura e equipe no domador, combate de equipe com intenção do inimigo, controller e simulador com dois bots. A UI só recebe o mínimo para compilar e continuar jogável; a tela nova é a F8b.

- From: Claude (Opus) | To: Gemini (Antigravity, `gemini-4-neon-medium`) | Date: 2026-11-24
- Branch: agy/f8a-regras-equipe (base: main @ ver abaixo)
- Worktree: `.worktrees/agy-f8a-regras-equipe`
- Status: open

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
