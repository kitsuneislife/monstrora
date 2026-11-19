# F5 · Partida completa

> **Summary.** Todas as telas do fluxo ligadas ao `PartidaController`: Início, Mapa, Combate final, Evento, Mochila, Baú, Fogueira, Chefe com fases, Fim com recorde, Taverna com compras, e o save da meta e da partida. Faixa 65–82%. Dia D5 (seg 23/11). Pronto quando dá para jogar do Início à vitória (ou morte) e voltar à Taverna, fechando o app no meio sem perder nada.

### T5.01 · Rotas e tela Início
- Estado: pendente
- Progresso ao concluir: 65%
- Tamanho: P
- Executor: agente
- Depende de: T2.11
- Requisitos: RF-09, RF-10
- Ler antes: [telas.md](../knowledge/telas.md#fluxo), [telas.md](../knowledge/telas.md#início-inicio)
- Arquivos: `lib/app/rotas.dart`, `lib/app/app.dart`, `lib/ui/telas/inicio/tela_inicio.dart`, `lib/ui/telas/inicio/folha_config.dart`
- Fazer:
  - `rotas.dart`: nomes das rotas (`inicio`, `taverna`, `mapa`, `combate`, `evento`, `bau`, `fogueira`, `fim`, `codex`, `debug`) e funções de navegação com `Navigator` simples. `debug` só com `kDebugMode`.
  - Tela Início: logo em `TextoContornado` hero, fundo noturno, **Jogar** (gold) → Taverna, **Continuar** só quando há partida salva (lido do provider; até T5.11 sempre oculto).
  - Folha de configurações ligada ao `configProvider`: reduzir movimento, som, vibração, voz do chefe.
  - Botão voltar do Android dentro da partida pede confirmação (`PopScope`).
- Aceite: navegação Início → Taverna → Início funciona; toggles mudam o provider.
- Verificar: `bash tool/check.sh`

### T5.02 · Tela Mapa
- Estado: pendente
- Progresso ao concluir: 68%
- Tamanho: G
- Executor: agente
- Depende de: T5.01, T2.06
- Requisitos: RF-01
- Ler antes: [telas.md](../knowledge/telas.md#mapa-mapa), [game-design.md](../knowledge/game-design.md#mapa)
- Arquivos: `lib/ui/telas/mapa/tela_mapa.dart`, `lib/ui/telas/mapa/no_sala.dart`, `lib/ui/telas/mapa/linhas_mapa.dart`, `lib/ui/jogo/hud.dart`
- Fazer:
  - HUD reutilizável: barra de vida do herói, pílula de ouro, botão da mochila.
  - Grade de 8 andares rolável (andar 1 embaixo), linhas entre salas conectadas com `CustomPainter`.
  - `NoSala`: círculo com matiz e ícone do tipo; feita = apagada; atual = anel branco; alcançável = pulsa; outra = opaca. `Semantics` com tipo e andar.
  - Abre rolado no andar atual. Tocar numa alcançável chama `partidaProvider.entrarSala` e navega para a tela do tipo.
- Aceite: teste de widget: só salas alcançáveis respondem ao toque; partida nova mostra "Andar 1 de 8".
- Verificar: `bash tool/check.sh`

### T5.03 · Tela Combate final
- Estado: pendente
- Progresso ao concluir: 70%
- Tamanho: G
- Executor: agente
- Depende de: T5.02, T4.06, T3.09
- Requisitos: RF-02, RF-03, RF-11
- Ler antes: [telas.md](../knowledge/telas.md#combate-combate)
- Arquivos: `lib/ui/telas/combate/tela_combate.dart`, `lib/ui/telas/combate/botoes_combate.dart`, `lib/ui/telas/combate/folha_vitoria.dart`
- Fazer:
  - Layout do doc: topo com andar, nome, selos de fraqueza e personalidade; monstro e barra com rastro no centro; card de narração em papel com `TextoMaquina`; base com barra do herói e os 4 botões (Item mostra a contagem de poções e fica cinza sem poção).
  - Botões desabilitados enquanto o controller está em `resolvendo` ou `julgando`.
  - Vitória: fala de derrota, ouro sobe na pílula (simples), loot (se houver) leva ao Baú com o item; senão **Continuar** → mapa.
  - Derrota: navega para Fim.
  - Remover o que restou da v0 e da tela de debug de combate.
- Aceite: um combate inteiro jogável no emulador com os 4 botões; teste de widget cobre vitória e derrota com `FonteFalsa`.
- Verificar: `bash tool/check.sh`

### T5.04 · Tela Evento
- Estado: pendente
- Progresso ao concluir: 71%
- Tamanho: M
- Executor: agente
- Depende de: T5.02, T2.09
- Requisitos: RF-04
- Ler antes: [telas.md](../knowledge/telas.md#evento-evento), [game-design.md](../knowledge/game-design.md#eventos)
- Arquivos: `lib/ui/telas/evento/tela_evento.dart`
- Fazer:
  - Card roxo com título e texto do evento gerado, 3 botões de opção.
  - Ao escolher: `partidaProvider.escolherOpcao(i)`; resultado em `TextoMaquina`; efeitos viram selos ("+10 de ouro", "−6 de vida"); **Continuar** → mapa, ou Fim se a vida zerou.
- Aceite: teste de widget com evento fixo cobre as 3 opções.
- Verificar: `bash tool/check.sh`

### T5.05 · Mochila e equipamento
- Estado: pendente
- Progresso ao concluir: 73%
- Tamanho: M
- Executor: agente
- Depende de: T5.02, T1.08
- Requisitos: RF-06
- Ler antes: [telas.md](../knowledge/telas.md#mochila--equipamento)
- Arquivos: `lib/ui/telas/mochila/folha_mochila.dart`, `lib/game/inventario.dart`, `test/game/inventario_test.dart`
- Fazer:
  - `inventario.dart` (Dart puro): equipar troca o item do slot e manda o antigo à mochila; limite de 6 na mochila (`Regras.limiteMochila`); cheia → descarta o antigo e devolve aviso.
  - Folha aberta pelo HUD: 3 slots com `ItemCard` pequeno e grade da mochila; tocar → **Equipar**. Só fora do combate.
  - Atributos do herói no HUD refletem os bônus.
- Aceite: testes do inventário (troca, limite, descarte); equipar arma muda o ATQ mostrado.
- Verificar: `bash tool/check.sh`

### T5.06 · Tela Baú
- Estado: pendente
- Progresso ao concluir: 74%
- Tamanho: M
- Executor: agente
- Depende de: T5.05, T3.07
- Requisitos: RF-06, RF-04
- Ler antes: [telas.md](../knowledge/telas.md#baú-bau)
- Arquivos: `lib/ui/telas/bau/tela_bau.dart`
- Fazer:
  - Baú laranja fechado; tocar abre. Enquanto `batizarItem` não volta, o baú treme (espera pelo timeout da fonte).
  - Mostra `ItemCard` completo com selo de raridade escrito (revelação simples; a completa vem em T6.02).
  - **Equipar** (green) e **Guardar** (cloud) via `inventario.dart`; aviso se algo foi descartado.
  - A mesma tela serve para loot de combate (recebe o item já sorteado).
- Aceite: sala de baú e loot de combate terminam no mapa com o item no lugar certo.
- Verificar: `bash tool/check.sh`

### T5.07 · Tela Fogueira
- Estado: pendente
- Progresso ao concluir: 75%
- Tamanho: P
- Executor: agente
- Depende de: T5.02
- Requisitos: RF-01
- Ler antes: [telas.md](../knowledge/telas.md#fogueira-fogueira)
- Arquivos: `lib/ui/telas/fogueira/tela_fogueira.dart`
- Fazer: fogueira animada (ícone SVG com cintilar), "Você descansa", `partidaProvider.descansar()` cura 40% (valor de `regras.dart`), barra anima, **Continuar** → mapa.
- Aceite: vida sobe e não passa do máximo.
- Verificar: `bash tool/check.sh`

### T5.08 · Chefe
- Estado: pendente
- Progresso ao concluir: 77%
- Tamanho: G
- Executor: agente
- Depende de: T5.03, T2.05, T3.08
- Requisitos: RF-08, RF-15
- Ler antes: [telas.md](../knowledge/telas.md#chefe-chefe), [game-design.md](../knowledge/game-design.md#combate)
- Arquivos: `lib/ui/telas/combate/tela_combate.dart`, `lib/ui/telas/combate/fita_chefe.dart`
- Fazer:
  - Tela de combate em modo chefe: fita vermelha "Chefe", barra com marcas em 60% e 25%, fala de entrada do conteúdo pré-gerado (ou local).
  - Troca de fase (evento do `combate.dart`): pausa, tremida, fala nova da fase.
  - Feitiço `fugir` mostra a narração de fuga bloqueada.
  - Vitória leva a Fim em modo vitória.
- Aceite: com semente e `FonteFalsa`, o chefe passa pelas 2 trocas de fase e cada fala aparece uma vez.
- Verificar: `bash tool/check.sh`

### T5.09 · Tela Fim e recorde
- Estado: pendente
- Progresso ao concluir: 79%
- Tamanho: M
- Executor: agente
- Depende de: T5.03
- Requisitos: RF-17
- Ler antes: [telas.md](../knowledge/telas.md#fim-fim)
- Arquivos: `lib/ui/telas/fim/tela_fim.dart`, `lib/game/resumo.dart`, `test/game/resumo_test.dart`
- Fazer:
  - `resumo.dart`: monta `ResumoFim` (andar, monstros, ouro ganho, melhor feitiço = maior criatividade, empate pelo mais recente) e compara com o recorde da meta.
  - Tela: vitória dourada ou morte vermelha com "Você caiu no andar N"; resumo em card de papel; melhor feitiço com texto e estrelas; fita "Novo recorde" quando bater; **Voltar à Taverna**.
  - Ao abrir, `MetaController` grava recorde e a partida salva é apagada.
- Aceite: testes de `resumo.dart`; morrer no andar 3 mostra o andar certo.
- Verificar: `bash tool/check.sh`

### T5.10 · Tela Taverna
- Estado: pendente
- Progresso ao concluir: 80%
- Tamanho: M
- Executor: agente
- Depende de: T5.01, T2.10
- Requisitos: RF-07
- Ler antes: [telas.md](../knowledge/telas.md#taverna-taverna), [game-design.md](../knowledge/game-design.md#taverna-meta-progressão)
- Arquivos: `lib/ui/telas/taverna/tela_taverna.dart`, `lib/estado/meta_controller.dart`
- Fazer:
  - Pílula de ouro, lista das 5 melhorias (nome, efeito, custo do próximo nível); comprar em verde; sem ouro, cinza com "Faltam N de ouro"; nível máximo mostra "Tem".
  - **Codex** (abre placeholder até T6.03) e **Descer à masmorra** (gold) → nova partida com os bônus → Mapa.
  - Toast "Seu ouro ficou com você" na primeira volta depois de uma morte.
- Aceite: teste de widget: comprar desconta ouro e sobe o nível; botão cinza sem ouro.
- Verificar: `bash tool/check.sh`

### T5.11 · Save da meta e da partida
- Estado: pendente
- Progresso ao concluir: 82%
- Tamanho: M
- Executor: agente
- Depende de: T5.08, T5.10
- Requisitos: RF-09
- Ler antes: [arquitetura.md](../knowledge/arquitetura.md#save-libdadossavedart)
- Arquivos: `lib/dados/save.dart`, `lib/estado/partida_controller.dart`, `lib/estado/meta_controller.dart`, `test/dados/save_test.dart`
- Fazer:
  - `Save` sobre `shared_preferences` com `meta_v1` e `partida_v1` (JSON com campo `versao`). Versão desconhecida descarta a partida, nunca a meta.
  - Partida salva ao sair de cada sala e apagada no Fim; ouro somado à meta no momento em que é ganho.
  - Início mostra **Continuar** quando há partida; continuar volta ao Mapa no ponto salvo (conteúdo pré-gerado que não estava salvo é pedido de novo).
  - Inclui o recorde e o Codex na meta.
- Aceite (testes com `SharedPreferences.setMockInitialValues`): ida e volta de JSON; versão errada; partida no andar 5 restaura igual. Manual: matar o app no andar 3 e continuar.
- Verificar: `bash tool/check.sh`
