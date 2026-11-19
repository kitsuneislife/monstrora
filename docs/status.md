# Status

> **Summary.** Masmorra Viva, entrega em 25/11/2026. F0 (menos a chamada real da T0.04, que espera a T0.03) e F1 mescladas em `main`. F2 rodando no swarm; F3 com brief pronto, começa quando a F2 for mesclada. IA por adaptador OpenAI-compatible, Firebase no T7.01 (D-15).

Atualizado: 19/11/2026.

## Estado

- Progresso: ~19% em peso (F0 sem T0.03, F1 inteira; T0.04 com código pronto, falta a chamada real).
- Código em `main`: projeto Flutter, deps fixadas, enums do Monster Builder, `ClienteLlm` + `ClienteOpenAiCompat` com testes, tema gerado dos tokens, kit de UI com goldens, 62 testes verdes.
- Briefs abertos: [f2-regras](handoff/2026-11-19-f2-regras.md) (`agy/f2-regras`), [f3-ia-conteudo](handoff/2026-11-19-f3-ia-conteudo.md) (`agy/f3-ia-conteudo`, espera a F2).
- Nota do gate F1: `enum Raridade` local em `item_card.dart` sai na T2.03.

## Próximo passo

1. Humano: T0.03 (provedor OpenAI-compatible, `config/ia.local.json`) e rodar o spike para fechar a T0.04.
2. Swarm: F2; Claude faz o gate e mescla.
3. Swarm: F3 depois do merge da F2.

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
