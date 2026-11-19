# Handoff: F3 · IA e conteúdo
> **Summary.** Executar as tasks T3.01–T3.10 de `docs/tasks/F3-ia-conteudo.md`: `FonteConteudo`, schemas JSON, validador, banco local, `FonteLocal`, prompts, `FonteRemota` sobre o `ClienteLlm`, pré-geração, monstro montado por partes e a integração online/offline. Depende da F2 mesclada em `main`. Ao final, o progresso oficial chega a 55%.

- From: Claude (Opus) | To: Gemini (Antigravity, orquestrador/swarm) | Date: 2026-11-19
- Branch: agy/f3-ia-conteudo (criada de main @ 23921cc; atualizar com `main` no passo 0)
- Worktree: `.worktrees/agy-f3-ia-conteudo`
- Status: open

## Goal
Uma partida roda com conteúdo gerado pelo modelo remoto e também sem rede, sem a UI perceber a diferença: toda resposta passa pelo validador, todo erro ou atraso acima de 8 s cai na `FonteLocal`. `bash tool/check.sh` verde.

## Context to read first
- `AGENTS.md`
- `docs/tasks/README.md`
- `docs/tasks/F3-ia-conteudo.md` (as 10 tasks; cada uma lista seus "Ler antes")
- `docs/knowledge/ia.md` (inteiro) e `docs/knowledge/decisoes.md` (D-15)
- Código pronto para reusar: `lib/ia/cliente_llm.dart`, `lib/ia/cliente_openai_compat.dart`, `lib/ia/config_ia.dart`, `lib/game/modelos/`

## Passo 0 (obrigatório)
No worktree: `git merge --ff-only main` (ou `git merge main` se não der fast-forward) e confirme que `lib/game/modelos/item.dart` e `lib/estado/partida_controller.dart` existem. Se não existirem, a F2 ainda não foi mesclada: pare, escreva isso no Result e marque Status `blocked`. Não reimplemente nada da F2.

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
