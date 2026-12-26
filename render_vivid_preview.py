#!/usr/bin/env python3
"""Vivid icon preview: red heart, white steps, yellow bolt, detailed weather set."""
from PIL import Image, ImageDraw, ImageFont
import glob, math
S=3; W=920*S; H=640*S
img=Image.new("RGB",(W,H),(0,0,0)); d=ImageDraw.Draw(img)
def font(sz):
    h=glob.glob("/usr/share/fonts/**/NotoSansCJK*.ttc",recursive=True)
    return ImageFont.truetype(h[0],sz*S)
WHITE=(245,245,245); RED=(235,60,70); YELLOW=(250,205,50)
def capsule(x1,y1,x2,y2,w,col):
    d.line([(x1*S,y1*S),(x2*S,y2*S)],fill=col,width=int(w)*S)
    for px,py in [(x1,y1),(x2,y2)]:
        d.ellipse([(px-w/2)*S,(py-w/2)*S,(px+w/2)*S,(py+w/2)*S],fill=col)
def cloud(cx,cy,scale=1.0,top=(240,244,248),bottom=None):
    s=scale; col=top
    d.ellipse([(cx-42*s)*S,(cy-4*s)*S,(cx-4*s)*S,(cy+20*s)*S],fill=col)
    d.ellipse([(cx-18*s)*S,(cy-18*s)*S,(cx+22*s)*S,(cy+20*s)*S],fill=col)
    d.ellipse([(cx+10*s)*S,(cy-6*s)*S,(cx+42*s)*S,(cy+20*s)*S],fill=col)
    d.rounded_rectangle([(cx-42*s)*S,(cy+2*s)*S,(cx+42*s)*S,(cy+20*s)*S],radius=9*s*S,fill=col)
def sun(cx,cy,scale=1.0):
    s=scale
    for k in range(8):
        a=k*math.pi/4
        capsule(cx+27*s*math.cos(a),cy+27*s*math.sin(a),cx+35*s*math.cos(a),cy+35*s*math.sin(a),7*s,(255,170,40))
    d.ellipse([(cx-20*s)*S,(cy-20*s)*S,(cx+20*s)*S,(cy+20*s)*S],fill=(255,195,50))
def moon(cx,cy,scale=1.0):
    s=scale
    d.ellipse([(cx-22*s)*S,(cy-22*s)*S,(cx+22*s)*S,(cy+22*s)*S],fill=(250,230,160))
    d.ellipse([(cx-6*s)*S,(cy-27*s)*S,(cx+34*s)*S,(cy+17*s)*S],fill=(0,0,0))
    for dx,dy in [(24,-18),(32,2),(18,16)]:
        x,y=cx+dx*s,cy+dy*s
        d.line([((x-5*s)*S,y*S),((x+5*s)*S,y*S)],fill=WHITE,width=int(3*s)*S)
        d.line([(x*S,(y-5*s)*S),(x*S,(y+5*s)*S)],fill=WHITE,width=int(3*s)*S)
def drop(cx,cy,s=1.0,col=(80,160,255)):
    d.polygon([((cx)*S,(cy-10*s)*S),((cx-6*s)*S,(cy+4*s)*S),((cx+6*s)*S,(cy+4*s)*S)],fill=col)
    d.ellipse([(cx-6*s)*S,(cy-2*s)*S,(cx+6*s)*S,(cy+10*s)*S],fill=col)
def rain(cx,cy,scale=1.0):
    cloud(cx,cy-16*scale,0.92*scale)
    for dx in (-20,0,20):
        x,y=cx+dx*scale,cy+14*scale
        capsule(x,y,x-9*scale,y+20*scale,7*scale,(80,160,255))
def snow(cx,cy,scale=1.0):
    # one big snowflake, no cloud
    r=34*scale
    for k in range(6):
        a=k*math.pi/3
        x1,y1=cx+r*math.cos(a),cy+r*math.sin(a)
        capsule(cx,cy,x1,y1,7*scale,(220,240,255))
        for t in (0.55,0.8):
            bx,by=cx+r*t*math.cos(a),cy+r*t*math.sin(a)
            for da in (0.7,-0.7):
                ex,ey=bx+13*scale*math.cos(a+da),by+13*scale*math.sin(a+da)
                capsule(bx,by,ex,ey,6*scale,(220,240,255))
