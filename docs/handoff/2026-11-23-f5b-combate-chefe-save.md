# Handoff: F5b · Combate final, chefe, fim e save
> **Summary.** Executar T5.03, T5.08, T5.09 e T5.11 de `docs/tasks/F5-partida-completa.md`: tela de combate final com o Feitiço Livre da F4, chefe com fases, tela Fim com recorde e save da meta e da partida. F4 e F5a já estão em `main`. Roda em paralelo com a F6a (revelação e Codex). Ao final, progresso oficial 82%.

- From: Claude (Opus) | To: Gemini (Antigravity, `gemini-4-argon-medium`) | Date: 2026-11-23
- Branch: agy/f5b-combate-chefe-save (base: main @ 903daba, com F4 e F5a)
- Worktree: `.worktrees/agy-f5b-combate-chefe-save`
- Status: open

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
