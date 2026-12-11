"""Draw the Meadow Watch landscape and four-direction character sheets at display resolution."""
from math import sin, cos, pi
from pathlib import Path
from random import Random

DEST = Path(__file__).resolve().parents[1] / "assets/storybook"
DEST.mkdir(parents=True, exist_ok=True)


def path(d, fill, stroke="none", width=.65):
    return f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>'


def line(d, color, width=.6):
    return path(d, "none", color, width)


def oval(x, y, rx, ry, color):
    return f'<ellipse cx="{x:.2f}" cy="{y:.2f}" rx="{rx:.2f}" ry="{ry:.2f}" fill="{color}"/>'


def box(x, y, w, h, radius, color):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{radius}" fill="{color}"/>'


def group(s, transform, opacity=1):
    return f'<g transform="{transform}" opacity="{opacity}">{s}</g>'


def gradient(name, colors):
    stops = "".join(f'<stop offset="{i/(len(colors)-1):.2f}" stop-color="{c}"/>' for i,c in enumerate(colors))
    return f'<linearGradient id="{name}" x1="0" y1="0" x2=".9" y2="1">{stops}</linearGradient>'


def write(name, w, h, body, gradients=(), resolution=5):
    defs = "".join(gradient(key, colors) for key, colors in gradients)
    data = f'<svg xmlns="http://www.w3.org/2000/svg" width="{w*resolution}" height="{h*resolution}" viewBox="0 0 {w} {h}"><defs>{defs}</defs>{body}</svg>'
    (DEST / (name+".svg")).write_text(data, encoding="utf8")


def flower(x,y,s,palette):
    body = line('M0 0 Q1 2 0 5 M0 3q-2-2-3-1q1 2 3 2', '#789061',.6)
    for i in range(5):
        body += oval(cos(i*2*pi/5)*1.2,sin(i*2*pi/5)*1.2,1,1,palette)
    return group(body+oval(0,0,.7,.7,"#d5ac60"),f"translate({x:.2f} {y:.2f}) scale({s:.2f})")


def landscape(village):
    rng = Random(710 if village else 630)
    body = box(0,0,320,184,0,"#bdcf94")
    for _ in range(92):
        x,y=rng.uniform(8,312),rng.uniform(8,176)
        body+=group(oval(0,0,rng.uniform(5,16),rng.uniform(2,6),rng.choice(["#a4be86","#d0dca2"])),f'translate({x:.2f} {y:.2f}) rotate(-11)',.27)
    for _ in range(620):
        x,y=rng.uniform(0,320),rng.uniform(0,184)
        body+=group(line("M0 0q-.4-.8-1.1-1.4 M0 0q.3-1.3 1.4-2","#9bb67b",.27),f'translate({x:.2f} {y:.2f})',.65)
    roads = [
        ("M-6 165 Q58 142 94 140 T218 139 Q250 144 273 124",10),
        ("M58 63 Q54 86 94 83 Q160 81 218 83 Q254 86 266 62",12),
        ("M94 83 Q88 112 94 139 M218 83 Q224 110 218 139",9),
        ("M155 83 L157 55",8),
        ("M109 119 Q127 125 139 138",6)
    ] if village else [
        ("M-6 169 C43 161 73 148 103 155 S165 170 212 158 S271 163 330 150",13),
        ("M102 158 C96 129 106 101 101 79 Q99 67 127 62",10),
        ("M205 159 Q221 150 224 126 T269 68",7)
    ]
    for road,width in roads:
        body+=line(road,"#b9b990",width+1.2)+line(road,"#e1d2ab",width)
    if village:
        body+=line("M55 68l-4 6m11-4-3 6 M254 72l5-4 M150 65l6 1","#cabb96",.75)
    else:
        shape="M17 112C23 99 38 96 49 99C62 103 68 93 81 100C96 108 82 120 85 132C89 146 78 152 67 153C52 153 49 160 33 156C13 151 7 133 17 112Z"
        body+=path(shape,"#eadbad","#a3b287",2)
        body+=group(path(shape,"url(#water)"),"translate(2.6 6.3) scale(.949 .949)")
        for x,y,w in [(22,122,11),(31,110,6),(41,141,12),(56,105,7),(61,135,13),(26,132,7),(54,147,5)]:
            body+=group(line(f"M0 0q{w/2} 1.1 {w} -.2","#c5e3cc",.55),f'translate({x} {y})')
        for x,y in [(17,131),(22,149),(81,108),(73,151)]:
            for dx in [0,2,3]:
                body+=line(f"M{x+dx} {y} q0 -3 -1 -6","#719469",.65)
                body+=line(f"M{x+dx-1} {y-6} l-.4 -2","#95734c",1.05)
        for x,y in [(31,120),(37,121),(67,139)]:
            body+=group(path("M0 0L3 -1Q2-3-1-2C-5-1-4 2-1 2Q2 2 3 .1Z","#8cad79"),f"translate({x} {y})")
    for x,y in ([(12,99),(115,147),(217,50),(292,158),(124,76)] if village else [(6,85),(208,54),(309,92),(86,152),(202,142),(73,78)]):
        for _ in range(13):
            body+=flower(x+rng.gauss(0,3),y+rng.gauss(0,1.5),rng.uniform(.30,.48),rng.choice(["#fff0ca","#f0bd9b","#e1c3c1"]))
    write("village" if village else "farm",320,184,body,[("water",["#96c9b7","#7bb7ac","#89bdac"])],5)


