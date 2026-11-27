# Status

> **Summary.** Masmorra Viva, entrega na sex 27/11/2026 (a confirmar). F0 a F6 mescladas em `main`. O playtest e o simulador mostraram um combate sem decisão; próximo é a F8, a virada para domador com equipe ([estudo](knowledge/estudo-domador.md), [plano](tasks/F8-domador.md)). IA por adaptador OpenAI-compatible, Firebase só se sobrar tempo.

Atualizado: 27/11/2026.

## Estado

- Progresso: 82% pela regra do README (F5 inteira); com T6.02 e T6.03, ~87%. T0.04 e T3.10 ao vivo esperam a T0.03.
- Código em `main`: projeto Flutter, deps fixadas, enums do Monster Builder, `ClienteLlm` + `ClienteOpenAiCompat`, tema gerado, kit de UI com goldens, motor do jogo em `lib/game`, controllers Riverpod, combate com `MonstroMontado`, camada de conteúdo (`FonteRemota` com timeout e fallback para `FonteLocal` sobre `assets/fallback.json`, validador, prompts, pré-geração), Feitiço Livre completo, todas as telas da partida (Início, Taverna, Mapa, Combate, Evento, Mochila, Baú, Fogueira, chefe, Fim, Codex), revelação por raridade, save em `shared_preferences`; 344 testes verdes.
- F8 em modo maestro (Claude faz o gate, Gemini escreve o código). T8.11, o juiz local do Comando livre, foi feita pelo hydrogen e mesclada em 24/11 ([brief](handoff/2026-11-24-f8d-juiz-local.md)). Também mescladas: [f8a](handoff/2026-11-24-f8a-regras-equipe.md) (neon, T8.01 a T8.05: equipe, tipos, intenção, simulador com 2 bots; esperto 15% contra burro 2% na 1ª partida) e [f8e](handoff/2026-11-24-f8e-mapa-vitoria.md) (hydrogen, T8.10 parcial: mapa e loot na folha de vitória). `main` com 406 testes verdes.
- Sem emulador Android/iOS instalado no host: aceites manuais no emulador precisam de um AVD ou do celular.

## Próximo passo

- Agora: correções do celular: a troca de tela no Android piscava branco (a transição pintava `colorScheme.surface`, o papel claro; agora pinta a noite, com teste); a música na web só começa no primeiro toque solto (`pointerup`), porque o `AudioContext` criado antes do gesto nascia suspenso e nada tocava no celular. `tool/check.sh` verde com 475 testes e conferido no build web emulando celular [measured]; no APK release a música e os efeitos estavam mudos porque o `path_provider_android` 2.3.x (JNI) lança `ClassNotFoundException` para `android.content.Context` e o `AudioCache` do audioplayers depende dele; fixado em 2.2.x por `dependency_overrides` no `pubspec.yaml` (remover quando houver correção upstream). No Xiaomi real o MediaPlayer da música e o SoundPool dos efeitos passaram a tocar [measured]. Antes: polimento final da UI: brilho dos botões e selos em gradiente suave (`lib/ui/kit/brilho.dart`) no lugar da faixa branca chapada; abas do hub como blocos Stud UI; halo da vitrine da aba Descer sem corte; fundo com estampa grande de estrelas e losangos deslizando na diagonal (parada com movimento reduzido e nos testes, via `test/flutter_test_config.dart`); contadores de iscas e poções maiores na barra do topo. Conferido no build web [measured]. Antes: ícones do Gemini no lugar dos SVGs desenhados à mão: os 31 de `NomeIcone` viraram WebP recortados de duas folhas ([origem](../assets/icones/README.md)); os SVGs ficaram como rascunho em `docs/icones/rascunhos/` e o `flutter_svg` saiu das dependências. `tool/check.sh` verde com 471 testes e Taverna e mapa conferidos no build web [measured]. Antes: animações de batalha ([como funcionam](knowledge/animacoes-combate.md)): investida do atacante, explosão pintada por elemento no impacto, barras de PV que caem junto do golpe, saída de derrota, domar e desmaio, e entrada das criaturas; tudo some com movimento reduzido. `tool/check.sh` verde com 471 testes e conferido no build web [measured]. Antes: sprites de frente e costas das 26 criaturas fixas (Gemini) no combate: inimigo de frente, criatura ativa de costas, e a vista de frente em todo o resto (equipe, troca, topo, Taverna, Bestiário); monstros da IA seguem com as partes Kenney ([origem](../assets/criaturas/README.md)); `tool/check.sh` verde com 468 testes e combate, Taverna e Bestiário conferidos no build web [measured]. Antes: nome novo **Monstrora** (escolhido pelo Kit em 25/11); tela inicial com fundo, logo e ícone gerados no Gemini ([origem](../assets/arte/README.md)). Música de fundo: 5 faixas do Gemini em loop (menu, exploração, fogueira, batalha, chefe) com transição cruzada entre telas e chave Música nas configurações ([origem](../assets/musica/README.md)); `tool/check.sh` verde com 465 testes e build web tocando [measured]; iOS/Safari sem teste [unverified]. O pacote Dart segue `masmorra_viva` e a IA ainda chama o mundo de Masmorra Viva. Antes disso, redesign da UI feito em `main` (T8.10, ver [estudo](knowledge/estudo-ui.md)): Início, hub em abas, árvore de melhorias (F8i), mapa e arena de combate. F8j (neon) mesclada: testes de acessibilidade da árvore e o travamento da suíte consertados; `tool/check.sh` verde com 457 testes [measured]. Falta T8.14 (playtest) e T8.15 (build e demo).
- Antes: F8f (Feitiço e IA congelados), F8g (traços, elites, balanço mais duro) e F8h (Bestiário e marcos de coleção) mescladas; `main` com 448 testes verdes e build web ok. Falta T8.10 (top bar de 1 linha), T8.14 (playtest web) e T8.15 (build e roteiro da demo sem o Feitiço). Ver o fim de [F8-domador.md](tasks/F8-domador.md).

0. F8 bloco A (regras de equipe, tipos, intenção, simulador com 2 bots), na ordem de [F8-domador.md](tasks/F8-domador.md). Antes: confirmar a data e as decisões abertas do estudo.
1. Humano: T0.03 (provedor OpenAI-compatible, `config/ia.local.json`) e rodar o spike para fechar a T0.04.
2. Swarm: F6b; Claude faz o gate e mescla.
3. Humano, em paralelo à F6b: com a T0.03 feita, rodar `dart run tool/bateria_feiticos.dart` (T7.02; o script já existe) e revisar o relatório; criar o projeto Firebase e rodar `flutterfire configure` para liberar a parte de agente do T7.01.
4. T7.03 em diante precisa de aparelho (sem AVD no host).

## Riscos abertos

- Provedor e modelo do adaptador ainda não escolhidos (T0.03/T0.04); chave de dev fica no binário até o T7.01.
- Atraso: calendário previa F5 hoje (23/11) e F4 ontem; F7 e apresentação em 24–25/11 deixam pouca folga. Corte do README vale (T5.09 recorde, depois T6.01–T6.05).
- Balanço da F8g bate as metas no simulador (esperto 22% na 1ª partida, burro 0%) [measured]; falta confirmar com gente jogando (T8.14).
- F8 refaz `combate.dart` e o controller com 3,5 dias de prazo; corte pelo fim do plano.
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
