# F8 · Domador da Masmorra

> **Summary.** A virada do herói solitário para um domador com equipe de até 3 criaturas, com tipos, intenção do inimigo, troca, domar, evolução e Comando livre offline. O design e as fontes estão em [estudo-domador.md](../knowledge/estudo-domador.md). São 5 blocos de ter 24/11 a sex 27/11; cada bloco termina jogável e com `bash tool/check.sh` verde. Corte pelo fim: T8.13, depois T8.12, depois T8.11.

## Ordem e gates

| Bloco | Quando | Tasks | Gate (pronto quando) |
|---|---|---|---|
| A · Regras | ter 24 noite | T8.01–T8.04 | Testes de regra verdes; o simulador joga uma partida com equipe e o bot esperto vence mais que o bot burro |
| B · Combate jogável | qua 25 | T8.05–T8.07 | Dá para começar com uma inicial, lutar trocando e usando golpes e ver a intenção na tela, no web |
| C · Domar e evoluir | qua 25 noite e qui 26 manhã | T8.08–T8.09 | Domar com isca funciona; uma criatura sobe de nível e evolui numa partida |
| D · UI e offline | qui 26 | T8.10–T8.12 | Top bar, mapa e baú novos; o Comando livre faz efeito sem IA |
| E · Balanço e entrega | sex 27 manhã | T8.13–T8.15 | O simulador bate as metas do estudo; playtest feito; build web e APK; a demo cabe em 5 min |

Os blocos são sequenciais: B depende das regras de A, e C e D dependem do combate de B. Dentro de D, as tasks T8.10, T8.11 e T8.12 não tocam os mesmos arquivos e podem rodar em paralelo.

## Bloco A · Regras (puro Dart, `lib/game/`)

### T8.01 · Tabela de tipos e golpes
- Estado: feita · Tamanho: P · Executor: agente
- Arquivos: `lib/game/tipos.dart` (novo), `lib/game/regras.dart`
- Fazer:
  - Anel fogo > gelo > terra > raio > fogo; luz e sombra fortes uma contra a outra.
  - `multiplicador(atacante, defensor)`: 1,5, 1,0 ou 0,5.
  - Tabela fixa de golpes por elemento: neutro, elemental e forte com recarga (nível 3+), com o poder e o status opcional de cada um.
  - Números em `Regras`.
- Aceite: um teste cobre cada par da tabela; `fraquezaDe(elemento)` bate com o anel.

### T8.02 · Modelo `Criatura` e equipe na `Partida`
- Estado: feita · Tamanho: M · Executor: agente
- Depende de: T8.01
- Arquivos: `lib/game/modelos/criatura.dart` (novo), `lib/game/modelos/partida.dart`, `lib/game/modelos/heroi.dart`
- Fazer:
  - `Criatura`: conteúdo (nome, aparência, elemento), nível, XP, PV, PV máximo, ATQ, DEF, golpes, `desmaiada`, com `toJson`/`fromJson`.
  - A `Partida` ganha `equipe` (no máximo 3), `ativa` e `iscas`.
  - O `Heroi` vira o domador: guarda poções, relíquias (o equipamento atual) e o comando livre, e deixa de ter PV e ATQ próprios.
  - Um save com formato antigo é descartado com segurança; a `Meta` não muda.
- Aceite: o JSON faz ida e volta; o teste do save antigo devolve null sem exceção.

### T8.03 · Combate de equipe com intenção
- Estado: feita · Tamanho: G · Executor: agente
- Depende de: T8.02
- Arquivos: `lib/game/combate.dart`
- Fazer:
  - O `EstadoCombate` usa a criatura ativa no lugar do herói.
  - Ações: `golpe(i)`, `trocar(j)`, `defender`, `pocao`, `domar`; o `feitico` continua.
  - O monstro escolhe a próxima `Intencao` (ataque, carregar golpe elemental, defender, cura) com a semente.
    - A intenção fica no estado para a UI.
    - Carregar dura 1 turno e solta um golpe ×1,8.
  - Dano: `max(1, ATQ×poder/10 + d6 − DEF) × tipo`, mais o bônus das relíquias. Os números em `Regras`, ajustados pelo simulador.
  - Desmaio: troca forçada para a próxima criatura viva; todas desmaiadas dá derrota.
  - O chefe muda de elemento em cada fase.
  - Os eventos de combate atuais continuam, mais `troca`, `intencao` e `desmaio`.
