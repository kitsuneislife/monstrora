# Ferramentas

> **Summary.** Scripts de apoio do projeto: verificação, geração de código e de arte, e simulação de balanceamento. Rode todos da raiz do repositório.

| Arquivo | Faz | Comando |
|---|---|---|
| `check.sh` | formato, análise, testes e guardas de arquitetura | `bash tool/check.sh` |
| `simulacao/` | bots que medem o balanceamento | `flutter test tool/simulacao/balanceamento_test.dart` |
| `bateria_feiticos.dart` | manda as frases de teste do Feitiço Livre a um modelo real (modo congelado) | `dart run tool/bateria_feiticos.dart` |
| `gerar_tema.mjs` | gera `lib/app/tema.dart` a partir de `stud_tokens/tokens.json`, arquivo do Stud UI que fica fora do repositório (licença) | `node tool/gerar_tema.mjs` |
| `gerar_partes.dart` | gera `lib/game/modelos/partes_monstro.dart` a partir de `assets/monstros/` | `dart run tool/gerar_partes.dart` |
| `gerar_folhas_icones.dart` | monta as folhas de rascunho em [docs/icones](../docs/icones/README.md) | `dart run tool/gerar_folhas_icones.dart` |
| `gemini/` | recebe, recorta e prepara arte e música geradas no Gemini ([como](../docs/knowledge/gemini-navegador.md)) | ver o cabeçalho de cada script |
| `readme/` | desenha o banner do [README](../README.md) | `uv run --with playwright python tool/readme/banner.py` |
