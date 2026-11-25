# Handoff: F8i · Árvore de melhorias da Taverna
> **Summary.** A Taverna deixa de ser uma lista de seis melhorias e vira uma árvore de três ramos (Vigor, Garra, Domador), cada um com um tier 2 que trava até o jogador investir no ramo. Três melhorias novas mudam o estilo da partida (fogueira, golpe forte, domar). Só backend e testes; a UI nova é feita pelo Claude em paralelo, contra a API abaixo. Base do desenho: `docs/knowledge/estudo-ui.md`.

- From: Claude (Opus) | To: Gemini (Antigravity, `gemini-4-argon-medium`) | Date: 2026-11-25
- Branch: agy/f8i-arvore-melhorias (base: main @ 05f2d1f)
- Worktree: `.worktrees/agy-f8i-arvore-melhorias`
- Status: open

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