def roofline(kind):
    if kind in ("Farmhouse","journal","Tavern"):
        return "M3 35L21 10Q22 8 25 8L54 12L69 37L48 34L28 16L12 37Z"
    if kind in ("elder","PostOffice","grocer"):
        return "M3 34Q11 21 18 10Q35 12 52 10Q58 22 69 35L50 34L18 29Z"
    return "M3 34L11 20L21 11L52 13L68 33Q37 29 3 34Z"


def house(name, roof, wall, feature):
    b=oval(37,55,31,4,"#9eb182")
    b+=path("M10 29L48 25L62 31V51L48 56L10 53Z",wall,"#826f54")
    b+=path("M48 31L62 28V51L48 56Z","#c5ac81")
    b+=path("M10 49L48 51L62 47V51L48 56L10 53Z","#ae9b79")
    b+=path("M47 18V6L52 5L55 7V25Z","#b28b6c","#806e59")+path("M46 6L51 4L56 6L52 8Z","#e8cba3")
    b+=path(roofline(name),"url(#roof)","#77664f",1.05)
    b+=line("M7 32Q15 21 21 13L49 16",roof,.8)
    b+=path("M24 52V40C24 32 36 32 36 40V53Z","#826c52")
    b+=path("M26 52V40C26 35 34 35 34 40V53Z","#ae8962")+oval(32.3,44,.7,.8,"#f6d477")
    for x,y in [(14,37),(39,36),(53,35)]:
        b+=box(x,y,5.5,7,1,"#8c745c")+box(x+.7,y+.7,4,5.5,.7,"#b5d3c6")
        b+=line(f"M{x+2.7} {y+1}v5m-2-2.3h4","#fbefd1",.6)
        b+=box(x-.8,y+7,7,1.1,.4,"#ac8966")
    b+=path("M24 52l11 1 4 2-1 1-17-1z","#d4c6a6")
    if feature=="awning":
        for i in range(7):
            b+=path(f"M{11+i*5} 30h5l-1 8q-2 2-5 .2Z",["#be7a63","#f7e6bd"][i%2],"#a88369",.25)
    elif feature=="clock":
        b+=oval(30,25,4.1,4.1,"#826953")+oval(30,25,3.3,3.3,"#f8e6bb")+line("M30 22.8v2.5l2 .8","#826953",.7)
    elif feature=="press":
        b+=box(12,38,10,10,.8,"#f5ead1")+line("M14 40h6m-6 2h3m-3 2h6m-6 2h5","#6a8079",.65)
    elif feature=="garden":
        for i in range(8):
            b+=flower(39+i*1.9,47-sin(i)*.9,.67,"#f0b18f")
        b+=box(38,49,17,2.7,.65,"#bb8767")
    elif feature=="tavern":
        b+=line("M59 34h9v3","#76624f",1.1)+box(62,37,8,10,2,"#a8774e")+path("M64 40h3v4q-1.5 2-3 0z","#eac08a")
    elif feature=="post":
        b+=box(12,41,9,6,.6,"#f7dfad")+line("M12 41l4.5 3.4 4.5-3.4","#b68a62",.65)
    elif feature=="farm":
        for i in range(4):
            b+=flower(12+i*1.7,46+sin(i)*.5,.65,"#d98f79")
        b+=box(10,48,10,2,.4,"#9e795c")
    if name=="journal":
        b+=line("M55 15V4l4-2 M52 7h6","#657970",.8)
    if name=="elder":
        b+=path("M4 46L1 54H12L9 44Z","#769767")
    if name=="grower":
        b+=path("M2 48Q2 37 8 35Q13 38 12 48Z","#a4ccc0","#839b7e",.6)+line("M7 36v11m-4-4h8","#e5e4bd",.45)
    if name == "elder":
        b=group(b,"translate(17 15) scale(.73)")
        b+=path("M6 54L8 18L21 17L23 55Z","#e8d9ac","#957c5a",.8)
        b+=path("M4 20Q11 14 14.4 3Q17 12 25 19L20 21L9 22Z","#829785","#708570",.8)
        b+=oval(14.7,28,5,5.5,"#997e5a")+oval(14.7,28,4,4.3,"#fff0c6")+line("M14.7 25v3l2.5 1","#7b7359",.95)
        b+=path("M12 53v-9q3-5 6 0v9Z","#9b8464")+line("M7 37l15-1","#c3ae82",1.1)
    elif name == "journal":
        b=group(b,"translate(-1 5) scale(.85)")
        b+=path("M42 52V31L65 32L68 51Z","#ccbd9f","#978a72",.65)
        b+=path("M39 32L48 22H66l5 11Z","#7c9294","#6f8584",.7)
        b+=box(49,37,15,9,.6,"#75928c")+line("M54 37v9m4-9v9","#e4dac2",.6)
        b+=line("M59 27v-9l10 2v3","#6b796f",1.1)+path("M63 22l7 1-.6 9-7-1Z","#f6e8c9","#938371",.55)
        b+=line("M64.5 25l3.5.4m-3.7 1.4 3.5.4m-3.5 1.6 2.2.4","#8f8d77",.6)
    elif name == "grower":
        b=group(b,"translate(27 14) scale(.61 .75)")
        b+=path("M3 53V40C3 30 11 23 22 23L34 24Q46 25 47 36V53L19 56Z","#b6cfc0","#829d90",1)
        b+=path("M3 53V40Q4 28 13 29Q21 29 21 40V56Z","#cee0cb","#91a693",.8)
        b+=line("M21 40l26-4M22 48l25-4m-33-19q12 2 14 14v15m-2-31q11 2 13 13v17M12 29v25","#f9e9c5",1)
        for x in [6,12,17,27,33,40]:
            b+=flower(x,47-(x%3),.72,"#d49f81")
        b+=path("M3 51l17 3 27-4v3l-27 4-17-3Z","#b69c72")
    elif name == "grocer":
        b=group(b,"translate(0 4) scale(.87 .87)")
        b+=line("M45 34v18m20-20v19","#937a59",1.4)
        for i in range(6):
            b+=path(f"M{45+i*3.6:.1f} 27h3.8l1 8q-1.9 3-4 1Z",["#bd8474","#fff0c9"][i%2],"#a98669",.25)
        b+=box(43,43,25,10,1,"#bc9870")+line("M43 45h25","#d9ba89",1)
        for i in range(7):
            b+=oval(46+i*2.9,42.3-(i%2)*.7,1.6,1.4,["#9eaf76","#d59d72","#ba8e78"][i%3])
    write(name,72,60,b,[("roof",[roof,roof,"#88795f"])])


