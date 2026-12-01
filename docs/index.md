# Índice da documentação

> **Summary.** Mapa de todos os documentos do projeto, uma linha cada. Comece por [status.md](status.md); regras para agentes em [../AGENTS.md](../AGENTS.md).

## Estado e tarefas

- [status.md](status.md): estado atual, próximo passo e riscos abertos.
- [tasks/README.md](tasks/README.md): como o orquestrador usa as tasks, fases e índice com %.
- [tasks/F0-fundacao.md](tasks/F0-fundacao.md) · [F1](tasks/F1-kit-visual.md) · [F2](tasks/F2-regras.md) · [F3](tasks/F3-ia-conteudo.md) · [F4](tasks/F4-feitico-livre.md) · [F5](tasks/F5-partida-completa.md) · [F6](tasks/F6-suco.md) · [F7](tasks/F7-entrega.md) · [F8](tasks/F8-domador.md): tasks por fase.

## Produto e design

- [prd/masmorra-viva-prd-v1.1.html](prd/masmorra-viva-prd-v1.1.html): PRD original (fonte, não editar).
- [knowledge/visao-geral.md](knowledge/visao-geral.md): pilares, público, metas e o que fica fora.
- [knowledge/game-design.md](knowledge/game-design.md): loop, herói, combate, mapa, itens, eventos, Taverna, Codex.
- [knowledge/telas.md](knowledge/telas.md): fluxo de navegação e cada tela.
- [knowledge/requisitos.md](knowledge/requisitos.md): RF e RNF com as tasks que os cobrem.
- [knowledge/feitico-livre.md](knowledge/feitico-livre.md): fluxo, schema, fórmula e proteção do Feitiço Livre.
- [knowledge/decisoes.md](knowledge/decisoes.md): decisões D-NN e pendências.
- [knowledge/riscos-e-demo.md](knowledge/riscos-e-demo.md): riscos e roteiro da demo de 5 min.

## Engenharia

- [knowledge/arquitetura.md](knowledge/arquitetura.md): pastas, camadas, modelos, estado, save, pacotes, testes.
- [knowledge/ia.md](knowledge/ia.md): chamadas ao LLM, ClienteLlm, schemas, validador, prompts, fallback.
- [../tool/README.md](../tool/README.md): scripts de verificação, geração e simulação.

## Visual e arte

- [knowledge/sistema-visual.md](knowledge/sistema-visual.md): tokens, kit de UI, raridade, tipografia, movimento, acessibilidade.
- [knowledge/animacoes-combate.md](knowledge/animacoes-combate.md): como a arena encena um turno (investida, explosões por elemento, desfechos) e as regras de movimento reduzido.
- [knowledge/estudo-ui.md](knowledge/estudo-ui.md): pesquisa do redesign de 25/11 (hub em abas, árvore de melhorias, mapa legível, combate) e o que ela decidiu.
- [knowledge/gemini-navegador.md](knowledge/gemini-navegador.md): gerar arte e música no Gemini pelo navegador e puxar os arquivos para o disco.
- [icones/README.md](icones/README.md): folhas com todos os ícones da UI e dos itens, geradas por `tool/gerar_folhas_icones.dart`.
- `readme/`: imagens do [README](../README.md); o banner sai de `tool/readme/banner.py`.

## Estudos e histórico

- [knowledge/estudo-domador.md](knowledge/estudo-domador.md): diagnóstico do combate, pesquisa de roguelites de domar e o design recomendado (equipe, tipos, intenção, domar, evoluir).
- [log/](log/): histórico (playtests, baterias, medições), só acrescentar.
- [handoff/](handoff/): briefs de trabalho delegado ao Antigravity (Claude → Gemini), só acrescentar.
- [archive/](archive/): versões antigas guardadas na íntegra, fora da leitura de rotina.
