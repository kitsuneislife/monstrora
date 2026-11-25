# Creature sprites

> **Summary.** Full-body front and back sprites for the 26 fixed creatures (3 starters, 20 monsters, 3 bosses), drawn in Gemini (web app, 25/11/2026) and cut locally. Combat shows the enemy's front and the active creature's back; monsters without a sprite (AI-generated) fall back to the layered Kenney parts in `../monstros/`.

Files are `<slug>_frente.webp` (front) and `<slug>_costas.webp` (back). The slug is the monster name lowercased, accents stripped, other characters turned into `_` (`slugCriatura` in `lib/ui/jogo/sprites_criaturas.dart`).

## Origin

One 2:1 sheet per creature, front view on the left and back view on the right, generated in Gemini with a montage of earlier sheets attached as the style reference. Prompt template:

> Same format and same art style as the attached reference sheets (thick dark cartoon outline, soft cel shading, cute chunky proportions, game creature for a cozy dungeon monster-taming game). New original creature: "<name>" — <description> Element: <element>. Main color: <color>. Design a creature that clearly reads as this name and description at a glance[; it is a BOSS: bigger, more imposing and detailed, but still cute and in the same style]. Wide 2:1 image, LEFT = full-body front view facing the viewer, RIGHT = full-body back view seen from directly behind (same pose and design from the back). Both views same size, feet on the same baseline, centered in their half. Plain flat pure white background, no ground, no shadow, no glow, no text, no labels, no other characters.

Name, description, element and color come from `../fallback.json` and `lib/game/iniciais.dart`. How to drive Gemini from the browser and pull the files: [gemini-navegador.md](../../docs/knowledge/gemini-navegador.md).

## Processing

1. Background removal: near-white pixels (every channel >= 255 - tol) touching the border become transparent; enclosed white holes larger than `hole_min` px become transparent only when the ring around them is dark (so eye and skull highlights stay). Mask eroded by 1 px and blurred by 1 px for a soft edge.
2. Each half cropped to its bounding box.
3. Downscaled to 512 px tall and saved as WebP q88 (2.5 MB for all 52).

Most sheets used tol 15 and hole_min 300. Exceptions: caranguejo_blindado 30/60, enguia_de_tomada 15/400, fantasma_do_wi_fi 4/0 (white body), pinguim_de_cachecol 8/0, geleira_real_de_cristal 6/300.
