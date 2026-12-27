#!/usr/bin/env python3
"""Minimal Ring v12 clean preview: flat vivid icons, no seconds, exact layout."""
from PIL import Image, ImageDraw, ImageFont
import glob, math, os
S=6; W=454*S
img=Image.new("RGB",(W,W),(0,0,0)); d=ImageDraw.Draw(img)
WHITE=(245,245,245); GREY=(190,190,190); GOLD=(232,195,80); TRACK=(58,58,58)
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
    total=360*frac; fade=min(28,total); solid=total-fade; DEEP=(150,110,30); BRIGHT=(255,226,130)
    for i in range(90):
        a0=start+solid*i/90; a1=start+solid*(i+1)/90+0.6; t=i/90
        col=tuple(int(DEEP[c]+(BRIGHT[c]-DEEP[c])*t) for c in range(3))
        d.arc([(cx-r)*S,(cy-r)*S,(cx+r)*S,(cy+r)*S],start=a0,end=a1,fill=col,width=width*S)
    for i in range(40):
        t=i/40; col=tuple(int(BRIGHT[c]*(1-t)) for c in range(3))
        a0=start+solid+fade*i/40; a1=start+solid+fade*(i+1)/40+0.6
        d.arc([(cx-r)*S,(cy-r)*S,(cx+r)*S,(cy+r)*S],start=a0,end=a1,fill=col,width=width*S)
# outer ring + battery label
label_deg=20; start=-90+label_deg/2
arc(227,227,219,0.86*(360-label_deg)/360,width=6,start=start,track_frac=(360-label_deg)/360)
# battery: gold band at top (mirrors logo band), black battery outline, number inside
def _sector(a0,a1,rin,rout):
    DEEP=(150,110,30); BRIGHT=(255,226,130)
    for i in range(80):
        aa=a0+(a1-a0)*i/80; ab=a0+(a1-a0)*(i+1)/80+0.3
        # ring gradient: start angle -80 (PIL 280) deep, clockwise (increasing PIL angle) to bright over 86% arc
        frac=((aa-280)%360)/(0.86*340)
        t=max(0.0,min(1.0,frac))
        col=tuple(int(DEEP[c]+(BRIGHT[c]-DEEP[c])*t) for c in range(3))
        pts=[]
        for a in (aa,ab):
            r=math.radians(a); pts.append(((227+rout*math.cos(r))*S,(227+rout*math.sin(r))*S))
        for a in (ab,aa):
            r=math.radians(a); pts.append(((227+rin*math.cos(r))*S,(227+rin*math.sin(r))*S))
        d.polygon(pts,fill=col)
_sector(260,280,194,222)
# battery slot: hollow rounded slot in top sector, green fill by %, number centered
_sx0,_sx1,_sy0,_sy1=194,260,11,27
d.rounded_rectangle([_sx0*S,_sy0*S,_sx1*S,_sy1*S],radius=6*S,fill=(20,30,20))
_fw=(_sx1-_sx0-4)*0.86
d.rounded_rectangle([(_sx0+2)*S,(_sy0+2)*S,(_sx0+2+_fw)*S,(_sy1-2)*S],radius=5*S,fill=(60,210,90))
d.text((227*S,19*S),"86",font=font(16),fill=(255,255,255),anchor="mm",stroke_width=int(1.2*S),stroke_fill=(0,0,0))
# hairline + ticks
# date + time (no seconds, centered)
text(235,72,"12/26（土）",font(28,cjk=True),fill=WHITE)
_tf=font(128); _cw=tw(":",_tf); _gap=10
_mask=Image.new("L",(454*S,454*S),0); _md=ImageDraw.Draw(_mask)
_md.text((227*S,134*S),":",font=_tf,fill=255,anchor="mm")
# HH ends _gap left of colon ink, MM starts _gap right; digits within pair kerned by width
_hh="21"; _mm="42"; _x=227-_cw/2-_gap
for _ch in reversed(_hh):
    _w=tw(_ch,_tf); _md.text(((_x-_w/2)*S,150*S),_ch,font=_tf,fill=255,anchor="mm"); _x-=_w+2
_x=227+_cw/2+_gap
for _ch in _mm:
    _w=tw(_ch,_tf); _md.text(((_x+_w/2)*S,150*S),_ch,font=_tf,fill=255,anchor="mm"); _x+=_w+2
import numpy as _np
_m=_np.array(_mask).astype(float)/255
_grad=_np.zeros((454*S,454*S,3))
_stops=[(0.0,(255,226,130)),(0.5,(232,195,80)),(1.0,(150,110,30))]
_xs=_np.linspace(0,1,454*S)
for _c in range(3):
    _grad[:,:,_c]=_np.interp(_xs,[s0 for s0,_ in _stops],[col[_c] for _,col in _stops])[None,:]
_base=_np.array(img).astype(float)
img=Image.fromarray((_base*(1-_m[:,:,None])+_grad*_m[:,:,None]).astype('uint8'))
d=ImageDraw.Draw(img)

# status icons row (active only): bell, alarm clock, bluetooth, DND moon-slash, phone-off
def _bell(cx,cy,col):
    d.pieslice([(cx-8)*S,(cy-9)*S,(cx+8)*S,(cy+7)*S],start=180,end=360,fill=col)
    d.rectangle([(cx-8)*S,(cy-1)*S,(cx+8)*S,(cy+6)*S],fill=col)
    d.ellipse([(cx-3)*S,(cy+7)*S,(cx+3)*S,(cy+12)*S],fill=col)
    d.ellipse([(cx-2)*S,(cy-12)*S,(cx+2)*S,(cy-8)*S],fill=col)
