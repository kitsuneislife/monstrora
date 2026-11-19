# Handoff: F1 · Kit visual
> **Summary.** Executar as tasks T1.01–T1.10 de `docs/tasks/F1-kit-visual.md`: tema gerado dos tokens do Stud UI, componentes do kit em `lib/ui/kit/`, vitrine com goldens e ícones SVG próprios. Roda em paralelo com o brief do adaptador de IA, em outro worktree. Ao final, o progresso oficial chega a 20%.

- From: Claude (Opus) | To: Gemini (Antigravity, orquestrador/swarm) | Date: 2026-11-18
- Branch: agy/f1-kit-visual (base: main, depois do commit que traz este brief)
- Worktree: `.worktrees/agy-f1-kit-visual`
- Status: open

## Goal
Kit de UI pronto para as telas da F5: toda cor vem de `lib/app/tema.dart` (gerado), toda duração de `lib/app/tempos.dart`, cada componente aparece na vitrine e tem golden. `bash tool/check.sh` verde.

## Context to read first
- `AGENTS.md`
- `docs/tasks/README.md` (formato das tasks)
- `docs/tasks/F1-kit-visual.md` (as 10 tasks; cada uma lista seus "Ler antes")
- `docs/knowledge/sistema-visual.md`

## Ordem e paralelismo
1. **T1.01** sozinha (tema e tempos; todo o resto importa deles).
2. Em paralelo: **T1.02**, **T1.03**, **T1.04**, **T1.10**.
3. Em paralelo depois de T1.03: **T1.05**, **T1.06**, **T1.07**.
4. **T1.08** depois de T1.04 e T1.07.
5. **T1.09** por último (vitrine e goldens de tudo).

Cada agente do swarm trabalha só nos arquivos da sua task. Um commit por task: `feat(ui): ...` ou `build(tema): ...`, com o ID da task no corpo.

## Scope: files allowed to change
Os arquivos listados em "Arquivos" de cada task da F1, mais o campo `Estado` de cada task em `docs/tasks/F1-kit-visual.md` e a seção Result deste brief. Em resumo: `tool/stud_tokens/tokens.json`, `tool/gerar_tema.mjs`, `lib/app/tema.dart`, `lib/app/tempos.dart`, `lib/ui/kit/*.dart`, `lib/ui/telas/debug/vitrine_kit.dart`, `assets/icones/*.svg`, `test/ui/**`.

## Out of scope
`pubspec.yaml` e `pubspec.lock` (o outro brief mexe neles; se faltar dependência, pare com Status `blocked`), `lib/main.dart` (a vitrine não precisa de rota agora; os goldens a exercitam), `lib/ia/`, `lib/game/`, `config/`, `docs/knowledge/`, `docs/status.md`, `AGENTS.md`, `CLAUDE.md`.

## Acceptance
- `node tool/gerar_tema.mjs && git diff --exit-code lib/app/tema.dart` (idempotente).
- `bash tool/check.sh` passa, inclusive a guarda de `Color(0x` fora de `tema.dart`.
- `flutter test test/ui` verde com os goldens commitados.
- `grep -rn "Duration(milliseconds" lib/ui` vazio (durações só de `Tempos`).
- `git diff --name-only main..agy/f1-kit-visual` só mostra arquivos do Scope.

## Constraints
- Do Stud UI copie só `tokens/tokens.json` (caminho na T1.01). Nenhum PNG, fonte ou outro arquivo do Stud UI.
- `gerar_tema.mjs` é Node puro, sem `npm install`.
- Sem dependência nova. Use o que o `pubspec.yaml` já tem (`flutter_svg`, fontes Fredoka/Figtree).
- Alvos de toque ≥ 48 dp e `Semantics` nos componentes interativos.
- Goldens gerados com `flutter test --update-goldens test/ui` nesta máquina e commitados.

## Result (Gemini fills this in)
