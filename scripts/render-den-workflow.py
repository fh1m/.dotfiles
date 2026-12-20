#!/usr/bin/env python3
"""Render the README workflow loop and its reduced-motion overview with Pillow."""

from argparse import ArgumentParser
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

SIZE = (1120, 358)
STAGES = (
    ("01", "Scope", "Arete", "Select project, host, and the reviewed task."),
    ("02", "Run", "Homie", "Run with recorded inputs and resource limits."),
    ("03", "Inspect", "Receipt", "Compare artifacts and inspect the first failure."),
    ("04", "Keep", "Noesis", "Save the result, reasoning, and next check."),
)
INK = "#f4e8ef"
MUTED = "#bda8b6"
PINK = "#ff629e"


def render(font_path, active=None, progress=1):
    image = Image.new("RGB", SIZE, "#130e16")
    draw = ImageDraw.Draw(image)
    fonts = {size: ImageFont.truetype(font_path, size) for size in (15, 18, 21, 26, 44)}
    for x in range(24, SIZE[0], 24):
        for y in range(22, SIZE[1], 24):
            draw.point((x, y), fill="#392331")
    draw.text((44, 28), "DIGITAL DEN  /  ENGINEERING", font=fonts[18], fill=PINK)
    draw.text((43, 62), "Follow the work.", font=fonts[44], fill=INK)
    draw.text((1074, 83), "ARETE · HOMIE", anchor="ra", font=fonts[18], fill=MUTED)

    start, spacing = 44, 262
    centers = [start + index * spacing + 123 for index in range(len(STAGES))]
    draw.line((centers[0], 144, centers[-1], 144), fill="#603047", width=2)
    if active is not None:
        x = centers[max(0, active - 1)] + progress * (centers[active] - centers[max(0, active - 1)])
        draw.line((centers[0], 144, x, 144), fill=PINK, width=2)
        draw.ellipse((x - 4, 140, x + 4, 148), fill="#ffe0ed")

    for index, (number, label, owner, _) in enumerate(STAGES):
        left = start + index * spacing
        selected = active == index
        draw.rounded_rectangle(
            (left, 163, left + 245, 257),
            radius=11,
            fill="#331c2d" if selected else "#1e1621",
            outline=PINK if selected else "#58384d",
            width=2,
        )
        draw.text((left + 14, 174), number, font=fonts[15], fill=PINK)
        draw.text((left + 51, 172), label, font=fonts[26], fill=INK)
        draw.text((left + 51, 216), owner, font=fonts[18], fill=MUTED)
        x = centers[index]
        draw.ellipse((x - 3, 141, x + 3, 147), fill=PINK if selected else "#a65376")

    note = "Choose a host. Run a task. Inspect the receipt. Keep what you learned."
    if active is not None:
        note = STAGES[active][3]
    draw.line((44, 286, 1076, 286), fill="#533246", width=1)
    draw.text((44, 306), note, font=fonts[21], fill=INK)
    draw.text((1076, 308), "WORKFLOW", anchor="ra", font=fonts[15], fill=MUTED)
    return image


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--font", default="/usr/share/fonts/TTF/IosevkaNerdFont-Medium.ttf")
    parser.add_argument("--output", type=Path,
                        default=Path(__file__).resolve().parents[1] / "docs/assets/digital-den")
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    render(args.font).save(args.output / "den-workflow.webp", lossless=True)
    frames = []
    durations = []
    for active in range(len(STAGES)):
        count = 1 if active == 0 else 9
        for index in range(count):
            frames.append(render(args.font, active, (index + 1) / count))
            durations.append(1200 if index == count - 1 else 75)
    frames[0].save(args.output / "den-workflow.gif", save_all=True,
                   append_images=frames[1:], duration=durations, loop=0, optimize=True)


if __name__ == "__main__":
    main()