def _alarm(cx,cy,col):
    d.ellipse([(cx-9)*S,(cy-8)*S,(cx+9)*S,(cy+10)*S],outline=col,width=3*S)
    d.line([(cx*S,cy*S),(cx*S,(cy-6)*S)],fill=col,width=3*S)
    d.line([(cx*S,cy*S),((cx+5)*S,(cy+2)*S)],fill=col,width=3*S)
    d.line([((cx-11)*S,(cy-12)*S),((cx-6)*S,(cy-8)*S)],fill=col,width=3*S)
    d.line([((cx+11)*S,(cy-12)*S),((cx+6)*S,(cy-8)*S)],fill=col,width=3*S)
def _bt(cx,cy,col):
    pts=[(cx,cy-11),(cx+7,cy-4),(cx,cy+2),(cx+7,cy+8),(cx,cy+11),(cx,cy-11)]
    d.line([(x*S,y*S) for x,y in pts],fill=col,width=3*S,joint="curve")
    d.line([((cx-6)*S,(cy-5)*S),((cx+6)*S,(cy+7)*S)],fill=col,width=3*S)
    d.line([((cx-6)*S,(cy+7)*S),((cx+6)*S,(cy-5)*S)],fill=col,width=3*S)
def _dnd(cx,cy,col):
    d.ellipse([(cx-9)*S,(cy-9)*S,(cx+9)*S,(cy+9)*S],outline=col,width=3*S)
    d.line([((cx-6)*S,(cy+6)*S),((cx+6)*S,(cy-6)*S)],fill=col,width=3*S)
_sy=222; _cols=[(245,245,245),(90,90,90),(245,245,245)]
for _i,_fn in enumerate([_bell,_alarm,_bt]):
    _fn(227+(_i-1)*40,_sy,_cols[_i])
# slash on inactive alarm
d.line([((227-13)*S,(_sy+13)*S),((227+13)*S,(_sy-13)*S)],fill=(160,160,160),width=3*S)

# two data rows: icon column aligned, number left-aligned
f_med=font(40)
# row1 steps / HR y=264
y=264
cx,cy=119,y-4
for dx,dy in [(-7,-4),(7,2)]:
    d.ellipse([(cx+dx-5)*S,(cy+dy-9)*S,(cx+dx+5)*S,(cy+dy+9)*S],fill=GREEN)
    d.ellipse([(cx+dx-4)*S,(cy+dy+9)*S,(cx+dx+4)*S,(cy+dy+17)*S],fill=GREEN)
text(147,y,"8.4k",f_med,anchor="lm",fill=GREEN)
cx,cy,r=259,y,15; pts=[]
for i in range(60):
    t=i/60*2*math.pi; px=16*math.sin(t)**3; py=13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t)
    pts.append(((cx+px*r/16)*S,(cy-py*r/16)*S))
d.polygon(pts,fill=RED)
text(287,y,"72",f_med,anchor="lm",fill=RED)
# row2 weather / body battery y=325
y=326; cx,cy=119,y
# night crescent: visual mass centered on steps icon column (cx=130), stars inside slot
d.ellipse([(cx-16)*S,(cy-16)*S,(cx+14)*S,(cy+16)*S],fill=(250,230,160))
d.ellipse([(cx-4)*S,(cy-19)*S,(cx+20)*S,(cy+13)*S],fill=(0,0,0))
for sx,sy in [(cx+12,cy-11),(cx+15,cy+2),(cx+9,cy+12)]:
    d.line([((sx-3)*S,sy*S),((sx+3)*S,sy*S)],fill=WHITE,width=2*S)
    d.line([(sx*S,(sy-3)*S),(sx*S,(sy+3)*S)],fill=WHITE,width=2*S)
text(147,y,"20%",f_med,anchor="lm",fill=(150,200,255))
cx,cy=259,y; col=(90,170,255)
# person-battery: head dot + battery body, fill by BB 90
d.ellipse([(cx-5.5)*S,(cy-24)*S,(cx+5.5)*S,(cy-13)*S],fill=col)
d.rounded_rectangle([(cx-11)*S,(cy-10)*S,(cx+11)*S,(cy+23)*S],radius=5*S,outline=col,width=int(3.5*S))
_fh=24*0.9
d.rounded_rectangle([(cx-6)*S,(cy+19-_fh)*S,(cx+6)*S,(cy+19)*S],radius=3*S,fill=col)
text(287,y,"90",f_med,anchor="lm",fill=(90,170,255))


# moon phase above logo, center (227,382) r=20
_mx,_my,_mr=227,382,20
d.ellipse([(_mx-_mr)*S,(_my-_mr)*S,(_mx+_mr)*S,(_my+_mr)*S],fill=(120,95,45))
d.ellipse([(_mx-_mr)*S,(_my-_mr)*S,(_mx+_mr)*S,(_my+_mr)*S],outline=(150,125,60),width=1*S)
# waxing gibbous: lit part via pieslice + ellipse
d.pieslice([(_mx-_mr)*S,(_my-_mr)*S,(_mx+_mr)*S,(_my+_mr)*S],start=-90,end=90,fill=(255,226,130))
d.ellipse([(_mx-11)*S,(_my-_mr)*S,(_mx+11)*S,(_my+_mr)*S],fill=(255,226,130))
# FENIX PRO gold band: ring widens at bottom, letters engraved along arc
_sector(71,109,194,222)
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
img.save("/home/hatch/workspace/your_files/fenix-faceit/preview-minimalring-v19d.png")
print("ok")
