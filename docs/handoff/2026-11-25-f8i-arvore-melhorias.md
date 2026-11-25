# Handoff: F8i · Árvore de melhorias da Taverna
> **Summary.** A Taverna deixa de ser uma lista de seis melhorias e vira uma árvore de três ramos (Vigor, Garra, Domador), cada um com um tier 2 que trava até o jogador investir no ramo. Três melhorias novas mudam o estilo da partida (fogueira, golpe forte, domar). Só backend e testes; a UI nova é feita pelo Claude em paralelo, contra a API abaixo. Base do desenho: `docs/knowledge/estudo-ui.md`.

- From: Claude (Opus) | To: Gemini (Antigravity, `gemini-4-neon-medium`) | Date: 2026-11-25
- Branch: agy/f8i-arvore-melhorias (base: main @ 05f2d1f)
- Worktree: `.worktrees/agy-f8i-arvore-melhorias`
- Status: merged

## Goal
Entregáveis, um commit cada, nesta ordem. Todo número vai em `Regras` (`lib/game/regras.dart`, seção "Taverna").

1. **Ramos e tiers (API que a UI usa; nomes exatos).**
   - Em `lib/game/modelos/meta.dart`: `enum RamoMelhoria { vigor, garra, domador }`. `Melhoria` ganha, no fim do enum, `brasaAcolhedora`, `instintoSelvagem`, `lacoFirme` (JSON antigo continua carregando; chave desconhecida no JSON é ignorada em vez de lançar).
   - Em `lib/game/taverna.dart`, na extensão `MelhoriaInfo`: `RamoMelhoria get ramo`, `int get tier` (1 ou 2), e `String resumoEfeito(int nivel)` com o efeito total curto naquele nível para chips da UI (ex.: `'+10 PV'`, `'+2 ATQ'`, `'+1 DEF'`, `'+1 feitiço'`, `'+1 poção'`, `'+2 iscas'`, `'+30% cura'`, `'-1 recarga'`, `'+10% domar'`; nível 0 devolve `'—'`).
   - Ramos: vigor = coracaoDePedra, peleGrossa (t1), brasaAcolhedora (t2); garra = bracoForte, segundaFaisca (t1), instintoSelvagem (t2); domador = bolsaDeIscas, mochilaVelha (t1), lacoFirme (t2).
   - `extension RamoInfo on RamoMelhoria`: `String get nome` ('Vigor', 'Garra', 'Domador'), `String get lema` (uma frase curta, ex.: 'Aguentar mais um andar'), `List<Melhoria> get melhorias` (tier 1 na ordem acima, tier 2 por último).
   - Funções puras: `int investidoNoRamo(Meta, RamoMelhoria)` (soma dos níveis do tier 1 do ramo), `bool desbloqueada(Meta, Melhoria)` (tier 1 sempre; tier 2 quando `investidoNoRamo >= Regras.investimentoTier2`, valor 3), `int faltaParaDesbloquear(Meta, Melhoria)` (níveis que faltam, 0 se desbloqueada).
   - `comprar` lança `StateError` se a melhoria não estiver desbloqueada. `MetaController.comprarMelhoria` (`lib/estado/meta_controller.dart`) continua devolvendo/ignorando como hoje para os outros erros; trate o novo caso do mesmo jeito.
   - Nomes e descrições (PT-BR, curtos): Brasa Acolhedora 'Fogueiras curam +15% da vida por nível' (custos [60, 120]); Instinto Selvagem 'O golpe forte recarrega 1 turno mais rápido' (custos [180]); Laço Firme '+5% de chance de domar por nível' (custos [70, 140]).
