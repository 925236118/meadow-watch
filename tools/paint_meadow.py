"""Regenerate the native-resolution scenery and interface art using Pillow."""
from math import sin, cos
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "assets/meadow"
OUT.mkdir(exist_ok=True)
SIZE = (320, 184)


def ground(village):
    rng = Random(146 if village else 213)
    img = Image.new("RGB", SIZE)
    d = ImageDraw.Draw(img)
    grass = ["#91b76e", "#9dbf75", "#a6c67a", "#afcb80"]
    for y in range(SIZE[1]):
        for x in range(SIZE[0]):
            v = sin(x / 17 + sin(y / 11)) + cos(y / 14 + x / 27)
            d.point((x, y), grass[min(3, int(v + 2))])
    for _ in range(1200):
        x, y = rng.randrange(320), rng.randrange(184)
        d.line((x, y, x + 2, y + 1), fill=rng.choice(["#92b366", "#b4cf86"]))
        if rng.random() < .4:
            d.line((x + 2, y + 1, x + 3, y - 1), fill="#86aa65")
    for cx, cy in [(8, 84), (205, 50), (310, 112), (124, 113) if village else (73, 70)]:
        for _ in range(48):
            x, y = int(rng.gauss(cx, 8)), int(rng.gauss(cy, 4))
            d.line((x, y, x+1, y+2), fill="#749764")
            d.point((x, y), fill=rng.choice(["#ffe3a1", "#feeccc", "#e6a58e"]))
    paths = [
        ([(0,165),(58,155),(99,158),(156,159),(223,154),(278,158),(320,153)],15),
        ([(103,158),(102,119),(101,74),(118,61)],12),
        ([(217,154),(223,123),(233,89),(270,70)],8)
    ] if not village else [
        ([(0,168),(49,153),(91,139),(156,139),(220,139),(274,130)],16),
        ([(56,65),(57,78),(94,83),(156,83),(218,83),(252,76),(261,62)],17),
        ([(94,83),(91,110),(94,139)],13),
        ([(218,83),(222,110),(218,139)],13),
        ([(156,83),(157,59)],11)
    ]
    mask = Image.new("1", SIZE)
    md = ImageDraw.Draw(mask)
    for points, width in paths:
        md.line(points, fill=1, width=width, joint="curve")
    for y in range(184):
        for x in range(320):
            if mask.getpixel((x,y)):
                edge = y < 182 and not mask.getpixel((x,y+2))
                color = "#b79768" if edge else rng.choices(["#dbc395","#c8b184","#e9d3a6"], [90,6,4])[0]
                d.point((x,y), color)
    if village:
        for x in range(113,202,9):
            for y in [79,85]:
                d.line((x+(y%5),y,x+5+(y%5),y),fill="#c6a87d")
    else:
        for bounds,color in [((11,95,93,160),"#819e60"),((13,96,91,158),"#bdac78"),((15,98,89,155),"#e3cf9c"),((16,99,88,153),"#80c5b3"),((21,103,84,149),"#68b5ad"),((28,109,78,144),"#5ba7a6")]:
            d.rounded_rectangle(bounds, radius=17, fill=color)
        for _ in range(42):
            x,y=rng.randint(24,77),rng.randint(106,146)
            d.line((x,y,x+rng.randint(1,5),y), fill="#93cfbd")
        for x,y in [(15,124),(21,148),(84,108),(76,155)]:
            for dx in [0,3,5]:
                h=rng.randint(4,9)
                d.line((x+dx,y,x+dx-1,y-h), fill="#6e9259")
                d.line((x+dx-1,y-h,x+dx-1,y-h-2), fill="#946748")
    img.save(OUT / ("village.png" if village else "farm.png"))