def tree():
    b=oval(16,30,12,2.5,"#9fb584")
    b+=path("M13 30Q16 24 14 15L18 14Q18 21 19 29L22 31L17 30L13 31Z","#9c7d59","#816f52",.6)
    b+=line("M16 26q-3-5-7-6m8 3q2-5 7-7","#987b55",1.8)
    b+=path("M3 20C0 17 2 12 6 11C4 6 10 2 14 4C18-1 25 3 25 7C31 6 33 13 29 16C32 23 24 26 20 24C15 28 8 25 8 23C6 23 4 22 3 20Z","url(#leaf)","#759368",.65)
    b+=path("M5 15Q6 8 11 10Q11 5 16 6Q14 10 12 12Q9 12 5 15Z","#c8d89b")
    for x,y in [(7,17),(12,8),(17,13),(22,9),(23,21),(10,21),(26,14),(18,18)]:
        b+=group(path("M0 0q.7-1.7 3-1.7Q2 .2 0 0Z","#c5d69b"),f"translate({x} {y})")
    write("tree",32,34,b,[("leaf",["#c5d59a","#9fbe84","#789f74"])])
    b=oval(8,12,7,1.3,"#a5b586")+path("M4 5L12 5q-.5 4 2 6l-4 1-3-1-4 1q2-4 1-7Z","#9f805b")+oval(8,5,4.5,2.2,"#c4ab7d")+oval(8,5,2.8,1.2,"#ad926a")+oval(8,5,1.7,.65,"#cdb786")
    write("stump",16,14,b)


