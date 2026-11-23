# Status

> **Summary.** Masmorra Viva, entrega em 25/11/2026. F0 (menos a chamada real da T0.04, que espera a T0.03), F1, F2 e F3 mescladas em `main`. Próximo: F4 e F5a em paralelo no swarm, depois F5b e F6. IA por adaptador OpenAI-compatible, Firebase no T7.01 (D-15).

Atualizado: 23/11/2026.

## Estado

- Progresso: ~55% em peso (F0 sem T0.03, F1, F2 e F3 inteiras; T0.04 e T3.10 ao vivo esperam a T0.03).
- Código em `main`: projeto Flutter, deps fixadas, enums do Monster Builder, `ClienteLlm` + `ClienteOpenAiCompat`, tema gerado, kit de UI com goldens, motor do jogo em `lib/game`, controllers Riverpod, combate com `MonstroMontado`, camada de conteúdo (`FonteRemota` com timeout e fallback para `FonteLocal` sobre `assets/fallback.json`, validador, prompts, pré-geração); 246 testes verdes.
- Briefs abertos, prontos para despachar agora e em paralelo: [f4-feitico-livre](handoff/2026-11-23-f4-feitico-livre.md) (argon) e [f5a-telas](handoff/2026-11-23-f5a-telas.md) (hydrogen). Na fila: [f5b-combate-chefe-save](handoff/2026-11-23-f5b-combate-chefe-save.md) depois de F4+F5a, [f6-suco](handoff/2026-11-23-f6-suco.md) depois da F5b. F4 e F5a mexem em blocos separados de `partida_controller.dart`: conflito possível no merge, resolvido no gate.
- Sem emulador Android/iOS instalado no host: aceites manuais no emulador precisam de um AVD ou do celular.

## Próximo passo

1. Humano: T0.03 (provedor OpenAI-compatible, `config/ia.local.json`) e rodar o spike para fechar a T0.04.
2. Swarm: F4 e F5a em paralelo; depois F5b; depois F6. Claude faz o gate e mescla cada uma.
3. F7 é quase toda humana (Firebase, aparelho, playtest, demo); só T7.01 e T7.02 têm parte de agente.

## Riscos abertos

- Provedor e modelo do adaptador ainda não escolhidos (T0.03/T0.04); chave de dev fica no binário até o T7.01.
- Atraso: calendário previa F5 hoje (23/11) e F4 ontem; F7 e apresentação em 24–25/11 deixam pouca folga. Corte do README vale (T5.09 recorde, depois T6.01–T6.05).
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
