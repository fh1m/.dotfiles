#!/usr/bin/env python3
"""Draw the Den's night-dive scenes and the separate animated vehicle sprite."""
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[1] / 'home/Pictures/wallpapers/sensei'
OUT.mkdir(parents=True, exist_ok=True)


def scene(name, aspect, seed, chapter):
    """Four compositions from a single dive, drawn as opaque wallpaper plates."""
    rng = random.Random(seed)
    w, h = 1920, round(1920 / aspect)
    canvas = Image.new('RGB', (w, h))
    pen = ImageDraw.Draw(canvas)
    focal_x = {'launch': .29, 'survey': .69, 'dock': .79, 'trace': .58}[chapter]
    for y in range(h):
        t = y / h
        brightness = math.exp(-((t - .37) / .34)**2)
        pen.line((0,y,w,y), fill=(5+int(12*brightness),12+int(21*brightness),24+int(37*brightness)))
    def glow(bounds, tint, strength, falloff):
        mask = Image.new('L', (w,h))
        ImageDraw.Draw(mask).ellipse(bounds,fill=strength)
        canvas.paste(tint, (0,0,w,h), mask.filter(ImageFilter.GaussianBlur(falloff)))

    x = w*focal_x
    glow((x-w*.23,-h*.28,x+w*.23,h*.71),(43,116,200),111,123)
    glow((x-w*.12,-h*.13,x+w*.14,h*.53),(89,192,229),77,107)
    glow((x-w*.50,h*.51,x-w*.15,h*1.2),(64,31,111),83,115)
    if chapter == 'dock':
        glow((x-150,h*.28,x+290,h*.87),(244,82,118),93,95)
    if chapter == 'survey':
        glow((w*.58,h*.50,w*.88,h*.83),(45,191,208),81,75)

    def silhouette(points, color):
        pen.polygon(points + [(w,h),(0,h)], fill=color)

    def tree(x, y, size):
        trunk = '#0a1322'
        canopy = '#111e2b'
        pen.line((x,y,x-3,y-size*.72,x-17,y-size),fill=trunk,width=5)
        for end in (-1,-.55,.55,1):
            pen.line((x,y-size*.43,x+end*size*.26,y-size*.86),fill=trunk,width=3)
            pen.line((x,y-size*.22,x+end*size*.35,y+size*.03),fill=trunk,width=2)
        for _ in range(35):
            a = rng.uniform(-.49,.49)*size
            b = rng.uniform(-.26,.17)*size
            if (a/(.5*size))**2 + (b/(.27*size))**2 > 1:
                continue
            r = rng.uniform(.07,.15)*size
            pen.ellipse((x+a-r,y-size+b-r,x+a+r,y-size+b+r),fill=canopy)

    if chapter == 'launch':
        # Pasur at blue hour. The shoreline ends on the left to leave
        # the direction of travel legible across the display.
        waterline = int(h*.27)
        for y in range(waterline):
            t = y / waterline
            pen.line((0,y,w,y),fill=(int(13+13*t),int(24+25*t),int(44+40*t)))
        moon_x = w*.31
        pen.ellipse((moon_x-19,waterline-139,moon_x+19,waterline-101),fill='#c6e9e7')
        for _ in range(90):
            x = rng.randrange(w)
            y = rng.randrange(20,waterline-30)
            pen.point((x,y),fill=rng.choice(('#647b97','#7b91a6','#455e7d')))
        ridge = [(0,waterline),(120,waterline-32),(255,waterline-21),(408,waterline-4),
                 (600,waterline+5),(0,waterline+17)]
        pen.polygon(ridge,fill='#0a1524')
        for x in (14,56,109,160,219,271,329):
            tree(x,waterline-5,rng.randrange(36,84))
        # Small warm blossoms washed by moonlight, following the shoreline
        # branches instead of distributing accents evenly across the image.
        for pocket_x,pocket_y,spread in ((28,waterline-67,26),(109,waterline-88,26),
                                          (168,waterline-65,20),(230,waterline-54,17)):
            for _ in range(73):
                px=pocket_x+rng.gauss(0,spread)
                py=pocket_y+rng.gauss(0,spread*.45)
                size=rng.uniform(1,5)
                pen.ellipse((px,py,px+size*1.8,py+size*.7),
                            fill=rng.choice(('#3a284c','#5b315e','#7d406c','#b5648e')))
        for i in range(42):
            y = waterline+3+i*2
            half_width = rng.randrange(8,32) + i*2.3
            center = moon_x + rng.randrange(-21,21)
            pen.line((center-half_width,y,center+half_width,y),fill=rng.choice(('#506f87','#345675','#46677e')))
        # A narrow survey boat, deck lights and a winch above the dive track.
        x,y = w*.71,waterline-1
        pen.polygon([(x-95,y-5),(x+75,y-5),(x+53,y+14),(x-64,y+14)],fill='#09121e')
        pen.polygon([(x-42,y-5),(x-32,y-28),(x+16,y-28),(x+29,y-5)],fill='#172639')
        pen.line((x+47,y-5,x+48,y-58,x+72,y-49),fill='#527089',width=2)
        for px in (-25,-8,9,68):
            pen.rounded_rectangle((x+px,y-19,x+px+7,y-14),radius=1,fill='#e8bd83')
        for i in range(7):
            pen.line((x-63+i*10,y+18+i*3,x+52-i*7,y+18+i*3),fill='#294459')

    if chapter in ('survey','trace'):
        # A drowned channel. Fine sediment contours describe continuous
        # terrain under the transect instead of floating geometry.
        floor = lambda x: h*(.79+.055*math.sin(x/185)+.07*math.cos(x/397))
        for layer in range(3):
            shift = layer*h*.078
            ridge = [(x,floor(x)+shift+h*.019*math.sin(x/51 + layer)) for x in range(0,w+16,16)]
            silhouette(ridge,('#152d41','#112336','#091725')[layer])
        for i in range(25):
            depths = [(x,floor(x)+i*h*.01+h*.011*math.sin(x/66+i*.21)) for x in range(0,w+8,8)]
            pen.line(depths,fill=('#2b4760' if i%6==0 else '#172e43'))
        for _ in range(420):
            x = rng.randrange(w); y = floor(x)+rng.uniform(-h*.006,h*.24)
            length = rng.uniform(1,8)
            pen.line((x,y,x+length,y+1),fill=rng.choice(('#1d3245','#254059','#33546a')))
        x,y = w*.76,h*.705
        # A moored acoustic transponder and a faint diagonal mooring cable.
        pen.line((x-96,floor(x-96),x,y+18),fill='#58778b',width=1)
        pen.rounded_rectangle((x-10,y-12,x+10,y+20),radius=5,fill='#a66c55',outline='#d19e72',width=2)
        pen.rectangle((x-9,y+1,x+9,y+5),fill='#322c36')
        pen.ellipse((x-5,y-12,x+5,y-8),fill='#ebca9e')
    else:
        floor = [(x,h*(.81+.04*math.sin(x/201))) for x in range(0,w+16,16)]
        silhouette(floor,'#101d2b')
        for i in range(12):
            profile = [(x,h*(.82+i*.019+.04*math.sin(x/201+i*.19))
                        +h*.009*math.cos(x/62+i*.51)) for x in range(0,w+12,12)]
            pen.line(profile,fill=('#1f3548' if i%4==0 else '#142638'))
        for _ in range(240):
            x = rng.randrange(w)
            y = h*(.83+.04*math.sin(x/201)+rng.uniform(0,.18))
            length = rng.randrange(1,8)
            pen.line((x,y,x+length,y),fill=rng.choice(('#283d4d','#203140','#192c3c')))

    if chapter == 'dock':
        # Recovery under the blue-hour pier. Trusses, pilings, wet ladders
        # and hooded lamps give the right-hand frame a grounded scale.
        deck_y = h*.23
        pen.polygon([(w*.45,deck_y),(w,deck_y-24),(w,deck_y+52),(w*.45,deck_y+15)],fill='#091522')
        for i,x in enumerate((w*.57,w*.72,w*.88,w*.975)):
            foot = h*(.86-i*.029)
            pen.polygon([(x-16,deck_y),(x+17,deck_y),(x+25,foot),(x-22,foot)], fill='#101e2c')
            pen.line((x+11,deck_y+30,x+17,foot),fill='#385364',width=4)
            pen.line((x+5,deck_y+h*.13,x+w*.14,foot-h*.14),fill='#1f3547',width=8)
            for n in range(5):
                py = foot-34-n*17
                pen.line((x-19,py,x+20,py+3),fill='#52636b',width=2)
        for x in (w*.75,w*.845,w*.93):
            y = deck_y+44
            pen.polygon([(x-12,y),(x+14,y),(x+17,y+7),(x-14,y+7)],fill='#7f7067')
            pen.line((x-9,y+7,x+12,y+7),fill='#e5bf84',width=3)
        pen.line((w*.64,h*.68,w*.84,h*.70,w*.96,h*.62),fill='#557887',width=5)
        pen.line((w*.64,h*.72,w*.84,h*.74,w*.96,h*.66),fill='#243748',width=4)
        for x in (w*.69,w*.79,w*.87):
            y = h*.73 - max(0,x-w*.84)*.53
            pen.line((x,y,x-5,h*.86),fill='#31495b',width=4)
            pen.rounded_rectangle((x-4,y-5,x+6,y+4),radius=2,fill='#bb9b71')
        for i in range(11):
            x = w*.49+i*31
            y = deck_y+(w-x)*-.024
            pen.line((x,y+21,x+18,y+21),fill='#23384d',width=2)

    # Scatter fine waterborne particles and occasional small schools.
    minimum = int(h*.29) if chapter=='launch' else 20
    for _ in range(340):
        x,y = rng.randrange(w),rng.randrange(minimum,round(h*.91))
        pen.point((x,y),fill=rng.choice(('#2d455a','#45617b','#213952','#3c5d74')))
    for _ in range(32 if chapter!='dock' else 15):
        x,y = w*focal_x+rng.gauss(-112,90),h*.50+rng.gauss(0,h*.055)
        k = rng.uniform(2,8)
        pen.polygon([(x-k,y-1),(x,y-k*.28),(x+k,y),(x,y+k*.28)],fill='#567285')
        pen.line((x-k+1,y,x-k*1.6,y-k*.34),fill='#3f5a72')
    # Give the illustration fine continuous grain and softly uneven
    # pigment without creating moving noise or loading another texture.
    grain_rng = random.Random(seed + 303)
    grain = Image.frombytes('L', (w,h), bytes(grain_rng.randrange(122,135) for _ in range(w*h)))
    pigment = Image.frombytes('L', (120,round(h/16)),
                              bytes(grain_rng.randrange(112,143) for _ in range(120*round(h/16))))
    pigment = pigment.resize((w,h),Image.Resampling.BICUBIC).filter(ImageFilter.GaussianBlur(3))
    pigment = Image.blend(Image.new('L',(w,h),127),pigment,.34)
    master = ImageChops.add(grain,pigment,scale=2.0)
    canvas = ImageChops.add(canvas,Image.merge('RGB',(master,master,master)),offset=-127)
    canvas.resize((3840,h*2),Image.Resampling.LANCZOS).save(OUT/name,quality=92,subsampling=0)


