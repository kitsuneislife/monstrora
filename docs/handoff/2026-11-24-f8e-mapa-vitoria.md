# Handoff: F8e · Mapa maior e loot na folha de vitória
> **Summary.** Parte da T8.10 que não depende da equipe. Os nós do mapa crescem e o chefe fica legível. O loot do combate abre direto na folha de vitória, sem ir para a tela de baú. O selo "Vitória" deixa de parecer botão. A top bar nova fica para depois da F8a.

- From: Claude (Opus) | To: Gemini (Antigravity, `gemini-4-hydrogen-medium`) | Date: 2026-11-24
- Branch: agy/f8e-mapa-vitoria (base: main @ e30a5d8)
- Worktree: `.worktrees/agy-f8e-mapa-vitoria`
- Status: merged

## Goal
- **Mapa:**
  - Os nós passam a ter 76 de diâmetro, e o do chefe 96. Os ícones vão para 34 e 44.
  - Os nós não se sobrepõem a 360 de largura nem a 430.
  - A abertura continua centrando o andar atual.
- **Vitória:**
  - Quando há loot, a folha de vitória mostra o baú.
  - Tocar no baú chama `abrirBau(itemSorteado: loot)` e revela o item na própria folha, com o mesmo `RevelacaoItem` da tela de baú.
  - Depois disso aparecem os botões "Equipar" e "Guardar", com a mesma lógica de `_finalizar` de `tela_bau.dart` (aviso em toast e `resolverSala`), e a folha fecha.
  - Sem loot, nada muda: fica só o "Continuar".
- **Título:** o "Vitória" da folha continua um título de painel. Não pode ter cara de botão (sem borda grossa nem sombra de botão).

## Context to read first
- `AGENTS.md`
- `lib/ui/telas/mapa/tela_mapa.dart`, `no_sala.dart`, `linhas_mapa.dart`
- `lib/ui/telas/combate/folha_vitoria.dart` inteiro
- `lib/ui/telas/combate/tela_combate.dart`, linhas 200–260 (como a folha é aberta)
- `lib/ui/telas/bau/tela_bau.dart`, linhas 90–150 e 280–345 (abrir, revelar, finalizar)
- `lib/ui/kit/` (`Painel`, `Chunk`, `Selo`), tokens em `lib/app/tema.dart` e tempos em `lib/app/tempos.dart`
- `test/ui/telas/mapa_test.dart`, `test/ui/telas/bau_test.dart`, `test/ui/telas/combate_test.dart`

## Entregas (ordem de commits)
1. `feat(ui): enlarge map nodes and keep the boss readable (T8.10)`: mapa e teste.
2. `feat(ui): reveal combat loot inside the victory sheet (T8.10)`:
   - em `folha_vitoria.dart`, `onAbrirBau` sai e entra a revelação embutida;
   - em `tela_combate.dart`, só o bloco que monta `onAbrirBau` e chama `irParaBau` muda: ele é removido e o `loot` é passado;
   - teste de widget: há loot, abre, revela, Equipar equipa, e a sala fica resolvida.
3. `style(ui): make the victory title read as a label (T8.10)`, se ainda for preciso depois do commit 2.

## Scope: files allowed to change
- `lib/ui/telas/mapa/**`
- `lib/ui/telas/combate/folha_vitoria.dart`
- `lib/ui/telas/combate/tela_combate.dart`: só o bloco de `mostrarFolhaVitoria`. O Neon mexe no resto desse arquivo em paralelo; não reformate e não mexa em imports que você não usa.
- `test/ui/telas/mapa_test.dart`, `test/ui/telas/combate_test.dart` (só os testes de vitória), um `test/ui/telas/folha_vitoria_test.dart` novo
- o `Estado` da T8.10 em `docs/tasks/F8-domador.md` ("parcial: mapa e vitória") e o Result deste brief

## Out of scope
- `lib/game/**`, `lib/estado/**`, `lib/ia/**`, `assets/**`, `lib/app/tema.dart`, `pubspec.yaml`, `docs/knowledge/`, `docs/status.md`.
- A top bar e `lib/ui/kit/barra_status*`: dependem da equipe da F8a.
- `tela_bau.dart` continua existindo para as salas de baú. Não a apague.

## Acceptance
- `bash tool/check.sh` passa.
- `flutter test test/ui/telas/` passa.
- Teste novo cobre: abrir o loot na folha, Equipar e Guardar, e a sala resolvida depois.
- `grep -n "irParaBau" lib/ui/telas/combate/tela_combate.dart` não acha nada.

## Constraints
- Use só tokens de `tema.dart` (`Espaco`, `CoresJogo`, `Matizes`, `Fontes`) e tempos de `tempos.dart`. Os novos tamanhos de nó ficam como `static const` em `NoSala`, como já estão.
- Respeite `reduzirMovimento`, como `tela_bau.dart` já faz.
- Textos em PT-BR, sentence case, sem emoji.
- Sem dependência nova. Identificadores em português.

## Result (Gemini fills this in)
- **Commits:**
  - `ab38a2c` — `feat(ui): enlarge map nodes and keep the boss readable (T8.10)`
  - `a0508a5` — `feat(ui): reveal combat loot inside the victory sheet (T8.10)`
  - `f912122` — `style(ui): make the victory title read as a label (T8.10)`
- **O que mudou:**
  - `lib/ui/telas/mapa/no_sala.dart`, `lib/ui/telas/mapa/tela_mapa.dart`: `NoSala.diametro = 76.0`, `NoSala.diametroChefe = 96.0`, `NoSala.tamanhoIcone = 34.0`, `NoSala.tamanhoIconeChefe = 44.0` e `_alturaAndar = 116.0` para evitar sobreposição a 360 e 430 de largura mantendo a rolagem centrada no andar atual.
  - `lib/ui/telas/combate/folha_vitoria.dart`, `lib/ui/telas/combate/tela_combate.dart`: removido `onAbrirBau` e a chamada a `irParaBau`; com loot, a própria `FolhaVitoria` exibe o baú, chama `abrirBau(itemSorteado: loot)` ao tocar, revela com `RevelacaoItem` + `ItemCard` e conclui com **Equipar** / **Guardar** (toast de aviso quando houver, `resolverSala()`, fechando a folha). Título "Vitória" renderizado como rótulo de cabeçalho sem borda/sombra de botão.
  - Testes: `test/ui/telas/mapa_test.dart` (tamanhos e não-sobreposição em 360/430), `test/ui/telas/combate_test.dart` (vitória com loot na folha) e novo `test/ui/telas/folha_vitoria_test.dart` (abrir loot, Equipar, Guardar com mochila cheia, e caso sem loot).
  - `docs/tasks/F8-domador.md`: `Estado` da T8.10 atualizado para `parcial: mapa e vitória`.
- **Verificações:**
  - `bash tool/check.sh`: verde (formatação, `flutter analyze`, guardas e 394 testes).
  - `flutter test test/ui/telas/`: verde.
  - `grep -n "irParaBau" lib/ui/telas/combate/tela_combate.dart`: sem ocorrências.

## Review (Claude)
- Gate em 24/11. `bash tool/check.sh` ficou verde: 394 testes. Nenhum arquivo fora do escopo.
- `grep irParaBau` em `tela_combate.dart` não achou nada.
- Ponto conhecido: `_finalizar` e `onContinuar` chamam `resolverSala` duas vezes. Isso é inofensivo, porque a função é idempotente; só salva duas vezes.
- Falta conferir no web, o que fica para o playtest da T8.14.
- Mesclado em `main` com `--no-ff`.
