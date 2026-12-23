"""Original B3 enamel and instrument atlas. Run with Python + Pillow."""
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
from random import Random
from math import sin,cos,pi
rng=Random(39)
im=Image.new("RGB",(256,256))
for i,h in enumerate("252929 535956 91938a c18a32 396667 993f2f c8bda0 517960 202321 d3c89e e0aa3d cdc3a0 b47b24 25584c 252823 f5d99a".split()):
    tile=Image.new('RGB',(64,64),'#'+h)
    base=tile.getpixel((0,0))
    d=ImageDraw.Draw(tile)
    for y in range(64):
        for x in range(64):
            n=rng.randint(-6,6)-max(0,y-52)+rng.randint(-2,2)
            d.point((x,y),tuple(max(0,min(255,v+n)) for v in base))
    if i<8:
        for _ in range(48):
            x=rng.randrange(64); y=rng.choice([rng.randrange(3,8),rng.randrange(55,62),rng.randrange(64)])
            if y<53 and rng.random()<.7:x=rng.choice([3,59])
            d.line((x,y,x+rng.randrange(1,6),y+rng.randrange(2)),fill=rng.choice(['#4b4035','#94836b','#392e29']) if i>1 else '#353630')
    if i==8:
        for y in range(3,64,6):
            d.rectangle((0,y,63,y+2),'#444943')
            d.line((0,y,63,y),'#858578')
    if i==9:
        for j in range(13):
            a=pi*(1.13+.74*j/12)
            d.line((32+24*cos(a),41+24*sin(a),32+19*cos(a),41+19*sin(a)),'#2e302a' if j<10 else '#ae3926',2)
        d.line((32,42,43,24),'#932c21',3)
        d.ellipse((28,38,36,46),'#202525')
        d.line((13,49,51,49),'#554d40',2)
    if i in [10,11,14]:
        d.rectangle((4,4,59,59),outline='#272720' if i!=14 else '#baad8a',width=2)
        try: font=ImageFont.truetype('seguisym.ttf' if i==10 else 'arialbd.ttf',44 if i==10 else 22)
        except OSError:font=ImageFont.load_default()
        d.text((32,31),['☣','B-7','04'][[10,11,14].index(i)],anchor='mm',font=font,fill='#191d18' if i!=14 else '#edcc85')
        if i!=10:
            for j in range(12): d.line((10+j*4,47,10+j*4,52),'#84704a',1+j%2)
    if i==12:
        for j in range(-80,80,18):d.polygon([(j,64),(j+9,64),(j+53,0),(j+44,0)],'#242522')
    if i==13:
        d.rectangle((25,11,39,53),'#e3dfbf');d.rectangle((11,25,53,39),'#e3dfbf')
    if i==15:
        for x in range(0,64,5):d.line((x,0,x,64),'#d2ad74')
    im.paste(tile,(64*(i%4),64*(i//4)))
im.save(Path(__file__).resolve().parent.parent/'enamel.png')
