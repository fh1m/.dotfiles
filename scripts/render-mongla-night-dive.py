#!/usr/bin/env python3
"""Pack the offline Blender pool plates, mattes, and projected vehicle poses."""
import argparse
import json
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageFilter

HOME_FILES = Path(__file__).resolve().parents[1] / "home"
WALLPAPERS = HOME_FILES / "Pictures/wallpapers/sensei"
ASSETS = HOME_FILES / ".config/quickshell/sensei/assets/night-dive"
SCENES = {
    "launch": "night-dive-mangroves.jpg",
    "gate": "night-dive-survey.jpg",
    "target": "night-dive-dock.jpg",
    "trace": "night-dive-screenpad.jpg",
    "surface": "night-dive-surface.jpg",
}
CELL = (520, 290)
COLUMNS = 4


def validate_source(directory, motion):
    for stage in ("launch", "gate", "target", "surface"):
        shot = motion[stage]
        if len(shot["path"]) != 97 or not all(
            len(point) == 11 and point[2] > 0 and all(math.isfinite(value) for value in point)
            for point in shot["path"]
        ):
            raise ValueError(f"{stage}: invalid projected and world-space route")
        phases = [frame["phase"] for frame in shot["frames"]]
        if not phases or phases[0] != 0 or phases[-1] != 1 or phases != sorted(set(phases)):
            raise ValueError(f"{stage}: pose phases must span the shot in order")
        for item in shot["frames"]:
            if not (directory/item["file"]).is_file():
                raise FileNotFoundError(item["file"])
    for stage in SCENES:
        if not (directory/f"{stage}.png").is_file():
            raise FileNotFoundError(f"{stage}.png")


def pack_stage(directory, stage, data):
    rows = math.ceil(len(data["frames"])/COLUMNS)
    atlas = Image.new("RGBA", (CELL[0]*COLUMNS, CELL[1]*rows))
    placements = []
    for i, frame in enumerate(data["frames"]):
        with Image.open(directory/frame["file"]) as source:
            rgba = source.convert("RGBA")
        bounds = rgba.getchannel("A").getbbox()
        if not bounds:
            raise ValueError(f"Empty vehicle pose: {frame['file']}")
        rgba = rgba.crop(bounds)
        rgba.thumbnail(CELL, Image.Resampling.LANCZOS)
        scale = rgba.width/(bounds[2]-bounds[0])
        col, row = i % COLUMNS, i // COLUMNS
        atlas.alpha_composite(rgba, (col*CELL[0], row*CELL[1]))
        placements.append([
            frame["phase"], col*CELL[0], row*CELL[1], rgba.width, rgba.height,
            round((frame["x"]-bounds[0])*scale, 3), round((frame["y"]-bounds[1])*scale, 3),
            round(frame["distance"]/scale, 6),
        ])
    atlas.save(ASSETS/f"mission-{stage}.png", optimize=True)
    result = {"path": data["path"], "poses": placements}
    if "surface" in data:
        result["surface"] = data["surface"]
    return result


def grade(plate, stage):
    rgb = plate.convert("RGB")
    if stage == "trace":
        return rgb
    # Hold the brightest surface reflections below the bar without
    # flattening the tile, plumbing or vehicle contrast below them.
    red, green, blue = rgb.split()
    highlights = ImageChops.darker(red, ImageChops.darker(green, blue))
    highlights = highlights.point(lambda value: max(0, min(150, (value - 112) * 1.5)))
    falloff = Image.new("L", (1,rgb.height))
    falloff.putdata([round(255*max(0, 1 - y/(rgb.height*.35))) for y in range(rgb.height)])
    mask = ImageChops.multiply(highlights, falloff.resize(rgb.size))
    cooler = Image.merge("RGB", (red.point(lambda n:n*.49),
                                  green.point(lambda n:n*.68),
                                  blue.point(lambda n:n*.79)))
    return Image.composite(cooler,rgb,mask)


def pack_matte(directory):
    with Image.open(WALLPAPERS/SCENES["gate"]) as plate, Image.open(directory/"gate-matte.png") as matte:
        alpha = matte.getchannel("A").resize(plate.size, Image.Resampling.LANCZOS)
        bounds = alpha.getbbox()
        if not bounds:
            raise ValueError("Empty gate foreground matte")
        patch = plate.crop(bounds)
        patch.putalpha(alpha.crop(bounds))
        patch.save(ASSETS/"gate-front.png", optimize=True)
        return [bounds[0]/plate.width, bounds[1]/plate.height,
                patch.width/plate.width, patch.height/plate.height]


def pack_glints():
    with Image.open(WALLPAPERS/SCENES["gate"]) as plate:
        surface = plate.crop((0, 0, plate.width, round(plate.height*.33)))
        surface.thumbnail((960, 180), Image.Resampling.LANCZOS)
    luminance = surface.convert("L")
    reflection = ImageChops.subtract(luminance,luminance.filter(ImageFilter.GaussianBlur(7)))
    reflection = reflection.point(lambda value:min(132,value*4))
    fade = Image.new("L",(1,surface.height))
    fade.putdata([round(255*math.sin(math.pi*y/surface.height)**2) for y in range(surface.height)])
    reflection = ImageChops.multiply(reflection,fade.resize(surface.size))
    image = Image.new("RGBA",surface.size,(142,233,247))
    image.putalpha(reflection)
    image.save(ASSETS/"mission-glints.png", optimize=True)


def pack_shadow():
    size = 128
    alpha = bytes(round(105*math.exp(-5.6*((x/size*2-1)**2+(y/size*2-1)**2)))
                  for y in range(size) for x in range(size))
    shadow = Image.new("RGBA", (size,size), (2,14,24))
    shadow.putalpha(Image.frombytes("L", (size,size), alpha))
    shadow.save(ASSETS/"mission-shadow.png", optimize=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("render_directory", type=Path, help="Blender out/cinematic directory")
    directory = parser.parse_args().render_directory
    motion = json.loads((directory/"motion-source.json").read_text())
    validate_source(directory, motion)
    result = {}
    for stage, filename in SCENES.items():
        with Image.open(directory/f"{stage}.png") as plate:
            grade(plate,stage).save(WALLPAPERS/filename, quality=94, subsampling=0)
        if stage != "trace":
            result[stage] = pack_stage(directory, stage, motion[stage])
    result["gate"]["front"] = pack_matte(directory)
    trace_camera = directory/"trace-camera.json"
    result["trace"] = json.loads(trace_camera.read_text()) if trace_camera.exists() else motion["trace"]
    pack_shadow()
    pack_glints()
    (ASSETS/"mission.json").write_text(json.dumps(result,separators=(",",":"))+"\n")
