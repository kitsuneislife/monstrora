# Animações de combate

> **Summary.** Como a arena encena um turno: investida do atacante, impacto com explosão do elemento, número de dano e saída (derrota, domar, desmaio). Tudo pintado em código (`CustomPainter`), sem imagens novas. Com movimento reduzido nada se move e o resultado aparece na hora.

Atualizado: 25/11/2026.

## Peças

- [efeito_arena.dart](../../lib/ui/jogo/efeito_arena.dart): `EfeitoArena` pinta uma explosão curta por tipo (fogo, gelo, raio, terra, sombra, luz, neutro, escudo, cura, poeira, domar, fumaça), 380 a 900 ms. Cores de `Matizes`; as de terra e poeira estão em `CoresJogo`.
- [monstro_montado.dart](../../lib/ui/jogo/monstro_montado.dart): `ControladorMonstro` dispara `golpe`, `investir`, `derrotar`, `domar` e `sacudir`. `animarEntrada` faz o pop-in ao montar; `direcaoInvestida` é uma fração do tamanho.
- [efeitos_combate.dart](../../lib/ui/jogo/efeitos_combate.dart): `CamadaEfeitosCombate` transforma os `EventoCombate` em passos. Com `investidas`, o atacante investe e o passo cai em `Tempos.impactoInvestida`; entre passos espera `Tempos.intervaloTurno`. Avisa `onImpacto(lado)` e `onDesfecho`.
- O motor marca os eventos do monstro com `doMonstro` (golpe, defesa, cura, regeneração), para a camada saber quem investe e de que lado cai a cura ou o escudo.

## Tela de combate

[tela_combate.dart](../../lib/ui/telas/combate/tela_combate.dart) chama `_encenar` em cada ação:

- As barras guardam o PV de antes até o `onImpacto` do lado certo.
- A criatura que desmaiou fica em campo até o `onDesfecho`; depois entra a próxima com pop-in (chave por índice).
- A folha de vitória e a saída por derrota esperam o desfecho (`_aguardarDesfecho`).
- Toques durante a encenação são ignorados; um timer de 1,5 s (2,6 s com desfecho) libera tudo se algum aviso faltar.

## Regras

- Todo atraso novo some com movimento reduzido: os testes de tela usam `disableAnimations: true` e `pumpAndSettle`.
- Feitiço usa o elemento do `Veredito`; golpe usa o do `Golpe`; o monstro usa o seu.
- Conferido no build web em 375x812: golpe com crítico e derrota, contra-ataque, domar que falha, entrada [measured]. Desmaio com troca só nos testes [unverified no navegador].
