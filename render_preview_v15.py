#!/usr/bin/env python3
"""Minimal Ring v12 clean preview: flat vivid icons, no seconds, exact layout."""
from PIL import Image, ImageDraw, ImageFont
import glob, math, os
S=6; W=454*S
img=Image.new("RGB",(W,W),(0,0,0)); d=ImageDraw.Draw(img)
WHITE=(245,245,245); GREY=(190,190,190); GOLD=(212,175,55); TRACK=(58,58,58)
GREEN=(150,230,160); RED=(235,60,70); YELLOW=(250,205,50); BLUE=(80,160,255)
CHAKRA=os.path.expanduser("~/workspace/fenix-watchface/fonts/Comfortaa.ttf")
def font(sz,cjk=False):
    if cjk:
        h=glob.glob("/usr/share/fonts/**/NotoSansCJK*.ttc",recursive=True)
        return ImageFont.truetype(h[0],sz*S)
    f=ImageFont.truetype(CHAKRA,sz*S)
    try: f.set_variation_by_axes([700])
    except Exception: pass
    return f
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
label_deg=20; start=-90+label_deg/2
arc(227,227,219,0.86*(360-label_deg)/360,width=6,start=start,track_frac=(360-label_deg)/360)
# battery: gold band at top (mirrors logo band), black battery outline, number inside
_pts=[]
for _a in [260+_i*0.5 for _i in range(41)]:
    _r=math.radians(_a); _pts.append(((227+222*math.cos(_r))*S,(227+222*math.sin(_r))*S))
for _a in [280-_i*0.5 for _i in range(41)]:
    _r=math.radians(_a); _pts.append(((227+194*math.cos(_r))*S,(227+194*math.sin(_r))*S))
d.polygon(_pts,fill=GOLD)
text(218,19,"86",font(22),fill=(0,0,0))
_bx=248
d.polygon([((_bx+3)*S,8*S),((_bx-5)*S,19*S),(_bx*S,19*S),((_bx-3)*S,28*S),((_bx+5)*S,15*S),(_bx*S,15*S)],fill=(0,0,0))
# hairline + ticks
d.arc([(227-206)*S,(227-206)*S,(227+206)*S,(227+206)*S],start=-70,end=250,fill=(34,34,34),width=1*S)
for k in range(1,10):
    ang=math.radians(-90+17+k*32.6)
    x1,y1=227+207*math.cos(ang),227+207*math.sin(ang); x2,y2=227+214*math.cos(ang),227+214*math.sin(ang)
    d.line([(x1*S,y1*S),(x2*S,y2*S)],fill=(140,140,140),width=5*S)
    for px,py in [(x1,y1),(x2,y2)]:
        d.ellipse([(px-2.5)*S,(py-2.5)*S,(px+2.5)*S,(py+2.5)*S],fill=(140,140,140))
# date + time (no seconds, centered)
text(235,72,"12/26（土）",font(28,cjk=True),fill=WHITE)
_tf=font(128); _cw=tw(":",_tf)
_cell=max(tw(str(i),_tf) for i in range(10))
for _i,_ch in enumerate("21:42"):
    if _ch==":":
        text(227,142,":",_tf,fill=WHITE)
    else:
        _pos={0:-1.5,1:-0.5,3:0.5,4:1.5}[_i]
        text(227+_pos*_cell+(_cw/2 if _pos>0 else -_cw/2),158,_ch,_tf,fill=WHITE)
# steps + HR row y=262, groups centered on 158 / 296
f_med=font(36); y=232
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
ring_y,ring_r=312,44; rain_cx,bb_cx=158,296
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
cx,cy=158,376; col=(240,244,248)
d.ellipse([(cx-26)*S,(cy-2)*S,(cx-2)*S,(cy+12)*S],fill=col)
d.ellipse([(cx-12)*S,(cy-11)*S,(cx+14)*S,(cy+12)*S],fill=col)
d.ellipse([(cx+6)*S,(cy-4)*S,(cx+26)*S,(cy+12)*S],fill=col)
d.rounded_rectangle([(cx-26)*S,(cy+2)*S,(cx+26)*S,(cy+12)*S],radius=5*S,fill=col)
for dx in (-16,0,16):
    x0,y0=cx+dx,cy+16
    d.line([(x0*S,y0*S),((x0-5)*S,(y0+9)*S)],fill=BLUE,width=4*S)
    for px,py in [(x0,y0),(x0-5,y0+9)]: d.ellipse([(px-2)*S,(py-2)*S,(px+2)*S,(py+2)*S],fill=BLUE)
# body battery: Garmin official style - segmented arc + blue bust figure
cx,cy=296,384; col=(90,170,255)
d.ellipse([(cx-6)*S,(cy-13)*S,(cx+6)*S,(cy-1)*S],fill=col)
d.polygon([((cx-13)*S,(cy-12)*S),((cx-7)*S,(cy-15)*S),((cx-4)*S,(cy-3)*S),((cx+4)*S,(cy-3)*S),((cx+7)*S,(cy-15)*S),((cx+13)*S,(cy-12)*S),((cx+9)*S,(cy+2)*S),((cx+8)*S,(cy+16)*S),((cx-8)*S,(cy+16)*S),((cx-9)*S,(cy+2)*S)],fill=col)
# FENIX PRO gold band: ring widens at bottom, letters engraved along arc
_pts=[]
for _a in [71+_i*0.5 for _i in range(77)]:
    _r=math.radians(_a); _pts.append(((227+222*math.cos(_r))*S,(227+222*math.sin(_r))*S))
for _a in [109-_i*0.5 for _i in range(77)]:
    _r=math.radians(_a); _pts.append(((227+194*math.cos(_r))*S,(227+194*math.sin(_r))*S))
d.polygon(_pts,fill=GOLD)
_lf=ImageFont.truetype("fonts/Michroma.ttf",15*S); _word="FENIX PRO"; _sp=2
_widths=[tw(c,_lf) for c in _word]; _total=sum(_widths)+_sp*(len(_word)-1)
_a=-(_total/208)/2
for _c,_w in zip(_word,_widths):
    _mid=_a+(_w/2)/208
    if _c!=" ":
        _x=227+208*math.sin(_mid); _y=227+208*math.cos(_mid)-2
        _t=Image.new("RGBA",(60*S,60*S),(0,0,0,0)); _td=ImageDraw.Draw(_t)
        _col=(255,255,255,255) if _word.index(_c)>=6 or _c in "PRO" and _a>0 else (0,0,0,255)
        _td.text((30*S,30*S),_c,font=_lf,fill=_col,anchor="mm",stroke_width=int(0.7*S),stroke_fill=_col)
        _t=_t.rotate(math.degrees(_mid),resample=Image.BICUBIC,center=(30*S,30*S))
        img.paste(_t,(int((_x-30)*S),int((_y-30)*S)),_t)
    _a+=(_w+_sp)/208
img=img.resize((1362,1362),Image.LANCZOS)
img.save("/home/hatch/workspace/your_files/fenix-faceit/preview-minimalring-v15.png")
print("ok")
