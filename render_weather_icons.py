#!/usr/bin/env python3
from PIL import Image, ImageDraw, ImageFont
import glob, math
S=3; W=900*S; H=560*S
img=Image.new("RGB",(W,H),(0,0,0)); d=ImageDraw.Draw(img)
def font(sz):
    h=glob.glob("/usr/share/fonts/**/NotoSansCJK*.ttc",recursive=True)
    return ImageFont.truetype(h[0],sz*S)
GREY=(170,170,170); WHITE=(240,240,240)
def cloud(cx,cy,col):
    d.ellipse([(cx-30)*S,(cy-10)*S,(cx+2)*S,(cy+20)*S],fill=col)
    d.ellipse([(cx-8)*S,(cy-22)*S,(cx+28)*S,(cy+20)*S],fill=col)
    d.rectangle([(cx-30)*S,(cy+2)*S,(cx+28)*S,(cy+20)*S],fill=col)
def sun(cx,cy,col):
    d.ellipse([(cx-16)*S,(cy-16)*S,(cx+16)*S,(cy+16)*S],fill=col)
    for k in range(8):
        a=k*math.pi/4
        d.line([((cx+22*math.cos(a))*S,(cy+22*math.sin(a))*S),((cx+32*math.cos(a))*S,(cy+32*math.sin(a))*S)],fill=col,width=4*S)
def moon(cx,cy,col):
    d.ellipse([(cx-20)*S,(cy-20)*S,(cx+20)*S,(cy+20)*S],fill=col)
    d.ellipse([(cx-6)*S,(cy-24)*S,(cx+30)*S,(cy+16)*S],fill=(0,0,0))
def rain(cx,cy,col):
    cloud(cx,cy-8,col)
    for dx in (-18,0,18):
        d.line([((cx+dx)*S,(cy+20)*S),((cx+dx-6)*S,(cy+36)*S)],fill=col,width=4*S)
def snow(cx,cy,col):
    cloud(cx,cy-8,col)
    for dx in (-18,0,18):
        d.ellipse([(cx+dx-4)*S,(cy+24)*S,(cx+dx+4)*S,(cy+32)*S],fill=col)
def storm(cx,cy,col):
    cloud(cx,cy-10,col)
    pts=[(cx+4,cy+12),(cx-10,cy+34),(cx,cy+34),(cx-4,cy+50),(cx+12,cy+28),(cx+2,cy+28)]
    d.polygon([(x*S,y*S) for x,y in pts],fill=col)
def fog(cx,cy,col):
    for i,dy in enumerate((-16,0,16)):
        w=30-i*5
        d.line([((cx-w)*S,(cy+dy)*S),((cx+w)*S,(cy+dy)*S)],fill=col,width=5*S)
items=[("晴（昼）",sun),("晴（夜）",moon),("多云/阴",cloud),("雨",rain),("雪",snow),("雷雨",storm),("雾",fog)]
for i,(label,fn) in enumerate(items):
    x=110+(i%4)*220; y=120+(i//4)*240
    fn(x,y,GREY)
    d.text((x*S,(y+70)*S),label,font=font(28),fill=WHITE,anchor="mm")
img=img.resize((900,560),Image.LANCZOS)
img.save("/home/hatch/workspace/your_files/fenix-faceit/preview-weather-icons.png")
print("ok")
