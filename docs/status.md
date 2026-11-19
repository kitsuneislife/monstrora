# Status

> **Summary.** Masmorra Viva, entrega em 25/11/2026. F0 (menos a chamada real da T0.04, que espera a T0.03), F1 e F2 mescladas em `main`. Próximo: F3 no swarm. IA por adaptador OpenAI-compatible, Firebase no T7.01 (D-15).

Atualizado: 19/11/2026.

## Estado

- Progresso: ~37% em peso (F0 sem T0.03, F1 e F2 inteiras; T0.04 com código pronto, falta a chamada real).
- Código em `main`: projeto Flutter, deps fixadas, enums do Monster Builder, `ClienteLlm` + `ClienteOpenAiCompat`, tema gerado, kit de UI com goldens, motor do jogo em `lib/game`, controllers Riverpod, combate v0; 171 testes verdes.
- Brief aberto: [f3-ia-conteudo](handoff/2026-11-19-f3-ia-conteudo.md) (o agente cria `.worktrees/agy-f3-ia-conteudo` no passo 0). Sem worktrees nem branches de agente no momento.
- Sem emulador Android/iOS instalado no host: aceites manuais no emulador precisam de um AVD ou do celular.

## Próximo passo

1. Humano: T0.03 (provedor OpenAI-compatible, `config/ia.local.json`) e rodar o spike para fechar a T0.04.
2. Swarm: F3; Claude faz o gate e mescla.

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