2. **Efeitos das melhorias novas.**
   - `Heroi` (`lib/game/modelos/heroi.dart`) ganha `bonusCuraFogueira` (double, padrão 0), `reducaoRecarga` (int, padrão 0) e `bonusDomar` (double, padrão 0): em `copyWith`, JSON (ausente = 0) e igualdade, como os `bonusPv/Atq/Def` que já existem.
   - `heroiInicial` (`lib/game/taverna.dart`) preenche os três a partir da meta.
   - Fogueira: `lib/estado/partida_controller.dart:721` passa a curar `pvMax * (Regras.curaFogueiraFracao + heroi.bonusCuraFogueira)`, limitado a pvMax.
   - Recarga: onde o golpe forte define a recarga (`lib/game/combate.dart:677`), use `max(1, golpe.recarga - heroi.reducaoRecarga)`.
   - Domar: `chanceDomar(Monstro m, {double bonus = 0})` soma `bonus` antes do clamp; `domar` e `partida_controller.dart:389` passam `heroi.bonusDomar`. Chefe continua 0.
3. **Testes.** Em `test/game/taverna_test.dart`: ramos e tiers de cada melhoria, `investidoNoRamo`, trava e destrava do tier 2, `comprar` travado lança, `resumoEfeito` nos níveis 0/1/max, JSON antigo sem as chaves novas e JSON com chave desconhecida. Em `test/game/combate_test.dart`: bônus de domar e recarga reduzida. Em `test/estado/partida_test.dart` (ou o teste de fogueira que existir): cura com bônus.
4. **Simulação.** Se `tool/simulacao` compra melhorias, faça o bot comprar as novas quando desbloqueadas e registre uma rodada de balanceamento no Result (taxa de vitória antes e depois). Não mude números de combate.

## Context to read first
- `docs/status.md`
- `lib/game/taverna.dart` (inteiro), `lib/game/modelos/meta.dart:1-15` e `:270-300` (enum e fromJson)
- `lib/game/regras.dart:190-205`
- `lib/game/combate.dart:660-690` e `:920-960`
- `lib/estado/partida_controller.dart:380-395` e `:700-735`
- `lib/game/modelos/heroi.dart` (como `bonusPv` é serializado)
- `test/game/taverna_test.dart`

## Scope: files allowed to change
- `lib/game/modelos/meta.dart`, `lib/game/modelos/heroi.dart`, `lib/game/taverna.dart`, `lib/game/regras.dart`, `lib/game/combate.dart`
- `lib/estado/partida_controller.dart` (só as duas linhas de fogueira e domar), `lib/estado/meta_controller.dart`
- `test/game/**`, `test/estado/**`, `tool/simulacao/**`
- `test/ui/telas/taverna_test.dart` só se quebrar por causa das melhorias novas na lista (ajuste mínimo, diga no Result)
- este brief (Result e Status)

## Out of scope
- `lib/ui/**` (o Claude está reescrevendo a Taverna e o hub em paralelo; não toque)
- Números de combate, monstros, mapa, IA
- `docs/status.md`, `docs/knowledge/`, `CLAUDE.md`, `AGENTS.md`

## Acceptance
- `flutter analyze` sem issues
- `flutter test` tudo verde (hoje 448+ testes)
- `dart format --set-exit-if-changed lib test tool`
- `bash tool/check.sh`

## Constraints
- Sem dependências novas. Siga o estilo de `taverna.dart` (extensões com `switch`, docs `///` em português, funções puras).
- Conventional Commits em inglês, minúsculas, ≤72 chars, sem trailers de IA. Nunca commite em `main`, nunca faça merge nem push.

## Result (Gemini fills this in)

