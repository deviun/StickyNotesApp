#!/usr/bin/env python3
"""Рисует иконку StickyNotes и собирает AppIcon.icns."""

from __future__ import annotations

import subprocess
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
RESOURCES = ROOT / "Resources"
MASTER_SIZE = 2048
BASE = 1024.0
SCALE = MASTER_SIZE / BASE


def s(value: float) -> int:
    return int(round(value * SCALE))


def diagonal_gradient(
    size: int,
    start: tuple[int, int, int, int],
    end: tuple[int, int, int, int],
) -> Image.Image:
    x = np.linspace(0.0, 1.0, size, dtype=np.float32)[None, :]
    y = np.linspace(0.0, 1.0, size, dtype=np.float32)[:, None]
    t = np.clip(x * 0.58 + y * 0.42, 0.0, 1.0)[:, :, None]

    begin = np.array(start, dtype=np.float32)[None, None, :]
    finish = np.array(end, dtype=np.float32)[None, None, :]
    pixels = np.clip(begin + (finish - begin) * t, 0, 255).astype(np.uint8)

    return Image.fromarray(pixels, "RGBA")


def clipped_alpha(layer: Image.Image, mask: Image.Image) -> Image.Image:
    result = layer.copy()
    result.putalpha(ImageChops.multiply(result.getchannel("A"), mask))
    return result


def draw_icon() -> Image.Image:
    canvas = Image.new("RGBA", (MASTER_SIZE, MASTER_SIZE), (0, 0, 0, 0))

    bounds = [s(100), s(100), s(924), s(924)]
    radius = s(190)

    # Мягкая тень под стикером.
    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    shadow_draw = ImageDraw.Draw(shadow)
    shadow_draw.rounded_rectangle(
        [s(100), s(116), s(924), s(938)],
        radius=radius,
        fill=(94, 64, 2, 112),
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(s(34)))
    canvas = Image.alpha_composite(canvas, shadow)

    # Маска самой бумажки.
    mask = Image.new("L", canvas.size, 0)
    mask_draw = ImageDraw.Draw(mask)
    mask_draw.rounded_rectangle(bounds, radius=radius, fill=255)

    # Жёлтый градиент.
    paper = diagonal_gradient(
        MASTER_SIZE,
        (255, 249, 205, 255),
        (246, 195, 50, 255),
    )
    paper.putalpha(mask)
    canvas = Image.alpha_composite(canvas, paper)

    # Широкий блик в левом верхнем углу.
    x = np.linspace(0.0, 1.0, MASTER_SIZE, dtype=np.float32)[None, :]
    y = np.linspace(0.0, 1.0, MASTER_SIZE, dtype=np.float32)[:, None]
    glow = np.clip(1.25 - (x * 1.15 + y * 0.95), 0.0, 1.0) ** 1.7
    alpha = (glow * 118).astype(np.uint8)

    sheen_pixels = np.zeros((MASTER_SIZE, MASTER_SIZE, 4), dtype=np.uint8)
    sheen_pixels[..., :3] = 255
    sheen_pixels[..., 3] = alpha
    sheen = Image.fromarray(sheen_pixels, "RGBA").filter(
        ImageFilter.GaussianBlur(s(22))
    )
    sheen = clipped_alpha(sheen, mask)
    canvas = Image.alpha_composite(canvas, sheen)

    # Тонкий светлый кант.
    rim = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    rim_draw = ImageDraw.Draw(rim)
    rim_draw.rounded_rectangle(
        [s(104), s(104), s(920), s(920)],
        radius=s(186),
        outline=(255, 255, 255, 125),
        width=s(3),
    )
    rim = rim.filter(ImageFilter.GaussianBlur(s(1.2)))
    rim = clipped_alpha(rim, mask)
    canvas = Image.alpha_composite(canvas, rim)

    # Строки заметки.
    lines = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    lines_draw = ImageDraw.Draw(lines)
    for line in (
        [s(276), s(366), s(700), s(436)],
        [s(276), s(476), s(620), s(546)],
        [s(276), s(586), s(532), s(656)],
    ):
        lines_draw.rounded_rectangle(
            line,
            radius=s(35),
            fill=(73, 56, 24, 225),
        )

    canvas = Image.alpha_composite(canvas, lines)
    return canvas


def build() -> None:
    RESOURCES.mkdir(parents=True, exist_ok=True)

    master = draw_icon()
    preview = master.resize((1024, 1024), Image.LANCZOS)
    preview.save(RESOURCES / "AppIcon.png")

    targets = {
        "icon_16x16.png": 16,
        "icon_16x16@2x.png": 32,
        "icon_32x32.png": 32,
        "icon_32x32@2x.png": 64,
        "icon_128x128.png": 128,
        "icon_128x128@2x.png": 256,
        "icon_256x256.png": 256,
        "icon_256x256@2x.png": 512,
        "icon_512x512.png": 512,
        "icon_512x512@2x.png": 1024,
    }

    with tempfile.TemporaryDirectory() as temporary:
        iconset = Path(temporary) / "AppIcon.iconset"
        iconset.mkdir()

        for name, size in targets.items():
            resized = master.resize((size, size), Image.LANCZOS)
            resized.save(iconset / name)

        subprocess.run(
            [
                "iconutil",
                "-c",
                "icns",
                str(iconset),
                "-o",
                str(RESOURCES / "AppIcon.icns"),
            ],
            check=True,
        )

    print(RESOURCES / "AppIcon.icns")


if __name__ == "__main__":
    build()
