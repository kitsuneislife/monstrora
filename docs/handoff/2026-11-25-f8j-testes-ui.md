# Handoff: f8j fix UI tests after the hub and upgrade tree redesign
> **Summary.** The tavern became a tabbed hub and the upgrade list became a
> three-branch tree (commit 90bc196). One accessibility test fails and the full
> `flutter test` run hangs after ~440 tests. Make the suite green and fast again
> without weakening any test.

- From: Claude (Opus) | To: Gemini (Antigravity) | Date: 2026-11-25
- Branch: agy/f8j-testes-ui (base: main @ 90bc196)
- Status: merged

## Goal
1. `test/ui/acessibilidade_test.dart`, test "TelaTaverna com melhorias variadas
   sem overflow e com botões ≥ 48 dp" (360×780, TextScaler 1.3) fails. Find the
   root cause (overflow or a Chunk under 48 dp in the new tree) and fix it.
2. The full `flutter test --timeout 90s` run hangs after about 440 tests (last
   lines seen: `test/servicos/voz_test.dart` tearDownAll). Find the test or
   widget that never settles (likely an endless animation hit by
   `pumpAndSettle`, or a pending timer) and fix it.

## Context to read first
- `docs/status.md`
- `lib/ui/telas/taverna/aba_melhorias.dart` (new tree: `_Ramo` sizes nodes from
  height in its LayoutBuilder; `_No`, `_Detalhe` with the buy Chunk)
- `lib/ui/telas/taverna/tela_taverna.dart`, `barra_abas.dart`, `aba_descer.dart`
- `test/ui/acessibilidade_test.dart`, `test/ui/telas/taverna_test.dart`

## Scope: files allowed to change
- `test/**`
- `lib/ui/telas/taverna/aba_melhorias.dart`: only the minimal layout fix the
  failing test needs (sizes, flex, clamps). Keep the look, the semantics
  labels and the purchase flow.
- If the hang comes from another `lib/ui/**` widget, fix it there minimally and
  explain in Result.
- this brief (Result and Status)

## Out of scope
- `lib/game/**`, `lib/estado/**`, docs other than this brief.
- No visual redesign. Do not delete, skip or loosen tests (no `skip:`, no
  lowered size thresholds, no removed expectations).

## Acceptance
- `dart format --output=none --set-exit-if-changed lib test tool`
- `flutter analyze` clean
- `flutter test --timeout 90s` all pass, wall time under ~90 s
- `bash tool/check.sh` passes

## Constraints
- RNF-07: no `Color(0x` in `lib/ui` or `lib/app` outside `tema.dart`; use the
  tokens in `lib/app/tema.dart`.
- Conventional Commits, lowercase, ≤72 chars, no AI attribution. Atomic commits.

## Result (Gemini fills this in)

### Changes
- `lib/ui/telas/taverna/aba_melhorias.dart`: replaced fixed `height: 46` on `_CabecalhoRamo` with `BoxConstraints(minHeight: 46)` + `vertical: 2` padding and scaled the header allowance in `_Ramo`'s `LayoutBuilder` using `MediaQuery.textScalerOf(context)` (fixes 9.0 px bottom RenderFlex overflow at `TextScaler 1.3` on 360×780); changed `_No`'s `AnimatedContainer` curve from `Curves.easeOutBack` to `Curves.easeOutCubic` so deselecting a node does not overshoot `BoxShadow.blurRadius` below 0 (`Shadow` assertion error at runtime).
- `test/ui/acessibilidade_test.dart`: wrapped the three `FlutterError.onError` overrides in `try/finally` so the original handler is restored before `expect(...)` (fixes the suite hang: when `expect(errosFlutter, isEmpty)` failed while `FlutterError.onError` was still overridden, Flutter's `_pendingExceptionDetails != null` assertion wedged the test isolate); updated `TelaTaverna expõe rótulos semânticos nas ações principais` to assert and tap the `Braço Forte` node before checking its buy `Chunk` label in `_Detalhe`.

### Verification
- `dart format --output=none --set-exit-if-changed lib test tool`: pass (176 files, 0 changed) [measured]
- `flutter analyze`: pass, no issues found [measured]
- `flutter test --timeout 90s`: pass, 457/457 tests green, no hang [measured]
- `bash tool/check.sh`: pass, 457/457 tests green in 01:08 wall time, architecture and `Color(0x` greps clean [measured]

### Deviations
- None; all changes stayed within Scope (`lib/ui/telas/taverna/aba_melhorias.dart`, `test/ui/acessibilidade_test.dart`, and this brief).

### Open risks / notes for reviewer
- No test thresholds or assertions were weakened or skipped. The `AnimatedContainer` curve change in `_No` preserves `Curves.easeOutBack` on the outer `AnimatedScale` bounce while preventing negative `blurRadius` interpolation on deselection.

## Review (Claude)

Aceite refeito em `main` após a mescla: `tool/check.sh` passa, 457/457 em ~1m23s, sem travar [measured]. Causa do travamento: `FlutterError.onError` só voltava no tearDown, então um `expect` que falhava com o handler trocado travava o isolate. No conflito com `main`, o cabeçalho do ramo ficou com altura fixa de 46 e o nome em `FittedBox` (sem o lema visível), e o cálculo do nó voltou ao fixo de 54.