- Aceite:
  - testes de vantagem, troca, carga, desmaio, derrota e mudança de elemento do chefe;
  - os testes antigos de combate foram reescritos ou removidos, cada um com o motivo no commit.

### T8.04 · Simulador com bot burro e esperto
- Estado: feita · Tamanho: M · Executor: agente
- Depende de: T8.03
- Arquivos: `tool/simulacao/balanceamento_test.dart`
- Fazer:
  - O bot burro usa sempre o primeiro golpe.
  - O bot esperto escolhe o golpe com vantagem, troca contra carga elemental de que tem desvantagem e doma abaixo de 40% quando tem isca.
  - Imprime turnos por combate, vitória por partida e andar de morte para cada bot.
- Aceite: a tabela sai para os dois bots; a vitória do esperto passa a do burro por pelo menos 10 pontos percentuais.

## Bloco B · Combate jogável

### T8.05 · Controller com equipe e escolha inicial
- Estado: feita · Tamanho: M · Executor: agente
- Depende de: T8.03
- Arquivos: `lib/estado/partida_controller.dart`, `assets/fallback.json` (3 iniciais fixas)
- Fazer:
  - `novaPartida(semente, inicial)`.
  - As ações novas do combate chegam à UI.
  - A fogueira reanima e cura a equipe.
  - XP vai para a ativa ao vencer.
  - A integração offline de 8 andares continua verde.
- Aceite: o teste de integração atualizado passa com a `FonteLocal`.

### T8.06 · Tela de escolha da inicial
- Estado: feita · Tamanho: P · Executor: agente
- Depende de: T8.05
- Arquivos: `lib/ui/telas/inicio/` (nova `tela_inicial_escolha.dart`)
- Fazer:
  - 3 cartas com o `MonstroMontado`, o nome, o elemento e uma linha de estilo.
  - Tocar escolhe e entra no mapa.
- Aceite: um teste de widget escolhe a 2ª carta e a partida começa com o elemento dela.

### T8.07 · Tela de combate da equipe
- Estado: feita · Tamanho: G · Executor: agente
- Depende de: T8.05
- Arquivos: `lib/ui/telas/combate/tela_combate.dart`, `botoes_combate.dart`, nova `faixa_equipe.dart`, nova `intencao_inimigo.dart`
- Fazer:
  - O inimigo fica no alto à direita, com a intenção em cima; a criatura ativa embaixo à esquerda.
  - Botões de golpe com selo "Forte" ou "Fraco"; Trocar abre uma folha com as 3 criaturas; Poção; Comando livre.
  - Os efeitos de dano da F6 continuam valendo.
  - Toque durante o texto digitando completa o texto.
- Aceite:
  - teste de widget: golpe com vantagem mostra o selo; trocar muda a ativa; a intenção aparece;
  - conferência no web.

## Bloco C · Domar e evoluir

### T8.08 · Domar
- Estado: feita · Tamanho: M · Executor: agente
- Depende de: T8.07
- Arquivos: `lib/game/combate.dart`, `lib/estado/partida_controller.dart`, `lib/ui/telas/combate/`
- Fazer:
  - Chance: `15% + 70% × (1 − pv/pvMax)`, mais 15% se o monstro está atordoado. O chefe não pode ser domado.
  - O botão mostra a %; o sucesso tem uma animação curta (a criatura encolhe e um selo aparece).
  - Equipe cheia: folha para soltar uma criatura ou desistir.
  - As iscas saem de baús (20%), de eventos e da Taverna; começa com 2.
