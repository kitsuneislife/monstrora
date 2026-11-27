# Folhas de ícones

> **Summary.** Duas folhas com os rascunhos SVG de `rascunhos/` (os 31 de `NomeIcone`): `folha_ui` (ações, salas, recursos, menus) e `folha_itens` (armas, armaduras e amuletos na divisão do Bestiário, mais a isca). Geradas por script; não edite à mão. Foram a referência para o Gemini desenhar `gemini_ui.png` e `gemini_itens.png`, de onde saem os ícones do jogo ([origem](../../assets/icones/README.md)).

Regerar os SVGs (o script falha se algum ícone de `NomeIcone` ficar fora das folhas):

```bash
dart run tool/gerar_folhas_icones.dart
```

Os PNGs (2x) saem do Chrome headless, de dentro de `docs/icones`:

```bash
"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless --hide-scrollbars --allow-file-access-from-files --force-device-scale-factor=2 --window-size=664,750 --screenshot="$PWD/folha_ui.png" "file://$PWD/folha_ui.svg"
```

A `isca` aparece nas duas: é contador na barra do topo e o consumível da partida.
