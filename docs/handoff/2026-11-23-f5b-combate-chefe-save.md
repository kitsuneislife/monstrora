# Handoff: F5b · Combate final, chefe, fim e save
> **Summary.** Executar T5.03, T5.08, T5.09 e T5.11 de `docs/tasks/F5-partida-completa.md`: tela de combate final com o Feitiço Livre da F4, chefe com fases, tela Fim com recorde e save da meta e da partida. F4 e F5a já estão em `main`. Roda em paralelo com a F6a (revelação e Codex). Ao final, progresso oficial 82%.

- From: Claude (Opus) | To: Gemini (Antigravity, `gemini-4-argon-medium`) | Date: 2026-11-23
- Branch: agy/f5b-combate-chefe-save (base: main @ 903daba, com F4 e F5a)
- Worktree: `.worktrees/agy-f5b-combate-chefe-save`
- Status: merged

## Goal
Uma partida vai do Início à vitória no chefe ou à morte, passa pela tela Fim, volta à Taverna, e fechar o app no meio não perde nada. `bash tool/check.sh` verde.

## Context to read first
- `AGENTS.md`, `docs/tasks/README.md`, `docs/tasks/F5-partida-completa.md` (T5.03, T5.08, T5.09, T5.11)
- `docs/knowledge/telas.md` (Combate, Chefe, Fim), `docs/knowledge/arquitetura.md` (seção Save)
- Código pronto: `lib/ui/telas/combate/` (folha, resultado, d20 e `lancarFeitico` da F4), `lib/app/rotas.dart` (`ArgumentosBau`, placeholder de `fim`, rota `debug`), `lib/ui/jogo/hud.dart`, `lib/ui/telas/mapa/tela_mapa.dart`, `temPartidaSalvaProvider` em `lib/ui/telas/inicio/tela_inicio.dart`, `lib/ui/jogo/monstro_montado.dart`, `lib/ui/jogo/texto_maquina.dart`, `lib/game/combate.dart` (eventos de troca de fase do chefe), `lib/game/modelos/partida.dart` e `meta.dart` (`toJson`/`fromJson`), `lib/estado/`.

## Passo 0 (obrigatório)
`git -C . worktree add -b agy/f5b-combate-chefe-save .worktrees/agy-f5b-combate-chefe-save main`. Trabalhe só nesse worktree. A branch `agy/f6a-revelacao-codex` roda ao mesmo tempo: ela mexe em `lib/ui/telas/bau/`, `lib/ui/telas/taverna/`, `lib/ui/telas/codex/` e só no caso `Rotas.codex` de `lib/app/rotas.dart`. Não toque nesses arquivos; em `rotas.dart`, mude só o caso `Rotas.fim` e o que o save precisar.

## Ordem
T5.03 → (T5.08 e T5.09 em paralelo) → T5.11. Um commit por task, com o ID no assunto.

## Scope: files allowed to change
Os "Arquivos" das 4 tasks; `lib/app/rotas.dart` e `lib/ui/telas/inicio/tela_inicio.dart` (só para ligar Fim e o botão **Continuar**); `lib/main.dart` (só para inicializar o `Save`); `lib/ui/telas/evento/tela_evento.dart` (só trocar o `_TextoMaquinaEvento` privado pelo `TextoMaquina` da F4); testes novos em `test/`; o campo `Estado` dessas 4 tasks; a seção Result deste brief.

## Out of scope
`lib/ia/`, `lib/game/` exceto `lib/game/resumo.dart`, `lib/ui/kit/`, `lib/ui/telas/bau/`, `lib/ui/telas/taverna/`, `lib/ui/telas/codex/`, `lib/app/tema.dart`, `lib/app/tempos.dart`, `pubspec.yaml` (`shared_preferences` já está fixado), `config/`, `docs/knowledge/`, `docs/status.md`, `AGENTS.md`, `CLAUDE.md`, animações da F6.