def structures():
    b=oval(28,47,25,4,"#a7b58e")+path("M2 42Q4 32 6 28Q5 21 12 18Q14 7 22 9Q27 2 35 8Q44 7 46 16Q53 17 53 28L57 44Q43 49 2 42Z","url(#stone)","#829080",.9)
    b+=path("M8 29L12 20L18 19L20 13 M35 10l-4 9 2 5 M48 20l-4 6 4 5","#acb6a6","#8d9b8b",.7)
    b+=path("M17 43V33C17 19 40 17 42 33L43 45Z","#65766c")+path("M20 43V34C21 23 37 23 39 34L39 45Z","#344d46")
    for x in [16,39]:
        b+=path(f"M{x} 27l3-1 .8 19-4 .3Z","#a78560","#846b51",.55)
    b+=path("M14 26l29-2 1 4-29 2Z","#c4a074","#846f56",.7)
    for y in [43,46,50]:
        b+=line(f"M{21-(y-43)*.4} {y}l{14+(y-43)*.6} .8","#a88a69",1.7)
    b+=line("M23 40l-6 13m15-13 4 13","#7a8278",1.5)+line("M23 40l-6 13m15-13 4 13","#c2c3ac",.5)
    b+=line("M41 28v4","#6f6550",.7)+box(39,32,4,5,1,"#d8ae68")+box(39.6,33,2.8,2.5,.5,"#ffdc88")
    write("mine",58,54,b,[("stone",["#d1d4ba","#b1bcad","#929f93"])])
    b=oval(19,28,15,2,"#a6b787")+path("M7 16L31 13V24L20 28L7 24Z","#d2b88d","#9a8263")+path("M20 16L31 13V24L20 28Z","#b99472")+path("M3 16L14 6L27 6L36 13L20 17L14 10L7 18Z","#c7896b","#9f755b")
    b+=path("M12 25v-7q4-6 7 0v8Z","#685e4b")+line("M13 25l-5 6m9-6-5 7m-3-2 4 1","#9f805d",1.0)
    write("coop",38,33,b)
    b=path("M8 12h2v13H8z","#ac8b66")+path("M2 12V7C2 3 5 3 10 3H15Q18 3 18 7V13Z","#829e93","#5a796e",.7)+path("M2 12V7Q4 2 7 7v5Z","#a9b9a0")+path("M11 10V2h5v2h-4v6Z","#c97e64")
    write("mailbox",20,26,b)
    b=path("M4 16l2 0v13H4zm23-1h2v14h-2z","#967951")+box(2,5,29,18,1.2,"#ad895e")+box(4,7,25,14,.4,"#c6a578")+path("M0 6L4 2H29l4 4Z","#839277","#6f7e68")
    for x,y,r in [(7,9,-6),(17,10,5)]:
        b+=group(box(0,0,7,9,.3,"#f4e4bd")+line("M1.5 3h4m-4 2h3m-3 2h4","#bdab87",.5),f"translate({x} {y}) rotate({r})")
    write("board",34,30,b)
    b=path("M4 18h3v6H4zm18 0h3v6h-3z","#9a805c")+path("M1 10L6 5L17 11L16 13L6 9L4 13Z","#a68c64")+path("M2 16L22 10L28 14L10 20Z","#beaa88")+line("M9 16l8-9m-3 1 4-1 .3 4","#706b57",1.5)+box(2,19,25,2,.5,"#af9069")
    write("builder",30,25,b)
    frames=""
    for i in range(2):
        smith=oval(12,24,5.5,1,"#9baa86")+line("M10 18l-1 5m5-5 1 5","#64796a",2.4)
        smith+=path("M8 10q4-3 8 .8l2 9q-6 2-11-1Z","#769587","#6c8272",.45)
        smith+=path("M9 12l5 1 1 7-6-.4Z","#b58b63")
        smith+=oval(12,7.5,4,4.4,"#e3bb98")+path("M8.4 8q-.9-5.6 4.4-5.6q3 .5 3.7 4.6l-1 .7-1.2-2.3-5.2 1Z","#80654b")
        smith+=path("M7 6.4Q8 1.7 13 2Q16 2.6 17 6Z","#d1b581")+oval(12,6.2,5.7,.85,"#ae946b")+oval(13.6,8.4,.35,.45,"#574f42")
        smith+=line("M11 11q2.5 2.2 5-.8","#866951",.8)
        if i==0:
            smith+=line("M15 12l3 1 1-4","#aec2a1",1.9)+line("M18 11l2-7","#9b7758",1.3)+line("M18 4l4 1","#6a7c75",2.1)
        else:
            smith+=line("M15 12l3 3 2 1","#aec2a1",1.9)+line("M19 15l5 2","#9b7758",1.3)+line("M23 18l1-3","#6a7c75",2.1)
        frames+=group(smith,f"translate({26*i} 0)")
    write("carpenter",52,26,frames)
    glass=oval(6,5,4.6,4.6,"#b3a47d")+oval(6,5,3.5,3.5,"#e8e8c3")+oval(6,5,2.8,2.8,"#acccc0")
    glass+=line("M8.9 8.2l3.8 3","#8f7458",2.0)+line("M4.3 4.5q.4-1 1.7-1.4","#f7eed5",.7)
    write("evidence",15,13,glass)
    b=path("M6 13q-4-1-5-7q4 1 6 3Q9 7 12 8Q13 2 17 4Q21 5 18 10Q18 17 10 17Q6 17 6 13Z","#f5ead0","#aa9a7d",.8)+oval(16,4,1.6,1.3,"#cf7961")+path("M18 7l4 1-4 1Z","#d6a25b")+oval(17.3,6.8,.55,.55,"#584e43")+line("M10 16v3l-2 1m6-4v3l2 .6","#b68a57",.8)
    write("hen",23,21,b)
    b=path("M3 2L12 1L14 7L11 12H4L2 7Z","#a5805c")+path("M4 5L11 4L10 10H5Z","#f2ca7d")+line("M7 2v-1m.3 11v5","#7f795c",.7)
    write("lamp",16,18,b)
    b=""
    for i in range(7):
        b+=flower(2+i*2,3+(i%2)*1.1,.7,["#f0bfa2","#f5dfa2","#ded4c8"][i%3])
    write("flowers",17,11,b+path("M1 7h15l-1.5 3H3Z","#b78863"))
    b=box(0,0,16,16,1,"#c4aa85")
    for j in range(4):
        b+=line(f"M1 {2+j*3.7} Q8 {1+j*3.7} 15 {2.3+j*3.7}","#b89d79",.35)
    write("soil",16,16,b)



