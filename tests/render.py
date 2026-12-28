import os
"""Draw tests/mock.lua's calls to a picture. usage: render.py calls.txt addon_dir out.png"""
import sys
from PIL import Image,ImageDraw,ImageFont,ImageChops,ImageFilter
calls,root,out=sys.argv[1:4];W=Image.new('RGBA',(1920,1080));d=ImageDraw.Draw(W);BG=sys.argv[4] if len(sys.argv)>4 else None
for y in range(1080):d.line((0,y,1920,y),fill=(120-y//18,150-y//16,150-y//10,255) if y<430 else (84+(y-430)//30,104-(y-430)//26,46,255))
n=Image.effect_noise((1920,1080),40).filter(ImageFilter.GaussianBlur(1.5));W=Image.blend(W,Image.merge('RGBA',[n]*3+[Image.new('L',n.size,255)]),.12)
if BG:W=Image.open(BG).convert('RGBA').resize((1920,1080)).filter(ImageFilter.GaussianBlur(14))
C={};F={}
col=lambda c:(lambda c:(c&255,c>>8&255,c>>16&255,c>>24&255))(int(float(c)))
CLIP=None
def over(im,x,y):
    if CLIP:
        a,b,c,e=max(x,CLIP[0]),max(y,CLIP[1]),min(x+im.width,CLIP[2]),min(y+im.height,CLIP[3])
        if c<=a or e<=b:return
        im=im.crop((a-x,b-y,c-x,e-y));x,y=a,b
    W.alpha_composite(im,(max(0,x),max(0,y)),(max(0,-x),max(0,-y))) if x<1920 and y<1080 and x>-im.width and y>-im.height else None
def part(p):                                    # the letters' own size in the size asked for, as ImGui does it
    import struct
    b=open(p,'rb').read();T={b[12+i*16:16+i*16]:struct.unpack('>I',b[20+i*16:24+i*16])[0] for i in range(struct.unpack('>H',b[4:6])[0])}
    u=struct.unpack('>H',b[T[b'head']+18:T[b'head']+20])[0];a,e=struct.unpack('>hh',b[T[b'hhea']+4:T[b'hhea']+8]);return u/(a-e)
count={}
L=open(calls,encoding='utf-8').read().split('\n')
if 'CUT' in L:L=L[L.index('CUT')+1:]
for line in filter(None,L):
    p=line.rstrip('\n').split('\t');count[p[0]]=count.get(p[0],0)+1
    if p[0]=='CLIP':CLIP=[round(float(v)) for v in p[1:5]] if len(p)>4 else None;continue
    if p[0]=='GRAD' and (float(p[3])<=float(p[1]) or float(p[4])<=float(p[2])):print('empty gradient',p[1:5]);continue
    if p[0]=='IMG':
        t=C.setdefault(p[1],None) or C.__setitem__(p[1],Image.open(os.path.join(root,p[1])).convert('RGBA')) or C[p[1]]
        x0,y0,x1,y1,u0,v0,u1,v1=map(float,p[2:10]);X0,Y0,X1,Y1=map(round,(x0,y0,x1,y1))
        if X1<=X0 or Y1<=Y0:continue
        fx,fy=u0>u1,v0>v1;u0,u1=sorted((u0,u1));v0,v1=sorted((v0,v1))
        im=t.resize((X1-X0,Y1-Y0),Image.BILINEAR if (u1-u0)<.99 else Image.LANCZOS,box=(max(0,u0*t.width),max(0,v0*t.height),min(t.width,u1*t.width),min(t.height,v1*t.height)))
        if fx:im=im.transpose(Image.FLIP_LEFT_RIGHT)
        if fy:im=im.transpose(Image.FLIP_TOP_BOTTOM)
        r,g,b,a=col(p[10]);im=ImageChops.multiply(im,Image.new('RGBA',im.size,(r,g,b,a)));over(im,X0,Y0)
    else:
        if p[0]=='TXT':
            s=float(p[2]);f=F.get((p[1],round(s))) or F.setdefault((p[1],round(s)),ImageFont.truetype(p[1],s*part(p[1])));x,y=float(p[3]),float(p[4])
            w=int(f.getlength(p[6]))+8;im=Image.new('RGBA',(w,int(s*1.5)));ImageDraw.Draw(im).text((2,0),p[6],font=f,fill=col(p[5]));over(im,round(x)-2,round(y))
        else:
            v=list(map(float,p[1:]));xy=v[:6] if p[0]=='TRI' else v[:4]
            bx,by=int(min(xy[0::2]))-1,int(min(xy[1::2]))-1;w,h=int(max(xy[0::2]))-bx+3,int(max(xy[1::2]))-by+3;im=Image.new('RGBA',(w*3,h*3));q=ImageDraw.Draw(im);c=[(z-(by if i%2 else bx))*3 for i,z in enumerate(xy)]
            if p[0]=='TRI':q.polygon(c,fill=col(p[7]))
            elif p[0]=='RECT':q.rounded_rectangle(c,v[5]*3,fill=col(p[5]))
            else:q.rectangle(c,fill=tuple((a+b)//2 for a,b in zip(col(p[5]),col(p[6]))))
            over(im.resize((w,h),Image.LANCZOS),bx,by)
W.convert('RGB').save(out);print(count)
