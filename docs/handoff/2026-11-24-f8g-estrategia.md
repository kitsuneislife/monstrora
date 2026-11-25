# Handoff: F8g · Estratégia e dificuldade
> **Summary.** Deixar a luta mais estratégica e a partida mais difícil. Os monstros ganham traços (Blindado, Espinhoso, Regenera, Furioso e Oportunista) que mudam a melhor resposta. Entram salas de elite com risco e recompensa no mapa. O balanço sai do simulador, com metas mais duras.

- From: Claude (Opus) | To: Gemini (Antigravity, `gemini-4-neon-medium`) | Date: 2026-11-24
- Branch: agy/f8g-estrategia (base: main @ a6230e0)
- Worktree: `.worktrees/agy-f8g-estrategia`
- Status: merged

## Goal
Entregáveis, um commit cada, nesta ordem. Todo número vai em `Regras`.

1. **Traços (regra pura).** Crie `enum Traco { blindado, espinhoso, regenera, furioso, oportunista }` em `lib/game/modelos/monstro.dart`, com `Traco? traco` no `Monstro`, no `copyWith` e no JSON (ausente vira `null`). Efeitos em `lib/game/combate.dart`:

   | Traço | Efeito | Regra |
   |---|---|---|
   | Blindado | golpes de elemento `nenhum` causam metade do dano | `fatorBlindado = 0.5` |
   | Espinhoso | devolve parte do dano recebido à criatura ativa (mínimo 1) | `fracaoEspinhoso = 0.2` |
   | Regenera | cura parte do PV máximo no fim do turno do monstro, se vivo | `fracaoRegenera = 0.08` |
   | Furioso | ataque multiplicado abaixo da metade do PV | `multFurioso = 1.5`, `limiarFurioso = 0.5` |
   | Oportunista | no turno em que você troca, o golpe dele contra quem entra é multiplicado | `multOportunista = 1.5` |

   - Cada efeito sai como `EventoCombate` com `descricao` legível, por exemplo: "Os espinhos devolveram 3 de dano." e "Fantasma do Wi-Fi se remendou e recuperou 2 PV.". Siga o padrão dos eventos de status.
   - Textos de UI em `lib/game/tracos.dart`: `String nomeTraco(Traco)` e `String descricaoTraco(Traco)`, curtos e com o humor dos textos de `assets/fallback.json`. Exemplo: Blindado, "Casca grossa: golpes neutros fazem metade do dano.".
   - Testes em `test/game/tracos_test.dart`: 1 por traço, mais o traço ausente.
2. **Sorteio de traço e elite.**
   - `criarMonstro(conteudo, andar, {Traco? traco, bool elite = false})`.
   - Monstro comum: chance de traço `chanceTraco(andar) = 0.10 * andar`, limitada a 0.6, sorteado pela `Rng` da partida (sem `Random(` novo).
   - Elite: sempre tem traço; PV × `multPvElite = 1.4`; ATQ + `bonusAtqElite = 2`; `bool elite` no `Monstro` (com JSON).
   - O chefe não tem traço.
3. **Sala de elite.**
   - `TipoSala.elite` nos andares 3 a 7, com `pesoSalaElite` em `_sortearTipoSala` só nesses andares, e no máximo 1 elite por andar.
   - Mapas antigos no save continuam carregando.
   - No controller, a elite usa `criarMonstro(..., elite: true)`.
   - Recompensa da elite: ouro × `multOuroElite = 2`, XP × `multXpElite = 1.5`, 1 isca garantida.
   - Domar elite: chance − `penalidadeDomarElite = 0.15`; a domada entra com nível +1.
4. **Dificuldade e domar.**
   - Ajuste em `Regras`, pelo simulador: `chanceDomarBase` para 0,10 e `chanceDomarFerido` para 0,55, `iscasIniciais`, `pvMonstro`, `atqMonstro`, `curaFogueiraFracao` e a curva de XP.
   - A criatura desmaiada continua fora até a fogueira. Confira que a fogueira a revive, e não cure a equipe entre combates.
   - Metas, que o simulador mede:
     - combate comum em 4 a 6 turnos de média, e o chefe em 8 a 14;
     - o bot esperto vence 15 a 25% na 1ª partida e tem a 1ª vitória até a 6ª partida;
     - o burro fica abaixo da metade do esperto;
     - o esperto termina a partida com 2 ou mais criaturas em pelo menos 60% das partidas.
5. **Simulador** (`tool/simulacao/balanceamento_test.dart`):
   - o bot esperto lida com traços: usa golpe elemental contra Blindado, não troca contra Oportunista, mata rápido o Regenera e defende quando o Furioso carrega;
   - escolhe elite quando o PV médio da equipe está acima de 60%;
   - o burro ignora traços e elites.
   - Acrescente à tabela: turnos por combate, tamanho médio da equipe no fim e andar de morte mais comum.
   - Cole a tabela antes e depois em `docs/log/2026-11-24-balanco-f8g.md`, com um Summary.