## Acceptance
- `bash tool/check.sh` passa.
- Widget com `FonteFalsa`: combate inteiro com os 4 botões; vitória (fala de derrota, ouro, loot → Baú ou Continuar → mapa) e derrota (→ Fim); botões desabilitados em `resolvendo`/`julgando`; Item cinza sem poção.
- Chefe com semente fixa: passa pelas 2 trocas de fase (60% e 25%) e cada fala aparece uma vez; `fugir` mostra a narração de fuga bloqueada; vitória leva a Fim em modo vitória.
- `test/game/resumo_test.dart`: melhor feitiço por criatividade com empate pelo mais recente; morrer no andar 3 mostra "Você caiu no andar 3"; recorde gravado.
- `test/dados/save_test.dart` com `SharedPreferences.setMockInitialValues`: ida e volta de JSON; versão desconhecida descarta a partida e mantém a meta; partida no andar 5 restaura igual.
- Nada da v0 nem da tela de debug de combate sobra fora da rota `debug`.

## Constraints
- Save só em `lib/dados/save.dart`, chaves `meta_v1` e `partida_v1`, campo `versao`. Partida salva ao sair de cada sala; ouro somado à meta quando é ganho; partida apagada no Fim.
- Conteúdo pré-gerado que não estava salvo é pedido de novo à fonte ao continuar.

## Result (Gemini fills this in)

### Arquivos alterados/criados
- `lib/ui/telas/combate/botoes_combate.dart`: botões Atacar, Defender, Item (com contagem e estado cinza sem poção) e Feitiço Livre pulsante.
- `lib/ui/telas/combate/folha_vitoria.dart`: folha modal de vitória com fala de derrota em máquina de escrever, selos de ouro/loot e ações Continuar ou Abrir baú.
- `lib/ui/telas/combate/fita_chefe.dart`: cabeçalho vermelho do chefe com fita "Chefe" e selo da fase atual.
- `lib/ui/telas/combate/tela_combate.dart`: combate final com `TextoMaquina`, `PilulaMoeda`, bloqueio em `resolvendo`/`julgando`, modo chefe (marcas 60%/25%, pausa/tremida/fala única por fase, fuga bloqueada) e saída para Baú ou Fim; diálogo v0 removido.
- `lib/ui/telas/evento/tela_evento.dart`: troca da máquina de escrever privada pelo `TextoMaquina` compartilhado.
- `lib/game/resumo.dart`: módulo em Dart puro com `FeiticoRegistrado`, seleção de melhor feitiço (empate pelo mais recente), `ResumoFim` e comparação de recordes.
- `lib/ui/telas/fim/tela_fim.dart`: tela de encerramento dourada ou vermelha, resumo em `Painel`, melhor feitiço com `Estrelas`, fita "Novo recorde", gravação de recorde e limpeza da partida salva.
- `lib/dados/save.dart`: persistência em `shared_preferences` (`meta_v1`, `partida_v1`, `versao: 1`), leitura defensiva da meta e providers de bootstrap.
- `lib/estado/meta_controller.dart`: carregamento inicial e persistência automática via `Save` a cada mutação de meta.
- `lib/estado/partida_controller.dart`: suporte a `resolvendo`/`ultimoOuroCombate`/`ultimoLootCombate`, rastreio de feitiços para o resumo, `PartidaSalvaController`, save ao sair de cada sala, limpeza no Fim e `continuarPartidaSalva` com re-agendamento de `Prefetch`.
- `lib/ui/telas/inicio/tela_inicio.dart`: `temPartidaSalvaProvider` ligado ao `partidaSalvaProvider` e ação **Continuar** restaurando o mapa salvo.
- `lib/app/rotas.dart`: ligação de `Rotas.fim` para `TelaFim` e remoção dos parâmetros opcionais não usados de `_TelaPlaceholder`.
- `lib/main.dart`: inicialização de `Save.abrir()`, `metaInicial` e `partidaSalvaInicial` no `ProviderScope`.
- `docs/tasks/F5-partida-completa.md`: `Estado` de T5.03, T5.08, T5.09 e T5.11 atualizado para `feita`.
- `test/ui/telas/combate_test.dart`: testes de widget do combate final com `FonteFalsa` (4 botões, Item sem poção, `resolvendo`/`julgando`, vitória com/sem loot, derrota).
- `test/ui/telas/chefe_test.dart`: teste de widget do chefe (fita, marcas 25%/60%, 2 trocas de fase únicas, fuga bloqueada, vitória → Fim).
- `test/game/resumo_test.dart`: testes unitários de `resumo.dart` (melhor feitiço, desempate, morte no andar 3, recorde).
- `test/ui/telas/fim_test.dart`: testes de widget de `TelaFim` (vitória/derrota, resumo, melhor feitiço, fita Novo recorde, gravação na meta, volta à Taverna).
- `test/dados/save_test.dart`: testes com `SharedPreferences.setMockInitialValues` (ida e volta JSON, versão desconhecida, restauração no andar 5 + re-prefetch do andar 6, limpeza no Fim e botão Continuar na `TelaInicio`).
- `docs/handoff/2026-11-23-f5b-combate-chefe-save.md`: preenchimento deste resultado e status `done`.

