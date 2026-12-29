#!/usr/bin/env python3
"""Lays the pictures from render-style-trials.mjs out on two sheets, with the numbers that made each one printed under it.

  python scripts/style-sheets.py style_trials 0_raw A_bleach_grit ...
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
import style_lab  # noqa: E402

PANEL = (1280, 720)
CAPTION, GAP, COLUMNS, KNOB_COLUMNS = 176, 24, 2, 3
PAPER, INK, FADED, AMBER = (22, 20, 19), (224, 216, 200), (150, 142, 128), (226, 185, 106)


def font(size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.load_default(size)


def knobs(draw: ImageDraw.ImageDraw, name: str, x: int, y: int) -> None:
    draw.text((x, y), name, font=font(30), fill=AMBER)
    cfg = style_lab.PRESETS[name]
    raw = style_lab.PRESETS["0_raw"]
    rows = -(-len(cfg) // KNOB_COLUMNS)
    wide = PANEL[0] // KNOB_COLUMNS
    for i, (knob, value) in enumerate(cfg.items()):
        at = (x + (i // rows) * wide, y + 42 + (i % rows) * 25)
        # A knob that's where 0_raw has it isn't doing anything.
        draw.text(at, f"{knob} = {value}", font=font(19), fill=FADED if value == raw[knob] else INK)


def sheet(folder: Path, view: str, presets: list[str], out: Path) -> None:
    rows = -(-len(presets) // COLUMNS)
    cell = (PANEL[0] + GAP, PANEL[1] + CAPTION + GAP)
    page = Image.new("RGB", (cell[0] * COLUMNS + GAP, cell[1] * rows + GAP), PAPER)
    draw = ImageDraw.Draw(page)
    for i, name in enumerate(presets):
        x, y = GAP + (i % COLUMNS) * cell[0], GAP + (i // COLUMNS) * cell[1]
        page.paste(Image.open(folder / f"{name}_{view}.png").convert("RGB").resize(PANEL, Image.Resampling.LANCZOS), (x, y))
        knobs(draw, name, x, y + PANEL[1] + 10)
    page.save(out, quality=93)
    print(out)


if __name__ == "__main__":
    where, names = Path(sys.argv[1]), sys.argv[2:]
    sheet(where, "wide", names, where / "CONTACT_SHEET_WIDE.jpg")
    sheet(where, "closeup", names, where / "CONTACT_SHEET_CLOSEUP.jpg")
