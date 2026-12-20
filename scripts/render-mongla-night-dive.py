#!/usr/bin/env python3
"""Draw the Den's night-dive scenes and the separate animated vehicle sprite."""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[1] / 'home/Pictures/wallpapers/sensei'
OUT.mkdir(parents=True, exist_ok=True)


def scene(name, aspect, seed, chapter):
    rng = random.Random(seed)
    w, h = 1920, round(1920 / aspect)
    canvas = Image.new('RGB', (w, h))
    pen = ImageDraw.Draw(canvas)
    for y in range(h):
        z = y / h
        glow = math.exp(-((z - .24) / .30) ** 2)
        pen.line((0, y, w, y), fill=(4 + int(9*glow), 9 + int(29*glow), 20 + int(49*glow)))
    # Draw through a low-resolution light field once at build time. The
    # wallpaper itself is a single opaque texture on the desktop.
    bloom = Image.new("RGBA", (w, h))
    light = ImageDraw.Draw(bloom)
    focus = {"launch": .24, "survey": .67, "dock": .84}[chapter]
    for size, blue, alpha in ((.40, (36, 78, 155), 44),
                               (.24, (59, 112, 178), 37),
                               (.11, (56, 131, 170), 34)):
        light.ellipse((w*(focus-size),-h*.15,w*(focus+size),h*(.18+size)),
                      fill=(*blue, alpha))
    canvas.paste(bloom, mask=bloom.getchannel("A").filter(ImageFilter.GaussianBlur(76)))
    rays = Image.new("RGBA", (w, h))
    light = ImageDraw.Draw(rays)
    for idx in range(7):
        x = w*focus - 310 + idx * 99
        light.polygon([(x, -10), (x + 13, -10), (x - 265, h*.74), (x - 399, h*.74)],
                      fill=(90, 143, 190, 8 + (idx % 3) * 5))
    canvas.paste(rays, mask=rays.getchannel("A").filter(ImageFilter.GaussianBlur(10)))
    # Distant layers of current carry the eye through the three chapters.
    currents = Image.new("RGBA", (w, h))
    flow = ImageDraw.Draw(currents)
    for idx in range(11):
        y0 = h*(.12 + idx*.049)
        points = [(x, y0 + h*.033*math.sin(x/219 + idx*.2)
                   + h*.016*math.sin(x/113 - idx*.26)) for x in range(0,w+8,8)]
        flow.line(points, fill=(90,155,196,14 + (idx % 4)*3),width=1+(idx%5==0))
    canvas.paste(currents, mask=currents.getchannel("A"))
    for layer, fill in enumerate(('#132e55', '#102647', '#0c1c36', '#081328')):
        baseline = h * (.66 + .067 * layer)
        points = [(x, baseline + math.sin(x*.005+layer)*h*.053
                   + math.cos(x*.014+layer*2)*h*.022 + rng.randrange(-15,15))
                  for x in range(0, w + 40, 35)]
        pen.polygon(points + [(w,h), (0,h)], fill)
        pen.line(points, fill=('#20436a','#17365b','#12294c','#0e2141')[layer], width=2)
    for _ in range(270):
        x, y = rng.randrange(w), rng.randrange(round(h*.89))
        r = rng.choice((1, 1, 2))
        pen.ellipse((x,y,x+r,y+r), fill=rng.choice(('#294c73','#365981','#587b9b','#20476c')))
    for i in range(7):
        points = [(x, h*(.84+i*.027) + math.sin(x/165+i*.24)*h*.022)
                  for x in range(0,w+6,6)]
        pen.line(points, fill=('#1d3a60' if i % 3 == 0 else '#12294a'), width=1)

    def branch(x, y, length, angle, level, color):
        end = (x+math.cos(angle)*length, y+math.sin(angle)*length)
        pen.line((x,y,*end), fill=color, width=level*level+2)
        if level == 0:
            radius = rng.randrange(4,14)
            x,y=end
            pen.polygon([(x-radius,y), (x,y-radius), (x+radius,y-4),(x+4,y+radius)],
                        fill=rng.choice(('#375486','#4e65a3','#65529a','#b85088','#5169a3')))
            return
        for offset in (-.61,.16,.71):
            branch(*end,length*rng.uniform(.51,.71),angle+offset,level-1,color)

    if chapter == 'launch':
        for x, k in ((-85,.82), (35,.68), (1930,.72)):
            branch(x,-h*.12,h*.60*k,math.pi*(.36 if x<w/2 else .66),4,'#071123')
        for x,k in ((40,.44),(1900,.49)):
            branch(x,h*1.04,h*k,-math.pi*(.40 if x<w/2 else .62),4,'#060d1e')
        x,y=530,h*.62
        pen.polygon([(x-90,y+20),(x+45,y-1),(x+114,y+13),(x+42,y+28)],'#101e37')
        pen.line((x-81,y+17,x+47,y-3,x+111,y+13),fill='#476a9a',width=3)
        pen.ellipse((x+26,y+5,x+31,y+10),fill='#f38bb1')
    elif chapter == 'survey':
        # The simulator's gate, acoustic drum and flare are a visual sequence.
        x, y = 983, h*.65
        gate_height = min(129, h*.25)
        pen.line((x-69,y,x-69,y-gate_height,x+69,y-gate_height,x+69,y),
                 fill='#25466b', width=10)
        pen.line((x-65,y-gate_height+3,x+65,y-gate_height+3), fill='#7ba4c7', width=2)
        for post in (x-69, x+69):
            pen.line((post-4,y-13,post+4,y-13), fill='#e0ab8b', width=3)

        x,y = 1445, h*.61
        a = min(105,h*.20)
        for i in range(8):
            t = i*math.tau/8+math.pi/8
            u = (i+1)*math.tau/8+math.pi/8
            p=(x+a*math.cos(t),y+a*math.sin(t))
            q=(x+a*math.cos(u),y+a*math.sin(u))
            pen.line((*p,*q), fill='#142d50', width=17)
            pen.line((*p,*q), fill='#6b93b8', width=3)
            pen.ellipse((p[0]-4,p[1]-4,p[0]+4,p[1]+4),fill='#ed80ad')
        drum_y = h*.705
        pen.rounded_rectangle((1426,drum_y,1464,drum_y+32),radius=5,
                              fill='#8b3556',outline='#bd6988',width=2)
        pen.ellipse((1426,drum_y-4,1464,drum_y+9),fill='#b85e83')
        pen.ellipse((1441,drum_y,1449,drum_y+5),fill='#f1b3be')
        pen.line((1602,h*.69,1605,h*.59),fill='#bd895a',width=5)
        pen.ellipse((1598,h*.585-6,1610,h*.585+6),fill='#e8bc83')
        for x,k in ((85,.42),(1830,.42)):
            branch(x,h*.99,h*k,-math.pi*.51,4,'#091328')
    else:
        y=h*.54
        pen.polygon([(1390,y+55),(1460,y-39),(1690,y-39),(1775,y+52),
                     (1775,h*.84),(1390,h*.84)],'#0a1528')
        for x in (1410,1735):
            pen.line((x,y+18,x,h*.85),fill='#294a70',width=8)
        pen.line((1390,y+54,1460,y-40,1690,y-40,1775,y+53),fill='#456995',width=3)
        for x in (1480,1532,1584,1636,1688):
            pen.rectangle((x,y-14,x+24,y-8), fill='#769dbf')
        for x,k in ((110,.55),(1930,.58)):
            branch(x,h*1.04,h*k,-math.pi*(.43 if x<w/2 else .68),4,'#060d1e')
    # Foreground reed clusters create a dark frame without competing with windows.
    for edge in (0, w):
        for _ in range(16):
            base = edge + (1 if edge == 0 else -1)*rng.randrange(17, 300)
            length = h*rng.uniform(.025,.19)
            lean = rng.uniform(-.4,.6)*length
            stem = [(base + lean*(step/10)**1.7, h+5 - length*step/10) for step in range(11)]
            shade = rng.choice(("#061122", "#0a1831", "#102744"))
            pen.line(stem, fill=shade, width=rng.randrange(2,6))
            if length > h*.07:
                x,y = stem[-2]
                pen.polygon([(x,y),(x+11,y-3),(x+18,y-16),(x+3,y-11)],fill=shade)
    canvas.resize((3840,h*2), Image.Resampling.LANCZOS).save(OUT/name,quality=93,subsampling=0)

