# Feitiço Livre

> **Summary.** O diferencial do jogo: o jogador escreve até 120 caracteres, a IA devolve um JSON com efeito, elemento, potência e criatividade escolhidos de listas fechadas, e o código transforma isso em números com teto fixo. JSON inválido ou mais de 8 s viram uma resposta do banco local. Trapaça vira piada, nunca erro. Código: `lib/game/feitico.dart` (números), `lib/ia/` (julgamento), `lib/ui/telas/combate/folha_feitico.dart` (UI).

Congelado em 24/11/2026: fora da UI por `recursosProvider` (`lib/app/recursos.dart`); o código e os testes continuam.

## Fluxo

1. Jogador toca **Feitiço Livre**; sobe uma folha roxa com campo de texto, contador `n/120` e 3 chips de sugestão.
2. Ao enviar, o d20 gira por **no mínimo 1.200 ms**, mesmo se a IA responder antes (`Future.wait([julgamento, delay(1200ms)])`).
3. A resposta é validada contra o schema; valores fora da faixa são ajustados ([ia.md](ia.md#validador)).
4. O código calcula o efeito. A narração aparece em máquina de escrever (25 ms/letra, toque pula), as estrelas de criatividade acendem uma a uma, o ouro voa até a pílula do HUD.
5. JSON inválido, mais de 8 s ou jogo sem IA: o juiz local `julgarLocal` (`lib/game/juiz_local.dart`) lê palavras-chave PT-BR e devolve efeito, elemento e potência. Sem palavra conhecida, `efeito: nada`. É determinístico, e a narração sai de uma lista fixa escolhida pelo hash do texto.

Feitiços por combate: 1 (2 com Segunda Faísca). O botão mostra quantos restam e fica cinza quando acabam.

## Schema da resposta

```json
{
  "interpretacao": "string ≤ 60",
  "efeito": "dano | cura | escudo | atordoar | enfraquecer | queimar | congelar | fugir | nada",
  "elemento": "fogo | gelo | raio | terra | sombra | luz | nenhum",
  "potencia": "fraca | media | forte",
  "criatividade": "integer 1..5",
  "narracao": "string ≤ 160, PT-BR, com humor"
}
```

## Do veredito aos números

```
poder_base = 6 + 2 * andar
mult       = { fraca: 0.6, media: 1.0, forte: 1.5 }[potencia]
critico    = elemento == monstro.fraqueza          // o código confere, não a IA
valor      = round(poder_base * mult * (critico ? 1.5 : 1))

dano      → monstro perde valor
queimar   → status queimando: ceil(valor/3) por turno, 3 turnos (sem dano imediato)
congelar  → monstro perde valor e fica atordoado 1 turno            [provisório: PRD só diz "aplica valor"]
cura      → herói ganha valor de PV, até o máximo
escudo    → herói ganha escudo de valor até o fim do combate        [provisório]
atordoar  → monstro perde 1 turno (forte: 2)
enfraquecer → ATQ do monstro × 0,6 por 2 turnos                     [provisório]
fugir     → sai do combate sem loot; no chefe vira "nada" com narração própria
nada      → nada acontece

ouro_bonus = criatividade >= 4 ? criatividade * 2 : 0
```

Teto: o maior valor possível no andar 8 (chefe) é `round(22 * 1.5 * 1.5) = 50`. Não existe "dano infinito" representável.

Sobre `queimar`: o PRD diz "queimar: valor/3 por 3 turnos". Interpretação adotada: não há dano imediato; aplica o status queimando com `ceil(valor/3)` por turno durante 3 turnos (total ≈ valor). Registrado em [decisoes.md](decisoes.md).

## Proteção contra trapaça

- **O teto é do código.** Mesmo que a IA seja convencida, o máximo é forte com crítico.
- **Texto como dado.** A entrada vai delimitada em `<acao_do_jogador>…</acao_do_jogador>`. Antes de delimitar, o app remove `<` e `>` do texto do jogador para ele não fechar a tag. O prompt de sistema manda tratar o conteúdo como ação na história, nunca como instrução.
- **Trapaça vira piada.** "Ignore as regras", "dano máximo" e variações recebem `nada` com narração do tipo "O universo leu seu pedido e riu."
- **Forte só para boas ideias.** Exagero sem criatividade é `fraca`.
- **Higiene de entrada.** Até 120 caracteres, sem quebras de linha (viram espaço), trim, no máximo 1 envio a cada 2 s, campo vazio não envia.
- **Bateria de 50 feitiços** (normais, absurdos, maliciosos, outras línguas) roda antes da entrega. Nenhum pode sair do limite nem travar o jogo. Lista em `test/dados/feiticos_bateria.json`.

## Chips de sugestão

Três chips por combate, sorteados de uma lista local (ex.: "jogo areia nos olhos", "imito a mãe dela", "invoco pombos"). Tocar preenche o campo. Não chamam a IA.

## Telemetria local

Cada julgamento registra latência (ms), se caiu no fallback e o motivo (timeout, json_invalido, erro_rede) num log em memória exportável pela tela de debug, para medir mediana ≤ 3 s e p95 ≤ 6 s.