def storm(cx,cy,scale=1.0):
    cloud(cx,cy-18*scale,0.92*scale,top=(175,188,205))
    pts=[(cx+5*scale,cy+2*scale),(cx-11*scale,cy+30*scale),(cx-1*scale,cy+30*scale),(cx-5*scale,cy+48*scale),(cx+13*scale,cy+20*scale),(cx+2*scale,cy+20*scale)]
    d.polygon([(x*S,y*S) for x,y in pts],fill=YELLOW)
    for dx in (-24,24):
        x,y=cx+dx*scale,cy+14*scale
        capsule(x,y,x-8*scale,y+18*scale,7*scale,(80,160,255))
def fog(cx,cy,scale=1.0):
    for i,dy in enumerate((-24,-8,8,24)):
        w=(34-(i%2)*8)*scale
        capsule(cx-w,cy+dy*scale,cx+w,cy+dy*scale,8*scale,(180,200,220))
def cloudy(cx,cy,scale=1.0):
    cloud(cx-10*scale,cy+10*scale,0.8*scale,top=(185,198,215))
    cloud(cx+11*scale,cy-9*scale,0.85*scale,top=(240,244,248))
def heart(cx,cy,r,col):
    pts=[]
    for i in range(60):
        t=i/60*2*math.pi
        x=16*math.sin(t)**3; y=13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t)
        pts.append(((cx+x*r/16)*S,(cy-y*r/16)*S))
    d.polygon(pts,fill=col)
def foot(cx,cy,col):
    # original Minimal Ring steps icon: two shoe prints, ellipse + heel
    sc=1.5
    for dx,dy in [(-7,-4),(7,2)]:
        d.ellipse([(cx+(dx-5)*sc)*S,(cy+(dy-9)*sc)*S,(cx+(dx+5)*sc)*S,(cy+(dy+9)*sc)*S],fill=col)
        d.ellipse([(cx+(dx-4)*sc)*S,(cy+(dy+9)*sc)*S,(cx+(dx+4)*sc)*S,(cy+(dy+17)*sc)*S],fill=col)
def bolt(cx,cy,col):
    # body battery: white bust silhouette, yellow bolt on chest
    sc=1.15
    d.ellipse([(cx-11*sc)*S,(cy-30*sc)*S,(cx+11*sc)*S,(cy-8*sc)*S],fill=(245,245,245))
    d.pieslice([(cx-24*sc)*S,(cy-6*sc)*S,(cx+24*sc)*S,(cy+34*sc)*S],180,360,fill=(245,245,245))
    d.rectangle([(cx-24*sc)*S,(cy+13*sc)*S,(cx+24*sc)*S,(cy+15*sc)*S],fill=(245,245,245))
    pts=[(cx+3*sc,cy-2*sc),(cx-7*sc,cy+12*sc),(cx,cy+12*sc),(cx-3*sc,cy+24*sc),(cx+8*sc,cy+9*sc),(cx+1*sc,cy+9*sc)]
    d.polygon([(x*S,y*S) for x,y in pts],fill=col)

d.text((40*S,30*S),"数据图标",font=font(30),fill=WHITE)
foot(150,115,(150,230,160)); d.text((150*S,175*S),"步数 浅绿双脚印",font=font(26),fill=WHITE,anchor="mm")
heart(380,120,24,RED); d.text((380*S,175*S),"心率 红",font=font(26),fill=WHITE,anchor="mm")
bolt(610,120,YELLOW); d.text((610*S,175*S),"身体电量 半身+黄闪电",font=font(26),fill=WHITE,anchor="mm")
d.line([(40*S,220*S),(880*S,220*S)],fill=(50,50,50),width=1*S)
d.text((40*S,245*S),"天气图标（扁平生动版）",font=font(30),fill=WHITE)
items=[("晴昼",sun),("晴夜",moon),("多云",cloudy),("雨",rain),("雪",snow),("雷雨",storm),("雾",fog)]
for i,(label,fn) in enumerate(items):
    x=95+(i%4)*240; y=380+(i//4)*170
    fn(x,y-20)
    d.text((x*S,(y+55)*S),label,font=font(26),fill=WHITE,anchor="mm")
img=img.resize((920,640),Image.LANCZOS)
img.save("/home/hatch/workspace/your_files/fenix-faceit/preview-vivid-icons.png")
print("ok")