- Aceite: testes da chance nos limites (PV cheio, 1 PV, chefe) e de equipe cheia; conferência no web.

### T8.09 · Nível e evolução
- Estado: feita · Tamanho: M · Executor: agente
- Depende de: T8.05
- Arquivos: `lib/game/modelos/criatura.dart`, `lib/ui/jogo/monstro_montado.dart`, `lib/ui/telas/combate/folha_vitoria.dart`
- Fazer:
  - Curva de XP em `Regras`; cada nível dá +PV, +ATQ e +DEF.
  - No nível 4 a criatura evolui:
    - ganha partes extras do pack escolhidas pela semente e fica 10% maior;
    - o nome ganha um sufixo local (a lista vai no `fallback.json`);
    - entra o golpe forte.
  - A folha de vitória mostra o XP subindo e "Evoluiu!".
- Aceite: teste de regra do nível 4; golden ou teste de widget do `MonstroMontado` evoluído; conferência no web.

## Bloco D · UI e offline

### T8.10 · Top bar, mapa e baú
- Estado: parcial: mapa e vitória · Tamanho: M · Executor: agente
- Depende de: T8.07
- Arquivos: `lib/ui/kit/` (top bar), `lib/ui/telas/mapa/`, `lib/ui/telas/bau/`
- Fazer:
  - Top bar de 1 linha: 3 retratos com mini barra de PV (a ativa destacada), ouro e iscas.
  - Mapa: ícones maiores, rolagem até o andar atual, chefe visível.
  - Baú: abre uma vez; o loot do combate aparece na folha de vitória, sem uma segunda tela.
  - O selo "Vitória" deixa de parecer botão.
- Aceite: os goldens novos estão verdes; conferência no web nas 3 telas.

### T8.11 · Comando livre com juiz local
- Estado: feita, congelada (F8f) · Tamanho: M · Executor: agente
- Depende de: T8.03
- Arquivos: `lib/ia/fonte_local.dart`, nova `lib/game/juiz_local.dart`, `docs/knowledge/feitico-livre.md`
- Fazer:
  - Mapa de palavras-chave em PT-BR, sem acento e minúsculas, para efeito e elemento.
  - A potência sobe quando o elemento combina com a criatura ativa.
  - Sem palavra reconhecida dá "Nada acontece".
  - Com IA nada muda; sempre passa pelo validador.
  - Atualizar a regra do fallback no doc.
- Aceite: 15 frases de teste, incluindo 3 maliciosas, dão o efeito esperado offline.

### T8.12 · Bestiário e Taverna
- Estado: em andamento (F8h, ampliada) · Tamanho: P · Executor: agente
- Depende de: T8.08
- Arquivos: `lib/game/modelos/meta.dart`, `lib/game/taverna.dart`, `lib/ui/telas/codex/`, `lib/ui/telas/taverna/`
- Fazer:
  - A `Meta` guarda as espécies vistas e domadas.
  - O Codex vira Bestiário: silhueta para o que só foi visto, desenho para o que foi domado.
  - As melhorias mudam de alvo: PV, ATQ e DEF da equipe, +1 isca inicial, +1 Comando livre; nova "Ninho" libera a inicial de sombra.
- Aceite: testes da meta e da taverna; ida e volta do JSON da meta.

## Bloco E · Balanço e entrega

### T8.13 · Balanceamento pelo simulador
- Estado: em andamento (F8g, metas mais duras) · Tamanho: P · Executor: agente
- Depende de: T8.04, T8.08, T8.09
- Arquivos: `lib/game/regras.dart`, `docs/log/` (resultado)
- Fazer:
  - Ajustar o PV dos monstros, o poder dos golpes, a curva de XP e o chefe até bater as metas:
    - combate comum em 3 a 5 turnos;
    - o bot esperto vence 20 a 30% na 1ª partida e tem a 1ª vitória até a 5ª partida;
    - o burro fica abaixo da metade disso.
  - Registrar os números antes e depois no log.
