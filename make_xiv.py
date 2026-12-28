"""The FFXIV-style skin's own windows, rows, tabs, ring and hotbar box: art/skins/xiv, the same sizes as art/glass. All drawn here.
usage: make_xiv.py   (needs numpy, pillow)"""
import math,os
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
O='addon/mistglass/art/skins/xiv/';os.makedirs(O,exist_ok=True);S=4
GOLD,DIM,DARK=(196,166,108),(118,98,64),(12,11,10)
def save(n,i):i.save(O+n+'.png',optimize=True)
def mask(w,h,box,r):
    m=Image.new('L',(w*S,h*S));ImageDraw.Draw(m).rounded_rectangle([v*S for v in box[:2]]+[v*S-1 for v in box[2:]],r*S,fill=255);return m.resize((w,h),Image.LANCZOS)
def window(n,w,h,r,line,stops,alpha=246,edge=GOLD):   # dark, a lighter band at the top, a thin gold edge
    y=np.arange(h);c=np.stack([np.interp(y,[s[0]*h for s in stops],[s[1][i] for s in stops]) for i in range(3)],-1)[:,None].repeat(w,1)
    o=Image.new('RGBA',(w,h));o.paste((*DARK,235),mask=mask(w,h,(0,0,w,h),r));
    g=np.linspace(1.12,.72,h)[:,None,None]*np.array(edge)[None,None];o.paste(Image.fromarray(np.dstack([g.repeat(w,1).clip(0,255),np.full((h,w),255)]).astype(np.uint8),'RGBA'),mask=mask(w,h,(line*.6,line*.6,w-line*.6,h-line*.6),r-1))
    o.paste((*DARK,255),mask=mask(w,h,(line*1.6,line*1.6,w-line*1.6,h-line*1.6),r-2))
    b=mask(w,h,(line*2.2,line*2.2,w-line*2.2,h-line*2.2),r-3);a=np.asarray(o).astype(float).copy();m=np.asarray(b)/255.
    a[...,:3]=a[...,:3]*(1-m[...,None])+c*m[...,None];a[...,3]=np.where(m>.5,alpha,a[...,3]);save(n,Image.fromarray(a.clip(0,255).astype(np.uint8),'RGBA'))
W=((0,(82,79,74)),(.045,(66,63,59)),(.155,(50,48,45)),(.165,(41,40,38)),(1,(33,32,31)))
window('frame',549,533,13,4,W);window('frame_dark',536,368,12,3.4,((0,(62,60,57)),(.05,(48,46,44)),(1,(30,29,28))),238)
window('panel',700,280,8,2.4,((0,(52,50,48)),(1,(32,31,30))),232,DIM);window('input',640,40,8,2,((0,(16,15,15)),(1,(26,25,24))),240,DIM)
window('plaque',449,122,16,3.4,((0,(92,88,82)),(.5,(62,59,55)),(1,(44,42,40))))
def row(n,w,h,c,a,fade,line):
    x=np.linspace(0,1,w);f=np.clip(x/fade,0,1)*np.clip((1-x)/fade,0,1);f=f*f*(3-2*f);y=np.linspace(-1,1,h)
    v=np.exp(-(y*1.1)**2)*.8+.2;q=np.zeros((h,w,4));q[...,:3]=c;q[...,3]=a*v[:,None]*f[None];
    if line:
        q[[0,1,-2,-1],:,:3]=line;q[[0,1,-2,-1],:,3]=f*235
    save(n,Image.fromarray(q.clip(0,255).astype(np.uint8),'RGBA'))
