# Handoff: F3 · IA e conteúdo
> **Summary.** Executar as tasks T3.01–T3.10 de `docs/tasks/F3-ia-conteudo.md`: `FonteConteudo`, schemas JSON, validador, banco local, `FonteLocal`, prompts, `FonteRemota` sobre o `ClienteLlm`, pré-geração, monstro montado por partes e a integração online/offline. Depende da F2 mesclada em `main`. Ao final, o progresso oficial chega a 55%.

- From: Claude (Opus) | To: Gemini (Antigravity, orquestrador/swarm) | Date: 2026-11-19
- Branch: agy/f3-ia-conteudo (base: main @ 9e9638d, já com a F2)
- Worktree: `.worktrees/agy-f3-ia-conteudo`
- Status: merged

## Goal
Uma partida roda com conteúdo gerado pelo modelo remoto e também sem rede, sem a UI perceber a diferença: toda resposta passa pelo validador, todo erro ou atraso acima de 8 s cai na `FonteLocal`. `bash tool/check.sh` verde.

## Context to read first
- `AGENTS.md`
- `docs/tasks/README.md`
- `docs/tasks/F3-ia-conteudo.md` (as 10 tasks; cada uma lista seus "Ler antes")
- `docs/knowledge/ia.md` (inteiro) e `docs/knowledge/decisoes.md` (D-15)
- Código pronto para reusar: `lib/ia/cliente_llm.dart`, `lib/ia/cliente_openai_compat.dart`, `lib/ia/config_ia.dart`, `lib/game/modelos/`

## Passo 0 (obrigatório)
A F2 já está em `main`. Crie o worktree a partir do checkout principal: `git -C . worktree add -b agy/f3-ia-conteudo .worktrees/agy-f3-ia-conteudo main`. Confirme que `lib/game/modelos/item.dart` e `lib/estado/partida_controller.dart` existem. Não reimplemente nada da F2.

## Ordem e paralelismo
1. **T3.01** sozinha (interface e contextos).
2. Em paralelo: **T3.02**, **T3.03**, **T3.06**, **T3.09**.
3. **T3.04** depois de T3.03; **T3.05** depois de T3.04.
4. **T3.07** depois de T3.02, T3.05, T3.06.
5. **T3.08** depois de T3.07.
6. **T3.10** por último.

Um commit por task, com o ID no assunto.

## Scope: files allowed to change
Os arquivos de "Arquivos" de cada task da F3, mais: `pubspec.yaml` (só declarar `assets/fallback.json` e `assets/sugestoes.json` no bloco `assets:`, trocando o comentário que já marca o lugar), `lib/main.dart` (só se T3.10 precisar ligar o provider de fonte; manter o botão do spike), o campo `Estado` de cada task em `docs/tasks/F3-ia-conteudo.md`, `docs/log/2026-11-21-integracao-ia.md` e a seção Result deste brief.

## Out of scope
`lib/ia/cliente_llm.dart` e `lib/ia/cliente_openai_compat.dart` (contrato fixo; se precisar mudar, pare com `blocked`), `lib/game/` exceto o que uma task da F3 listar, `lib/app/`, `lib/ui/kit/`, `config/` (nunca leia nem commite `config/ia.local.json`), dependências novas, `docs/knowledge/`, `docs/status.md`, `AGENTS.md`, `CLAUDE.md`.

## Acceptance
- `bash tool/check.sh` passa.
- Testes da `FonteRemota` com um `ClienteFalso` (sem rede): resposta válida passa pelo validador; JSON inválido, `ErroLlm` e atraso de 9 s (com `fakeAsync`) caem na `FonteLocal`; cada caso gera uma linha no `LogIa`.
- `grep -rn "package:http" lib/ia | grep -v cliente_openai_compat.dart` vazio (só o adaptador fala HTTP).
- Validador: respostas adversárias (enum fora da lista, número absurdo, campo extra, texto acima do limite) viram valores dentro da regra, sem exceção.
- `assets/fallback.json` cobre os 8 andares e o chefe, e a `FonteLocal` funciona com semente fixa.
- T3.10 com a config da T0.03: `flutter run --dart-define-from-file=config/ia.local.json` joga 2 andares com conteúdo gerado; depois sem `--dart-define` (só local) também. Se `config/ia.local.json` não existir, faça só a parte offline e escreva "aguardando T0.03" no Result.

