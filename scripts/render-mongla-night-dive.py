#!/usr/bin/env python3
"""Draw SAUVC-inspired pool plates and pack the separately rendered Mongla sprite."""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HOME_FILES = Path(__file__).resolve().parents[1] / "home"
WALLPAPERS = HOME_FILES / "Pictures/wallpapers/sensei"
ASSETS = HOME_FILES / ".config/quickshell/sensei/assets/night-dive"


def pool_light(width, height, vanishing_x, focus_x, overhead):
    """Render perspective tiles and refracted light without a fog/noise layer."""
    x = np.linspace(0, 1, width, dtype=np.float32)[None, :]
    y = np.linspace(0, 1, height, dtype=np.float32)[:, None]
    yy = np.maximum(y - .18, .045)
    if overhead:
        u = (x + .12 * y) * 31
        v = (y - .14 * x) * 11
    else:
        u = (x - vanishing_x) * 24 / (yy + .29)
        v = np.where(y < .42, y * 28, 3.3 / (yy + .13))
    # Slightly varying tile colors and narrow recessed grout.
    grid = np.minimum(abs(np.sin(np.pi * u)), abs(np.sin(np.pi * v)))
    grout = np.clip((.085 - grid) * 15, 0, .71)
    tiles = np.sin(np.floor(u) * 38.17 + np.floor(v) * 67.19) * .028

    # Warped ridges approximate crossed caustics. These are narrow light
    # traces cast onto tiles, so the water reads clear at native resolution.
    warp = .65 * np.sin(v * 2.1 + .18 * u)
    ridge = abs(np.sin(1.19 * u + .95 * v + warp))
    crossed = abs(np.sin(.71 * u - 1.8 * v + .40 * np.sin(u * 1.44 + v)))
    refracted = np.maximum(0, .26 - np.minimum(ridge, crossed))**2 * 4.8
    spot = np.exp(-((x - focus_x) / .35)**2 - ((y - .70) / .55)**2)
    wall = np.where(y < .42, .63 + .19 * y, 1.0)
    shade = (.39 + spot * .66 + tiles) * wall * (1 - grout * .29)
    sheen = refracted * (.21 + spot * .57)
    if overhead:
        shade *= .89
    colors = np.stack((4 + shade * 14 + sheen * 29,
                       14 + shade * 95 + spot**2 * 14 + sheen * 92,
                       35 + shade * 150 - spot**2 * 9 + sheen * 83), axis=-1)
    return Image.fromarray(np.clip(colors, 0, 255).astype(np.uint8))


