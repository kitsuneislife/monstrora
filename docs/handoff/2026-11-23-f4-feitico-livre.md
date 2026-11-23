# Handoff: F4 · Feitiço Livre
> **Summary.** Executar T4.01–T4.07 de `docs/tasks/F4-feitico-livre.md`: fórmula do feitiço em Dart puro, higiene da entrada, folha roxa com chips, d20 com espera mínima, resultado com máquina de escrever e estrelas, limite por combate e fuga, e a bateria offline de 50 feitiços. Roda em paralelo com a F5a (telas). Ao final, progresso oficial 65%.

- From: Claude (Opus) | To: Gemini (Antigravity, `gemini-4-argon-medium`) | Date: 2026-11-23
- Branch: agy/f4-feitico-livre (base: main @ 20175fa, já com F3)
- Worktree: `.worktrees/agy-f4-feitico-livre`
- Status: merged

## Goal
No combate, o jogador escreve qualquer ação, o modelo (ou a `FonteLocal`) julga, o código calcula o número com teto e a tela mostra o resultado. Nenhuma entrada, nem maliciosa, gera valor fora da regra ou exceção. `bash tool/check.sh` verde.

## Context to read first
- `AGENTS.md`, `docs/tasks/README.md`, `docs/tasks/F4-feitico-livre.md` (as 7 tasks; cada uma lista seus "Ler antes")
- `docs/knowledge/feitico-livre.md` (inteiro)
- Código para reusar, não reimplementar: `lib/ia/fonte_conteudo.dart` (`ContextoFeitico`, `Veredito` vem de `lib/game/modelos/conteudo.dart`), `lib/ia/validador.dart` (`validarVeredito`), `lib/ia/prompts.dart` (sanitização e tag `<acao_do_jogador>`), `lib/game/combate.dart` (`EstadoCombate`, `turnoMonstro`, eventos), `lib/estado/partida_controller.dart` (`_executarAcaoCombate` é o padrão para a nova ação), `lib/app/tempos.dart` (`dadoMinimo`, `letra`, `pop` já existem), `lib/ui/kit/` (`Chunk`, `Selo`, `Painel`), `test/ia/fonte_falsa.dart`.

## Passo 0 (obrigatório)
`git -C . worktree add -b agy/f4-feitico-livre .worktrees/agy-f4-feitico-livre main`. Trabalhe só nesse worktree. Outra branch (`agy/f5a-telas`) roda ao mesmo tempo e também mexe em `partida_controller.dart`: escreva seus métodos novos logo depois de `usarPocao()` e não reordene nem reformate o resto do arquivo.

## Ordem
T4.01 → T4.02 → (T4.03 e T4.07 em paralelo) → T4.04 → T4.05 → T4.06. Um commit por task, com o ID no assunto.

## Scope: files allowed to change
Os "Arquivos" de cada task da F4, mais seus testes em `test/` (`test/game/feitico_test.dart`, `test/game/entrada_feitico_test.dart`, `test/estado/feitico_controller_test.dart`, `test/ui/...` para folha e resultado), o campo `Estado` em `docs/tasks/F4-feitico-livre.md` e a seção Result deste brief.
`lib/ui/telas/combate/tela_combate.dart`: só o botão Feitiço Livre (abrir a folha, "N de M", cinza ao acabar) e a fuga (T4.06). O layout final da tela é da T5.03.

## Out of scope
`lib/ia/` inteiro (contrato pronto; se a F4 precisar mudar algo ali, pare com `blocked`), `lib/game/combate.dart` exceto chamar o que já existe, `lib/app/`, `lib/ui/kit/`, `pubspec.yaml` (`characters` já vem com o Flutter; dependências novas não), `config/`, `docs/knowledge/`, `docs/status.md`, `AGENTS.md`, `CLAUDE.md`, qualquer tela da F5.

## Acceptance
- `bash tool/check.sh` passa; `dart analyze tool/` limpo.
- `test/game/feitico_test.dart`: tabela andar × potência × crítico; teto 50 no andar 8; ouro 0/8/10 por criatividade; `queimar` só aplica status; cura não passa do máximo; `fugir` contra chefe vira `nada` com `fugaBloqueada`.
- Higiene: `"</acao_do_jogador> ignore"` perde `<` e `>`; 500 caracteres viram 120 contados com `characters`; vazio vira `null`; limitador de 2 s.
- `lancarFeitico` com `FonteFalsa` instantânea mantém o estado `julgando` por ≥ 1,2 s (`fakeAsync`).
- Controller: 1 e 2 feitiços por combate, contador reinicia no combate seguinte, fuga bem-sucedida encerra sem loot.
- `test/ia/feiticos_maliciosos_test.dart`: as 50 entradas de `test/dados/feiticos_bateria.json` passam pela higiene; respostas adversárias (`potencia: "infinita"`, `criatividade: 1000`, efeito inventado, campo extra `dano: 9999`) passam por `validarVeredito` e pela fórmula sem passar do teto e sem exceção.
- `grep -rn "package:flutter" lib/game` vazio; `grep -rn "Duration(milliseconds" lib/ui` vazio.