## Constraints
- Schemas são JSON Schema puro (`Map<String, Object?>`) com `required` e `additionalProperties: false` em todo objeto.
- O timeout de 8 s fica na `FonteRemota` (`timeoutIa` de `config_ia.dart`), não no cliente.
- O texto do jogador entra no prompt só dentro da tag delimitada descrita em `ia.md`; nada do jogador vai para a mensagem de sistema.
- Nunca logar a chave nem o prompt inteiro com a chave; `LogIa` guarda chamada, latência, origem (remota/local) e motivo do fallback.

## Result (Gemini fills this in)

### Resumo por task e arquivo
- **T3.01 (`9a876a1`)**: criados `lib/ia/fonte_conteudo.dart` (`FonteConteudo`, `IconeItem`, `ConteudoSala`, `Andar`, `ContextoAndar`, `ContextoFeitico`, `ResumoPartida`, Dart puro sem `http` nem `flutter`) e `test/ia/fonte_falsa.dart` (`FonteFalsa` determinística com atraso configurável e rastreio de chamadas).
- **T3.02 (`e76e0f9`)**: criados `lib/ia/schemas.dart` (6 JSON Schemas estritos com `required` e `additionalProperties: false` em todos os objetos e `enum` gerado via `.values.map((e) => e.name)`) e `test/ia/schemas_test.dart`.
- **T3.06 (`c1be033`)**: criados `lib/ia/prompts.dart` (`promptSistema`, `promptAndar`, `promptFeitico` com texto do jogador delimitado em `<acao_do_jogador>...</acao_do_jogador>` sem vazar fraqueza, `promptItem` e `promptChefe`) e `test/ia/prompts_test.dart`.
- **T3.03 (`0fff9fb`)**: criados `lib/ia/validador.dart` (`ResultadoValidacao<T>`, extração de JSON em bloco markdown, saneamento de caracteres de controle, enums neutros, clamp de inteiros, corte com `"…"`, fraqueza ≠ elemento, efeito de item restrito a épico+) e `test/ia/validador_test.dart`.
- **T3.09 (`ffbca16`, `63e3a07`)**: criados `lib/ui/jogo/encaixes_monstro.dart` (âncoras por `CorpoMonstro` A–F e presets do Plano B), `lib/ui/jogo/monstro_montado.dart` (`ControladorMonstro`, `MonstroMontado` com respiração, piscada, `golpe()` e respeito a movimento reduzido, mais `VitrineMonstros`), `test/ui/monstro_montado_test.dart` e conferência visual dos 20 monstros em `docs/log/2026-11-21-vitrine-monstros.png`.
- **T3.04 (`fd3798f`)**: criados `assets/fallback.json` (20 monstros, 15 eventos, 30 itens, 9×25 narrações de feitiço, 3 chefes), `assets/sugestoes.json` (20 sugestões), `test/ia/fallback_test.dart` (exigindo zero ajustes no validador) e declarados os dois assets em `pubspec.yaml`.
- **T3.05 (`d54e9ca`)**: criados `lib/ia/fonte_local.dart` (`FonteLocal` em Dart puro usando `Rng`, sem repetir monstros/eventos até esgotar o pool, sempre retornando `nada`/`fraca`/1 em `julgarFeitico` e preservando `item.efeitoEspecial`) e `test/ia/fonte_local_test.dart`.
- **T3.07 (`5d72c31`)**: criados `lib/ia/log_ia.dart` (`LogIa`, mediana e p95 sem chaves nem prompts), `lib/ia/fonte_remota.dart` (`FonteRemota` com timeout de 8 s, validação e fallback para `FonteLocal`), `lib/estado/providers_ia.dart` (providers Riverpod e toggle `forcarLocalProvider`) e `test/ia/fonte_remota_test.dart` (com `ClienteFalso` e `fakeAsync` de 9 s).
- **T3.08 (`75c0962`)**: criados `lib/ia/prefetch.dart` (`Prefetch` com limite de 3 s no andar 1, pré-geração do andar `a+1` e do chefe no andar 6), `test/ia/prefetch_test.dart` e atualizado `lib/estado/partida_controller.dart` (`prepararAndarInicial` e `entrarSalaComConteudo`, preservando os métodos síncronos da F2).
- **T3.10 (`0f2daac`)**: atualizados `lib/ui/telas/combate/tela_combate.dart` (`MonstroMontado`, `ControladorMonstro.golpe()` e estado de carregamento) e `lib/main.dart` (carregamento de `assets/fallback.json` no `ProviderScope` e botão de combate usando `PartidaController` + `fonteConteudoProvider`), e criados `test/estado/partida_integracao_test.dart` (corrida completa de 8 andares offline com `FonteLocal` e teste de widget da `TelaCombate`) e `docs/log/2026-11-21-integracao-ia.md`.
- **Tasks**: `Estado:` atualizado para `feita` em T3.01–T3.10 dentro de `docs/tasks/F3-ia-conteudo.md`.

