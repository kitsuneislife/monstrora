# Handoff: F6a · Revelação por raridade e Codex
> **Summary.** Executar T6.02 e T6.03 de `docs/tasks/F6-suco.md`: a revelação do item no baú conforme a raridade e a tela do Codex de lendários aberta pela Taverna. Só depende de telas que já estão em `main` (Baú e Taverna da F5a). Roda em paralelo com a F5b.

- From: Claude (Opus) | To: Gemini (Antigravity, `gemini-4-hydrogen-medium`) | Date: 2026-11-23
- Branch: agy/f6a-revelacao-codex (base: main @ 903daba, com F4 e F5a)
- Worktree: `.worktrees/agy-f6a-revelacao-codex`
- Status: merged

## Goal
Abrir um baú revela o item com a cerimônia da raridade (comum simples, lendário com raios, brilhos e fita por 1.500 ms) e todo lendário ganho aparece no Codex, sem duplicar. `bash tool/check.sh` verde.

## Context to read first
- `AGENTS.md`, `docs/tasks/README.md`, `docs/tasks/F6-suco.md` (só T6.02 e T6.03)
- `docs/knowledge/sistema-visual.md` (Raridade, Movimento e feedback), `docs/knowledge/telas.md` (Codex), `docs/knowledge/game-design.md` (Codex)
- Código pronto: `lib/ui/telas/bau/tela_bau.dart` (estado aberto mostra o `ItemCard`; é ali que entra a `RevelacaoItem`), `lib/ui/telas/taverna/tela_taverna.dart` (botão Codex), `lib/app/rotas.dart` (caso `Rotas.codex` hoje é um placeholder; rota `debug` só em `kDebugMode`), `lib/game/taverna.dart` (`registrarLendario`, hoje deduplica por `id`), `lib/game/modelos/meta.dart` (`EntradaCodex`), `lib/estado/meta_controller.dart` (`registrarItemLendario`, já chamado pelo `PartidaController` quando um lendário é ganho), `lib/ui/kit/` (`ItemCard`, `Fita`, `Painel`), `lib/app/tempos.dart` (`pop`, `lendario`, `raiosGiro`, `brilho`), `lib/game/regras.dart`.

## Passo 0 (obrigatório)
`git -C . worktree add -b agy/f6a-revelacao-codex .worktrees/agy-f6a-revelacao-codex main`. Trabalhe só nesse worktree. A branch `agy/f5b-combate-chefe-save` roda ao mesmo tempo e mexe em combate, fim, save, `partida_controller.dart`, `meta_controller.dart` e no caso `Rotas.fim` de `rotas.dart`: não toque nesses.

## Ordem
T6.02 → T6.03. Um commit por task, com o ID no assunto.

## Scope: files allowed to change
- T6.02: `lib/ui/jogo/revelacao_item.dart`, `lib/ui/jogo/raios.dart`, `lib/ui/telas/bau/tela_bau.dart`; a tela de debug que dispara as 5 raridades vai como entrada nova na rota `debug` de `lib/app/rotas.dart` (só esse trecho).
- T6.03: `lib/ui/telas/codex/tela_codex.dart`, `lib/ui/telas/taverna/tela_taverna.dart` (só o botão Codex), o caso `Rotas.codex` de `lib/app/rotas.dart`, `lib/game/taverna.dart` (só `registrarLendario` passar a deduplicar por nome) e, se faltar, a constante de vagas do Codex em `lib/game/regras.dart`.
- Testes novos em `test/`; o campo `Estado` de T6.02 e T6.03; a seção Result deste brief.

## Out of scope
`lib/estado/` inteiro (o registro do lendário já acontece no controller), `lib/ui/telas/combate/`, `lib/ui/telas/fim/`, `lib/dados/`, `lib/ia/`, `lib/ui/kit/`, `lib/app/tema.dart`, `lib/app/tempos.dart`, `pubspec.yaml`, sons (são da F6b), `config/`, `docs/knowledge/`, `docs/status.md`, `AGENTS.md`, `CLAUDE.md`.

## Acceptance
- `bash tool/check.sh` passa.
- Teste de widget: `RevelacaoItem` nas 5 raridades mostra o nome da raridade escrito; lendário mostra a fita "Lendário" e termina em `Tempos.lendario`; com `MediaQuery(disableAnimations: true)` ou o toggle de reduzir movimento, raios e brilhos não giram.
- Teste do Baú: abrir um item lendário passa pela revelação e depois mostra **Equipar** e **Guardar**.
- `test/game/taverna_test.dart` (ou o teste existente de taverna): `registrarLendario` adiciona, não duplica por nome e sobrevive a `Meta.fromJson(meta.toJson())`.
- Teste de widget do Codex: vagas vazias mostram "?" e "Ainda não encontrado"; tocar num cartão preenchido abre o `ItemCard`; a Taverna abre o Codex.
- Raios desenhados com `CustomPainter` dentro de `RepaintBoundary`.
- `grep -rnE --exclude=tema.dart "Color\(0x" lib/ui lib/app` vazio; `grep -rn "Duration(milliseconds" lib/ui` vazio; `grep -rn "package:flutter" lib/game` vazio.

