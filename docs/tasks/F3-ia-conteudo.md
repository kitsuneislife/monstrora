# F3 · IA no conteúdo

> **Summary.** Interface `FonteConteudo` com duas implementações: `FonteRemota` sobre o `ClienteLlm` (schemas, prompts, timeout de 8 s) e `FonteLocal` (banco `assets/fallback.json`), unidas por um validador que ajusta tudo antes da UI. Pré-geração de andares e chefe, e o monstro montado por partes. Faixa 37–55%. Dia D3 (sáb 21/11). Pronto quando uma partida roda com conteúdo gerado e também em modo avião.

### T3.01 · Interface FonteConteudo e modelos de contexto
- Estado: pendente
- Progresso ao concluir: 38%
- Tamanho: M
- Executor: agente
- Depende de: T2.03
- Requisitos: RF-04, RF-05
- Ler antes: [ia.md](../knowledge/ia.md#interface)
- Arquivos: `lib/ia/fonte_conteudo.dart`
- Fazer:
  - `abstract class FonteConteudo` com os 4 métodos do doc.
  - Modelos de entrada: `ContextoAndar` (andar, tema, monstrosUsados, tiposDasSalas), `ContextoFeitico` (texto já higienizado, monstro, pvHeroi, pvMonstro, andar), `ItemSorteado` (de `loot.dart`), `ResumoPartida` (itens, feitiçosMarcantes, monstrosDerrotados).
  - Saídas reaproveitam `game/modelos/conteudo.dart` (`Andar` = lista de conteúdos por índice de sala).
  - Uma `FonteFalsa` em `test/ia/fonte_falsa.dart` com respostas fixas.
- Aceite: compila sem importar `http` nem SDK de IA neste arquivo.
- Verificar: `bash tool/check.sh`

### T3.02 · Schemas das 4 chamadas
- Estado: pendente
- Progresso ao concluir: 40%
- Tamanho: M
- Executor: agente
- Depende de: T3.01, T0.04
- Requisitos: RF-04, RNF-01
- Ler antes: [ia.md](../knowledge/ia.md#schemas-de-conteúdo), [feitico-livre.md](../knowledge/feitico-livre.md#schema-da-resposta), decisões D-NN de T0.04 em [decisoes.md](../knowledge/decisoes.md)
- Arquivos: `lib/ia/schemas.dart`
- Fazer:
  - JSON Schema puro (`Map<String, Object?>`, sem tipo de SDK, ver [ia.md](../knowledge/ia.md#modelo-e-configuração)) para `Andar` (lista de salas com monstro ou evento), `Veredito`, `ItemNome`, `Chefe`, com `enum` gerado a partir dos enums Dart (`Elemento.values.map((e) => e.name)`, partes do monstro de `partes_monstro.dart`). Nunca digitar a lista de enum à mão.
  - `required` e `additionalProperties: false` em todo objeto (exigência do modo estrito); limites de tamanho na descrição do campo (o validador é quem garante).
- Aceite: um teste compara os enums de cada schema com `Enum.values` (sem chamar rede).
- Verificar: `bash tool/check.sh`

### T3.03 · Validador
- Estado: pendente
- Progresso ao concluir: 42%
- Tamanho: G
- Executor: agente
- Depende de: T3.01
- Requisitos: RNF-01
- Ler antes: [ia.md](../knowledge/ia.md#validador)
- Arquivos: `lib/ia/validador.dart`, `test/ia/validador_test.dart`
- Fazer:
  - `ResultadoValidacao<T>` = `ok(T valor, List<String> ajustes)` ou `falhou(String motivo)`.
  - `validarMonstro`, `validarEvento`, `validarAndar`, `validarVeredito`, `validarItemNome(raridade)`, `validarChefe`, todos recebendo `String` crua.
  - Regras do doc: parse seguro, obrigatórios, enum fora → neutro, clamp de inteiros, corte com "…" respeitando limite, vazio → padrão, lista de opções = 3, fraqueza ≠ elemento, efeito de item só em épico+.
  - Remover quebras de linha e caracteres de controle dos textos.
- Aceite (testes): JSON quebrado, `{}`, enum inexistente, texto de 5.000 caracteres, campo faltando, `criatividade: 99`, `criatividade: "3"`, opções com 2 e 5 itens, JSON dentro de bloco markdown ```json (aceitar extraindo o objeto). Nenhum caso lança exceção.
- Verificar: `bash tool/check.sh`

### T3.04 · Banco local fallback.json
- Estado: pendente
- Progresso ao concluir: 44%
- Tamanho: G
- Executor: agente
- Depende de: T3.03
- Requisitos: RF-05
- Ler antes: [ia.md](../knowledge/ia.md#banco-local-assetsfallbackjson), tom do [prompt de sistema](../knowledge/ia.md#prompt-de-sistema)
- Arquivos: `assets/fallback.json`, `assets/sugestoes.json`, `test/ia/fallback_test.dart`
- Fazer:
  - Escrever à mão, em PT-BR, com humor leve e para todas as idades: 20 monstros (aparência com partes válidas, elementos variados), 15 eventos (3 opções cada, efeitos variados), 30 nomes de item (nome, descrição, ícone; cobrir os 3 slots), 25 narrações por efeito de feitiço (9 efeitos, incluindo 25 de `nada` para trapaça e falha), 3 chefes com falas por fase que não dependem da partida.
  - `sugestoes.json`: 20 sugestões de feitiço curtas.
  - Teste que carrega o arquivo e passa cada entrada pelo validador exigindo zero ajustes.
- Aceite: teste verde; nenhum texto passa do limite; nenhuma repetição de nome.
- Verificar: `bash tool/check.sh`

### T3.05 · FonteLocal
- Estado: pendente
- Progresso ao concluir: 46%
- Tamanho: M
- Executor: agente
- Depende de: T3.04
- Requisitos: RF-05
- Ler antes: [ia.md](../knowledge/ia.md#interface)
- Arquivos: `lib/ia/fonte_local.dart`, `test/ia/fonte_local_test.dart`
- Fazer:
  - Carrega `fallback.json` uma vez (recebe a string no construtor para ser testável sem Flutter; o provider lê via `rootBundle`).
  - `gerarAndar`: sorteia monstros sem repetir os já usados na partida (se acabar, repete); eventos idem.
  - `julgarFeitico`: devolve `Veredito` com `efeito: nada`, `potencia: fraca`, `criatividade: 1` e uma narração de `nada` (o fallback nunca premia).
  - `batizarItem`: nome por slot; mantém o efeito sorteado pelo código.
  - `gerarChefe`: um dos 3 chefes.
  - Nunca lança exceção; usa o `Rng` da partida.
- Aceite: testes para os 4 métodos; 100 andares seguidos sem exceção.
- Verificar: `bash tool/check.sh`

### T3.06 · Prompts
- Estado: pendente
- Progresso ao concluir: 47%
- Tamanho: M
- Executor: agente
- Depende de: T3.01
- Requisitos: RF-04, RNF-05
- Ler antes: [ia.md](../knowledge/ia.md#prompt-de-sistema), [feitico-livre.md](../knowledge/feitico-livre.md#proteção-contra-trapaça)
- Arquivos: `lib/ia/prompts.dart`, `test/ia/prompts_test.dart`
- Fazer:
  - `promptSistema` (texto do doc).
  - Funções puras `promptAndar(ContextoAndar)`, `promptFeitico(ContextoFeitico)`, `promptItem(ItemSorteado, tema)`, `promptChefe(ResumoPartida)`. Contexto curto, só dados do jogo.
  - `promptFeitico` põe o texto entre `<acao_do_jogador>` e `</acao_do_jogador>` e informa elemento e personalidade do monstro, mas **não** a fraqueza (o crítico é do código).
  - `promptChefe` lista até 3 feitiços marcantes e 3 itens para o chefe comentar.
- Aceite (testes): o texto do jogador aparece exatamente uma vez e dentro das tags; nenhum prompt contém dados além do contexto do jogo.
- Verificar: `bash tool/check.sh`

### T3.07 · FonteRemota com timeout e fallback
- Estado: pendente
- Progresso ao concluir: 50%
- Tamanho: G
- Executor: agente
- Depende de: T3.02, T3.05, T3.06
- Requisitos: RF-04, RF-05, RNF-02
- Ler antes: [ia.md](../knowledge/ia.md), [decisoes.md](../knowledge/decisoes.md)
- Arquivos: `lib/ia/fonte_remota.dart`, `lib/ia/log_ia.dart`, `lib/estado/providers_ia.dart`, `test/ia/fonte_remota_test.dart`
- Fazer:
  - Recebe um `ClienteLlm`; chama `gerarJson` com `promptSistema`, o prompt da chamada, o schema e a temperatura (conteúdo 0,9; feitiço 0,6).
  - Cada método: chama com `.timeout(Config.timeoutIa)`, passa o texto pelo validador; em exceção, timeout ou `falhou`, delega ao mesmo método da `FonteLocal` e registra o motivo.
  - Testes usam um `ClienteFalso` (respostas e atrasos programáveis), sem rede.
  - `LogIa`: lista em memória de `{chamada, ms, fallback, motivo}` com mediana e p95.
  - `fonteConteudoProvider` devolve `FonteRemota(ClienteOpenAiCompat(...))` quando `ConfigIa.temConfig`, senão `FonteLocal`; também `FonteLocal` se o toggle de debug "forçar local" estiver ligado.
- Aceite (testes com `ClienteFalso`): resposta válida passa; JSON quebrado cai no local; demora de 9 s cai no local (usar `fakeAsync`); exceção de rede cai no local; log registra cada caso.
- Verificar: `bash tool/check.sh`

### T3.08 · Pré-geração
- Estado: pendente
- Progresso ao concluir: 51%
- Tamanho: M
- Executor: agente
- Depende de: T3.07, T2.11
- Requisitos: RF-04, RF-08
- Ler antes: [ia.md](../knowledge/ia.md#pré-geração-libiaprefetchdart)
- Arquivos: `lib/ia/prefetch.dart`, `lib/estado/partida_controller.dart`, `test/ia/prefetch_test.dart`
- Fazer:
  - `Prefetch` guarda `Map<int, Future<Andar>>` e `Future<ConteudoChefe>?` por partida.
  - Início: andares 1 e 2; andar 1 com espera máxima de 3 s, senão `FonteLocal`.
  - Ao entrar em sala do andar `a`: dispara `a+1`. Ao entrar no andar 6: dispara o chefe com o `ResumoPartida` atual.
  - `PartidaController` passa a montar monstros e eventos a partir do conteúdo pré-gerado, guardando o resultado na `Partida` (para o save).
  - Se o conteúdo do andar ainda não chegou ao entrar na sala, espera com animação até o timeout e depois usa local.
- Aceite (teste com `FonteFalsa` lenta): entrar no andar 3 não chama `gerarAndar(3)` de novo; chefe é pedido uma vez só.
- Verificar: `bash tool/check.sh`

### T3.09 · MonstroMontado
- Estado: pendente
- Progresso ao concluir: 53%
- Tamanho: G
- Executor: agente
- Depende de: T0.06, T3.01
- Requisitos: RF-11
- Ler antes: [sistema-visual.md](../knowledge/sistema-visual.md#arte), [ia.md](../knowledge/ia.md#plano-b-do-monstro-montado-rf-11)
- Arquivos: `lib/ui/jogo/monstro_montado.dart`, `lib/ui/jogo/encaixes_monstro.dart`
- Fazer:
  - `encaixes_monstro.dart`: para cada `CorpoMonstro` (A–F), posições relativas (0..1) de olhos, boca, braços (esq/dir espelhado), pernas, chifres, e escala de cada parte. Ajustar olhando cada corpo.
  - `MonstroMontado(aparencia, {controlador})`: Stack na ordem pernas, braços, corpo, boca, olhos, chifres; respira (1 → 1,02 em 2,4 s), pisca a cada 3–5 s (olhos com scaleY), `golpe()` faz squash 1,15 × 0,85 por 120 ms e flash branco 80 ms.
  - Plano B: com `Config.montagemLivre == false`, usa uma combinação fixa por corpo e só a cor varia.
  - Vitrine: tela de debug que sorteia aparências.
- Aceite: 20 monstros do `fallback.json` aparecem montados sem parte solta visível na vitrine (conferência visual, print em `docs/log/`).
- Verificar: `bash tool/check.sh` e conferência na vitrine.

### T3.10 · Integração: partida com conteúdo gerado e offline
- Estado: pendente
- Progresso ao concluir: 55%
- Tamanho: M
- Executor: agente+humano (humano testa modo avião no aparelho)
- Depende de: T3.08, T3.09
- Requisitos: RF-04, RF-05
- Ler antes: [riscos-e-demo.md](../knowledge/riscos-e-demo.md)
- Arquivos: `lib/ui/telas/combate/tela_combate.dart`, `test/estado/partida_integracao_test.dart`, `docs/log/2026-11-21-integracao-ia.md`
- Fazer:
  - Tela de combate v0 passa a usar o monstro gerado (MonstroMontado, nome, fala de entrada, selo de fraqueza).
  - Teste de integração: partida inteira com `FonteLocal` e semente fixa resolve 8 andares de combates sem exceção (autoplay simples com Atacar/Poção).
  - Humano: jogar 3 salas com internet e 3 em modo avião; anotar no log o que viu e as latências do `LogIa`.
- Aceite: teste verde; log com evidência dos dois modos.
- Verificar: `bash tool/check.sh`
