#!/usr/bin/env python3
"""Lays the pictures from render-style-trials.mjs out on two sheets, full size, with the twelve knobs behind each one printed under it.

  python scripts/vision-sheets.py style_trials 0_RAW_STOCK 1_CHADEISSON_MONOLITH ...
"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

PANEL = (1920, 1080)
CAPTION, GAP, COLUMNS, KNOB_COLUMNS = 200, 32, 2, 4
PAPER, INK, FADED, AMBER = (22, 20, 19), (224, 216, 200), (132, 125, 113), (226, 185, 106)


def font(size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.load_default(size)


def knobs(draw: ImageDraw.ImageDraw, name: str, values: dict, raw: dict, x: int, y: int) -> None:
    draw.text((x, y), name, font=font(40), fill=AMBER)
    shown = [(k, v) for k, v in values.items() if k != "mood"]
    rows = -(-len(shown) // KNOB_COLUMNS)
    for i, (knob, value) in enumerate(shown):
        at = (x + (i // rows) * (PANEL[0] // KNOB_COLUMNS), y + 60 + (i % rows) * 38)
        draw.text(at, f"{knob} = {value:g}", font=font(26), fill=FADED if value == raw.get(knob) else INK)


def sheet(folder: Path, view: str, names: list, values: dict, out: Path) -> None:
    rows = -(-len(names) // COLUMNS)
    cell = (PANEL[0] + GAP, PANEL[1] + CAPTION + GAP)
    page = Image.new("RGB", (cell[0] * COLUMNS + GAP, cell[1] * rows + GAP), PAPER)
    draw = ImageDraw.Draw(page)
    raw = values.get("0_RAW_STOCK", {"lens_fov": 72.0, "arch_massing": 1.0})
    for i, name in enumerate(names):
        x, y = GAP + (i % COLUMNS) * cell[0], GAP + (i // COLUMNS) * cell[1]
        picture = Image.open(folder / f"{name}_{view}.png").convert("RGB")
        if picture.size != PANEL:
            sys.exit(f"{name}_{view}.png is {picture.size}, and not {PANEL}")
        page.paste(picture, (x, y))
        knobs(draw, name, values.get(name, raw), raw, x, y + PANEL[1] + 14)
    page.save(out, quality=92)
    print(out)


if __name__ == "__main__":
    where, wanted = Path(sys.argv[1]), sys.argv[2:]
    numbers = json.loads((where / "vision_knobs.json").read_text(encoding="utf8"))
    sheet(where, "wide", wanted, numbers, where / "VISION_SHEET_WIDE.jpg")
    sheet(where, "closeup", wanted, numbers, where / "VISION_SHEET_CLOSEUP.jpg")
