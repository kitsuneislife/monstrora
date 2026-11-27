"""Cut the Gemini icon sheets in docs/icones/ into one WebP per icon.

Run from the repo root:
    uv run --with numpy,pillow,scipy python -I tool/gemini/cortar_icones.py

Each sheet is a grid of light rounded cells on a white page, one icon above
its label per cell. Cells are found from the cell colour, the label is cut at
the last blank band above it, the cell colour touching the border becomes
transparent, and the icon is centred on a square canvas.
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

RAIZ = Path(__file__).resolve().parents[2]
SAIDA = RAIZ / "assets" / "icones"
LADO = 160  # output side in px; the drawings are ~110 px in the sheets

FOLHAS = {
    "gemini_ui.png": [
        ["atacar", "defender", "feitico", "item"],
        ["combate", "evento", "bau", "fogueira", "chefe"],
        ["ouro", "vida", "criatividade", None, "d20"],  # isca comes from itens
        ["mochila", "codex", "engrenagem", "caneca", "cadeado"],
    ],
    "gemini_itens.png": [
        ["espada", "machado", "cajado", "adaga"],
        ["armadura", "escudo", "capa", "chapeu"],
        ["amuleto", "anel", "colar", "meia"],
        ["isca"],
    ],
}


def faixas(perfil: np.ndarray, minimo: int) -> list[tuple[int, int]]:
    """Runs of True in a 1-D profile at least `minimo` long, as [start, end)."""
    runs, inicio = [], None
    for i, v in enumerate(list(perfil) + [False]):
        if v and inicio is None:
            inicio = i
        elif not v and inicio is not None:
            if i - inicio >= minimo:
                runs.append((inicio, i))
            inicio = None
    return runs


def cortar(caminho: Path, grade: list[list[str | None]]) -> list[str]:
    rgb = np.asarray(Image.open(caminho).convert("RGB")).astype(int)
    # The page is white and the gaps between cells too; cells are not.
    celula = rgb.min(axis=2) < 246

    linhas = faixas(celula.sum(axis=1) > 60, 100)
    if len(linhas) != len(grade):
        sys.exit(f"{caminho.name}: {len(linhas)} cell rows, expected {len(grade)}")
    gerados = []
    for (y0, y1), nomes in zip(linhas, grade):
        colunas = faixas(celula[y0:y1].sum(axis=0) > (y1 - y0) // 3, 100)
        if len(colunas) != len(nomes):
            sys.exit(f"{caminho.name}: {len(colunas)} cells at y={y0}, expected {len(nomes)}")
        for (x0, x1), nome in zip(colunas, nomes):
            if nome is None:
                continue
            cel = rgb[y0:y1, x0:x1]
            fundo = np.median(cel[8:-8, 8], axis=0)  # cell colour, left inner edge
            vazio = np.abs(cel - fundo).max(axis=2) <= 20
            # Label: from the bottom skip blank rows, the text rows, then cut
            # at the blank band above it.
            linha_vazia = vazio.all(axis=1)
            y = len(linha_vazia) - 1
            while y > 0 and linha_vazia[y]:
                y -= 1
            while y > 0 and not linha_vazia[y]:
                y -= 1
            corte = y
            # Transparent: cell colour connected to the cell border.
            rot, _ = ndimage.label(vazio[:corte])
            borda = np.unique(np.concatenate([rot[0], rot[-1], rot[:, 0], rot[:, -1]]))
            fora = np.isin(rot, borda[borda > 0])
            # Drop specks (label leftovers, compression noise); sparkles stay.
            pecas, n = ndimage.label(~fora)
            tamanhos = ndimage.sum(np.ones_like(pecas), pecas, range(1, n + 1))
            fora |= np.isin(pecas, 1 + np.flatnonzero(tamanhos < 15))
            alfa = (~fora).astype(np.float32)
            alfa = ndimage.gaussian_filter(alfa, 0.6)
            alfa[~fora] = 1.0
            ys, xs = np.nonzero(~fora)
            if len(ys) == 0:
                sys.exit(f"{nome}: empty cell")
            t, b, l, r = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
            rgba = np.dstack([cel[:corte], (alfa * 255).round()]).astype(np.uint8)[t:b, l:r]
            img = Image.fromarray(rgba, "RGBA")
            lado = max(img.size) + 4
            tela = Image.new("RGBA", (lado, lado), (0, 0, 0, 0))
            tela.paste(img, ((lado - img.width) // 2, (lado - img.height) // 2))
            tela = tela.resize((LADO, LADO), Image.LANCZOS)
            tela.save(SAIDA / f"{nome}.webp", "WEBP", quality=90, method=6)
            gerados.append(nome)
    return gerados


def main() -> None:
    feitos = []
    for arquivo, grade in FOLHAS.items():
        feitos += cortar(RAIZ / "docs" / "icones" / arquivo, grade)
    print(len(feitos), "icons:", " ".join(sorted(feitos)))


if __name__ == "__main__":
    main()