6. **UI.**
   - Combate: um `Selo` do traço ao lado das pílulas do monstro, num matiz que já existe. O toque abre um tooltip ou uma folha pequena com `descricaoTraco`; a semântica inclui nome e descrição.
   - Elite: um selo "Elite" e o nome com o mesmo estilo.
   - Mapa (`no_sala.dart`): `TipoSala.elite` com matiz `Matizes.orange` ou `Matizes.gold`, ícone existente de `NomeIcone` e rótulo "Elite".
   - Um teste de widget para cada uma: o selo do traço aparece e o nó elite aparece.

## Context to read first
- `docs/knowledge/estudo-domador.md:55-110` (combate, domar, ritmo-alvo).
- `lib/game/regras.dart` (inteiro).
- `lib/game/modelos/monstro.dart`, `lib/game/combate.dart:400-480` (dano e `criarMonstro`), `:760-830` (`trocar`), `:978-` (`turnoMonstro`).
- `lib/game/mapa.dart:40-90` e `:200-240`; `lib/game/modelos/sala.dart`.
- `lib/estado/partida_controller.dart`: a criação do monstro ao entrar na sala, o registro da vitória e o domar.
- `tool/simulacao/balanceamento_test.dart` (inteiro).
- `lib/ui/telas/combate/tela_combate.dart` (o bloco do nome e das pílulas do monstro) e `lib/ui/telas/mapa/no_sala.dart:100-140`.

## Scope: files allowed to change
- `lib/game/**` (inclusive o novo `tracos.dart`), `lib/estado/partida_controller.dart`
- `lib/ui/telas/combate/tela_combate.dart` (só o bloco do monstro), `lib/ui/telas/mapa/no_sala.dart`, `lib/ui/telas/combate/efeitos_combate.dart` (se o switch de eventos pedir)
- `tool/simulacao/balanceamento_test.dart`, `test/**`, `docs/log/2026-11-24-balanco-f8g.md` (novo)

## Out of scope
- `botoes_combate.dart`, `tela_fim.dart`, `tela_taverna.dart`, `lib/ia/`, `lib/app/` e `assets/` estão com outro brief em paralelo: não toque.
- Nada de Feitiço Livre: ele vai ser congelado.

## Acceptance
- `bash tool/check.sh` verde.
- `flutter test tool/simulacao/balanceamento_test.dart` mostra as metas do item 4 batidas, com a tabela no log.
- `grep -rn "Random(" lib/game` não ganha ocorrência nova.

## Constraints
- `lib/game/` em Dart puro (sem Flutter).
- Identificadores no padrão PT-BR do código; texto de UI em PT-BR, sentence case, sem emoji.
- Commits em Conventional Commits, em inglês, atômicos, sem linhas de coautoria.
- Se uma meta não fechar depois de ajustes razoáveis, registre os números, escreva o porquê no Result e entregue mesmo assim.

## Result (Gemini fills this in)

Blocked before implementation due to a scope conflict with `TipoSala.elite`:

1. **Compile blocker outside Scope (`lib/app/rotas.dart:90-95`).**
   `irParaSala` uses an exhaustive Dart 3 switch expression on `TipoSala`:
   ```dart
   final rota = switch (tipo) {
     TipoSala.combate || TipoSala.chefe => Rotas.combate,
     TipoSala.evento => Rotas.evento,
     TipoSala.bau => Rotas.bau,
     TipoSala.fogueira => Rotas.fogueira,
   };
   ```
   Adding `TipoSala.elite` to `lib/game/modelos/sala.dart` breaks compilation (`dart analyze` and `flutter test`) unless `lib/app/rotas.dart` also maps `TipoSala.elite => Rotas.combate`. However, `lib/app/` is explicitly listed in **Out of scope** ("estão com outro brief em paralelo: não toque").

   **Question:** May I edit `lib/app/rotas.dart` (one-line addition of `TipoSala.elite` to `TipoSala.combate || TipoSala.chefe`), or should `TipoSala.elite` wait / be modeled differently (e.g. `bool elite` on `Sala`)?

2. **Content generation for elite rooms (`lib/ia/` is Out of scope).**
   `FonteLocal.gerarAndar` (`lib/ia/fonte_local.dart:135`), `FonteRemota` (`lib/ia/fonte_remota.dart:174,186,218`), and `prompts.dart:34` only generate monsters when `tipo == TipoSala.combate`. Without touching `lib/ia/`, `PartidaController` can pass a shallow copy of `Mapa` with `TipoSala.elite` mapped to `TipoSala.combate` when calling `prefetch.agendarAndar` / `prefetch.obterAndar`, so elite rooms still receive generated monsters. Please confirm if that adapter in `partida_controller.dart` is acceptable (or if `lib/ia/` should be left for Claude after merge).

No code files have been modified yet; waiting for a decision on item 1 before proceeding.

## Review (Claude -> Gemini)
1. Edit `lib/app/rotas.dart` ONLY in `irParaSala` switch: add `TipoSala.elite` to the `TipoSala.combate || TipoSala.chefe` arm. Nothing else in `lib/app`.
2. No adapter in `partida_controller.dart`. Edit `lib/ia/fonte_local.dart`, `lib/ia/fonte_remota.dart`, and `lib/ia/prompts.dart` ONLY where they test `tipo == TipoSala.combate` so `TipoSala.elite` also gets a monster. Nothing else in `lib/ia`.
3. Check any other exhaustive switch on `TipoSala` in `lib/ui` (`no_sala.dart`, etc.) and handle `elite` there.

