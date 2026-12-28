from PIL import Image
import numpy as np, os
OUT='resources/drawables'
os.makedirs(OUT,exist_ok=True)
def extract(p,crop):
    a=np.array(Image.open(p).convert('RGB')).astype(int)
    alpha=np.where(a.sum(axis=2)<720,255,0).astype('uint8')
    for y in range(alpha.shape[0]):
        xs=np.where(alpha[y]>0)[0]
        seg=xs[(xs>=crop[0])&(xs<crop[2])]
        if len(seg)>2: alpha[y,seg.min():seg.max()+1]=255
    return Image.fromarray(np.dstack([a,alpha]).astype('uint8'),'RGBA').crop(crop)
hand=extract('/home/hatch/workspace/user/files/7DC35FEA-0A3A-4AA1-AB29-A661598F2286-photo-F8E960C9-26CE-4987-AF25-3C17C086E58D.jpg',(444,103,579,922))
needle=extract('/home/hatch/workspace/user/files/3F41C685-CF96-4786-9597-D95110F79C8E-photo-282CF715-D176-4000-9522-6E6C10F86402.jpg',(281,263,365,761))
bg=Image.open('/home/hatch/workspace/user/files/CD13A614-E9E9-4136-8140-559BC02DC1FF-photo-038AAB03-4A44-46B7-82F3-7646C0D65407.jpg').convert('RGB').resize((454,454),Image.LANCZOS)
bg.save(f'{OUT}/bg.png')
bg.resize((65,65),Image.LANCZOS).save(f'{OUT}/launcher_icon.png')
# centers in 454: main 227,227 subs L131,220 R320,220 B227,327 (from 908 preview /2)
def rotated(sprite,length,pivot_frac,ang,sx,sy):
    scale=length/(sprite.height*pivot_frac)
    im=sprite.resize((max(1,int(sprite.width*scale)),max(1,int(sprite.height*scale))),Image.LANCZOS)
    S=454; canvas=Image.new('RGBA',(S,S),(0,0,0,0))
    px,py=im.width//2,int(im.height*pivot_frac)
    canvas.paste(im,(sx-px,sy-py),im)
    return canvas.rotate(-ang,resample=Image.BICUBIC,center=(sx,sy))
for i in range(60):
    rotated(hand,120,0.83,i*6,227,227).save(f'{OUT}/hour_{i:02d}.png')
    rotated(hand,180,0.83,i*6,227,227).save(f'{OUT}/min_{i:02d}.png')
for i in range(28):
    ang=225+270*i/27
    rotated(needle,52,0.78,ang,131,220).save(f'{OUT}/ndl_l_{i:02d}.png')
    rotated(needle,52,0.78,ang,320,220).save(f'{OUT}/ndl_r_{i:02d}.png')
    rotated(needle,52,0.78,ang,227,327).save(f'{OUT}/ndl_b_{i:02d}.png')
lines=['<resources>','<bitmap id="LauncherIcon" filename="launcher_icon.png"/>',
'<bitmap id="Bg" filename="bg.png" packingFormat="png" automaticPalette="false" dithering="none"/>']
for i in range(60):
    lines.append(f'<bitmap id="Hour{i:02d}" filename="hour_{i:02d}.png" packingFormat="png" automaticPalette="false" dithering="none"/>')
    lines.append(f'<bitmap id="Min{i:02d}" filename="min_{i:02d}.png" packingFormat="png" automaticPalette="false" dithering="none"/>')
for i in range(28):
    for p in 'lrb':
        lines.append(f'<bitmap id="Ndl{p.upper()}{i:02d}" filename="ndl_{p}_{i:02d}.png" packingFormat="png" automaticPalette="false" dithering="none"/>')
lines.append('</resources>')
open(f'{OUT}/drawables.xml','w').write('\n'.join(lines))
print('assets done')
