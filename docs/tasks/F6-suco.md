# F6 · Suco e polimento

> **Summary.** O que faz parecer jogo de loja: golpe, crítico, números de dano, ouro voando, revelação por raridade, Codex de lendários, sons, vibração, voz do chefe e o modo reduzir movimento com acessibilidade. Faixa 82–91%. Dia D6 (ter 24/11), manhã. Pronto quando os tempos da tabela de movimento batem e o jogo funciona com animações desligadas.

### T6.01 · Animações de golpe, crítico, dano e ouro
- Estado: pendente
- Progresso ao concluir: 84%
- Tamanho: G
- Executor: agente
- Depende de: T5.03
- Requisitos: RF-12
- Ler antes: [sistema-visual.md](../knowledge/sistema-visual.md#movimento-e-feedback)
- Arquivos: `lib/ui/jogo/efeitos_combate.dart`, `lib/ui/jogo/numero_dano.dart`, `lib/ui/jogo/tremor.dart`, `lib/ui/jogo/moedas_voando.dart`, `lib/ui/telas/combate/tela_combate.dart`
- Fazer:
  - A tela de combate consome a lista de eventos do turno em ordem, com os tempos de `Tempos` (nunca números soltos).
  - Golpe: flash 80 ms, squash 120 ms (`MonstroMontado.golpe()`), tremida 6 px, número sobe 40 px em 600 ms.
  - Crítico: pausa 60 ms, anel dourado, tremida 12 px, número maior em ouro.
  - Herói leva dano: borda vermelha 150 ms.
  - Ouro: moedas voam até a pílula em 500 ms e a pílula pula.
  - Overlays em `RepaintBoundary`.
- Aceite: um combate mostra cada efeito; nenhuma animação bloqueia o próximo turno além do tempo da tabela.
- Verificar: `bash tool/check.sh` e conferência no emulador (perfil `--profile` sem quadro acima de 16 ms no golpe).

### T6.02 · Revelação por raridade
- Estado: pendente
- Progresso ao concluir: 86%
- Tamanho: M
- Executor: agente
- Depende de: T5.06
- Requisitos: RF-13
- Ler antes: [sistema-visual.md](../knowledge/sistema-visual.md#raridade)
- Arquivos: `lib/ui/jogo/revelacao_item.dart`, `lib/ui/jogo/raios.dart`, `lib/ui/telas/bau/tela_bau.dart`
- Fazer:
  - `RevelacaoItem(raridade, filho)`: comum pop simples; incomum pop e brilho; raro anel de luz; épico raios girando; lendário raios, brilhos, fita "Lendário" e 1.500 ms.
  - Raios com `CustomPainter` dentro de `RepaintBoundary`.
  - Tela de debug para disparar cada raridade.
- Aceite: as 5 raridades na vitrine; o nome da raridade sempre aparece escrito.
- Verificar: `bash tool/check.sh`

### T6.03 · Codex de lendários
- Estado: pendente
- Progresso ao concluir: 87%
- Tamanho: M
- Executor: agente
- Depende de: T5.10, T6.02
- Requisitos: RF-13
- Ler antes: [telas.md](../knowledge/telas.md#codex-codex), [game-design.md](../knowledge/game-design.md#codex)
- Arquivos: `lib/ui/telas/codex/tela_codex.dart`, `lib/estado/meta_controller.dart`
- Fazer:
  - Ao ganhar um lendário, `MetaController.adicionarAoCodex(item)` guarda o item inteiro (nome e descrição gerados), sem duplicar por nome.
  - Tela: grade de cartões; vazios com "?" e "Ainda não encontrado" (total de vagas em `regras.dart`); tocar abre o `ItemCard`.
  - Taverna abre o Codex.
- Aceite: teste do controller (adiciona, não duplica, persiste com o save).
- Verificar: `bash tool/check.sh`

### T6.04 · Sons e vibração
- Estado: pendente
- Progresso ao concluir: 89%
- Tamanho: M
- Executor: agente
- Depende de: T6.01
- Requisitos: RF-14
- Ler antes: [sistema-visual.md](../knowledge/sistema-visual.md#movimento-e-feedback)
- Arquivos: `assets/sfx/*.ogg`, `assets/sfx/LICENSE.txt`, `lib/servicos/sons.dart`, `lib/servicos/vibracao.dart`
- Fazer:
  - Sons CC0 (Kenney Interface/RPG Audio): clique, golpe, crítico, moeda, baú, lendário, derrota. Total < 1 MB, com licença.
  - `Sons` com `audioplayers` (pool pequeno, pré-carregado) e `Vibracao` com `HapticFeedback` (leve no dano do herói, forte no crítico). Ambos respeitam `configProvider`.
  - Ligar nos pontos de T6.01, T6.02 e no `BotaoChunk`.
- Aceite: desligar som e vibração nas configurações silencia tudo.
- Verificar: `bash tool/check.sh` e `du -sh assets/sfx`

### T6.05 · Voz do chefe
- Estado: pendente
- Progresso ao concluir: 89%
- Tamanho: P
- Executor: agente
- Depende de: T5.08
- Requisitos: RF-15
- Ler antes: [sistema-visual.md](../knowledge/sistema-visual.md#acessibilidade)
- Arquivos: `lib/servicos/voz.dart`
- Fazer: `Voz` com `flutter_tts` em `pt-BR`, tom mais grave e velocidade um pouco menor; fala só as falas do chefe; para ao sair da tela; ignora silenciosamente se a voz pt-BR não existir. Respeita o toggle "Voz do chefe".
- Aceite: no emulador, a fala de entrada do chefe é lida em voz alta; desligada, não.
- Verificar: `bash tool/check.sh`

### T6.06 · Reduzir movimento e acessibilidade
- Estado: pendente
- Progresso ao concluir: 91%
- Tamanho: M
- Executor: agente
- Depende de: T6.01, T6.02, T6.03, T6.04, T6.05
- Requisitos: RF-12
- Ler antes: [sistema-visual.md](../knowledge/sistema-visual.md#acessibilidade)
- Arquivos: `lib/app/movimento.dart`, componentes em `lib/ui/`
- Fazer:
  - `reduzirMovimento(context)` = `MediaQuery.disableAnimationsOf` ou o toggle. Com ele: pulsos, giros, brilhos e tremidas desligam; flash e números ficam; d20 vira ícone parado com o texto (espera mínima mantida).
  - Revisar `Semantics` em botões, barras e nós do mapa; alvos ≥ 48 dp; escala de fonte até 1,3× sem overflow nas telas principais.
  - Teste de widget com `textScaler` 1,3 em Combate, Taverna e Fim sem overflow.
- Aceite: testes verdes; checklist de acessibilidade do doc anotado em `docs/log/` com o que foi visto no TalkBack.
- Verificar: `bash tool/check.sh`