### Changed files
- `lib/game/regras.dart`: added `investimentoTier2` (3), costs and bonuses for `brasaAcolhedora`, `instintoSelvagem` and `lacoFirme` in the Taverna section.
- `lib/game/modelos/meta.dart`: added `enum RamoMelhoria { vigor, garra, domador }`, appended the 3 new `Melhoria` values, and updated `Meta.fromJson` to ignore unknown upgrade keys.
- `lib/game/taverna.dart`: exported `RamoMelhoria`, added `ramo`, `tier`, `resumoEfeito(int)` and new upgrade metadata on `MelhoriaInfo`, added `RamoInfo`, `investidoNoRamo`, `desbloqueada`, `faltaParaDesbloquear`, tier 2 lock check in `comprar`, and populated the 3 new hero bonuses in `heroiInicial`.
- `lib/game/modelos/heroi.dart`: added `bonusCuraFogueira`, `reducaoRecarga` and `bonusDomar` (default 0) to constructor, `fromJson` (absent = 0), `copyWith`, `toJson`, `==` and `hashCode`.
- `lib/game/combate.dart`: applied `max(1, golpe.recarga - heroiAtual.reducaoRecarga)` on strong moves, added `{double bonus = 0}` to `chanceDomar` before clamp (boss still 0), and passed `e.heroi.bonusDomar` in `domar`.
- `lib/estado/partida_controller.dart`: updated campfire heal line to `Regras.curaFogueiraFracao + heroi.bonusCuraFogueira` and `chanceDomarAtual` to pass `bonus: atual.heroi.bonusDomar`.
- `test/game/taverna_test.dart`: covered branches, tiers, `RamoInfo`, `investidoNoRamo`, tier 2 lock/unlock and `comprar` error, `resumoEfeito` (0/1/max), old/unknown JSON in `Meta.fromJson`, and `Heroi` new fields/JSON compatibility.
- `test/game/combate_test.dart`: covered `chanceDomar` bonus (including boss = 0 and `domar` integration) and `reducaoRecarga` with floor 1.
- `test/estado/partida_test.dart`: covered campfire heal with `bonusCuraFogueira` (uncapped and `pvMax` cap), `chanceDomarAtual` with `bonusDomar`, and `MetaController.comprarMelhoria` throwing `StateError` when locked.
- `tool/simulacao/balanceamento_test.dart`: skipped locked upgrades (`!taverna.desbloqueada(meta, m)`) in `_gastarOuro` so bots buy tier 2 upgrades once unlocked.

### Commits
- `2294458` `feat(taverna): add upgrade tree branches, tiers and tier 2 lock`
- `c2bddc0` `feat(game): apply tier 2 tavern bonuses to campfire, cooldown and taming`
- `b2d51b7` `test(taverna): cover upgrade tree, tier 2 lock and new bonus effects`
- `264b088` `chore(sim): respect tier 2 unlock when buying tavern upgrades`

### Balance simulation (`SIM_JOGADORES=200 SIM_PARTIDAS=10 flutter test tool/simulacao/balanceamento_test.dart`) [measured]
- **Bot burro** (antes -> depois):
  - P1: `0.0%` -> `0.0%` | P5: `0.5%` -> `0.5%` | P10: `1.5%` -> `1.5%` | Venceram <=10: `18/200` -> `18/200` (mediana 6 -> 6)
- **Bot esperto** (antes -> depois):
  - P1: `22.0%` -> `22.0%` | P2: `36.0%` -> `36.0%` | P3: `54.5%` -> `54.5%` | P4: `59.0%` -> `59.0%` | P5: `75.5%` -> `75.5%`
  - P6: `88.0%` -> `87.0%` | P7: `88.0%` -> `87.0%` | P8: `92.5%` -> `89.5%` | P9: `90.5%` -> `89.5%` | P10: `96.0%` -> `94.5%`
  - Venceram <=10: `200/200` -> `200/200` (mediana 3 -> 3); Turnos/combate comum `4.30` -> `4.31`, chefe `10.26` -> `10.32`.

### Acceptance commands [measured]
- `dart format --output=none --set-exit-if-changed lib test tool`: PASS (173 files, 0 changed).
- `flutter analyze`: PASS (No issues found).
- `flutter test`: PASS (457/457 passed; `test/ui/telas/taverna_test.dart` passed without edits).
- `bash tool/check.sh`: format, analyze, tests and `lib/game` flutter-import guard passed; failed on pre-existing `Color(0x...)` literals in `lib/ui/kit/barra_topo.dart` (lines 62, 363, 405), which is out of scope (`lib/ui/**`).

### Deviations and risks
- `lib/estado/meta_controller.dart` required no edits because `comprarMelhoria` already delegates directly to `taverna.comprar` and propagates `StateError` identically for all error cases.
- Pre-existing `tool/check.sh` failure in `lib/ui/kit/barra_topo.dart` left untouched per Out of scope (`lib/ui/**`).
