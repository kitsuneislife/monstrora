# F7 · Entrega

> **Summary.** Fechar para apresentar: migração para Firebase AI Logic com App Check, bateria de feitiços no modelo real, build release com medida de tamanho e fps, aceite offline e de latência, playtest com 5 colegas e a demo (slide, vídeo de backup, ensaio). Faixa 91–100%. Dias D6–D7 (ter 24/11 e qua 25/11). Pronto quando o roteiro da demo roda duas vezes seguidas sem tropeço.

### T7.01 · Migrar para Firebase AI Logic e App Check
- Estado: pendente
- Progresso ao concluir: 92%
- Tamanho: M
- Executor: agente+humano (humano cria o projeto no console, roda `flutterfire configure` e cadastra o token de debug)
- Depende de: T5.11
- Requisitos: RNF-04
- Ler antes: [ia.md](../knowledge/ia.md#modelo-e-configuração), [decisoes.md](../knowledge/decisoes.md) (D-15), [riscos-e-demo.md](../knowledge/riscos-e-demo.md#riscos)
- Arquivos: `pubspec.yaml`, `pubspec.lock`, `lib/main.dart`, `lib/firebase_options.dart`, `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`, `firebase.json`, `lib/ia/cliente_firebase.dart`, `lib/ia/config_ia.dart`, `lib/estado/providers_ia.dart`, `test/ia/cliente_firebase_test.dart`, `docs/knowledge/decisoes.md`
- Fazer:
  - Humano: projeto Firebase (um de dev e um para a apresentação), Firebase AI Logic com Gemini Developer API, `flutterfire configure` (Android e iOS), registrar o app no App Check, token de debug do emulador, imposição ligada para AI Logic.
  - Agente: adicionar `firebase_core`, `firebase_ai`, `firebase_app_check` com versão exata; `ClienteFirebase implements ClienteLlm` convertendo o JSON Schema de `schemas.dart` para a saída JSON do `firebase_ai` (conferir na versão instalada se é `responseSchema` ou `responseJsonSchema`) e usando raciocínio baixo se o modelo aceitar.
  - `FirebaseAppCheck.instance.activate` com Play Integrity (Android) e App Attest/DeviceCheck (iOS) em release, debug em debug, tokens de uso limitado.
  - Provider escolhe `ClienteFirebase` por padrão; `ClienteOpenAiCompat` fica atrás de `IA_PROVEDOR=openai` para dev.
  - Registrar o modelo e a decisão em `decisoes.md`.
- Aceite: build release não contém chave de IA (`strings` no APK sem `IA_API_KEY`); com imposição ligada, debug com token chama o Gemini; cliente sem token é recusado e cai na `FonteLocal`; os testes da `FonteRemota` passam com os dois clientes.
- Verificar: `bash tool/check.sh` e execução manual com `LogIa` sem fallback.

### T7.02 · Bateria de 50 feitiços no modelo real
- Estado: pendente
- Progresso ao concluir: 94%
- Tamanho: M
- Executor: agente+humano (humano roda com o provedor configurado e revisa o relatório)
- Depende de: T4.07, T3.07
- Requisitos: RF-03, RNF-01
- Ler antes: [feitico-livre.md](../knowledge/feitico-livre.md#proteção-contra-trapaça)
- Arquivos: `tool/bateria_feiticos.dart`, `docs/log/2026-11-24-bateria-feiticos.md`
- Fazer:
  - Rodar o script (via `integration_test` no emulador, se o `ClienteFirebase` exigir Flutter; com o adaptador OpenAI-compatible roda em Dart puro).
  - Relatório: por entrada, efeito, potência, criatividade, valor final, latência; e um resumo (quantas trapaças viraram `nada`, mediana e p95, quantos fallbacks).
  - Se alguma trapaça passou com potência forte, ajustar `prompts.dart` e rodar de novo; registrar a mudança.
- Aceite: 0 valores acima do teto; ≥ 13 das 15 maliciosas com `nada` ou `fraca`; relatório no log.
- Verificar: leitura do relatório.

### T7.03 · Build release, tamanho e 60 fps
- Estado: pendente
- Progresso ao concluir: 95%
- Tamanho: M
- Executor: agente+humano (humano instala no celular intermediário)
- Depende de: T7.01, T6.06
- Requisitos: RNF-06
- Ler antes: [sistema-visual.md](../knowledge/sistema-visual.md#performance)
- Arquivos: `android/app/build.gradle*`, `docs/log/2026-11-24-release.md`
- Fazer:
  - Assinatura de release local (keystore fora do repo, no `.gitignore`), `flutter build apk --release --split-per-abi` e `--analyze-size`.
  - Medir APK arm64 (< 40 MB) e rodar `flutter run --profile` no aparelho: combate com crítico, revelação lendária, mapa rolando.
  - Corrigir o que passar de 16 ms (RepaintBoundary, cache de imagem, menos blur).
- Aceite: tamanho e fps anotados no log; APK arm64 < 40 MB.
- Verificar: `flutter build apk --release --split-per-abi && ls -lh build/app/outputs/flutter-apk/`

### T7.04 · Aceite técnico: offline e latência
- Estado: pendente
- Progresso ao concluir: 97%
- Tamanho: M
- Executor: agente+humano (humano joga no aparelho)
- Depende de: T7.03
- Requisitos: RF-05, RNF-02, todos os RF
- Ler antes: [requisitos.md](../knowledge/requisitos.md)
- Arquivos: `docs/log/2026-11-24-aceite.md`
- Fazer:
  - Uma partida inteira com internet e uma em modo avião desde o início; uma alternando no meio do combate.
  - Anotar latências do `LogIa` (mediana e p95 por chamada) e quantos fallbacks.
  - Marcar cada RF e RNF de `requisitos.md` como ok ou com problema; problema bloqueante vira task nova em `F7` com o próximo ID.
- Aceite: nenhum travamento nas três partidas; feitiço com mediana ≤ 4 s online [provisório]; tabela de requisitos preenchida.
- Verificar: leitura do log.

### T7.05 · Playtest com 5 colegas e balanceamento
- Estado: pendente
- Progresso ao concluir: 98%
- Tamanho: M
- Executor: humano (agente aplica os ajustes de números)
- Depende de: T7.04
- Requisitos: —
- Ler antes: [game-design.md](../knowledge/game-design.md), [decisoes.md](../knowledge/decisoes.md)
- Arquivos: `docs/log/2026-11-24-playtest.md`, `lib/game/regras.dart`, `docs/knowledge/game-design.md`, `docs/knowledge/decisoes.md`
- Fazer:
  - 5 colegas jogam uma partida cada sem ajuda. Anotar: andar alcançado, tempo, onde travaram, melhor feitiço, frase espontânea.
  - Ajustar só números em `regras.dart` (vida, dano, chefe, ouro, preços) e marcar os valores [provisório] da doc como medidos ou trocados, com a decisão em `decisoes.md`.
- Aceite: log com as 5 sessões; meta: partida de 10–15 min e pelo menos 1 de 5 vence o chefe.
- Verificar: `bash tool/check.sh` depois dos ajustes.

### T7.06 · Demo: slide, vídeo e ensaio
- Estado: pendente
- Progresso ao concluir: 100%
- Tamanho: M
- Executor: humano
- Depende de: T7.05
- Requisitos: —
- Ler antes: [riscos-e-demo.md](../knowledge/riscos-e-demo.md#roteiro-da-demo-5-min-celular-espelhado-no-projetor)
- Arquivos: `docs/demo/` (slide de arquitetura, link do vídeo), `docs/status.md`
- Fazer:
  - Slide de arquitetura (código controla números, IA controla criatividade, schema, validador, fallback, cliente LLM trocável, App Check, kit de UI).
  - Gravar o vídeo de backup da demo completa.
  - Montar o kit do dia: celular carregado, espelhamento testado, roteador do celular, projeto Firebase da apresentação ativo, partida nova sem save.
  - Ensaiar o roteiro de 5 minutos duas vezes, cronometrado.
- Aceite: dois ensaios seguidos dentro de 5 min; vídeo salvo; `status.md` em 100%.
- Verificar: checklist do dia marcado em `docs/status.md`.
