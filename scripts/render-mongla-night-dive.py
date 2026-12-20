#!/usr/bin/env python3
"""Draw the Den's night-dive scenes and the separate animated vehicle sprite."""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / 'home/Pictures/wallpapers/sensei'
OUT.mkdir(parents=True, exist_ok=True)


def scene(name, aspect, seed, chapter):
    rng = random.Random(seed)
    w, h = 1920, round(1920 / aspect)
    canvas = Image.new('RGB', (w, h))
    pen = ImageDraw.Draw(canvas)
    for y in range(h):
        z = y / h
        glow = math.exp(-((z - .31) / .26) ** 2)
        pen.line((0, y, w, y), fill=(5 + int(9*glow), 12 + int(26*glow), 27 + int(52*glow)))
    rays = Image.new("RGBA", (w, h))
    light = ImageDraw.Draw(rays)
    for idx in range(6):
        x = 470 + idx * 132
        light.polygon([(x, 0), (x + 13, 0), (x + 470, h*.69), (x + 410, h*.69)],
                      fill=(33, 85, 152, 22))
    canvas.paste(rays, mask=rays.getchannel("A"))
    for layer, fill in enumerate(('#132e55', '#102647', '#0c1c36', '#081328')):
        baseline = h * (.66 + .067 * layer)
        points = [(x, baseline + math.sin(x*.005+layer)*h*.053
                   + math.cos(x*.014+layer*2)*h*.022 + rng.randrange(-15,15))
                  for x in range(0, w + 40, 35)]
        pen.polygon(points + [(w,h), (0,h)], fill)
        pen.line(points, fill=('#20436a','#17365b','#12294c','#0e2141')[layer], width=2)
    for _ in range(400):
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
    canvas.resize((3840,h*2), Image.Resampling.LANCZOS).save(OUT/name,quality=93,subsampling=0)

def sprite():
    img=Image.new('RGBA',(480,210))
    d=ImageDraw.Draw(img)
    d.polygon([(33,89),(125,52),(325,52),(417,69),(450,98),(412,137),(124,145),(35,119)],
              fill='#314a79',outline='#8db2ed',width=3)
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
    for x in (151,299):
        d.ellipse((x,77,x+5,82),fill='#d4eaf8')
    target = Path(__file__).resolve().parents[1] / 'home/.config/quickshell/sensei/assets/night-dive/vehicle.png'
    target.parent.mkdir(parents=True, exist_ok=True)
    img.save(target)

if __name__ == '__main__':
    scene('night-dive-mangroves.jpg',16/9,731,'launch')
    scene('night-dive-survey.jpg',16/9,702,'survey')
    scene('night-dive-dock.jpg',16/9,209,'dock')
    scene('night-dive-screenpad.jpg',3840/1100,117,'survey')
    sprite()
