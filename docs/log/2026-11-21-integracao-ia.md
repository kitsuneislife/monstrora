# Log de integração — IA e modo offline (T3.10)

> **Summary.** Validação da integração entre `TelaCombate`, `MonstroMontado`, `PartidaController` e a camada de conteúdo (`FonteLocal` / `FonteRemota`). A partida completa de 8 andares em modo offline e a bateria automatizada de `FonteRemota` com `ClienteFalso` passaram sem exceções; o playtest remoto ao vivo com `config/ia.local.json` permanece **aguardando T0.03**.

## Partida completa offline (8 andares)

- `[measured]` Em `test/estado/partida_integracao_test.dart`, uma partida completa com `FonteLocal` carregada de `assets/fallback.json` e semente fixa `42` atravessou os 8 andares (combates, eventos resolvidos via `aplicarOpcao`, fogueira e chefe no andar 8) até a vitória final sem lançar exceções.
- `[measured]` Todos os monstros enfrentados vieram do banco `assets/fallback.json` (nenhum usou `monstroFixoConteudo`), o chefe gerado no andar 8 trouxe exatamente 3 `falasFases`, `partida.terminada` terminou como `true` e o ciclo de serialização `Partida.fromJson(partida.toJson()) == partida` manteve igualdade exata.
- `[measured]` No teste de widget de `TelaCombate`, o `MonstroMontado` foi renderizado com a aparência, o nome, a `falaEntrada` e o `Selo` de fraqueza do monstro gerado; o toque em `Atacar` acionou `ControladorMonstro.golpe()`, e o estado intermediário de carregamento exibiu `'A masmorra está se formando…'` enquanto a sala aguardava o conteúdo pré-gerado.

## Verificação automatizada de FonteRemota, ClienteFalso e LogIa

- `[measured]` Os 16 testes de `test/ia/fonte_remota_test.dart` passaram integralmente em menos de 1 s.
- `[measured]` Respostas válidas de `gerarAndar`, `julgarFeitico`, `batizarItem` e `gerarChefe` foram normalizadas pelo validador e registradas no `LogIa` com `OrigemIa.remota` e `fallback: false`.
- `[measured]` Falhas simuladas caíram automaticamente para `FonteLocal` sem propagar exceções, registrando os motivos distintos no `LogIa`: JSON quebrado (`json_invalido`), falha de rede `ErroLlm` (`erro_llm`), exceção inesperada (`erro_inesperado`) e atraso de 9 s acima do limite de 8 s verificado com `fakeAsync` (`timeout`).
- `[measured]` Os cálculos de `medianaMs` e `p95Ms` em `LogIa`, bem como a troca entre `FonteRemota` e `FonteLocal` via `forcarLocalProvider`, foram validados pelos mesmos testes.

## Conferência visual dos monstros

- `[measured]` A montagem modular dos 20 monstros de `assets/fallback.json` foi conferida visualmente na vitrine de debug sem partes soltas visíveis, registrada em [`docs/log/2026-11-21-vitrine-monstros.png`](2026-11-21-vitrine-monstros.png).

## Teste remoto ao vivo e modo avião no aparelho

- **Aguardando T0.03**: o arquivo `config/ia.local.json` ainda não existe neste repositório, portanto não foram executadas chamadas ao vivo contra um provedor de IA nem coletadas latências reais de rede.
- Assim que T0.03 disponibilizar a configuração local, registrar aqui o playtest humano de 3 salas com internet e 3 salas em modo avião no aparelho, anotando as latências reais (`medianaMs` e `p95Ms`) reportadas pelo `LogIa`.
