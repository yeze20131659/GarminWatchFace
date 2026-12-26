#!/usr/bin/env python3
"""Minimal Ring v12 clean preview: flat vivid icons, no seconds, exact layout."""
from PIL import Image, ImageDraw, ImageFont
import glob, math, os
S=6; W=454*S
img=Image.new("RGB",(W,W),(0,0,0)); d=ImageDraw.Draw(img)
WHITE=(245,245,245); GREY=(190,190,190); GOLD=(212,175,55); TRACK=(58,58,58)
GREEN=(150,230,160); RED=(235,60,70); YELLOW=(250,205,50); BLUE=(80,160,255)
CHAKRA=os.path.expanduser("~/workspace/fenix-watchface/fonts/ChakraPetch.ttf")
def font(sz,cjk=False):
    if cjk:
        h=glob.glob("/usr/share/fonts/**/NotoSansCJK*.ttc",recursive=True)
        return ImageFont.truetype(h[0],sz*S)
    return ImageFont.truetype(CHAKRA,sz*S)
def text(x,y,s,f,fill=WHITE,anchor="mm"):
    d.text((x*S,y*S),s,font=f,fill=fill,anchor=anchor)
def tw(s,f): return d.textlength(s,font=f)/S
def arc(cx,cy,r,frac,width=4,start=-90,track_frac=1.0):
    d.arc([(cx-r)*S,(cy-r)*S,(cx+r)*S,(cy+r)*S],start=start,end=start+360*track_frac,fill=TRACK,width=width*S)
    total=360*frac; fade=min(28,total); solid=total-fade; DEEP=(140,106,31)
    for i in range(90):
        a0=start+solid*i/90; a1=start+solid*(i+1)/90+0.6; t=i/90
        col=tuple(int(DEEP[c]+(GOLD[c]-DEEP[c])*t) for c in range(3))
        d.arc([(cx-r)*S,(cy-r)*S,(cx+r)*S,(cy+r)*S],start=a0,end=a1,fill=col,width=width*S)
    for i in range(40):
        t=i/40; col=tuple(int(GOLD[c]+(TRACK[c]-GOLD[c])*t) for c in range(3))
        a0=start+solid+fade*i/40; a1=start+solid+fade*(i+1)/40+0.6
        d.arc([(cx-r)*S,(cy-r)*S,(cx+r)*S,(cy+r)*S],start=a0,end=a1,fill=col,width=width*S)
# outer ring + battery label
label_deg=34; start=-90+label_deg/2
arc(227,227,219,0.86*(360-label_deg)/360,width=6,start=start,track_frac=(360-label_deg)/360)
f_small=font(26); pct="86%"; total=30+8+tw(pct,f_small); x=227-total/2
d.rectangle([(x-10)*S,0,(227+total/2+10)*S,40*S],fill=(0,0,0))
d.rounded_rectangle([x*S,11*S,(x+26)*S,29*S],radius=3*S,outline=WHITE,width=2*S)
d.rectangle([(x+28)*S,16*S,(x+31)*S,24*S],fill=WHITE)
d.rectangle([(x+3)*S,14*S,(x+20)*S,26*S],fill=WHITE)
text(x+38,20,pct,f_small,anchor="lm")
# hairline + ticks
d.arc([(227-206)*S,(227-206)*S,(227+206)*S,(227+206)*S],start=-70,end=250,fill=(34,34,34),width=1*S)
for k in range(10):
    ang=math.radians(-90+17+k*32.6)
    x1,y1=227+207*math.cos(ang),227+207*math.sin(ang); x2,y2=227+214*math.cos(ang),227+214*math.sin(ang)
    d.line([(x1*S,y1*S),(x2*S,y2*S)],fill=(140,140,140),width=5*S)
    for px,py in [(x1,y1),(x2,y2)]:
        d.ellipse([(px-2.5)*S,(py-2.5)*S,(px+2.5)*S,(py+2.5)*S],fill=(140,140,140))
