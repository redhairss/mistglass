"""Mistglass's bands, lines and gauges, from the textured glass panel (parts/ui/panel_command.png)."""
from PIL import Image,ImageDraw,ImageFilter,ImageChops,ImageEnhance
OUT='addon/mistglass/art/glass/';S=4
T=Image.open('parts/textures-01.png').convert('RGB')
def calm(im,k,b):return ImageEnhance.Brightness(Image.blend(im,im.filter(ImageFilter.GaussianBlur(14)),k)).enhance(b)
woven,etched,marble=T.crop((14,14,1234,814)),T.crop((1262,14,2482,814)),T.crop((14,846,1234,1650))
fabric=calm(woven,.35,1.15)
def trim(n,size,out):
    i=Image.open('parts/trim/%s.png'%n).convert('RGBA');i.thumbnail(size,Image.LANCZOS);i.save(OUT+out);return i
def fade(w,h,stops):                      # left to right: (place 0-1, strength 0-1)
    m=Image.new('L',(w,1))
    for x in range(w):
        t=x/(w-1)
        for (a,p),(b,q) in zip(stops,stops[1:]):
            if a<=t<=b:
                k=(t-a)/(b-a or 1);k=k*k*(3-2*k);m.putpixel((x,0),round(255*(p+(q-p)*k)));break
    return m.resize((w,h))
def vert(w,h,cols):                       # top to bottom colours
    g=Image.new('RGB',(1,len(cols)));[g.putpixel((0,i),c) for i,c in enumerate(cols)];return g.resize((w,h),Image.BICUBIC)
def rounded(w,h,r,inset=0):
    m=Image.new('L',(w*S,h*S));ImageDraw.Draw(m).rounded_rectangle((inset*S,inset*S,(w-inset)*S-1,(h-inset)*S-1),r*S,fill=255);return m.resize((w,h),Image.LANCZOS)
def band(name,w,h,r,stops,bright=1.0,alpha=.93):
    f=vert(w,h,[tuple(min(255,int(v*bright)) for v in c) for c in((74,140,156),(38,100,132),(22,68,112),(16,50,94))])
    tex=woven.crop((0,250,min(w,1220),250+h)).resize((w,h),Image.LANCZOS)      # the glass at its own size
    grey=tex.convert('L');weave=ImageChops.subtract(grey,grey.filter(ImageFilter.GaussianBlur(12)),scale=1.9,offset=128).convert('RGB')
    f=ImageChops.overlay(f,weave)
    body=rounded(w,h,r);inner=rounded(w,h,r-1.5,1.6);ring=ImageChops.subtract(body,inner)
    im=Image.composite(vert(w,h,[(176,238,250),(120,196,222),(66,132,172),(80,150,190)]),f,ring)
    sh=Image.new('L',(w,h));ImageDraw.Draw(sh).rectangle((0,3,w,int(h*.42)),fill=34);sh=ImageChops.multiply(sh.filter(ImageFilter.GaussianBlur(2)),inner)
    im=Image.composite(Image.new('RGB',(w,h),(225,250,255)),im,sh)
    a=ImageChops.multiply(body.point(lambda v:round(v*alpha)),fade(w,h,stops))
    im.putalpha(a);im.save(OUT+name)
band('row_me.png',1100,54,14,[(0,0),(.30,.92),(1,1)])
band('row_pick.png',1100,54,14,[(0,0),(.30,.55),(1,.6)],1.25)
band('tab_on.png',160,34,9,[(0,1),(1,1)],1.2);band('tab_off.png',160,34,9,[(0,.62),(1,.62)],.62);band('input.png',640,40,10,[(0,1),(1,1)],.8,.97)
# dark rows: no frame, soft at both ends
w,h=1100,54;m=Image.new('L',(w,h));ImageDraw.Draw(m).rectangle((0,3,w,h-4),fill=255);m=ImageChops.multiply(m.filter(ImageFilter.GaussianBlur(2)),fade(w,h,[(0,0),(.3,.8),(.9,.8),(1,0)]))
d=calm(marble.crop((60,300,1160,354)),.55,.62);d.putalpha(m);d.save(OUT+'row_dark.png')
m=Image.new('L',(512,128));ImageDraw.Draw(m).ellipse((40,26,472,102),fill=190);m=m.filter(ImageFilter.GaussianBlur(20));d=Image.new('RGB',(512,128),(3,12,26));d.putalpha(m);d.save(OUT+'shade.png')
# TP lines: a fine line with a pointed notch at each end
def line(name,cols,glow=None):
    W,H=256,12;m=Image.new('L',(W*S,H*S));q=ImageDraw.Draw(m)
    def shape(q,g,f):
        y=H*S/2;q.polygon([((3-g)*S,y),(10*S,y-(2.1+g)*S),((W-10)*S,y-(2.1+g)*S),((W-5)*S,y-(3.6+g)*S),((W-2+g)*S,y),((W-5)*S,y+(3.6+g)*S),((W-10)*S,y+(2.1+g)*S),(10*S,y+(2.1+g)*S)],fill=f)
    shape(q,0,255);core=m.resize((W,H),Image.LANCZOS);o=Image.new('L',m.size);shape(ImageDraw.Draw(o),1.1,225);edge=o.resize((W,H),Image.LANCZOS)
    im=Image.new('RGBA',(W,H),(0,0,0,0))
    if glow:
        g=core.filter(ImageFilter.GaussianBlur(2.2)).point(lambda v:min(255,int(v*1.5)));x=Image.new('RGBA',(W,H),glow+(0,));x.putalpha(g);im=Image.alpha_composite(im,x)
    x=Image.new('RGBA',(W,H),(4,12,26,0));x.putalpha(edge);im=Image.alpha_composite(im,x)
    x=vert(W,H,cols).convert('RGBA');x.putalpha(core);Image.alpha_composite(im,x).save(OUT+name)
