# Handoff: F8f · Congelar Feitiço Livre e IA
> **Summary.** Tirar o Feitiço Livre (Comando livre) e a IA remota do jogo e da UI, sem apagar código, atrás de flags num provider. O foco passa a ser a gameplay de domador. Os textos de monstros e eventos continuam vindo de `assets/fallback.json` via `FonteLocal`.

- From: Claude (Opus) | To: Gemini (Antigravity, `gemini-4-hydrogen-medium`) | Date: 2026-11-24
- Branch: agy/f8f-congelar-ia (base: main @ a6230e0)
- Worktree: `.worktrees/agy-f8f-congelar-ia`
- Status: open

## Goal
Entregáveis, um commit cada, nesta ordem:

1. **Flags.** Crie `lib/app/recursos.dart`:
   - a classe imutável `Recursos({this.feiticoLivre = false, this.iaRemota = false})`, com doc comments;
   - `final recursosProvider = Provider<Recursos>((ref) => const Recursos());`.
   - Commit: `feat(app): add feature flags provider for frozen features`.
2. **IA remota desligada.** Em `lib/estado/providers_ia.dart`, `fonteConteudoProvider` devolve a `FonteRemota` só quando `ref.watch(recursosProvider).iaRemota` também é verdadeiro. Fora isso, nada muda.
3. **Feitiço fora da UI**, quando `feiticoLivre == false`:
   - `BotoesCombate` ganha `bool mostrarFeitico = true` e não desenha o botão de feitiço nem o `SizedBox` antes dele;
   - `TelaCombate` passa `mostrarFeitico: ref.watch(recursosProvider).feiticoLivre`;
   - `TelaFim` esconde o bloco de melhor feitiço e qualquer linha com contagem de feitiços;
   - a Taverna não lista `Melhoria.segundaFaisca`: filtre só na UI (`tela_taverna.dart`), sem mudar o enum, a meta ou o JSON;
   - a tela de debug da IA em `lib/app/rotas.dart` (spike, forçar local, log) fica inalcançável: esconda o ponto de entrada na UI que leva a ela; a rota pode continuar registrada.
4. **Testes.** Os testes que exercitam o feitiço pela UI (`test/ui/tela_combate_feitico_test.dart`, `test/ui/telas/fim_test.dart`, `test/ui/telas/combate_test.dart`, `test/ui/acessibilidade_test.dart` e outros que quebrarem) sobrescrevem `recursosProvider` com `const Recursos(feiticoLivre: true)`, para continuarem cobrindo o código congelado. Acrescente 2 testes novos:
   - o combate sem override não mostra "Feitiço Livre";
   - a Taverna sem override não mostra "Segunda Faísca".
5. **Doc.** Acrescente uma linha em `docs/knowledge/feitico-livre.md`, logo abaixo do Summary: "Congelado em 24/11/2026: fora da UI por `recursosProvider` (`lib/app/recursos.dart`); o código e os testes continuam."

## Context to read first
- `lib/estado/providers_ia.dart` (inteiro, 70 linhas).
- `lib/ui/telas/combate/botoes_combate.dart:245-370`.
- `lib/ui/telas/combate/tela_combate.dart`: busque `BotoesCombate(` (perto da linha 962).
- `lib/ui/telas/fim/tela_fim.dart:40-100` e `:175-230`.
- `lib/ui/telas/taverna/tela_taverna.dart` (a lista de melhorias).
- `lib/app/rotas.dart:280-520` (tela de debug da IA) e quem navega até ela (`grep -rn "Rotas\." lib/ui`).

## Scope: files allowed to change
- `lib/app/recursos.dart` (novo), `lib/estado/providers_ia.dart`, `lib/app/rotas.dart`
- `lib/ui/telas/combate/botoes_combate.dart`, `lib/ui/telas/combate/tela_combate.dart` (só a chamada de `BotoesCombate`)
- `lib/ui/telas/fim/tela_fim.dart`, `lib/ui/telas/taverna/tela_taverna.dart`, a tela que tem o botão para o debug (se for outra, só esse botão)
- `test/**` (só overrides e os 2 testes novos), `docs/knowledge/feitico-livre.md` (1 linha)

## Out of scope
- Não apague nenhum arquivo nem código de `lib/ia/`, `lib/game/feitico.dart`, `juiz_local.dart` ou `folha_feitico.dart`.
- Não mexa em `lib/game/`, `regras.dart`, `meta.dart` ou `assets/`.
- Não mude `lib/app/tema.dart`.

## Acceptance
- `bash tool/check.sh` verde, sem diminuir o número de testes: hoje são 424.
- `grep -rn "Feitiço Livre" lib/ui` só aparece em código atrás da flag.
- `flutter build web --release` compila.

## Constraints
- Riverpod como no resto do código.
- Texto de UI em PT-BR; identificadores novos em português como o resto do código (`Recursos`, `feiticoLivre`, `iaRemota`, `mostrarFeitico`).
- Commits em Conventional Commits, em inglês, sem linhas de coautoria.

## Result (Gemini fills this in)