# date + time (no seconds, centered)
text(227,72,"12/26（土）",font(28,cjk=True),fill=GREY)
text(227,158,"21:21",font(128),fill=WHITE)
# steps + HR row y=262, groups centered on 158 / 296
f_med=font(36); y=246
sw=30+8+tw("8.4k",f_med); sx=158-sw/2
cx,cy=sx+15,y-4
for dx,dy in [(-7,-4),(7,2)]:
    d.ellipse([(cx+dx-5)*S,(cy+dy-9)*S,(cx+dx+5)*S,(cy+dy+9)*S],fill=GREEN)
    d.ellipse([(cx+dx-4)*S,(cy+dy+9)*S,(cx+dx+4)*S,(cy+dy+17)*S],fill=GREEN)
text(sx+38,y,"8.4k",f_med,anchor="lm")
hw=28+8+tw("72",f_med); hx=296-hw/2; cx,cy,r=hx+14,y,14; pts=[]
for i in range(60):
    t=i/60*2*math.pi; px=16*math.sin(t)**3; py=13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t)
    pts.append(((cx+px*r/16)*S,(cy-py*r/16)*S))
d.polygon(pts,fill=RED)
text(hx+36,y,"72",f_med,anchor="lm")
# bottom rings
ring_y,ring_r=328,44; rain_cx,bb_cx=158,296
arc(rain_cx,ring_y,ring_r,0.20,width=5); arc(bb_cx,ring_y,ring_r,0.90,width=5)
text(rain_cx,ring_y,"20%",font(34)); text(bb_cx,ring_y,"90",font(34))
for ccx in (rain_cx,bb_cx):
    d.ellipse([(ccx-4)*S,(ring_y-ring_r-4)*S,(ccx+4)*S,(ring_y-ring_r+4)*S],fill=GOLD)
    for deg in (90,180,270):
        ang=math.radians(deg-90)
        x1,y1=ccx+36*math.cos(ang),ring_y+36*math.sin(ang); x2,y2=ccx+40*math.cos(ang),ring_y+40*math.sin(ang)
        d.line([(x1*S,y1*S),(x2*S,y2*S)],fill=(140,140,140),width=4*S)
        for px,py in [(x1,y1),(x2,y2)]:
            d.ellipse([(px-2)*S,(py-2)*S,(px+2)*S,(py+2)*S],fill=(140,140,140))
# weather rain icon below left ring, center y=406, fits 384..428
cx,cy=158,394; col=(240,244,248)
d.ellipse([(cx-26)*S,(cy-2)*S,(cx-2)*S,(cy+12)*S],fill=col)
d.ellipse([(cx-12)*S,(cy-11)*S,(cx+14)*S,(cy+12)*S],fill=col)
d.ellipse([(cx+6)*S,(cy-4)*S,(cx+26)*S,(cy+12)*S],fill=col)
d.rounded_rectangle([(cx-26)*S,(cy+2)*S,(cx+26)*S,(cy+12)*S],radius=5*S,fill=col)
for dx in (-16,0,16):
    x0,y0=cx+dx,cy+16
    d.line([(x0*S,y0*S),((x0-5)*S,(y0+9)*S)],fill=BLUE,width=4*S)
    for px,py in [(x0,y0),(x0-5,y0+9)]: d.ellipse([(px-2)*S,(py-2)*S,(px+2)*S,(py+2)*S],fill=BLUE)
# body battery bust below right ring
cx,cy,sc=296,402,0.8
d.ellipse([(cx-11*sc)*S,(cy-30*sc)*S,(cx+11*sc)*S,(cy-8*sc)*S],fill=WHITE)
d.pieslice([(cx-24*sc)*S,(cy-6*sc)*S,(cx+24*sc)*S,(cy+34*sc)*S],180,360,fill=WHITE)
d.rectangle([(cx-24*sc)*S,(cy+13*sc)*S,(cx+24*sc)*S,(cy+15*sc)*S],fill=WHITE)
pts=[(cx+3*sc,cy-2*sc),(cx-7*sc,cy+12*sc),(cx,cy+12*sc),(cx-3*sc,cy+24*sc),(cx+8*sc,cy+9*sc),(cx+1*sc,cy+9*sc)]
d.polygon([(px*S,py*S) for px,py in pts],fill=YELLOW)
img=img.resize((1362,1362),Image.LANCZOS)
img.save("/home/hatch/workspace/your_files/fenix-faceit/preview-minimalring-v14.png")
print("ok")