row('row_me',1100,54,(150,114,48),190,.12,(236,206,132));row('row_pick',1100,54,(188,146,64),190,.10,(250,224,150));row('row_dark',1100,54,(22,22,23),205,.10,None);row('select',787,62,(176,134,56),225,.09,(255,228,150))
d=np.zeros((49,700,4));x=np.linspace(0,1,700);f=np.clip(x/.3,0,1)*np.clip((1-x)/.3,0,1);d[23:26,:,:3]=GOLD;d[23:26,:,3]=f*np.array([150,255,150])[:,None];save('divider',Image.fromarray(d.astype(np.uint8),'RGBA'))
def tab(n,top,bot,rim,a):
    w,h=160,34;t=np.linspace(0,1,h)[:,None,None];c=(np.array(top)*(1-t)+np.array(bot)*t).repeat(w,1);o=Image.new('RGBA',(w,h));o.paste((*rim,255),mask=mask(w,h,(0,1,w,h-1),14));b=Image.fromarray(np.dstack([c,np.full((h,w),255)]).astype(np.uint8),'RGBA');o.paste(b,mask=mask(w,h,(1.5,2.5,w-1.5,h-2.5),13));q=np.asarray(o).copy();q[...,3]=q[...,3]*a;save(n,Image.fromarray(q,'RGBA'))
tab('tab_on',(150,148,144),(92,90,87),(206,202,192),.96);tab('tab_off',(82,81,79),(50,49,48),(104,102,98),.86)
# the minimap's ring: slim bronze, eight lashings, N left to the letter
z=520;R=z/2/1.10;b=Image.new('RGBA',(z*S,z*S));q=ImageDraw.Draw(b);c=z*S/2
def circ(r,w,col):q.ellipse((c-r*S,c-r*S,c+r*S,c+r*S),outline=col,width=round(w*S))
circ(R+15,17,(22,15,9,235))
for i in range(12):
    t=i/11;k=math.sin(math.pi*(.12+.80*t));circ(R+13-t*11,1.6,(int(60+126*k),int(42+100*k),int(24+66*k),255))
for i in range(8):
    t=math.pi*i/4+math.pi/2
    if i==4:continue
    l=Image.new('RGBA',(60*S,30*S));e=ImageDraw.Draw(l)
    for j,(g,col) in enumerate((((4,4,56,26),(24,16,10,255)),((6,6,54,24),(150,112,70,255)),((8,8,52,13),(214,176,120,255)),((8,19,52,22),(92,64,38,255)))):e.rounded_rectangle([v*S*.62+(0 if n%2 else 11*S) for n,v in enumerate(g)],3*S,fill=col)
    l=l.rotate(-math.degrees(t),expand=True,resample=Image.BICUBIC);px,py=c+math.cos(t)*(R+8)*S,c+math.sin(t)*(R+8)*S;b.alpha_composite(l,(round(px-l.width/2),round(py-l.height/2)))
sh=Image.new('L',(z*S//4,z*S//4));ImageDraw.Draw(sh).ellipse([v/4 for v in(c-(R+1)*S,c-(R+1)*S,c+(R+1)*S,c+(R+1)*S)],outline=150,width=9);save('ring',b.resize((z,z),Image.LANCZOS))
# one hotbar box: a soft light rim on nothing
n=128;o=Image.new('RGBA',(n,n))
for ins,col,w in((2,(8,8,9,210),5),(5,(150,146,138,235),3),(8,(16,15,15,190),3)):
    m=np.asarray(mask(n,n,(ins,ins,n-ins,n-ins),18-ins)).astype(int)-np.asarray(mask(n,n,(ins+w,ins+w,n-ins-w,n-ins-w),18-ins-w)).astype(int);l=Image.new('RGBA',(n,n),col);l.putalpha(Image.fromarray((m.clip(0,255)*col[3]//255).astype(np.uint8)));o.alpha_composite(l)
g=np.zeros((n,n,4),np.uint8);g[...,:3]=255;g[...,3]=(np.clip(1-np.arange(n)/46,0,1)[:,None]*46*(np.asarray(mask(n,n,(11,11,n-11,n-11),9))/255)).astype(np.uint8);o.alpha_composite(Image.fromarray(g,'RGBA'));save('slot',o)
print(sorted(os.listdir(O)))
