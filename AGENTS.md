# Regras para agentes

Projeto: Monstrora (pacote `masmorra_viva`), roguelite de domar em Flutter; IA por adaptador OpenAI-compatible (`ClienteLlm`), Firebase AI Logic só no T7.01. Entrega 25/11/2026.

## Antes de começar
- Leia `docs/status.md` e a task recebida em `docs/tasks/`. Abra só os docs listados em "Ler antes".
- Faça só o que a task pede. Algo fora do escopo vira nota em `docs/status.md`, não código.

## Regras do código
- `lib/game/` é Dart puro: nunca importe Flutter ali. Regras sempre com testes.
- Todo número de jogo vive em `lib/game/regras.dart`. Todo tempo de animação em `lib/app/tempos.dart`.
- Cores, raios, sombras e fontes só em `lib/app/tema.dart` (gerado por `tool/gerar_tema.mjs`; não edite à mão).
- Nada que vem da IA chega à UI sem passar por `lib/ia/validador.dart`. Toda chamada tem timeout e fallback para `FonteLocal`.
- A IA nunca decide números finais: o código calcula e aplica o teto.
- Nunca commite chave de API: config de IA só em `config/ia.local.json` (ignorado).
- Não use PNGs do Stud UI (licença). Arte: Kenney (CC0) e SVG próprios.
- Textos de interface em PT-BR, sentence case, sem emoji.

## Ao terminar
- Rode `bash tool/check.sh` (formato, analyze, testes, guardas de import e cor) e só termine com ele verde.
- Commits atômicos em Conventional Commits com o ID da task: `feat(combate): resolve turno do monstro (T2.04)`.
- Mude o `Estado:` da task para `feita`. O orquestrador atualiza `docs/status.md`.
- Decisões novas vão para `docs/knowledge/decisoes.md`; medições e playtests para `docs/log/`.
- Nunca faça push.