## Constraints
- Toda animação respeita reduzir movimento (`MediaQuery.disableAnimationsOf` ou `configProvider`); o helper central `lib/app/movimento.dart` é da F6b, então leia os dois direto aqui.
- Cores de raridade só pelos tokens de `tema.dart`.

## Result (Gemini fills this in)

### Mudanças arquivo a arquivo
- `lib/ui/jogo/raios.dart`: criou `Raios` e `BrilhosRevelacao` com `CustomPainter` dentro de `RepaintBoundary` e respeito a `MediaQuery.maybeDisableAnimationsOf`.
- `lib/ui/jogo/revelacao_item.dart`: criou `RevelacaoItem`, `corDaRaridade` e `duracaoRevelacao` para as 5 raridades (pop, brilhos, anel de luz, raios e fita "Lendário" em `Tempos.lendario`), respeitando `disableAnimations` e `configProvider.reduzirMovimento`.
- `lib/ui/telas/bau/tela_bau.dart`: envolveu o `ItemCard` aberto em `RevelacaoItem` e libera os botões **Equipar** e **Guardar** após `aoConcluir`.
- `lib/app/rotas.dart`: adicionou entrada e tela `_TelaDebugRevelacao` no modo debug (T6.02) e trocou o placeholder de `Rotas.codex` por `TelaCodex` (T6.03), sem tocar em `Rotas.fim`.
- `lib/game/regras.dart`: adicionou `Regras.vagasCodex = 12` (provisório).
- `lib/game/taverna.dart`: alterou `registrarLendario` para deduplicar por nome normalizado (`trim().toLowerCase()`).
- `lib/ui/telas/codex/tela_codex.dart`: criou `TelaCodex` com grade de `max(Regras.vagasCodex, codex.length)` vagas, cartões vazios (`?` e "Ainda não encontrado") e diálogo com `ItemCard` completo ao tocar em descobertos.
- `test/ui/revelacao_item_test.dart`: testes de widget para as 5 raridades, fita/duração do lendário, `CustomPainter` dentro de `RepaintBoundary` e parada sob `disableAnimations`/`reduzirMovimento`.
- `test/ui/telas/bau_test.dart`: adicionou teste de abertura de item lendário passando pela revelação de `Tempos.lendario` antes de mostrar **Equipar** e **Guardar**.
- `test/game/taverna_test.dart`: atualizou teste de `registrarLendario` cobrindo deduplicação por nome (com `id` diferente e variação de caixa/espaços) e ida e volta em JSON (`Meta.fromJson(meta.toJson())`).
- `test/ui/telas/codex_test.dart`: testes de widget para vagas vazias, abertura do `ItemCard` ao tocar em item descoberto e abertura do Codex pela Taverna.
- `test/ui/telas/taverna_test.dart`: atualizou o teste do botão Codex para esperar `TelaCodex` em vez do placeholder "Em breve".
- `docs/tasks/F6-suco.md`: marcou `Estado: feita` em T6.02 e T6.03.

### Comandos executados
- `dart format lib test tool` (T6.03): `126 files (0 changed)` após formatação.
- `bash tool/check.sh`: verde (`dart format --output=none --set-exit-if-changed lib test tool` sem diff; `flutter analyze` com `No issues found!`; `flutter test` com `327` testes passando e `0` falhas; guardas de `package:flutter` em `lib/game` e `Color(0x` fora de `tema.dart` vazios).
- `grep -rnE --exclude=tema.dart "Color\(0x" lib/ui lib/app`: saída vazia (exit 1 do grep, sem ocorrências).
- `grep -rn "Duration(milliseconds" lib/ui`: saída vazia.
- `grep -rn "package:flutter" lib/game`: saída vazia.

### Desvios e notas para revisão
- `lib/ui/telas/taverna/tela_taverna.dart` já chamava `irParaCodex(context)` no botão Codex; não precisou de alteração.
- `lib/ui/jogo/revelacao_item.dart` e `test/ui/revelacao_item_test.dart` importam `tema.dart` com `hide Raios` porque `tema.dart` já exporta a classe de raios de borda `Raios` e `lib/ui/jogo/raios.dart` exporta o widget `Raios`.
- Risco/nota de modelo: `EntradaCodex` não armazena `slot` nem `bonus` (só `id`, `nome`, `descricao`, `efeito`, `icone`, `dataIso`), então no diálogo do `ItemCard` do Codex o rótulo do slot é inferido pelo `icone` e o selo de bônus exibe a data da descoberta (`dd/MM/yyyy` ou `"Descoberto"`).
- `_TelaDebugRevelacao` em `lib/app/rotas.dart` foi verificada por `flutter analyze` e `flutter test` do projeto, sem teste de widget dedicado navegando até a rota debug.

## Review (Claude, 2026-11-23)
- 327 testes verdes no worktree; guardas limpas. Nota aceita: `EntradaCodex` não guarda slot nem bônus, então o diálogo infere o slot pelo ícone e mostra a data no selo.
- Merge com `--no-ff` em `main` depois da F5b. Conflito em `lib/app/rotas.dart` (casos `codex` e `fim`): ficaram `TelaCodex` e `TelaFim`, e `_TelaPlaceholder`, sem uso, saiu. `bash tool/check.sh` em `main`: 344 testes verdes (merge 9416315).
