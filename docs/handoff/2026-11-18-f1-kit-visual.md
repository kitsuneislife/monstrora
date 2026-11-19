# Handoff: F1 · Kit visual
> **Summary.** Executar as tasks T1.01–T1.10 de `docs/tasks/F1-kit-visual.md`: tema gerado dos tokens do Stud UI, componentes do kit em `lib/ui/kit/`, vitrine com goldens e ícones SVG próprios. Roda em paralelo com o brief do adaptador de IA, em outro worktree. Ao final, o progresso oficial chega a 20%.

- From: Claude (Opus) | To: Gemini (Antigravity, orquestrador/swarm) | Date: 2026-11-18
- Branch: agy/f1-kit-visual (base: main, depois do commit que traz este brief)
- Worktree: `.worktrees/agy-f1-kit-visual`
- Status: merged em `main` (23921cc). Gate: tema idempotente, sem cor ou duração solta; `Raridade` local vai para `lib/game` na T2.03.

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

Fase F1 (tasks T1.01–T1.10) concluída na branch `agy/f1-kit-visual` (`.worktrees/agy-f1-kit-visual`), com 1 commit atômico por task e todos os critérios de aceite passando.

### O que mudou (por task / arquivo)
- **T1.01 (`ab5bbc2`)**: copiado `tokens/tokens.json` do Stud UI para `tool/stud_tokens/tokens.json`; criado `tool/gerar_tema.mjs` (Node puro, idempotente) gerando `lib/app/tema.dart` (`Matiz`, `Matizes`, `Papel`, `CoresJogo`, `CorRaridade`, `Raridades`, `Raios`, `Contornos`, `Lip`, `Espaco`, `Fontes`, `criarTemaMasmorra()`); criado `lib/app/tempos.dart` (`Tempos`).
- **T1.03 (`e69fa82`)**: criado `lib/ui/kit/texto_contornado.dart` (`TextoContornado` em Fredoka 700, contorno em `Paint` cacheado, `textScaler` limitado a `1.3x`) e `test/ui/texto_contornado_test.dart`.
- **T1.10 (`2bb146c`)**: desenhados 28 ícones SVG próprios (`viewBox="0 0 64 64"`) em `assets/icones/`; criado `lib/ui/kit/icone.dart` (`NomeIcone`, `Icone` com `flutter_svg`) e `test/ui/icone_test.dart`.
- **T1.04 (`926a631`)**: criados `lib/ui/kit/painel.dart` (`Painel`), `lib/ui/kit/fundo_masmorra.dart` (`FundoMasmorra` com `RepaintBoundary` e `CustomPaint` de pontinhos 5%) e `test/ui/painel_fundo_test.dart`.
- **T1.02 (`cf03348`)**: criados `lib/ui/kit/chunk.dart` (`Chunk` com alvo mínimo `48 dp`, `Semantics`, lip rígido em `Tempos.toque`, brilho/sombra interna e gancho estático `Chunk.onPressFeedback`) e `test/ui/chunk_test.dart`.
- **T1.07 (`9fe6e7a`)**: criados `lib/ui/kit/fita.dart` (`Fita`), `lib/ui/kit/selo.dart` (`Selo`), `lib/ui/kit/toast.dart` (`mostrarToast` via overlay com `Tempos.pop` e `Tempos.toastVisivel`) e `test/ui/fita_selo_toast_test.dart`.
- **T1.06 (`1cab267`)**: criados `lib/ui/kit/pilula_moeda.dart` (`PilulaMoeda` com separador de milhar `.`, pulo em `Tempos.puloMoeda`, `GlobalKey` para voo de moedas) e `test/ui/pilula_moeda_test.dart`.
- **T1.05 (`cd85e48`)**: criados `lib/ui/kit/barra_status.dart` (`BarraStatus` com rastro de dano em `Tempos.barraValor`/`Tempos.barraRastro`, marcas verticais e `Semantics`) e `test/ui/barra_status_test.dart`.
- **T1.08 (`a8be13c`)**: criados `lib/ui/kit/item_card.dart` (`enum Raridade`, `ItemCard` completo e compacto com os 5 níveis de raridade escritos em `Selo`) e `test/ui/item_card_test.dart`.
- **T1.09 (`fe71f9e`)**: criados `lib/ui/telas/debug/vitrine_kit.dart` (`VitrineKit`), `test/ui/kit_golden_test.dart` (com `FontLoader` das fontes reais Fredoka/Figtree) e os 3 goldens em `test/ui/goldens/{barra_status,chunk_estados,painel_fundo}.png`.
- **Tasks**: `Estado:` alterado para `feita` em T1.01–T1.10 dentro de `docs/tasks/F1-kit-visual.md`.

### Comandos rodados e saídas reais
- `PATH="$HOME/.local/node/bin:$PATH" node tool/gerar_tema.mjs && git diff --exit-code lib/app/tema.dart` -> saída 0 (idempotente).
- `bash tool/check.sh` -> saída 0 (`Formatted 28 files (0 changed)`, `Analyzing agy-f1-kit-visual... No issues found!`, `00:03 +54: All tests passed!`).
- `flutter test test/ui` -> saída 0 (`00:04 +49: All tests passed!`, sem modificar `test/ui/goldens/*.png`).
- `grep -rn "Duration(milliseconds" lib/ui` -> vazio (saída 1).
- `grep -rnE --exclude=tema.dart "Color\(0x" lib/ui lib/app` -> vazio (saída 1).
- `git diff --name-only main..agy/f1-kit-visual` -> apenas os 57 arquivos previstos em Scope (+ este brief).

### Desvios e notas para revisão
- **Raridade local (`T1.08`)**: como `lib/game/` está fora de escopo neste brief, `enum Raridade { comum, incomum, raro, epico, lendario }` foi definido localmente em `lib/ui/kit/item_card.dart`; na F2 (`T2.03`) o item do jogo pode reusar ou substituir esse enum.
- **Gancho de som (`T1.02`)**: como `lib/servicos/` está fora de escopo, `Chunk` expõe `static VoidCallback? onPressFeedback` em `lib/ui/kit/chunk.dart` para ligação em T6.04.
- **Rota da vitrine (`T1.09`)**: `lib/main.dart` não foi editado conforme instrução explícita em Out of scope.
- **Alvos de toque (`Espaco.toqueMin`)**: adicionado `Espaco.toqueMin = 48.0` em `lib/app/tema.dart` além de `Espaco.tapMin` (44.0 do `tokens.json`) para garantir ≥ 48 dp.