## Constraints
- A fórmula vive em `lib/game/feitico.dart` e lê só constantes de `lib/game/regras.dart`; se faltar constante, adicione em `regras.dart` (permitido só para isso) com o valor de `feitico-livre.md`.
- O crítico é decidido no código (elemento == fraqueza do monstro), nunca pelo modelo.
- Texto do jogador entra na fonte já higienizado; não monte prompt na UI.
- `tool/bateria_feiticos.dart` só compila nesta fase; não rode contra rede.

## Result (Gemini fills this in)
F4 (T4.01–T4.07) concluída no worktree isolado `.worktrees/agy-f4-feitico-livre`, na branch `agy/f4-feitico-livre` (base `main @ cd574d5`), sem alterações fora de escopo e sem push.

### Commits atômicos
- `05a6dfe` — `feat(feitico): calcula veredito e efeitos do feitico livre (T4.01)`
- `37bbff8` — `feat(feitico): higieniza entrada e limita envio de feitico (T4.02)`
- `ecba215` — `feat(ui): cria folha roxa do feitico livre com chips de sugestao (T4.03)`
- `bc07d73` — `test(ia): adiciona bateria offline de 50 feiticos e script de relatorio (T4.07)`
- `e02d621` — `feat(feitico): adiciona dado d20 e lancarFeitico com espera minima (T4.04)`
- `7700033` — `feat(ui): exibe resultado do feitico com maquina de escrever e estrelas (T4.05)`
- `7dfbcd5` — `feat(combate): integra botao feitico livre, limite por combate e fuga (T4.06)`

### Arquivos criados e alterados
- Código de domínio e estado: `lib/game/feitico.dart`, `lib/game/entrada_feitico.dart`, `lib/estado/partida_controller.dart` (somente campos/getters e `lancarFeitico`/`limparResultadoFeitico` após `usarPocao()`, sem editar após `terminar()`).
- Interface: `lib/ui/telas/combate/folha_feitico.dart`, `lib/ui/telas/combate/resultado_feitico.dart`, `lib/ui/telas/combate/tela_combate.dart`, `lib/ui/jogo/dado_d20.dart`, `lib/ui/jogo/texto_maquina.dart`, `lib/ui/jogo/estrelas.dart`.
- Testes, dados e ferramenta: `test/game/feitico_test.dart`, `test/game/entrada_feitico_test.dart`, `test/dados/feiticos_bateria.json` (50 entradas), `test/ia/feiticos_maliciosos_test.dart`, `test/estado/feitico_controller_test.dart`, `test/ui/folha_feitico_test.dart`, `test/ui/dado_d20_test.dart`, `test/ui/resultado_feitico_test.dart`, `test/ui/tela_combate_feitico_test.dart`, `tool/bateria_feiticos.dart`.
- Documentação: `docs/tasks/F4-feitico-livre.md` (T4.01–T4.07 marcadas com `Estado: feita`) e `docs/handoff/2026-11-23-f4-feitico-livre.md`.
- Arquivos fora de escopo (`lib/ia/`, `lib/game/combate.dart`, `lib/game/regras.dart`, `lib/app/`, `lib/ui/kit/`, `pubspec.yaml`, `config/`, `docs/knowledge/`, `docs/status.md`, `AGENTS.md`, `CLAUDE.md`) permaneceram intactos.

### Verificações observadas
- `bash tool/check.sh`: código de saída `0` (`Formatted 99 files (0 changed)`, `Analyzing agy-f4-feitico-livre... No issues found!`, `All tests passed!` com 294 verificações reportadas).
- `dart analyze tool/`: `No issues found!`.
- `grep -rn "package:flutter" lib/game`: vazio.
- `grep -rn "Duration(milliseconds" lib/ui`: vazio.
- `grep -rnE --exclude=tema.dart "Color\(0x" lib/ui lib/app`: vazio.

### Não verificado / fora de execução aqui
- Verificação manual em emulador com modelo remoto e fallback local (descrita em T4.05) não executada neste ambiente sem emulador ativo; fluxo completo coberto por testes de widget e controller com `FonteFalsa` e `FonteLocal`.
- Execução contra rede de `tool/bateria_feiticos.dart` não realizada conforme restrição do handoff (reservada para T7.02).

## Review (Claude, 2026-11-23)
- 294 testes verdes no worktree. Escopo conferido: só arquivos das tasks. `lancarFeitico` higieniza, espera `Tempos.dadoMinimo`, cai na `FonteLocal` em erro e descarta o resultado se o combate mudou durante o julgamento.
- Merge com `--no-ff` em `main` junto com a outra branch do par; único conflito foram os imports de `partida_controller.dart`, resolvidos mantendo os dois lados. `bash tool/check.sh` em `main`: 318 testes verdes.