### Commits na branch `agy/f5b-combate-chefe-save`
- `f06c450` — `feat(combate): finaliza tela de combate com vitoria, loot e derrota (T5.03)`
- `80396b5` — `feat(chefe): adiciona modo chefe com fases, fita e marcas de vida (T5.08)`
- `04b0801` — `feat(fim): cria tela de fim de partida, resumo e recordes (T5.09)`
- `a501e67` — `feat(dados): persiste meta e partida em shared_preferences (T5.11)`

### Comandos executados e resultados
- `bash tool/check.sh` após T5.03 (`f06c450`): formato limpo, `flutter analyze` sem issues, 321/321 testes passando, guardas verdes.
- `bash tool/check.sh` após T5.08 (`80396b5`): formato limpo, `flutter analyze` sem issues, 322/322 testes passando, guardas verdes.
- `bash tool/check.sh` após T5.09 (`04b0801`): formato limpo, `flutter analyze` sem issues, 331/331 testes passando, guardas verdes.
- `bash tool/check.sh` após T5.11 (`a501e67`): `dart format --output=none --set-exit-if-changed lib test tool` (132 arquivos sem alteração), `flutter analyze` (0 issues), `flutter test` (335/335 testes passando — 318 originais + 17 novos), guardas de import de Flutter em `lib/game` e `Color(0x` fora de `lib/app/tema.dart` verdes.

### Desvios do brief
- Em `lib/app/rotas.dart`, além de substituir o caso `Rotas.fim` por `const TelaFim()`, foram removidos os parâmetros opcionais não usados `acaoTexto` e `aoAcionar` da classe privada `_TelaPlaceholder` (antes usados apenas por `Rotas.fim`) para manter `flutter analyze` sem warnings. `Rotas.codex` e `_TelaDebug` permaneceram intactos.

### Riscos e notas para o revisor
- Ao mesclar com `agy/f6a-revelacao-codex`, pode haver conflito simples em `_TelaPlaceholder` de `lib/app/rotas.dart` caso a F6a remova o placeholder ao ligar o `Codex`.
- `iniciarCombateFixo` e `monstroFixoConteudo` foram mantidos em `PartidaController` (usados apenas na rota `debug` e em 4 arquivos de teste existentes das fases F2/F3/F4); fora da rota `debug`, nenhum diálogo v0 ou tela de debug permanece.
- Os aceites manuais em emulador (T5.03 jogável e matar o app no andar 3 em T5.11) não foram executados por ausência de AVD/aparelho conectado no host; ficaram cobertos por testes de widget e simulação de reinício de `ProviderContainer` com `SharedPreferences.setMockInitialValues`.

## Review (Claude, 2026-11-23)
- 335 testes verdes no worktree; guardas de `lib/game`, durações e cores limpas. Lógica do `Save` conferida: versão desconhecida descarta só a partida, meta lida de forma tolerante e nunca apagada.
- Desvio aceito: parâmetros mortos de `_TelaPlaceholder` removidos. Aceites manuais em emulador seguem pendentes (sem AVD), cobertos por testes de widget.
- Merge com `--no-ff` em `main` (antes da F6a). `bash tool/check.sh` em `main` após as duas: 344 testes verdes.
