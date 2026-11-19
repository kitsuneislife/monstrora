# Decisões

> **Summary.** Registro de decisões que o PRD deixou em aberto ou que surgiram na implementação. Valores [provisório] são o ponto de partida do código e podem mudar no playtest (T7.05). Append-only: decisão revista ganha uma linha nova apontando a antiga.

## Formato

`D-NN · data · decisão · por quê · status (provisório | firme | revista por D-NN)`

## Decisões iniciais (18/11/2026, na documentação do PRD)

- **D-01** · 18/11 · DEF do monstro = `floor(andar/3)`; dano do monstro = `max(1, ATQ + d6 − 3 − DEF_heroi)`. · PRD não define DEF do monstro nem a rolagem dele; o −3 deixa o andar 1 tirar 1–6 de 30 PV. · provisório
- **D-02** · 18/11 · Chefe fase 2: +1 ATQ; fase 3: +2 ATQ e rola d6 duas vezes, fica com o maior. · PRD pede 3 fases sem dizer o que muda. · provisório
- **D-03** · 18/11 · Poção cura 50% da vida máxima, gasta o turno; máx. 3 poções. · Botão Item precisa de algo para usar. · provisório
- **D-04** · 18/11 · Ouro por monstro `3 + andar`, chefe 20; 30% de chance de item após combate. · Mira os 30–80 de ouro por partida do PRD. · provisório
- **D-05** · 18/11 · Slot → atributo: arma +ATQ, armadura +DEF, amuleto +2×bônus de PV máx. · PRD lista os slots sem atributo. · provisório
- **D-06** · 18/11 · Números dos efeitos especiais de item (tabela "Efeitos especiais de item" em [game-design.md](game-design.md)). · PRD só lista os nomes. · provisório
- **D-07** · 18/11 · Números de evento por efeito × intensidade (tabela em [game-design.md](game-design.md#eventos)); `perde_vida` nunca mata. · PRD só lista enums. · provisório
- **D-08** · 18/11 · Feitiço `queimar` sem dano imediato: `ceil(valor/3)` por turno, 3 turnos. `congelar`: dano `valor` + atordoa 1 turno. `escudo` absorve até o fim do combate. `enfraquecer`: ATQ × 0,6 por 2 turnos. · Leitura do PRD seção 8. · provisório
- **D-09** · 18/11 · Andar 1 só tem combates; andar 8 é uma sala (chefe). · Começo rápido e chefe único. · provisório
- **D-10** · 18/11 · Mochila com até 6 itens; cheia descarta o substituído com aviso. · Evitar tela de inventário complexa. · provisório
- **D-11** · 18/11 · Navegação com `Navigator` simples, sem go_router. · Fluxo linear, menos dependência. · firme
- **D-12** · 18/11 · Camada `lib/estado/` para controllers Riverpod (não estava no PRD). · Separar orquestração de `game/` puro e de `ui/`. · firme
- **D-13** · 18/11 · `<` e `>` removidos do texto do feitiço antes de delimitar. · Impedir que o jogador feche a tag `<acao_do_jogador>`. · firme
- **D-14** · 18/11 · Ouro ganho entra na meta na hora (não só no fim da partida). · "Ouro mantido ao morrer" sem caso de borda. · firme

## Decisões de implementação

- **D-15** · 18/11 · IA atrás de `ClienteLlm`; primeiro um adaptador OpenAI-compatible genérico (`package:http`, `--dart-define-from-file`), Firebase AI Logic + App Check só na F7 (T7.01). Pacotes `firebase_*` saem do pubspec até lá. · Começar sem depender do console do Firebase e poder trocar de provedor/modelo à vontade; a interface isola a troca. · firme

## Pendentes para o D1 (T0.03, T0.04)

- Provedor, base URL e modelo do adaptador OpenAI-compatible (sem a chave).
- Se o provedor aceita `response_format` `json_schema` estrito ou só `json_object`.
- Se aceita algum controle de raciocínio (`reasoning_effort`) e a latência de 3 chamadas.