- Aceite: a tabela do simulador está no log e bate as metas.

### T8.14 · Playtest e polimento
- Estado: pendente · Tamanho: M · Executor: humano + agente
- Depende de: T8.13
- Fazer:
  - 2 a 3 pessoas jogam no web; cronometrar a partida (meta: 10 a 15 min).
  - Anotar onde travam.
  - Corrigir os 5 piores atritos.
  - Cobre a T7.05.
- Aceite: notas em `docs/log/`; os atritos corrigidos têm commit.

### T8.15 · Build e demo
- Estado: pendente · Tamanho: P · Executor: humano + agente
- Depende de: T8.14
- Fazer:
  - Build web release e APK (T7.03).
  - Roteiro da demo em [riscos-e-demo.md](../knowledge/riscos-e-demo.md) atualizado: escolher a inicial, uma luta com troca por vantagem, domar, evoluir, o chefe trocando de elemento, Comando livre offline.
  - Gravar o vídeo de backup.
- Aceite: a demo roda 2 vezes seguidas em 5 min, uma delas em modo avião.

## O que sai do plano antigo

- A F7 segue valendo só em T7.03 (build), T7.05 (coberta pela T8.14) e T7.06 (coberta pela T8.15).
- T7.01 (Firebase) e T7.02 (bateria de feitiços com IA) só entram se sobrar tempo; dependem da T0.03, que é humana.

## Replanejamento de 24/11 à noite

Decisão do Kit: congelar o Feitiço Livre (Comando livre) e a IA remota, sem apagar código, e focar a gameplay: um roguelite mais difícil, com mais estratégia na luta e coleção de criaturas além dos itens. Os textos locais de `assets/fallback.json` ficam.

| Fatia | Modelo | O que faz | Brief |
|---|---|---|---|
| F8f | hydrogen | flags em `recursosProvider`; Feitiço e IA fora da UI | [brief](../handoff/2026-11-24-f8f-congelar-ia.md) |
| F8g | neon | traços de monstro (Blindado, Espinhoso, Regenera, Furioso, Oportunista), salas de elite, metas mais duras no simulador | [brief](../handoff/2026-11-24-f8g-estrategia.md) |
| F8h | hydrogen, depois da F8f | Bestiário: espécies vistas e domadas na `Meta`, marcos de coleção | [brief](../handoff/2026-11-24-f8h-bestiario.md) |
| T8.10 | Claude | top bar de 1 linha; depois o redesign da UI ([estudo](../knowledge/estudo-ui.md)) | — |
| F8i | neon | árvore de melhorias em 3 ramos com tier 2 | [brief](../handoff/2026-11-25-f8i-arvore-melhorias.md) |
| F8j | neon | testes de UI quebrados pela árvore e travamento da suíte completa | [brief](../handoff/2026-11-25-f8j-testes-ui.md) (no branch `agy/f8j-testes-ui` até a mescla) |

F8f, F8g e F8h mescladas em 24/11; com elas, T8.12 e T8.13 estão feitas e a T8.11 fica congelada junto com o Comando livre. Falta: T8.10 (top bar), T8.14 (playtest) e T8.15 (build e demo, sem o Feitiço).

Em 25/11 a T8.10 virou o redesign da UI, guiado pelo [estudo](../knowledge/estudo-ui.md): Início em cartaz com as três iniciais, hub com 3 abas (Melhorias, Descer, Bestiário) e carrossel de iniciais, árvore de melhorias em ramos (F8i), mapa com nós opacos e legenda, arena de combate com chão iluminado e monstros maiores. Falta mesclar a F8j (testes) e rodar o `tool/check.sh` inteiro.

Metas novas da T8.13 (batidas, ver [balanço](../log/2026-11-24-balanco-f8g.md)): combate comum em 4 a 6 turnos; esperto vence 15 a 25% na 1ª partida e tem a 1ª vitória até a 6ª; burro abaixo da metade; o esperto termina com 2 ou mais criaturas em 60% das partidas.
