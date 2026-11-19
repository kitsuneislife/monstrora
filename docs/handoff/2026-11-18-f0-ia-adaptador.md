# Handoff: F0 · Adaptador de IA OpenAI-compatible
> **Summary.** Executar a T0.04 reescrita pela decisão D-15: tirar os pacotes `firebase_*`, criar a interface `ClienteLlm` e o adaptador `ClienteOpenAiCompat` sobre `package:http`, a config por `--dart-define-from-file` e um spike que pede JSON por schema. A T0.03 é humana e roda em paralelo. Ao final a F0 fecha em 7%.

- From: Claude (Opus) | To: Gemini (Antigravity, orquestrador/swarm) | Date: 2026-11-18
- Branch: agy/f0-ia-adaptador (base: main, depois do commit que traz este brief)
- Worktree: `.worktrees/agy-f0-ia-adaptador`
- Status: merged em `main` (5fe4f5b). Falta só a chamada real, depois da T0.03.

## Goal
O app fala com qualquer endpoint OpenAI-compatible por trás de `ClienteLlm`, com testes sem rede cobrindo o corpo da requisição e os erros. `bash tool/check.sh` verde e nenhuma menção a `firebase` em `lib/` ou `pubspec.yaml`.

## Context to read first
- `AGENTS.md`
- `docs/tasks/F0-fundacao.md`, seções T0.03 e T0.04 (a T0.04 é a sua; a T0.03 é humana)
- `docs/knowledge/ia.md`, seção "Modelo e configuração"
- `docs/knowledge/decisoes.md`, D-15 e "Pendentes para o D1"

## Ordem
1. Pubspec: remover `firebase_core`, `firebase_ai`, `firebase_app_check`; `flutter pub add http` e fixar a versão exata; commitar `pubspec.lock`.
2. `.gitignore` (linha `config/ia.local.json`) e `config/ia.example.json`.
3. `lib/ia/config_ia.dart`, `lib/ia/cliente_llm.dart`, `lib/ia/cliente_openai_compat.dart` e `test/ia/cliente_openai_compat_test.dart`.
4. Spike `lib/ia/spike_ia.dart` com botão só em `kDebugMode` em `lib/main.dart`.
5. A execução real do spike depende da T0.03 (humano). Se `config/ia.local.json` não existir, pare depois do passo 4 com Status `done` e deixe em Result: "aguardando T0.03 para a chamada real". Não invente chave nem endpoint.

## Scope: files allowed to change
`pubspec.yaml`, `pubspec.lock`, `.gitignore`, `config/ia.example.json`, `lib/ia/config_ia.dart`, `lib/ia/cliente_llm.dart`, `lib/ia/cliente_openai_compat.dart`, `lib/ia/spike_ia.dart`, `lib/main.dart`, `test/ia/cliente_openai_compat_test.dart`, o campo `Estado` da T0.04 em `docs/tasks/F0-fundacao.md`, e a seção Result deste brief.

## Out of scope
`docs/knowledge/` (inclusive `decisoes.md`: escreva as pendências resolvidas no Result, Claude registra), `docs/status.md`, `AGENTS.md`, `CLAUDE.md`, qualquer arquivo de F1 (`lib/app/`, `lib/ui/`, `tool/gerar_tema.mjs`), `lib/game/`.

## Acceptance
- `bash tool/check.sh` passa.
- `grep -rni firebase lib pubspec.yaml` vazio.
- `git check-ignore config/ia.local.json` imprime o caminho.
- Testes com `MockClient` de `package:http/testing.dart`, sem rede: corpo com `model`, `messages` (system + user), `temperature` e `response_format` certo nas duas variantes (`json_schema` estrito e `json_object`); 200 devolve `choices[0].message.content`; 401, 500 e corpo sem `choices` lançam `ErroLlm`; sem chave não há header `Authorization`; a mensagem de `ErroLlm` nunca contém a chave.
- Com a config da T0.03: `flutter run --dart-define-from-file=config/ia.local.json`, botão do spike devolve JSON parseável com `elemento` no enum; latência anotada no Result.