def sprite():
    img=Image.new('RGBA',(480,210))
    d=ImageDraw.Draw(img)
    # Open frame with a cylindrical pressure vessel, independent ducted
    # thrusters, a forward camera and a low-mounted acoustic payload.
    d.polygon([(54,102),(116,66),(381,67),(446,100),(392,139),(98,146)],
              fill='#172943',outline='#7595b7',width=3)
    d.line((54,102,98,146,392,139,446,100),fill='#9daeb7',width=5)
    d.line((68,92,116,66,381,67,426,92),fill='#627f99',width=3)
    for x,y in ((98,130),(374,119)):
        d.ellipse((x-33,y-21,x+33,y+21),fill='#304963',outline='#a3b7ca',width=3)
        d.ellipse((x-26,y-15,x+26,y+15),fill='#0c1727',outline='#56748e',width=2)
        for dx,dy in ((-21,-4),(14,-10),(19,7),(-12,9)):
            d.polygon([(x,y),(x+dx,y+dy),(x+dx-3,y+dy+4),(x-2,y+4)],fill='#57728c')
        d.ellipse((x-5,y-5,x+5,y+5),fill='#99acc1',outline='#24394d',width=2)
    d.rounded_rectangle((118,58,366,109),radius=24,fill='#334e69',outline='#95b2c9',width=2)
    for y in range(64,88):
        blend = int(38 * (1-(y-64)/24))
        d.line((140,y,346,y),fill=(61+blend,86+blend,111+blend),width=1)
    for x in (152,316):
        d.rounded_rectangle((x,55,x+13,113),radius=5,fill='#354a61',outline='#92a7b9',width=2)
        d.ellipse((x+3,59,x+8,64),fill='#d1c3ab')
    d.rounded_rectangle((374,80,421,107),radius=12,fill='#12273d',outline='#a3bfca',width=2)
    d.ellipse((393,84,411,102),fill='#0a1421',outline='#8ccddc',width=2)
    d.ellipse((401,87,406,92),fill='#b7eaf1')
    d.polygon([(196,123),(282,119),(300,135),(282,151),(191,151),(178,135)],
              fill='#0c1b30',outline='#5d7d99',width=2)
    for x in range(205,279,10):
        d.line((x,140,x+4,146),fill='#415c75',width=2)
    d.line((128,118,178,120,203,108),fill='#b38b70',width=3)
    d.rounded_rectangle((61,101,77,106),radius=2,fill='#e275a0')
    d.rounded_rectangle((420,103,437,107),radius=2,fill='#aaf1f8')
    for x,y in ((100,140),(127,140),(339,132),(357,131),(423,113)):
        d.ellipse((x,y,x+4,y+4),fill='#c2cbd0')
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
    scene('night-dive-screenpad.jpg',3840/1100,117,'trace')
    sprite()