gold=[(255,252,214),(255,248,196),(255,224,112),(224,164,48),(176,116,30)]
line('line_gold.png',gold);line('line_glow.png',[(255,255,240),(255,252,215),(255,232,140),(240,184,70),(200,140,40)],(255,190,60))
line('line_fill.png',[(225,252,255),(190,244,250),(110,206,226),(50,140,180),(40,110,160)]);line('line_empty.png',[(40,62,82),(36,56,76),(26,42,62),(20,32,50),(20,32,50)])
# HP gauge: a glowing glass tube (frame, then its fill, drawn in greys and coloured in the game)
W,H=512,32
o,i=rounded(W,H,9,6),rounded(W,H,7,8.5)
g=o.filter(ImageFilter.GaussianBlur(3)).point(lambda v:int(v*.75));f=Image.new('RGBA',(W,H),(6,22,44,0));f.putalpha(g)
x=vert(W,H,[(190,240,250),(150,215,235),(70,130,165),(96,160,190)]).convert('RGBA');x.putalpha(o);f=Image.alpha_composite(f,x)
x=vert(W,H,[(4,12,24),(8,22,40),(14,34,56)]).convert('RGBA');x.putalpha(i);Image.alpha_composite(f,x).save(OUT+'gauge.png')
x=vert(504,14,[(255,255,255),(250,250,250),(214,214,214),(168,168,168),(200,200,200)]).convert('RGBA');x.save(OUT+'gauge_fill.png')
# chat: a panel of etched glass, with metal corners and a jewelled title line
base=calm(Image.blend(woven,etched,.62),.38,.92).resize((700,459),Image.LANCZOS).crop((0,60,700,340))
base=Image.blend(base,vert(700,280,[(44,104,118),(20,66,98),(10,34,72)]),.42)
m,n=rounded(700,280,16),rounded(700,280,14.5,1.6);im=Image.composite(vert(700,280,[(176,238,250),(110,186,212),(66,132,172),(80,150,190)]),base,ImageChops.subtract(m,n));im.putalpha(m.point(lambda v:int(v*.95)));im.save(OUT+'panel.png')
c=trim('corner',(110,110),'corner_tl.png');c.transpose(Image.FLIP_LEFT_RIGHT).save(OUT+'corner_tr.png');c.transpose(Image.FLIP_TOP_BOTTOM).save(OUT+'corner_bl.png');c.transpose(Image.ROTATE_180).save(OUT+'corner_br.png')
trim('title_line',(900,90),'title_line.png');trim('gauge_frame',(1000,90),'gauge_frame.png');trim('ring',(520,520),'ring.png');trim('divider',(700,60),'divider.png')
for g in('gem_ally','gem_enemy'):trim(g,(96,96),g+'.png')
trim('scroll_up',(64,48),'scroll_up.png');trim('scroll_down',(64,48),'scroll_down.png')
# ---- the bold kit: framed panels, selection bar, cast and XP bars, menu icons
import glob,os
def kit(n,scale):
    i=Image.open('parts/kit/%s.png'%n).convert('RGBA');return i.resize((round(i.width*scale),round(i.height*scale)),Image.LANCZOS)
kit('panel',.45).save(OUT+'frame.png')
d=kit('dark',.45)                         # calmer marble, so numbers stay easy to read
a=d.getchannel('A');c=d.convert('RGB');W,H=c.size;box=(30,30,W-30,H-30);m=Image.new('L',c.size,0);ImageDraw.Draw(m).rounded_rectangle(box,20,fill=150);m=m.filter(ImageFilter.GaussianBlur(5))
c=Image.composite(ImageEnhance.Brightness(c.filter(ImageFilter.GaussianBlur(5))).enhance(.62),c,m);c.putalpha(a);c.save(OUT+'frame_dark.png')
kit('select',.32).save(OUT+'select.png');kit('cast',.32).save(OUT+'cast.png');kit('plaque',.36).save(OUT+'plaque.png');kit('medallion',.24).save(OUT+'medallion.png');kit('crest',.24).save(OUT+'crest.png')
# XP bar: a glass tube in gold rails, with the kit's wings and nine diamonds
x=Image.open('parts/kit/xp.png').convert('RGBA');W,H=1160,56;k=H/x.height*.98
wing=x.crop((0,0,205,x.height));wing=wing.resize((round(205*k),round(x.height*k)),Image.LANCZOS);gem=x.crop((296,28,356,92)).resize((26,28),Image.LANCZOS)
rail=rounded(W-120,18,8);hole=rounded(W-120,18,5.5,3.2);b=Image.new('RGBA',(W,H),(0,0,0,0));t=vert(W-120,18,[(255,238,170),(214,158,60),(120,74,22),(236,186,84)]).convert('RGBA');t.putalpha(ImageChops.subtract(rail,hole));b.paste(t,(60,19),t)
for n in range(1,10):b.alpha_composite(gem,(round(66+(W-132)*n/10)-13,14))
b.alpha_composite(wing,(0,0));b.alpha_composite(wing.transpose(Image.FLIP_LEFT_RIGHT),(W-wing.width,0));b.save(OUT+'xp.png')
for f in glob.glob('parts/menu/*.png'):i=Image.open(f);i.thumbnail((80,80),Image.LANCZOS);i.save('addon/mistglass/art/menu/'+os.path.basename(f))
