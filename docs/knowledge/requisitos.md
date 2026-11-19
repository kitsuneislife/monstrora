# Requisitos

> **Summary.** 17 requisitos funcionais (10 Must, 6 Should, 1 Could) e 7 não funcionais, mais 8 critérios de aceite medíveis. Corte em caso de atraso: primeiro Could, depois Should. O banco local nunca é cortado. Cada requisito aponta as tasks que o entregam ([tasks/README.md](../tasks/README.md)).

## Funcionais

| ID | Requisito | Prioridade | Tasks |
|---|---|---|---|
| RF-01 | Mapa de 8 andares com caminho garantido até o chefe | Must | T2.06, T5.02 |
| RF-02 | Combate por turnos com Atacar, Defender e Item | Must | T2.04, T2.12, T5.03 |
| RF-03 | Feitiço Livre com texto, validação e cálculo pelo código | Must | T4.01–T4.06 |
| RF-04 | Monstros e eventos gerados pela IA com pré-geração | Must | T3.01–T3.08 |
| RF-05 | Banco local substitui a IA em erro, timeout ou sem internet | Must | T3.04, T3.05, T3.07 |
| RF-06 | Loot com raridade sorteada e nome dado pela IA | Must | T2.07, T5.06 |
| RF-07 | Ouro mantido ao morrer; Taverna com 5 melhorias | Must | T2.10, T5.10 |
| RF-08 | Chefe com 3 fases e falas que citam a partida | Must | T2.05, T5.08 |
| RF-09 | Salvar a meta e a partida em andamento | Must | T5.11 |
| RF-10 | Kit de UI portado do Stud UI | Must | T1.01–T1.09 |
| RF-11 | Monstros montados por partes escolhidas pela IA | Should | T0.06, T3.09 |
| RF-12 | Animações de feedback | Should | T6.01 |
| RF-13 | Revelação de item por raridade e Codex de lendários | Should | T6.02, T6.03 |
| RF-14 | Efeitos sonoros e vibração | Should | T6.04 |
| RF-15 | Voz do chefe com flutter_tts | Should | T6.05 |
| RF-16 | Chips de sugestão no Feitiço Livre | Should | T4.03 |
| RF-17 | Recorde de profundidade e estatísticas na tela de fim | Could | T5.09 |

## Não funcionais

| ID | Requisito | Tasks |
|---|---|---|
| RNF-01 | Nenhuma resposta da IA chega à UI sem validação de schema e ajuste de faixa | T3.03 |
| RNF-02 | Tempo limite de 8 s por chamada, depois fallback local | T3.07 |
| RNF-03 | Regras em Dart puro, sem importar Flutter, com testes | T0.07, F2 |
| RNF-04 | Chave da API fora do app no build de entrega; App Check antes da entrega (em dev a chave vem de config local, D-15) | T0.03, T7.01 |
| RNF-05 | Nenhum dado pessoal enviado à IA; feitiço é a única entrada livre | T3.06 |
| RNF-06 | 60 fps em aparelho intermediário; APK release < 40 MB | T7.03 |
| RNF-07 | Nenhuma cor, raio ou fonte fora de tema.dart | T1.01, T0.07 |

## Critérios de aceite

| Métrica | Meta | Como medir | Task |
|---|---|---|---|
| Duração de uma partida | 4–7 min | Cronômetro em 5 partidas com colegas | T7.05 |
| Feitiço Livre, mediana | ≤ 3 s | Log de latência, Wi-Fi bom | T7.04 |
| Feitiço Livre, p95 | ≤ 6 s (> 8 s = fallback) | Mesmo log | T7.04 |
| Respostas da IA que travam o jogo | 0 | Bateria de 50 feitiços | T7.02 |
| Partida sem internet | 100% | Modo avião, partida inteira | T7.04 |
| Animações | 60 fps | DevTools, perfil de performance | T7.03 |
| Contraste do texto | ≥ 4,5:1 | Texto escuro no papel; branco com contorno | T6.06 |
| Colegas que jogam 2ª partida sem pedir | ≥ 3 de 5 | Observação no D7 | T7.05 |
