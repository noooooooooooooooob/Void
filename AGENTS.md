# Project Void art direction

- Keep the current Hongyeon sprite, its lighting maps, emission and animation data unchanged. Use the idle art in `Art/characters/hongyeon/idle/` as the visual reference for shape, proportions, outline weight and pixel density.
- Author every background layer at **640 × 360** and every character animation frame at **64 × 64**. A legacy sheet can store doubled pixels. Hongyeon's existing 128 px atlas cells are a 2× nearest-neighbor copy of her 64 px art.
- Keep the pivot at the bottom center between the feet. Use nearest-neighbor sampling and check at native size and in the game. One art pixel spans three display pixels at 1920 × 1080.
- Before drawing or describing a named character, check the project's Google Drive character guide, design sheet and battle sprites against the unlit in-game sheet. Check hair and eye color, silhouette, clothing, accessories and weapons. Scene lighting can tint colors. If references disagree or are missing, identify the uncertainty before changing the design.
- Serian has pale silver-white hair, a braid with a yellow bow, curled brown horns, blue eyes, round glasses, a yellow fleece-trimmed coat, a dark work apron and a banded hammer. Check `Art/characters/serian/serian_sheet.png` and the Serian design and battle sheets in Drive.
- Use `Scenes/previews/shrine_garden_battle.tscn` with F6 to check the garden. Verify the party at noon, dusk and midnight. Keep scene-specific art separate from shared unit resources.
