# Handoff: F8b · Escolha da inicial e tela de combate da equipe
> **Summary.** Executar a T8.06 e a T8.07 de `docs/tasks/F8-domador.md` sobre as regras já mescladas da F8a. O jogador escolhe a criatura inicial, e o combate passa a mostrar a equipe, a intenção do inimigo, os golpes com selo de tipo e a troca.

- From: Claude (Opus) | To: Gemini (Antigravity, `gemini-4-neon-medium`) | Date: 2026-11-24
- Branch: agy/f8b-telas-equipe (base: main @ 6deefcf)
- Worktree: `.worktrees/agy-f8b-telas-equipe`
- Status: open

## Goal
1. **T8.06, a escolha da inicial.**
   - Em `tela_taverna.dart`, `_descerMasmorra` deixa de chamar `novaPartida` direto e abre a tela nova `lib/ui/telas/inicio/tela_escolha_inicial.dart`.
   - A tela mostra 3 cartas, uma por criatura de `lib/game/iniciais.dart`. Cada carta tem o `MonstroMontado`, o nome, o selo do elemento e uma linha de estilo, por exemplo "Bate forte, aguenta pouco".
   - Tocar numa carta chama `novaPartida(semente, inicial: elemento)` e vai para o mapa, com a mesma navegação que a Taverna usa hoje.
   - Ganha uma rota em `lib/app/rotas.dart` (ou onde as rotas vivem), seguindo o padrão de `irParaMapa`.
2. **T8.07, o combate da equipe.**
   - **Layout:** o inimigo fica no alto à direita. A intenção dele vai num widget novo, `intencao_inimigo.dart`, acima dele: ícone e texto curto ("Ataque 7", "Carregando golpe de fogo 14", "Defende", "Cura 6"), lidos de `EstadoCombate.intencao`. A criatura ativa fica embaixo à esquerda, com o `MonstroMontado` espelhado se o widget aceitar.
   - **Faixa da equipe:** um widget novo, `faixa_equipe.dart`, com 3 retratos pequenos e mini barra de PV. A ativa fica destacada e a desmaiada em cinza.
   - **Golpes:** cada botão mostra nome, elemento e o selo "Forte" quando `multiplicadorTipo(golpe.elemento, monstro.elemento) > 1`, ou "Fraco" quando for menor que 1. O golpe em recarga fica desabilitado e mostra os turnos restantes.
   - **Trocar:** abre uma folha com as 3 criaturas (PV, nível, elemento e a vantagem contra o inimigo atual). Escolher chama `trocar(i)`; a ativa e as desmaiadas ficam desabilitadas.
   - **Ações que continuam:** Poção e Comando livre.
   - **Efeitos e texto:** os efeitos da F6 (`efeitos_combate.dart`) continuam. Toque durante o texto que está digitando completa o texto.
   - **Eventos:** os eventos `troca`, `desmaio` e `intencao` aparecem no log ou numa fita curta. O `desmaio` diz "X desmaiou" e mostra quem entrou.

## Context to read first
- `AGENTS.md`, `docs/knowledge/estudo-domador.md` (seção 3) e `docs/tasks/F8-domador.md` (T8.06 e T8.07)
- `lib/game/tipos.dart`, `lib/game/iniciais.dart`, `lib/game/modelos/criatura.dart`, `lib/game/modelos/heroi.dart`
- `lib/game/combate.dart`: `TipoIntencao`, `Intencao`, `EstadoCombate`, `TipoEventoCombate`
- `lib/estado/partida_controller.dart`: `novaPartida`, `golpear`, `trocar`, `usarPocao` e `lancarFeitico`
- `lib/ui/telas/combate/tela_combate.dart` e `botoes_combate.dart` inteiros; `lib/ui/jogo/monstro_montado.dart`; `lib/ui/kit/`
- `lib/ui/telas/taverna/tela_taverna.dart`, linhas 40–50
- `test/ui/telas/combate_test.dart` e `test/ui/telas/taverna_test.dart`

## Entregas (ordem de commits)
1. `feat(ui): add starter creature choice screen (T8.06)`, com o teste de widget: escolher a 2ª carta inicia a partida com o elemento gelo.
2. `feat(ui): show enemy intent and team strip in combat (T8.07)`
3. `feat(ui): add type badges to moves and a switch sheet (T8.07)`, com o teste de widget:
   - golpe com vantagem mostra "Forte";
   - trocar pela folha muda a ativa;
   - a intenção aparece com o valor.

## Scope: files allowed to change
- `lib/ui/telas/inicio/**`, `lib/ui/telas/combate/**` (exceto `folha_vitoria.dart`), `lib/ui/telas/taverna/tela_taverna.dart` (só `_descerMasmorra`)
- `lib/app/rotas.dart` ou o arquivo de rotas atual (só a rota nova)
- `lib/ui/kit/**`, só se faltar um widget pequeno genérico
- `test/ui/**`
- o `Estado` de T8.06 e T8.07 em `docs/tasks/F8-domador.md` e o Result deste brief

## Out of scope
- `lib/game/**`, `lib/estado/**`, `lib/ia/**`, `assets/**`: o Hydrogen faz Domar e Evolução em paralelo, nesses arquivos e em `folha_vitoria.dart` e `monstro_montado.dart`. Não edite esses dois widgets; só use.
- O botão "Domar" vem depois dos dois briefs. Deixe a linha de ações pronta para receber um 5º botão.
- A top bar global (T8.10), `tema.dart` e `pubspec.yaml`.

## Acceptance
- `bash tool/check.sh` passa.
- `flutter test test/ui/` passa, com os testes novos acima.
- No Result, diga como conferir no web: `flutter build web` e abrir o combate do andar 1.

## Constraints
- Use só tokens de `tema.dart` e tempos de `tempos.dart`, e respeite `reduzirMovimento`.
- Textos em PT-BR, sentence case, sem emoji. Siga `docs/knowledge/` para acessibilidade: `Semantics` nos botões novos.
- Precisa funcionar em 360×640 sem overflow. Faça um teste de widget nesse tamanho.
- Sem dependência nova. Identificadores em português. Commits em inglês, sem linhas de atribuição.

## Result (Gemini fills this in)
