# Status

> **Summary.** Masmorra Viva, entrega em 25/11/2026. F0 quase pronta (falta o adaptador de IA, T0.03/T0.04); F1 começa em paralelo. IA começa com adaptador OpenAI-compatible e migra para Firebase no T7.01 (D-15). Progresso oficial é o campo "Progresso ao concluir" da última task feita em sequência ([tasks/README.md](tasks/README.md)).

Atualizado: 18/11/2026.

## Estado

- Progresso: ~6% em peso (T0.01, T0.02, T0.05, T0.06, T0.07 feitas e mescladas em `main`; T0.03 e T0.04 pendentes).
- Docs: PRD v1.1 em `prd/`, conhecimento em `knowledge/`, 69 tasks em 8 fases em `tasks/`.
- Código: projeto Flutter, deps fixadas, fontes, enums do Monster Builder e `tool/check.sh` verde.
- Briefs abertos: [f0-ia-adaptador](handoff/2026-11-18-f0-ia-adaptador.md) (`agy/f0-ia-adaptador`), [f1-kit-visual](handoff/2026-11-18-f1-kit-visual.md) (`agy/f1-kit-visual`), cada um no seu worktree em `.worktrees/`.

## Próximo passo

1. Humano: T0.03 (escolher provedor OpenAI-compatible, `config/ia.local.json`).
2. Swarm: T0.04 (ClienteLlm + spike) e F1 inteira em paralelo, em worktrees separados.
3. Claude revisa e mescla cada branch em `main`.

## Riscos abertos

- Provedor e modelo do adaptador ainda não escolhidos (T0.03/T0.04); chave de dev fica no binário até o T7.01.
- Números de balanceamento são provisórios até o playtest (T7.05).
- Alinhamento das partes do monstro (plano B: `montagemLivre = false`).
- Wi-Fi da apresentação (fallback local + vídeo de backup).

## Calendário

| Dia | Data | Fases |
|---|---|---|
| D1 | qui 19/11 | F0, início F1 |
| D2 | sex 20/11 | F1, F2 |
| D3 | sáb 21/11 | F3 |
| D4 | dom 22/11 | F4 |
| D5 | seg 23/11 | F5 |
| D6 | ter 24/11 | F6, F7 |
| D7 | qua 25/11 | Apresentação |
