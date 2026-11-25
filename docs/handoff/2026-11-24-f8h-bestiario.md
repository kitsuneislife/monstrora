# Handoff: F8h · Bestiário e coleção
> **Summary.** Colecionar criaturas passa a ser uma meta entre partidas. A `Meta` guarda as espécies vistas e domadas, e o Codex ganha a aba Bestiário, com silhueta, visto e domado. Marcos de coleção dão ouro e uma isca inicial extra. Executa a T8.12 de `docs/tasks/F8-domador.md` ampliada.

- From: Claude (Opus) | To: Gemini (Antigravity, `gemini-4-hydrogen-medium`) | Date: 2026-11-24
- Branch: agy/f8h-bestiario (base: main @ 297b528)
- Worktree: `.worktrees/agy-f8h-bestiario`
- Status: merged

## Goal
Entregáveis, um commit cada, nesta ordem. Todo número vai em `Regras`.

1. **Meta.**
   - `Meta` ganha `Set<String> especiesVistas` e `Set<String> especiesDomadas`, chaveados pelo `nome` do `ConteudoMonstro`.
   - Entram em `copyWith` e no JSON como listas ordenadas; um JSON antigo sem os campos carrega com conjuntos vazios.
   - Testes de ida e volta e da migração em `test/game/meta_test.dart` (ou no teste de meta que já existir).
2. **Registro.** Em `lib/estado/meta_controller.dart`, `registrarVista(String)` e `registrarDomada(String)`, que também marca como vista.
   - Devolvem os marcos novos alcançados (item 3) e salvam como o resto do controller.
   - O `PartidaController` chama:
     - `registrarVista` ao entrar em combate (monstro e chefe);
     - `registrarDomada` quando o domar dá certo e a criatura entra na equipe (inclusive depois de `soltarParaDomar`) e para a inicial escolhida em `novaPartida(inicial:)`.
   - São 3 a 5 linhas no controller: não mexa na lógica de combate dele, porque outro brief mexe.
3. **Marcos de coleção.**
   - `Regras.marcosColecao = [3, 6, 10, 15]` e `Regras.ouroMarcoColecao = [25, 50, 100, 200]`.
   - Ao chegar em 6 domadas, +1 isca inicial (`Regras.bonusIscaMarcoColecao = 1`), somada em `heroiInicial` (`lib/game/taverna.dart:139`) a partir de `meta.especiesDomadas.length`.
   - O ouro do marco entra na meta na hora.
   - Lógica pura em `lib/game/colecao.dart`, com testes.
4. **Catálogo.**
   - `FonteLocal` expõe `List<ConteudoMonstro> get catalogoMonstros`, com todos os monstros de `assets/fallback.json`, sem embaralhar e sem repetir.
   - O catálogo do Bestiário é: as 3 iniciais de `lib/game/iniciais.dart`, depois os monstros do fallback, depois os chefes. Chefes contam como vistos, mas não entram na contagem de domáveis.
5. **UI.**
   - `tela_codex.dart` ganha 2 abas, Criaturas (primeira) e Itens (a lista de hoje).
   - Criaturas é uma grade de 3 colunas com `MonstroMontado`:
     - não visto: silhueta (ColorFilter com `Papel.tinta3`) e "???";
     - visto: o desenho em tons de cinza, o nome e "Visto";
     - domado: cor, nome, `SeloElemento` e "Domado".
   - O toque abre uma folha com nome, descrição, elemento e personalidade; para o não visto, só "Ainda não encontrado".
   - Topo: "Domadas X de N" e a barra do próximo marco ("Próximo marco: 6 domadas, +50 de ouro").
   - O botão da Taverna passa a dizer "Bestiário".
   - Na folha de vitória, quando um marco é alcançado, uma linha "Marco de coleção: +N de ouro".
   - Testes de widget: as 3 aparências de célula, o contador e a troca de abas.

## Context to read first
- `lib/game/modelos/meta.dart` (inteiro) e `lib/estado/meta_controller.dart`.
- `lib/ui/telas/codex/tela_codex.dart` (inteiro) e `lib/ui/telas/taverna/tela_taverna.dart:110-140`.
- `lib/ia/fonte_local.dart:90-140`; `lib/game/iniciais.dart`.
- `lib/estado/partida_controller.dart`: `domar`, `soltarParaDomar`, a escolha da inicial e a entrada em combate.
- `lib/ui/telas/combate/folha_vitoria.dart` (o padrão de `ganhoXp`).
- Padrão de célula com monstro: `lib/ui/telas/combate/folha_troca.dart:131-255`.