def interface():
    icons = Image.new("RGBA", (48,16))
    pen = ImageDraw.Draw(icons)
    ink = "#533f34"
    # Coin stamped with wheat, bound order book, and striped market awning.
    pen.ellipse((1,1,14,14), fill="#cc984f", outline=ink)
    pen.ellipse((3,2,12,12), fill="#f2ce78", outline="#ffeab2")
    pen.line((5,10,10,5), fill="#946738")
    pen.line((6,6,7,8,10,8), fill="#946738")
    pen.rounded_rectangle((18,2,29,14), 2, fill="#ae7951", outline=ink)
    pen.rectangle((20,3,28,12), fill="#f6e5bd")
    for y in [5,8,10]:
        pen.line((22,y,26,y),fill="#aa9269")
    pen.rectangle((34,6,45,14),fill="#d5ac75",outline=ink)
    pen.rectangle((36,8,43,11),fill="#586756")
    pen.polygon([(35,2),(44,2),(47,7),(32,7)],fill="#ce805e",outline=ink)
    for x in [36,41]:
        pen.line((x+1,3,x,6), fill="#ffe5b4",width=2)
    icons.save(OUT/"hud.png")
    sheet = Image.new("RGBA",(96,192))
    d = ImageDraw.Draw(sheet)
    for x,y,h,face,light,shadow in [
        (11,107,28,"#e4c997","#ffebbd","#ad865b"),(11,59,28,"#f7d994","#fff1bd","#b89458"),
        (59,107,26,"#c5a776","#e0c594","#937651"),(11,11,28,"#b4b49b","#d4d1b6","#979981"),
        (11,155,28,"#537765","#96b598","#385948"),(59,155,26,"#425f54","#799784","#32493f")]:
        d.rounded_rectangle((x,y,x+25,y+h-1),3,fill="#483e33")
        d.rounded_rectangle((x+1,y+1,x+24,y+h-2),2,fill=shadow)
        d.rounded_rectangle((x+2,y+2,x+23,y+h-5),2,fill=face)
        d.line((x+4,y+2,x+21,y+2),fill=light)
        for dx in [3,22]:
            d.point((x+dx,y+4),fill=light)
    sheet.save(OUT/"buttons.png")
    frame = Image.new("RGBA",(20,20))
    pen = ImageDraw.Draw(frame)
    pen.rounded_rectangle((0,0,19,19),3,fill="#9ba9a3")
    pen.rounded_rectangle((1,1,18,18),2,fill="#ffffff")
    pen.rectangle((3,3,16,16), fill="#e0e5dc")
    for x,y in [(3,3),(16,3),(3,16),(16,16)]:
        pen.point((x,y), fill="#a5b9aa")
    frame.save(OUT/"panel.png")
    for name in ["arrow","hand","cross","blocked"]:
        img=Image.new("RGBA",(24,24))
        d=ImageDraw.Draw(img)
        ink, paper, gold="#374e42","#fff2ce","#d7ac61"
        if name=="arrow":
            d.polygon([(1,1),(17,12),(11,13),(14,20),(10,22),(7,15),(3,19)],fill=paper,outline=ink)
            d.line((4,5,6,13),fill=gold,width=2)
        elif name=="hand":
            d.polygon([(8,15),(6,12),(3,12),(3,15),(9,22),(17,22),(20,16),(20,9),(17,9),(16,7),(13,7),(12,6),(10,7),(10,2),(8,1),(7,3)],fill=paper,outline=ink)
            d.line((10,19,17,19),fill=gold,width=2)
        elif name=="cross":
            for box in [(10,2,13,8),(10,15,13,21),(2,10,8,13),(15,10,21,13)]:
                d.rectangle(box,fill=paper,outline=ink)
            d.rectangle((11,11,12,12),fill=gold)
        else:
            d.ellipse((3,3,20,20),fill=ink)
            d.ellipse((5,5,18,18),outline="#f6c698",width=2)
            d.line((7,7,16,16),fill="#f6c698",width=2)
        img.save(OUT / (name+".png"))


def soil():
    img=Image.new("RGB",(16,16),"#a57a54")
    d=ImageDraw.Draw(img)
    for y in [2,7,12]:
        d.line((1,y+1,13,y),fill="#785a45",width=2)
        d.line((2,y+2,12,y+1),fill="#cc9868")
    img.save(OUT/"soil.png")


if __name__ == "__main__":
    ground(False)
    ground(True)
    soil()
    interface()