def pool_plate(name, ratio, chapter):
    w, h = 1920, round(1920 / ratio)
    overhead = chapter == "trace"
    focus = {"launch": .32, "gate": .55, "target": .74, "trace": .68}[chapter]
    vanish = {"launch": .73, "gate": .56, "target": .37, "trace": .42}[chapter]
    canvas = pool_light(w, h, vanish, focus, overhead)
    pen = ImageDraw.Draw(canvas)
    detail = Image.new("RGBA", (w, h))
    overlay = ImageDraw.Draw(detail)

    def point(x, y):
        return x*w, y*h

    def line(coords, color, width=1, draw=pen):
        draw.line([point(x,y) for x,y in coords], fill=color, width=width)

    def polygon(coords, color, draw=pen):
        draw.polygon([point(x,y) for x,y in coords], fill=color)

    if not overhead:
        line([(0,.419),(1,.419)], (5,29,66,160), 4, overlay)
        # Tapered lane stripe paint follows the perspective of the basin.
        for edge in (-.7,-.14,.43,1.1,1.69):
            polygon([(vanish+(edge-vanish)*.32,.422),
                     (vanish+(edge+.021-vanish)*.32,.422),(edge+.048,1.02),(edge,1.02)],
                    (3,31,81,164), overlay)
        # The pool edge and narrow surface from the low camera anchor
        # refraction at the pool boundary. Keep this quiet behind the bar.
        polygon([(0,0),(1,0),(1,.037),(.70,.041),(.43,.035),(0,.047)],
                (3,20,48,156),overlay)
        line([(0,.046),(.43,.035),(.70,.041),(1,.037)],(90,179,209,96),2,overlay)
        # Surface reflections stay in a slim band at the top of the frame.
        for i in range(177):
            x = ((i * 397) % 1951) / 1951
            y = .02 + (i * 57 % 83) / 830
            length = .009 + (i * 17 % 37) / 900
            line([(x,y),(x+length*.44,y+.006),(x+length,y-.003)],
                 (64,165,210,46+(i%6)*15),1+(i%5==0),overlay)
    else:
        for y in (.31,.78):
            polygon([(0,y),(1,y-.19),(1,y-.164),(0,y+.04)],(3,27,66,176),overlay)
    canvas.paste(detail, mask=detail.getchannel("A"))
    pen = ImageDraw.Draw(canvas)

    def floatline(y, start, end):
        n = round((end-start) * 94)
        for i in range(n):
            x = start + (end-start)*i/n
            y_at = y + .019 * (x - start)
            style = ("#ff8045","#ce4e2c","#ffd0a2") if i%15 < 5 else ("#86c5e6","#316caa","#ccecff")
            pen.rounded_rectangle((x*w,(y_at-.004)*h,(x+.009)*w,(y_at+.008)*h),
                                  radius=3,fill=style[0],outline=style[1],width=1)
            line([(x+.001,y_at-.004),(x+.007,y_at-.004)],style[2])

    if chapter == "launch":
        # Starting square marked by floats and a poolside aluminium ladder.
        floatline(.13, .04, .70)
        floatline(.16, .05, .43)
        line([(.05,.13),(.05,.16)],"#80b5ca",4)
        line([(.43,.15),(.43,.18)],"#80b5ca",4)
        for x in (.19,.242):
            line([(x-.024,.045),(x-.003,.064),(x,.095),(x,.55)],"#144273",14)
            line([(x-.024,.045),(x-.003,.064),(x,.095),(x,.55)],"#b6d8e5",7)
            line([(x+.001,.10),(x+.001,.54)],"#3275a4",2)
            for y in (.10,.545):
                pen.ellipse(((x-.009)*w,(y-.010)*h,(x+.010)*w,(y+.010)*h),
                            fill="#5c96ae",outline="#b9dbe9",width=2)
        for y in (.23,.32,.41,.50):
            line([(.19,y),(.242,y)],"#1b4777",13)
            line([(.19,y-.002),(.242,y-.002)],"#b7d9e7",6)
    if chapter == "gate":
        # Red port and green starboard markings follow the navigation task.
        x1,x2,y1,y2 = .53,.79,.33,.79
        for x in (x1,x2):
            pen.ellipse(((x-.05)*w,(y2-.011)*h,(x+.044)*w,(y2+.024)*h), fill="#075184")
        for x,color in ((x1,"#fb544e"),(x2,"#5bdaba")):
            line([(x+.012,y1+.01),(x+.012,y2)],"#0e416c",24)
            line([(x,y1),(x,y2)],"#79a9c3",24)
            for j in range(6):
                y = y1 + j*(y2-y1)/6
                line([(x,y),(x,y+.037)],color,24)
            line([(x-.005,y1+.006),(x-.005,y2-.002)],"#cde4ed",3)
            line([(x-.023,y2),(x+.035,y2)],"#90b1c4",10)
            for y in (y1+.012,y2-.021):
                pen.ellipse(((x-.0026)*w,(y-.005)*h,(x+.0026)*w,(y+.005)*h),
                            fill="#27466a",outline="#dae5ea")
            for dx in (-.017,.024):
                pen.ellipse(((x+dx-.002)*w,(y2-.004)*h,(x+dx+.002)*w,(y2+.004)*h),
                            fill="#325874")
        line([(x1,y1),(x2,y1)],"#8cb4cf",22)
        line([(x1,y1-.007),(x2,y1-.007)],"#e4edf0",3)
        x,y = .32,.83
        pen.ellipse(((x-.033)*w,(y-.010)*h,(x+.038)*w,(y+.016)*h), fill="#135884")
        line([(x,y),(x,y-.22)],"#d6532d",17)
        line([(x-.003,y-.009),(x-.003,y-.216)],"#ffad5e",5)
        pen.ellipse(((x-.005)*w,(y-.229)*h,(x+.005)*w,(y-.208)*h),fill="#ffd28e")

    if chapter in ("target","trace"):
        mat = [(.29,.78),(.856,.68),(.954,.82),(.35,.94)]
        polygon([(x+.012,y+.016) for x,y in mat],"#0b5574")
        polygon(mat,"#166a70")
        line(mat+[mat[0]],"#82cc9e",4)
        for i in range(1,8):
            x=.29+(.856-.29)*i/8
            line([(x,.78-.10*i/8),(x+.06,.94-.12*i/8)],"#247e82")
        for x,y,color,lip,inside,shade in (
            (.43,.78,"#a92d3c","#ff7560","#42192e","#69253c"),
            (.57,.753,"#b03042","#ff7d6c","#441a35","#65254a"),
            (.71,.727,"#c03943","#ff8c70","#4c1a32","#71273f"),
            (.843,.702,"#225bab","#82cbff","#09264c","#154482"),
        ):
            r = .042
            top = y if overhead else y - .061
            pen.ellipse(((x-r)*w,(y-.023)*h,(x+r*1.7)*w,(y+.038)*h),fill="#08526e")
            if not overhead:
                pen.rectangle(((x-r)*w, top*h,(x+r)*w,y*h),fill=color)
                pen.ellipse(((x-r)*w,(y-.032)*h,(x+r)*w,(y+.032)*h),fill=color)
                pen.rectangle(((x+r*.48)*w, top*h,(x+r)*w,y*h),fill=shade)
                line([(x-r*.68,top),(x-r*.68,y)],lip,4)
            r_y = .054 if overhead else .033
            pen.ellipse(((x-r)*w,(top-r_y)*h,(x+r)*w,(top+r_y)*h),
                        fill=inside,outline=lip,width=6)
            if not overhead:
                for band in (.16,.83):
                    band_y = top + (y-top)*band
                    pen.arc(((x-r)*w,(band_y-.029)*h,(x+r)*w,(band_y+.029)*h),
                            0,180,fill=shade,width=3)
            if x == .71:
                pen.ellipse(((x-.007)*w,(top-.011)*h,(x+.007)*w,(top+.011)*h),fill="#f8db94")

    full = canvas.resize((3840,h*2),Image.Resampling.LANCZOS)
    full.save(WALLPAPERS/name, quality=94, subsampling=0)
    if chapter == "gate":
        # Foreground post matte lets the vehicle pass behind the near side.
        clip = (.518,.317,.553,.801)
        bounds = tuple(round(value * (full.width if i%2==0 else full.height))
                       for i,value in enumerate(clip))
        matte = Image.new("L",(w,h))
        mask = ImageDraw.Draw(matte)
        mask.line((.542*w,.34*h,.542*w,.79*h), fill=255, width=24)
        mask.line((.53*w,.33*h,.53*w,.79*h), fill=255, width=24)
        patch = full.crop(bounds)
        patch.putalpha(matte.resize(full.size,Image.Resampling.LANCZOS).crop(bounds))
        patch.save(ASSETS/"gate-front.png",optimize=True)


def pack_vehicle(render):
    """Crop the RAEA alpha mat and leave stable transparent sprite padding."""
    vehicle = Image.open(render).convert("RGBA")
    bounds = vehicle.getchannel("A").getbbox()
    if bounds is None:
        raise ValueError("RAEA vehicle render is transparent")
    vehicle = vehicle.crop(bounds)
    vehicle.thumbnail((858,365),Image.Resampling.LANCZOS)
    sprite = Image.new("RGBA",(960,420))
    sprite.alpha_composite(vehicle,((sprite.width-vehicle.width)//2,(sprite.height-vehicle.height)//2))
    sprite.save(ASSETS/"vehicle.png",optimize=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--vehicle-render",type=Path,help="Transparent RAEA model render")
    args = parser.parse_args()
    pool_plate("night-dive-mangroves.jpg",16/9,"launch")
    pool_plate("night-dive-survey.jpg",16/9,"gate")
    pool_plate("night-dive-dock.jpg",16/9,"target")
    pool_plate("night-dive-screenpad.jpg",3840/1100,"trace")
    if args.vehicle_render:
        pack_vehicle(args.vehicle_render)
