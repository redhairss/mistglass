"""Cuts the portrait plate (its magenta openings become holes) and the ready-made portraits from parts/portrait."""
from PIL import Image,ImageChops,ImageFilter
import os
P='parts/portrait/';OUT='addon/mistglass/art/';W=1200
im=Image.open(P+'plate.png').convert('RGBA');r,g,b,a=im.split()
hole=ImageChops.multiply(r.point(lambda v:255*(v>150)),ImageChops.multiply(b.point(lambda v:255*(v>150)),g.point(lambda v:255*(v<110))))
soft=hole.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.2))
# metal beside an opening picked up some pink: green is brought up to the lower of red and blue there
near=hole.filter(ImageFilter.MaxFilter(15));g2=ImageChops.lighter(g,ImageChops.darker(r,b));b2=ImageChops.darker(b,ImageChops.lighter(g2,ImageChops.darker(r,g2)))
g=Image.composite(g2,g,near);b=Image.composite(b2,b,near)
im=Image.merge('RGBA',(r,g,b,ImageChops.subtract(a,soft)))
box=a.point(lambda v:255*(v>60)).crop((0,0,im.width,1300)).getbbox();im=im.crop(box);h=hole.crop(box)
# where the openings are, as parts of the picture: columns through the portrait and through the gauges
def runs(line):
    out,s=[],None
    for i,v in enumerate(line+[0]):
        if v and s is None:s=i
        if not v and s is not None:
            if i-s>40:out.append((s,i))
            s=None
    return out
w,H=h.size;px=h.load();print('ratio',w/H)
x=round(w*.12);ys=runs([px[x,y] for y in range(H)]);ym=sum(ys[0])//2;print('portrait x',[round(v/w,4) for v in runs([px[i,ym] for i in range(w)])[0]],'y',[round(v/H,4) for v in ys[0]])
x=round(w*.75)
for s,e in runs([px[x,y] for y in range(H)]):print('gauge x',[round(v/w,4) for v in runs([px[i,(s+e)//2] for i in range(w)])[-1]],'y',[round(s/H,4),round(e/H,4)])
im.resize((W,round(W*H/w)),Image.LANCZOS).save(OUT+'glass/vitals.png',optimize=True)
os.makedirs(OUT+'portraits',exist_ok=True)
sheet=Image.open(P+'sheet.png').convert('RGB');c,d=sheet.width/4,sheet.height/2
for i,n in enumerate(('swordsman','mage','knight','archer','wizard','huntress','giant','ninja')):
    x,y=i%4*c,i//4*d;t=sheet.crop((round(x+4),round(y+4),round(x+c-4),round(y+d-4)));s=min(t.size)
    t.crop(((t.width-s)//2,0,(t.width-s)//2+s,s)).resize((384,384),Image.LANCZOS).quantize(256,dither=Image.Dither.FLOYDSTEINBERG).save(OUT+'portraits/%s.png'%n,optimize=True)
x=Image.open(P+'gil.png').convert('RGBA');x=x.crop(x.getchannel('A').point(lambda v:255*(v>40)).getbbox());s=max(x.size)
o=Image.new('RGBA',(s,s));o.paste(x,((s-x.width)//2,(s-x.height)//2));o.resize((64,64),Image.LANCZOS).save(OUT+'ui/gil.png',optimize=True)