def actors(name, coat, hair, skin, feature):
    sheet=""
    for direction in range(4):
        for pose,step in enumerate([0,1,0,-1]):
            b=oval(11,26,6,1.35,"#98aa83")
            for sign in [-1,1]:
                x=11+sign*2
                y=25+step*sign*.85
                b+=line(f"M{x} 18.5 Q{x+.1} 22 {x+step*sign} {y-1}","#626c60",2.1)
                b+=oval(x+step*sign+.3,y,1.65,.85,"#745d4b")
            b+=path("M8 12Q11 10 14 12L16 19Q12 21 6.2 19Z",coat,"#696952",.45)
            for side in [-1,1]:
                x=11+side*3; end=x+side*1.5+step*side*.8
                b+=line(f"M{x} 13q{side*1.7} 1.5 {end-x} {4.2-step*side*.7}",coat,2.1)
                b+=oval(end,17.8-step*side*.7,.85,.95,skin)
            if direction!=1:
                b+=path("M9 12l2 2 2-2-1 3-1 1Z","#e5cca2")
                if feature in ["grow","shop"]:
                    b+=path("M9 14l4 .1.9 5-5.8-.1Z","#e7d6ae")+line("M10 16h2.3","#c5ac88",.35)
            face=oval(11,9,4.2,4.55,skin)
            b+=face
            if direction==1:
                b+=oval(11,8.5,4.3,4.45,hair)
            else:
                b+=path("M6.8 9Q6.1 3.1 11.2 3.7Q16.5 3.8 15.3 9L14 7.8Q12.1 7.8 11.4 6.2Q9.2 8 7.2 7.9Z",hair)
                eyes=[9.4,12.8] if direction==0 else ([8.7] if direction==2 else [13.7])
                for x in eyes:
                    b+=oval(x,9.5,.36,.5,"#534d43")
                b+=line("M10.2 11.5q.9.5 1.6-.1","#ba8a73",.35)
            if feature in ["farm","grow"]:
                b+=path("M6 6.5q.6-4 4-4.2q4.1-.8 5.2 3.9Z","#e5c68c","#987f59",.45)+oval(10.8,6.4,6.4,1.25,"#cfb079")+line("M7.8 5.4q3 .9 6.2 0",coat,.8)
            elif feature=="mayor":
                b+=path("M6 7Q6.8 2.7 11.6 3.3Q15 3.5 15.2 6.4Z","#798478")+oval(10.5,6.4,4.9,.7,"#657568")
                if direction!=1: b+=path("M9.1 11q1.3-1 1.9-.2q1-.8 2 .1l-1.7.5Z","#d4cdbc")
            elif feature=="press":
                b+=path("M6.6 7l.7-3.5q5-3 8 2.4Z","#a07156")+line("M8 13l6 6","#d1b98e",.6)+box(11.8,16.3,4.1,3.4,.8,"#987355")
            elif feature=="shop":
                b+=oval(14.3,5.8,2,1.9,hair)+line("M7 6q3-3 7 .1","#dca58c",1.05)
            sheet+=group(b,f"translate({pose*22} {direction*28+(.18 if pose%2 else 0)})")
    write(name,88,112,sheet)


