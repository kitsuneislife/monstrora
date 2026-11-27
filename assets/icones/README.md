# UI and item icons

> **Summary.** The 31 icons of `NomeIcone` (`lib/ui/kit/icone.dart`) as 160 px WebP with transparency, cut from two sheets drawn in Gemini (web app, 25/11/2026): [gemini_ui.png](../../docs/icones/gemini_ui.png) and [gemini_itens.png](../../docs/icones/gemini_itens.png). The hand-drawn SVG drafts they replace live in [docs/icones/rascunhos/](../../docs/icones/rascunhos/).

## Origin

The draft sheets (`docs/icones/folha_*.png`, made from the SVG drafts) went to Gemini as the list of what to draw and the colours, with a prompt saying the drawings were rough drafts not to copy and describing the target style (thick dark outline, soft cel shading, cute mobile-game look, same as the creature sprites). How to send a reference image: [gemini-navegador.md](../../docs/knowledge/gemini-navegador.md).

## Processing

```bash
uv run --with numpy,pillow,scipy python -I tool/gemini/cortar_icones.py
```

The script finds the grid of cells on each sheet, cuts the label off below each drawing, makes the cell colour touching the border transparent, drops specks under 15 px, and centres each icon on a square canvas. `isca` appears on both sheets; the one from the item sheet is used. The name of each cell is listed in the script, row by row.