## Scope: files allowed to change
- `lib/game/modelos/meta.dart`, `lib/game/colecao.dart` (novo), `lib/game/regras.dart` (só as constantes novas), `lib/game/taverna.dart` (só `heroiInicial`)
- `lib/estado/meta_controller.dart`, `lib/estado/partida_controller.dart` (só as chamadas do item 2)
- `lib/ia/fonte_local.dart` (só o getter)
- `lib/ui/telas/codex/**`, `lib/ui/telas/taverna/tela_taverna.dart` (só o rótulo do botão), `lib/ui/telas/combate/folha_vitoria.dart`, `lib/ui/telas/combate/tela_combate.dart` (só o que passar o marco para a folha)
- `test/**`

## Out of scope
- `lib/game/combate.dart`, `mapa.dart`, `tool/simulacao/`, `lib/ui/telas/mapa/`: outro brief (F8g, traços e elite) em paralelo: no `partida_controller.dart` fique só nas chamadas do item 2.
- `assets/`, `lib/app/tema.dart`.

## Acceptance
- `bash tool/check.sh` verde, sem diminuir o número de testes.
- `flutter build web --release` compila.

## Constraints
- `lib/game/` em Dart puro. Textos em PT-BR, sentence case, sem emoji, no tom do resto do jogo.
- Commits em Conventional Commits, em inglês, atômicos, sem linhas de coautoria.

## Result (Gemini fills this in)

### Changed files
- `lib/game/modelos/meta.dart`: added `especiesVistas` and `especiesDomadas` (`Set<String>`), `copyWith`, sorted JSON serialization, empty-set migration in `fromJson`, and equality/hashCode.
- `lib/game/regras.dart`: added `marcosColecao`, `ouroMarcoColecao`, `metaIscaMarcoColecao`, and `bonusIscaMarcoColecao`.
- `lib/game/colecao.dart`: added `MarcoColecao`, `marcosAlcancados`, `proximoMarco`, `bonusIscaColecao`, `EntradaBestiario`, and `montarCatalogoBestiario`.
- `lib/game/taverna.dart`: added `bonusIscaColecao(meta)` to `heroiInicial`.
- `lib/estado/meta_controller.dart`: added `registrarVista` and `registrarDomada` returning newly reached `MarcoColecao`s, crediting milestone gold, and persisting.
- `lib/estado/partida_controller.dart`: called `registrarVista` on combat entry (monster and boss), `registrarDomada` on starter selection, direct tame, and `soltarParaDomar`, and exposed `ultimoMarcoColecaoOuro`.
- `lib/ia/fonte_local.dart`: added `catalogoMonstros` and `catalogoChefes` preserving fallback JSON order without duplicates.
- `lib/ui/telas/codex/tela_codex.dart`: added `Criaturas` and `Itens` tabs, top counter (`Domadas X de N`), next milestone bar, 3-column `MonstroMontado` grid (silhouette / grayscale / color+element), and detail bottom sheet.
- `lib/ui/telas/taverna/tela_taverna.dart`: renamed `Codex` button label and semantics to `Bestiário`.
- `lib/ui/telas/combate/folha_vitoria.dart` & `lib/ui/telas/combate/tela_combate.dart`: passed `ultimoMarcoColecaoOuro` and rendered `Marco de coleção: +N de ouro` when > 0.
- `test/`: added `test/game/colecao_test.dart`, `test/estado/meta_controller_test.dart`, and updated `modelos_test.dart`, `fonte_local_test.dart`, `codex_test.dart`, `taverna_test.dart`, `folha_vitoria_test.dart`, and `acessibilidade_test.dart`.

### Verification
- `bash tool/check.sh`: passed (`dart format` 170 files 0 changed, `flutter analyze` no issues, `flutter test` 436 tests passed).
- `flutter build web --release`: passed (`Built build/web` in 52.6s).

### Deviations / Notes
- `lib/ia/fonte_local.dart`: exposed `catalogoChefes` in addition to `catalogoMonstros` because `_chefes` is private to `FonteLocal` and the Bestiário requires bosses at the end of the catalog.
- `test/ui/acessibilidade_test.dart`: updated the tavern semantics expectation from `'Codex'` to `'Bestiário'`.

## Review (Claude, merge)
- Diff matches the Result; the extra `catalogoChefes` getter is accepted (bosses are private to `FonteLocal`).
- Merge conflict with F8g in `partida_controller.dart` (combat entry): resolved by keeping `case TipoSala.elite` with `elite:` and calling `registrarVista` for both. Merged as 4b57460.
- On `main` after both merges: `bash tool/check.sh` green, 448 tests; `flutter build web --release` builds; at 360×640 the Bestiário (silhouettes, counter, next milestone, Itens tab), the elite map node and the combat trait selo render, with no Feitiço button and no console errors [measured].
