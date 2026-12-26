#!/usr/bin/env python3
from PIL import Image, ImageDraw, ImageFont
import glob, math
S=3; W=900*S; H=760*S
img=Image.new("RGB",(W,H),(0,0,0)); d=ImageDraw.Draw(img)
def font(sz,cjk=False):
    if cjk:
        h=glob.glob("/usr/share/fonts/**/NotoSansCJK*.ttc",recursive=True)
        if h: return ImageFont.truetype(h[0],sz*S)
    h=glob.glob("/usr/share/fonts/**/DejaVuSans-Bold.ttf",recursive=True)
    return ImageFont.truetype(h[0],sz*S)
GREY=(170,170,170); WHITE=(240,240,240)
def heart(cx,cy,r,col,fill=True,w=3):
    pts=[]
    for i in range(60):
        t=i/60*2*math.pi
        x=16*math.sin(t)**3
        y=13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t)
        pts.append(((cx+x*r/16)*S,(cy-y*r/16)*S))
    if fill: d.polygon(pts,fill=col)
    else: d.line(pts+[pts[0]],fill=col,width=w*S,joint="curve")
def foot(cx,cy,col,fill=True,w=3):
    # sole ellipse rotated approx + toes
    if fill:
        d.ellipse([(cx-13)*S,(cy-6)*S,(cx+9)*S,(cy+22)*S],fill=col)
        for dx,dy,r in [(-12,-14,6),(-3,-19,5),(5,-18,4),(12,-14,3.5)]:
            d.ellipse([(cx+dx-r)*S,(cy+dy-r)*S,(cx+dx+r)*S,(cy+dy+r)*S],fill=col)
    else:
        d.ellipse([(cx-13)*S,(cy-6)*S,(cx+9)*S,(cy+22)*S],outline=col,width=w*S)
        for dx,dy,r in [(-12,-14,6),(-3,-19,5),(5,-18,4),(12,-14,3.5)]:
            d.ellipse([(cx+dx-r)*S,(cy+dy-r)*S,(cx+dx+r)*S,(cy+dy+r)*S],outline=col,width=w*S)
def cloud(cx,cy,col,fill=True,w=3):
    if fill:
        d.ellipse([(cx-24)*S,(cy-8)*S,(cx+2)*S,(cy+16)*S],fill=col)
        d.ellipse([(cx-6)*S,(cy-18)*S,(cx+22)*S,(cy+16)*S],fill=col)
        d.rectangle([(cx-24)*S,(cy+2)*S,(cx+22)*S,(cy+16)*S],fill=col)
    else:
        d.arc([(cx-24)*S,(cy-8)*S,(cx+2)*S,(cy+16)*S],90,270,fill=col,width=w*S)
        d.arc([(cx-6)*S,(cy-18)*S,(cx+22)*S,(cy+16)*S],270,90,fill=col,width=w*S)
        d.line([(cx-24)*S,(cy+16)*S,(cx+22)*S,(cy+16)*S],fill=col,width=w*S)
def bolt(cx,cy,col,fill=True,w=3):
    pts=[(cx+4,cy-24),(cx-12,cy+4),(cx-1,cy+4),(cx-5,cy+24),(cx+13,cy-5),(cx+2,cy-5)]
    pts=[(x*S,y*S) for x,y in pts]
    if fill: d.polygon(pts,fill=col)
    else: d.line(pts+[pts[0]],fill=col,width=w*S,joint="curve")
def pulse(cx,cy,col):
    pts=[(cx-26,cy),(cx-12,cy),(cx-6,cy-16),(cx+2,cy+16),(cx+8,cy),(cx+26,cy)]
    d.line([(x*S,y*S) for x,y in pts],fill=col,width=4*S,joint="curve")
def chevrons(cx,cy,col):
    for i in range(3):
        x=cx-20+i*16
        d.line([((x)*S,(cy-14)*S),((x+12)*S,cy*S),((x)*S,(cy+14)*S)],fill=col,width=4*S,joint="curve")
rows=[
 ("A 现在：实心灰", lambda x,y: (foot(x,y,GREY),heart(x+150,y,20,GREY),cloud(x+300,y,GREY),bolt(x+450,y,GREY))),
 ("B 线条描边", lambda x,y: (foot(x,y,WHITE,False),heart(x+150,y,20,WHITE,False),cloud(x+300,y,WHITE,False),bolt(x+450,y,WHITE,False))),
 ("C 彩色", lambda x,y: (foot(x,y,(90,200,120)),heart(x+150,y,20,(235,70,80)),cloud(x+300,y,(140,180,230)),bolt(x+450,y,(245,200,60)))),
 ("D 几何符号", lambda x,y: (chevrons(x,y,WHITE),pulse(x+150,y,WHITE),cloud(x+300,y,WHITE,False),bolt(x+450,y,WHITE))),
]
for i,(label,fn) in enumerate(rows):
    y=110+i*170
    d.text((40*S,(y-70)*S),label,font=font(30,cjk=True),fill=WHITE)
    fn(180,y)
    if i<3: d.line([(40*S,(y+70)*S),(860*S,(y+70)*S)],fill=(50,50,50),width=1*S)
img=img.resize((900,760),Image.LANCZOS)
img.save("/home/hatch/workspace/your_files/fenix-faceit/preview-icon-styles.png")
print("ok")
