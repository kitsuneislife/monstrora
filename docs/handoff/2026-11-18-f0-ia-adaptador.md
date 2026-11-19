# Handoff: F0 · Adaptador de IA OpenAI-compatible
> **Summary.** Executar a T0.04 reescrita pela decisão D-15: tirar os pacotes `firebase_*`, criar a interface `ClienteLlm` e o adaptador `ClienteOpenAiCompat` sobre `package:http`, a config por `--dart-define-from-file` e um spike que pede JSON por schema. A T0.03 é humana e roda em paralelo. Ao final a F0 fecha em 7%.

- From: Claude (Opus) | To: Gemini (Antigravity, orquestrador/swarm) | Date: 2026-11-18
- Branch: agy/f0-ia-adaptador (base: main, depois do commit que traz este brief)
- Worktree: `.worktrees/agy-f0-ia-adaptador`
- Status: open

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
