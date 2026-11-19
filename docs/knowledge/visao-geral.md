# Visão geral

> **Summary.** Masmorra Viva é um roguelite de bolso em Flutter (Android e iOS). A IA (um LLM por adaptador OpenAI-compatible no desenvolvimento, Gemini via Firebase AI Logic na entrega) inventa monstros, eventos, itens e falas de chefe e julga o Feitiço Livre, uma ação em texto livre. Regra central: o código controla os números, a IA controla a criatividade, e um banco local assume quando a IA falha. Entrega em 25/11/2026. Fonte: [PRD v1.1](../prd/masmorra-viva-prd-v1.1.html).

## O produto em uma frase

Um RPG de partidas curtas (4 a 7 minutos) em que a masmorra é inventada pela IA enquanto você desce, e qualquer ideia que você escrever pode virar um feitiço.

## Contexto

Trabalho da faculdade: app Flutter com IA, avaliado em competição entre equipes da turma. A banca joga a demo em vez de só assistir. Sem a IA o jogo perde o conteúdo novo a cada partida e o Feitiço Livre, então ela é parte do núcleo e não um enfeite.

## Pilares de design (ordem de desempate)

1. **Tudo pode acontecer, nada quebra.** A IA tem liberdade criativa dentro de trilhos fixos. Nenhuma resposta trava o jogo ou desequilibra os números.
2. **Cinco minutos por partida.** Cada sala resolve em cerca de 30 s. Sem menus longos, tutorial em texto ou espera sem feedback.
3. **Toda morte rende.** O ouro fica, o Codex cresce, a próxima partida começa um pouco mais forte.
4. **Tocável é gordinho.** Tudo que se toca tem gradiente, contorno, brilho e afunda ao pressionar. Todo golpe tem flash, tremida, número e som. A espera pela IA vira suspense animado.

## Público

| Quem | Quer | O jogo entrega |
|---|---|---|
| Banca (professor e turma) | IA bem usada e app bem acabado, em poucos minutos | Demo de 5 min com participação e arquitetura clara |
| Jogador casual (colega) | Algo rápido, bonito e engraçado | Partidas de 5 min, visual brilhante, narração com humor |
| Equipe | Terminar em 7 dias sem madrugada de debug | Escopo fechado, regras em Dart puro, IA atrás de interface, visual com receita pronta |

## Objetivos

- Vencer a competição com uma demo que a banca lembre: ela mesma escreve um feitiço e vê o resultado.
- Mostrar IA bem usada: saída estruturada, validação, segurança e plano B.
- Entregar um jogo completo, com começo, meio, fim e motivo para jogar de novo.

Critérios de aceite medíveis: [requisitos.md](requisitos.md#critérios-de-aceite).

## Fora do escopo

Conta, login ou ranking online · imagens geradas por IA · conversa por voz com Gemini Live · multijogador · compras ou anúncios · publicação nas lojas · classes de personagem (v2).

## Mapa da documentação

- [game-design.md](game-design.md): loop, herói, combate, mapa, itens, eventos, Taverna e todos os números.
- [feitico-livre.md](feitico-livre.md): fluxo, schema, fórmula e anti-trapaça.
- [ia.md](ia.md): chamadas, schemas, prompts, modelo, fallback local.
- [telas.md](telas.md): fluxo de navegação e conteúdo de cada tela.
- [sistema-visual.md](sistema-visual.md): Stud UI portado, cores, tipografia, animações, acessibilidade.
- [arquitetura.md](arquitetura.md): pastas, camadas, pacotes, estado, save, testes.
- [requisitos.md](requisitos.md): RF/RNF e critérios de aceite.
- [riscos-e-demo.md](riscos-e-demo.md): riscos, mitigação e roteiro da apresentação.
- [decisoes.md](decisoes.md): decisões tomadas fora do PRD (valores provisórios, escolhas técnicas).