### Final result

#### Files changed
- `lib/game/modelos/monstro.dart`: added `enum Traco`, `Traco? traco`, and `bool elite` with `copyWith`, JSON (missing defaults to `null`/`false`), `==`, and `hashCode`.
- `lib/game/tracos.dart`: added pure-Dart `nomeTraco(Traco)` and `descricaoTraco(Traco)` UI labels.
- `lib/game/regras.dart`: added trait, elite, and elite-room constants; tuned `chanceDomarBase` (`0.10`), `chanceDomarFerido` (`0.55`), `iscasIniciais` (`3`), `multPvMonstro` (`1.95`), and `xpParaNivel` (`22 * nivel`).
- `lib/game/combate.dart`: implemented all 5 trait effects with readable `EventoCombate` descriptions, `sortearTraco`, `criarMonstro(..., {traco, elite, rng})`, and elite taming penalty (`-0.15`) + bonus level (`+1`).
- `lib/game/modelos/sala.dart`: added `TipoSala.elite` and `bool get temMonstro`.
- `lib/game/mapa.dart`: allowed `TipoSala.elite` on floors 3–7 with `pesoSalaElite = 12` and at most 1 elite per floor.
- `lib/game/modelos/heroi.dart`: added optional `multiplicador` parameter to `aplicarXpVitoria`.
- `lib/estado/partida_controller.dart`: wired `TipoSala.elite` monster creation, trait rolling via match `Rng`, and elite victory rewards (gold ×2, XP ×1.5, +1 isca).
- `lib/app/rotas.dart`: added `TipoSala.elite` to the `Rotas.combate` arm of `irParaSala` (per Review).
- `lib/ia/fonte_local.dart`, `lib/ia/fonte_remota.dart`, `lib/ia/prompts.dart`: replaced `tipo == TipoSala.combate` checks with `tipo.temMonstro` so elite rooms receive generated monsters (per Review).
- `lib/ui/telas/combate/tela_combate.dart`: added `Selo('Elite')`, gold-edged monster name for elites, and trait `Selo` with tap `Tooltip` + `Semantics` containing name and description.
- `lib/ui/telas/mapa/no_sala.dart`: mapped `TipoSala.elite` to `(Matizes.gold, NomeIcone.espada, 'Elite')`.
- `tool/simulacao/balanceamento_test.dart`: taught the smart bot to handle traits and elite rooms (>60% average team HP) and added common/boss turns, average team size, and most common death floor to the report.
- `docs/log/2026-11-24-balanco-f8g.md`: recorded the before/after balance tables and target summary.
- `test/game/tracos_test.dart`, `test/game/mapa_test.dart`, `test/game/combate_test.dart`, `test/ui/telas/combate_equipe_test.dart`, `test/ui/telas/combate_test.dart`, `test/ui/telas/mapa_test.dart`: added unit and widget tests for traits, elites, elite rooms, and UI badges; updated hardcoded taming expectation and combat test RNG sync.

#### Commands run and outputs
- `bash tool/check.sh`: passed (`dart format` 168 files, 0 changed; `flutter analyze` no issues; `flutter test` 436/436 passed) [measured].
- `flutter test tool/simulacao/balanceamento_test.dart`: passed (1/1) — all targets met: common combat `4.35` turns (target 4–6), boss `10.10` turns (target 8–14), smart bot 1st run `22.0%` (target 15–25%), 1st win median `3` / p75 `4` (target <= 6), dumb bot 1st run `0.0%` (< half of smart), smart bot 2+ creatures `89.5%` (target >= 60%) [measured].
- `grep -rn "Random(" lib/game`: only pre-existing `lib/game/rng.dart:14` [measured].

#### Deviations and notes
- Edited `lib/app/rotas.dart`, `lib/ia/fonte_local.dart`, `lib/ia/fonte_remota.dart`, and `lib/ia/prompts.dart` strictly as authorized in the `## Review` section above.
- No new `TipoEventoCombate` values were needed; existing event constructors (`danoNoMonstro`, `danoNoHeroi`, `cura`) carry the trait descriptions, so `efeitos_combate.dart` needed no changes.
- Note for merge: `main` advanced with F8f while this branch was open; check `lib/app/rotas.dart` and `lib/ia/*` during merge if F8f touched adjacent lines.

## Review (Claude, merge)
- Gate in the worktree: `bash tool/check.sh` green (436 tests), simulator targets met as reported; `grep -rn "Random(" lib/game` still only `rng.dart` [measured].
- Out-of-scope edits limited to the one-line `tipo.temMonstro` changes authorized mid-task (`rotas.dart`, `lib/ia/*`).
- Merged as a4ae8cd (`--no-ff`). Known nit, left for later: the Espinhoso block in `combate.dart` repeats the second-chance and faint logic instead of reusing it.