def sprite():
    img=Image.new('RGBA',(480,210))
    d=ImageDraw.Draw(img)
    d.polygon([(33,89),(125,52),(325,52),(417,69),(450,98),(412,137),(124,145),(35,119)],
              fill='#314a79',outline='#8db2ed',width=3)
    d.polygon([(43,96),(120,89),(102,125),(44,117),(23,129),(20,104)],
              fill='#213859',outline='#88a3ca',width=2)
    d.polygon([(108,122),(152,131),(170,163),(126,155),(101,141)],
              fill='#1a2c46',outline='#608ab8',width=2)
    d.polygon([(322,124),(402,105),(422,122),(395,144),(349,149)],
              fill='#243b5d',outline='#759dc5',width=2)
    d.line((60,118,100,123,142,136,312,137,380,126),fill='#9ca9cb',width=2)
    d.polygon([(44,92),(127,61),(321,61),(413,79),(438,100),(371,107),(91,106)],
              fill='#709cd2')
    d.polygon([(129,63),(313,64),(346,94),(303,117),(144,114),(106,90)],
              fill='#10203d',outline='#9db9ea',width=2)
    d.rounded_rectangle((146,72,309,103),radius=6,fill='#1c355d',outline='#608dc4',width=2)
    for x in (125,335):
        d.ellipse((x-24,97,x+24,131),fill='#080f20',outline='#729dce',width=3)
        d.line((x-13,106,x+13,123),fill='#526b94',width=3)
        d.line((x+13,106,x-13,123),fill='#526b94',width=3)
    d.polygon([(164,129),(305,127),(327,158),(150,161)],
              fill='#12253e',outline='#5681b7',width=3)
    d.line((53,105,91,108),fill='#ed76a5',width=8)
    d.line((394,101,440,98),fill='#a9e1f3',width=7)
    # A pressure housing, camera port, thruster hubs and fasteners lend the
    # silhouette machinery without turning the vehicle into a CAD rendering.
    d.rounded_rectangle((166,62,307,88),radius=12,fill='#486896',outline='#8db5e1',width=2)
    for x in (179,290):
        d.line((x,64,x,85),fill='#b3c7dc',width=2)
    d.rounded_rectangle((199,67,269,83),radius=3,fill='#172a45')
    d.rounded_rectangle((368,78,417,105),radius=8,fill='#1a2e4c',outline='#a1beda',width=2)
    d.ellipse((386,83,403,100),fill='#0e1829',outline='#7acbe1',width=2)
    d.ellipse((395,85,399,89),fill='#c8eff2')
    for x in (125,335):
        d.ellipse((x-4,110,x+4,118),fill='#a0b8d3',outline='#142b43',width=1)
    for x in (164,179,295,310):
        d.ellipse((x-2,143,x+2,147),fill='#92acc5')
    d.line((205,152,281,151),fill='#406a91',width=2)
    for x in range(205,278,8):
        d.line((x,137,x-3,145),fill='#081726',width=2)
    for x in (86,106,353,373):
        d.ellipse((x,97,x+4,101),fill='#bed1e5')
    d.line((409,100,437,97),fill='#a8e0f4',width=2)
    d.line((55,113,95,117),fill='#ccaa88',width=2)
    for x in (151,299):
        d.ellipse((x,77,x+5,82),fill='#d4eaf8')
    target = Path(__file__).resolve().parents[1] / 'home/.config/quickshell/sensei/assets/night-dive/vehicle.png'
    target.parent.mkdir(parents=True, exist_ok=True)
    img.save(target)

    lamp = Image.new('RGBA', (256, 92))
    for x in range(lamp.width):
        spread = 5 + 36 * x / lamp.width
        for y in range(lamp.height):
            distance = abs(y - lamp.height / 2) / spread
            alpha = 84 * (1 - x / lamp.width)**1.6 * math.exp(-3.6 * distance**2)
            lamp.putpixel((x, y), (129, 183, 230, int(alpha)))
    lamp.save(target.with_name('light.png'))

if __name__ == '__main__':
    scene('night-dive-mangroves.jpg',16/9,731,'launch')
    scene('night-dive-survey.jpg',16/9,702,'survey')
    scene('night-dive-dock.jpg',16/9,209,'dock')
    scene('night-dive-screenpad.jpg',3840/1100,117,'survey')
    sprite()
