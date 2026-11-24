# Log de acessibilidade e reduzir movimento (T6.06)

> **Summary.** Centralização de `reduzirMovimento(context)` em todos os componentes animados de `lib/ui/`, revisão de `Semantics`, alvos de toque ≥ 48 dp e escala de fonte `TextScaler.linear(1.3)` em largura compacta (`360×780`). A bateria automatizada (`test/ui/acessibilidade_test.dart` e testes de UI relacionados) passou integralmente (51 testes verdes); a conferência manual no TalkBack e a medição em `--profile` (< 16 ms/quadro) permanecem **aguardando aparelho** (sem emulador Android/iOS neste host).

## Checklist de acessibilidade (`sistema-visual.md`)

- **Alvos de toque ≥ 48 dp (`Espaco.toqueMin = 48.0`)**: `[measured]` Em `test/ui/acessibilidade_test.dart`, todos os botões `Chunk` interativos em `TelaCombate` (chefe), `TelaTaverna` e `TelaFim` mediram altura e largura ≥ 48 dp mesmo sob `TextScaler.linear(1.3)` em `360×780`; todos os estados de `NoSala` (60 dp normal / 72 dp chefe, mínimo 48×48 dp) e os toggles de `FolhaConfig` (`minHeight: Espaco.toqueMin`) cumprem o mínimo.
- **Texto ≥ 12 sp e narração 15–16 sp**: `[measured]` Revisão dos componentes de tela e kit confirma corpo de narração em 15–16 sp (`Figtree 700`) e nenhum rótulo de interface abaixo de 12 sp.
- **Escala de fonte até 1,3× sem overflow**: `[measured]` Em `test/ui/acessibilidade_test.dart`, `TelaCombate` (chefe no andar 8 com `FitaChefe`, selos e 4 botões), `TelaTaverna` (melhorias compráveis, bloqueadas e no nível máximo) e `TelaFim` (vitória, fita `Novo recorde`, melhor feitiço e `Estrelas`) renderizaram em `Size(360, 780)` com `TextScaler.linear(1.3)` com 0 exceções e 0 `RenderFlex overflow`. Ajustes preventivos com `Flexible` e `ellipsis` foram aplicados em linhas estreitas de `TelaCombate` e `FolhaFeitico`.
- **Cor nunca é a única pista**: `[measured]` Raridades exibem nome escrito (`Comum`, `Incomum`, `Raro`, `Épico`, `Lendário`) em `RevelacaoItem` e `ItemCard` (`test/ui/revelacao_item_test.dart`, `test/ui/kit_golden_test.dart`); salas usam ícone próprio e anel branco na sala atual (`NoSala`); efeitos usam `Selo` escrito (`Queimando`, `Atordoado`, `Enfraquecido`, `Defendendo`, `Escudo`).
- **`Semantics` em botões, barras e nós do mapa**: `[measured]` Em `test/ui/acessibilidade_test.dart`, `TelaCombate` expôs `Vida do monstro: X de Y`, `Sua vida: X de Y`, `Atacar`, `Defender`, `Item (1)` e `Feitiço Livre · X de Y`; `NoSala` expôs rótulo completo com tipo, andar e estado (`alcançável`, `sala atual`, `concluída`, `bloqueada`), com `button`/`enabled` ativos somente quando alcançável; `TelaTaverna` expôs `Descer à masmorra`, `Codex` e os botões de compra com custo ou valor faltante.
- **Contraste ≥ 4,5:1**: `[measured]` Textos de leitura usam `CoresJogo.tinta` sobre `Papel.paper` e textos brancos sobre matizes passam por `TextoContornado` com contorno `edge`; `test/ui/kit_golden_test.dart` permaneceu 100% verde sem alteração visual do kit.
- **Reduzir movimento (`MediaQuery.disableAnimations` ou `configProvider.reduzirMovimento`)**: `[measured]` `grep -rni "disableAnimations" lib/ui` retornou 0 ocorrências diretas (toda verificação passa por `lib/app/movimento.dart`). Em `test/ui/acessibilidade_test.dart` (testado por ambos os caminhos: `MediaQuery(disableAnimations: true)` e `configProvider.definirReduzirMovimento(true)`):
  - `DadoD20`: para o giro, oculta os brilhos (`_BrilhosDadoPainter`) e exibe `Icone(NomeIcone.d20)` estático com `'O destino decide…'` (espera mínima `Tempos.dadoMinimo` preservada no controller).
  - `MonstroMontado`: desliga respiração, piscada e squash, mantendo o flash branco (`ColorFiltered` com `CoresJogo.branco`) por `Tempos.flash`.
  - `BotoesCombate` e `NoSala`: desligam o pulso contínuo (`scale == 1.0`).
  - `Raios` e `BrilhosRevelacao`: interrompem giro e cintilação (`test/ui/acessibilidade_test.dart` e `test/ui/revelacao_item_test.dart`).
  - `Tremor`: mantém deslocamento em `Offset.zero`.
- **Voz do chefe (TTS) opcional**: `[measured]` Toggle `"Voz do chefe"` disponível em `FolhaConfig` ligado a `configProvider.voz`, com foco exclusivo nas falas do chefe (T6.05).

## Evidência automatizada

- `[measured]` `flutter analyze`: 0 issues.
- `[measured]` Guardas estáticas: `grep -rni "disableAnimations" lib/ui` (0), `grep -rn "Duration(milliseconds" lib/ui` (0), `grep -rnE --exclude=tema.dart "Color\(0x" lib/ui lib/app` (0).
- `[measured]` `flutter test test/ui/acessibilidade_test.dart test/ui/dado_d20_test.dart test/ui/monstro_montado_test.dart test/ui/revelacao_item_test.dart test/ui/kit_golden_test.dart test/ui/telas/combate_test.dart test/ui/telas/taverna_test.dart test/ui/telas/fim_test.dart test/ui/telas/mapa_test.dart`: 51/51 testes verdes (incluindo os 18 novos testes de `test/ui/acessibilidade_test.dart`).

## Pendências em hardware real

- **Aguardando aparelho**: caminhada manual com leitor de tela **TalkBack** (Android) ou **VoiceOver** (iOS) em Combate, Mapa, Taverna, Configurações e Fim para conferir ordem de foco e anúncios de `liveRegion` (`DadoD20` e `Toast`), pois este host não possui emulador nem aparelho conectado.
- **Aguardando aparelho**: medição de orçamento de quadro em modo `--profile` (< 16 ms por quadro durante golpe, crítico e revelação lendária).
