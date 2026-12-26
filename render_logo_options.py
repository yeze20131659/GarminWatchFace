from PIL import Image, ImageDraw, ImageFont
import math, glob
S=3; W,H=454,300
img=Image.new("RGB",(W*S,H*S*3),(0,0,0)); d=ImageDraw.Draw(img)
GOLD=(212,175,55)
def font(sz):
    f=ImageFont.truetype("fonts/Comfortaa.ttf",sz*S); f.set_variation_by_axes([700]); return f
cjk=glob.glob("/usr/share/fonts/**/NotoSansCJK*.ttc",recursive=True)[0]
lf=ImageFont.truetype(cjk,22*S)
def text(x,y,s,f,fill):
    d.text((x*S,y*S),s,font=f,fill=fill,anchor="mm")
def tw(s,f): return d.textlength(s,font=f)/S
def word(cx,cy,sz,fill,sp=3):
    f=font(sz); w="FENIX PRO"; ws=[tw(c,f) for c in w]; tot=sum(ws)+sp*(len(w)-1); x=cx-tot/2
    for c,ww in zip(w,ws):
        if c!=" ": text(x+ww/2,cy,c,f,fill)
        x+=ww+sp
    return tot
for i,label in enumerate(["A 铭牌内切：底边贴弧，环从铭牌下沿过","B 金带：圆环局部加宽成带，字刻在带上","C 弧形字：字沿圆环弧线排，环就是底"]):
    oy=i*H; cx,cy=227,oy+5
    d.arc([(cx-219)*S,(cy-219)*S,(cx+219)*S,(cy+219)*S],start=20,end=160,fill=GOLD,width=6*S)
    if i==0:
        f=font(17); tot=sum(tw(c,f) for c in "FENIX PRO")+24
        pw,ph=tot+24,25
        d.rounded_rectangle([(227-pw/2)*S,(oy+205-ph/2)*S,(227+pw/2)*S,(oy+205+ph/2)*S],radius=6*S,fill=GOLD)
        word(227,oy+205,17,(0,0,0))
    elif i==1:
        d.arc([(cx-219)*S,(cy-219)*S,(cx+219)*S,(cy+219)*S],start=68,end=112,fill=GOLD,width=26*S)
        word(227,oy+216,17,(0,0,0))
    else:
        f=font(17); w="FENIX PRO"; ws=[tw(c,f) for c in w]; tot=sum(ws)+3*8
        ang_total=tot/219; a=-ang_total/2
        for c,ww in zip(w,ws):
            mid=a+(ww/2)/219
            x=cx+203*math.sin(mid); y=cy+203*math.cos(mid)
            if c!=" ":
                t=Image.new("RGBA",(60*S,60*S),(0,0,0,0)); td=ImageDraw.Draw(t)
                td.text((30*S,30*S),c,font=f,fill=GOLD+(255,),anchor="mm")
                t=t.rotate(math.degrees(mid),resample=Image.BICUBIC,center=(30*S,30*S))
                img.paste(t,(int((x-30)*S),int((y-30)*S)),t)
            a+=(ww+3)/219
    text(227,oy+272,label,lf,(190,190,190))
img=img.resize((W,H*3),Image.LANCZOS)
img.save('/home/hatch/workspace/your_files/fenix-faceit/preview-logo-options.png')
print('ok')