def landmarks():
    b=oval(16,21,14,2.3,"#a4b68a")+path("M3 12L9 4L24 4L29 12V20H3Z","#bed7c5","#8aa58e",.85)
    b+=line("M3 12H29M9 4L13 12v7m5-15 5 8v8m-13-8v8m6-8v8","#f4e5bd",.9)
    write("glasshouse",32,24,b)
    b=oval(16,30,13,2.4,"#a1b38a")+path("M6 29L9 11h13l4 18Z","#e3cba4","#aa9674")+path("M6 12L15 4l10 8Z","#a97c60")+box(13,23,5,7,2,"#90795a")
    for angle in range(0,360,90):
        b+=group(path("M0 .3L.7-11L4-13L3.4-4Z","#e9d7af","#998361",.65),f"translate(16 14) rotate({angle+30})")
    write("mill",32,33,b+oval(16,14,1.2,1.2,"#997c59"))
    b=oval(11,30,10,1.7,"#9eb087")+path("M4 30L6 9H16L18 30Z","#d8c397","#9e8965",.7)+path("M3 10Q11 6 11 1Q12 6 19 10Z","#899877")+oval(11,14,3.3,3.2,"#f9eac6")+line("M11 12v2l1.6 1","#837455",.6)+box(3,28,16,3,1,"#b4a37e")
    for y in [19,22,25]:
        b+=path(f"M11 {y+2}q-3 0-3-3q2 0 3 3m0 0q3-.2 3-3q-2 0-3 3Z","#c19b53")
    write("monument",22,32,b)


if __name__ == "__main__":
    landscape(False)
    landscape(True)
    for house_args in [
        ("Farmhouse","#c88f69","#eee0b6","farm"),("Tavern","#ad796a","#e3c29c","tavern"),
        ("Shop","#b99e68","#e8d8ae","awning"),("PostOffice","#819d91","#e8d6b2","post"),
        ("elder","#889781","#e6cc9e","clock"),("journal","#8ba2a6","#e1d6b9","press"),
        ("grower","#a6a666","#e9d4a7","garden"),("grocer","#c28e80","#ecd0b3","awning")]:
        house(*house_args)
    for actor_args in [
        ("farmer","#799a88","#896c52","#ecc7a3","farm"),("wang","#89987d","#aaa99c","#dcba96","mayor"),
        ("lin","#7796a3","#725e50","#edd0b4","press"),("ahe","#a78c67","#775c46","#dcb594","grow"),
        ("mei","#bb847b","#6c574b","#eac5a5","shop")]:
        actors(*actor_args)
    structures()
    landmarks()
    tree()