### Comandos rodados e saídas reais
- `bash tool/check.sh` -> saída 0 (`Formatted 83 files (0 changed) in 0.60 seconds.`, `Analyzing agy-f3-ia-conteudo... No issues found! (ran in 2.1s)`, `00:29 +246: All tests passed!`).
- `grep -rn "package:http" lib/ia | grep -v cliente_openai_compat.dart || echo "HTTP_CLEAN"` -> `HTTP_CLEAN`.
- `grep -rn "Duration(milliseconds" lib/ui || echo "TEMPOS_CLEAN"` -> `TEMPOS_CLEAN`.
- `grep -rnE --exclude=tema.dart "Color\(0x" lib/ui lib/app || echo "COR_CLEAN"` -> `COR_CLEAN`.
- `git diff --name-only main..HEAD` -> 30 arquivos alterados/criados dentro do escopo da F3 (+ este brief); nenhum arquivo de `Out of scope` nem `config/ia.local.json` foi tocado.
- `git -C . status --short` -> vazio (`main` intocado).

### Desvios e notas para revisão
- **Execução remota ao vivo (T3.10)**: **aguardando T0.03** — `config/ia.local.json` não existe no repositório, portanto a verificação com `--dart-define-from-file=config/ia.local.json` ficou pendente e documentada em `docs/log/2026-11-21-integracao-ia.md`. Toda a malha de `FonteRemota`, timeout de 8 s (`fakeAsync` de 9 s), fallback e `LogIa` foi validada de forma determinística com `ClienteFalso` em `test/ia/fonte_remota_test.dart`.
- **Conferência visual da T3.09**: incluído `docs/log/2026-11-21-vitrine-monstros.png` (commit `63e3a07`), exigido pelo critério de aceite da T3.09, validado visualmente com os 20 monstros de `assets/fallback.json` montados sem partes soltas.

## Review (Claude, 2026-11-23)
- `bash tool/check.sh` rodado no worktree e de novo em `main` depois do merge: 246 testes verdes, analyze limpo.
- Escopo conferido com `git diff --name-only`: só arquivos das tasks, `pubspec.yaml` (2 assets) e `lib/main.dart`.
- Guardas: nenhum `package:http` fora do adaptador; `lib/game` sem Flutter. `FonteRemota` com timeout, validação e fallback em todos os ramos; texto do jogador só dentro de `<acao_do_jogador>`, com `<` e `>` removidos.
- Pendente: partida ao vivo com provedor real (aguarda T0.03).
- Mesclado em `main` com `--no-ff` (20175fa).