## Constraints
- Única dependência nova: `http`. Nada de `dio`, `openai_dart` ou SDK de provedor.
- Nunca commitar chave, endpoint privado ou `config/ia.local.json`. `ia.example.json` usa valores fictícios (`"IA_API_KEY": ""`).
- `ClienteOpenAiCompat` recebe `http.Client` no construtor (injetável) e não aplica timeout (o timeout de 8 s fica na `FonteRemota`, F3).
- `baseUrl` aceita com ou sem `/` final.
- Identificadores em português como no resto do repo; Conventional Commits, um commit por passo.

## Result (Gemini fills this in)

Aguardando T0.03 para a chamada real (`config/ia.local.json` não existe ainda no worktree; nenhuma chave ou endpoint inventado).

### O que mudou (branch `agy/f0-ia-adaptador`)
- `pubspec.yaml` / `pubspec.lock`: removidos `firebase_core`, `firebase_ai` e `firebase_app_check`; adicionado `http: 1.6.0` com versão exata (`2cfae8c`).
- `.gitignore`: adicionada a regra `config/ia.local.json` (`50569eb`).
- `config/ia.example.json`: criado modelo sem segredos com `IA_BASE_URL`, `IA_API_KEY` vazio, `IA_MODELO` e `IA_JSON_SCHEMA` (`50569eb`).
- `lib/ia/config_ia.dart`: constantes (`timeoutIa = 8s`, `tempConteudo = 0.9`, `tempFeitico = 0.6`, `montagemLivre = true`) e `ConfigIa.atual` lendo as 4 variáveis via `fromEnvironment`, com `temConfig` e `toString()` sem expor `apiKey` (`0b5a6e9`).
- `lib/ia/cliente_llm.dart`: contrato `ClienteLlm.gerarJson(...)` e exceção `ErroLlm` (`0b5a6e9`).
- `lib/ia/cliente_openai_compat.dart`: adaptador `ClienteOpenAiCompat` com `http.Client` injetável, sem timeout próprio, normalização de `baseUrl` com/sem `/` final, suporte a `json_schema` estrito e fallback `json_object`, header `Authorization` condicional e sanitização da chave em qualquer `ErroLlm` (`0b5a6e9`).
- `test/ia/cliente_openai_compat_test.dart`: 8 testes com `MockClient` (`package:http/testing.dart`) cobrindo `json_schema`, `json_object`, normalização de barra, ausência de `Authorization` sem chave, HTTP 401/500 sem vazamento de chave, corpo 200 sem `choices` válido, `ClientException` e `ConfigIa.temConfig` (`0b5a6e9`).
- `lib/ia/spike_ia.dart`: chamada de spike `executarSpikeIa` com `schemaMonstroSpike`, validação de `elemento` no enum e medição de latência (`558fd60`).
- `lib/main.dart`: botão de debug `Testar IA` guardado por `if (kDebugMode)` exibindo latência, status do enum e JSON formatado (`558fd60`).
- `docs/tasks/F0-fundacao.md`: `Estado:` da T0.04 alterado para `em andamento` até a execução real após a T0.03 (`558fd60`).

### Comandos rodados e saídas reais
- `bash tool/check.sh` -> exit 0 (`Formatted 10 files (0 changed)`, `Analyzing agy-f0-ia-adaptador... No issues found!`, `00:02 +13: All tests passed!`).
- `grep -rni firebase lib pubspec.yaml` -> vazio (exit 1).
- `grep -nE '^\s+[a-z_]+: \^' pubspec.yaml` -> vazio (exit 1).
- `git check-ignore -v config/ia.local.json` -> `.gitignore:54:config/ia.local.json	config/ia.local.json`.
- `git diff --name-only 970c529..HEAD` -> apenas os 11 arquivos previstos em Scope (+ este brief após o último commit).

### Desvios e pendências para revisão
- **Status da T0.04**: marcada como `em andamento` em `docs/tasks/F0-fundacao.md` porque o aceite de chamada real com `flutter run --dart-define-from-file=config/ia.local.json` depende da T0.03.
- **`reasoning_effort`**: não enviado no corpo por padrão (como documentado em `ia.md`, omitir quando o provedor não aceitar) até validar o provedor escolhido na T0.03.
- **`decisoes.md`**: não editado conforme Out of scope; os 3 itens de "Pendentes para o D1" seguem abertos aguardando a execução real da T0.03/T0.04.
