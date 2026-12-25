"""The skins' own frames, bars and panels: art/skins/<skin>/<piece>.png, the same sizes and hollows as art/glass.
usage: make_skins.py [skin...]   (needs numpy, scipy, pillow)"""
import math,os,sys
import numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as nd
OUT='addon/mistglass/art/skins/';S=2
rng=None
def noise(w,h,cx,cy=None,oct=4,fall=.55):           # soft noise, 0-1; cx, cy = how big its lumps are in pixels
    cy=cy or cx;o=np.zeros((h,w));a=1;t=0
    for _ in range(oct):
        gw,gh=max(2,int(w/cx)+3),max(2,int(h/cy)+3);g=rng.random((gh,gw))
        yy,xx=np.mgrid[0:h,0:w];o+=a*nd.map_coordinates(g,[yy/cy+.5,xx/cx+.5],order=3,mode='reflect');t+=a;a*=fall;cx=max(1.2,cx/2);cy=max(1.2,cy/2)
    o/=t;return np.clip((o-o.min())/(np.ptp(o)+1e-9),0,1)
def ramp(t,cols):                                   # 0-1 to colours: [(place,(r,g,b))...]
    p=[c[0] for c in cols];return np.stack([np.interp(t,p,[c[1][i] for c in cols]) for i in range(3)],-1)
class Shape:                                        # a mask drawn S times too big
    def __init__(s,w,h):s.w,s.h=w,h;s.i=Image.new('L',(w*S,h*S));s.d=ImageDraw.Draw(s.i)
    def poly(s,p,f=255):s.d.polygon([(x*S,y*S) for x,y in p],fill=f);return s
    def box(s,x0,y0,x1,y1,r=0,f=255):s.d.rounded_rectangle((x0*S,y0*S,x1*S-1,y1*S-1),r*S,fill=f);return s
    def dot(s,x,y,r,f=255):s.d.ellipse(((x-r)*S,(y-r)*S,(x+r)*S,(y+r)*S),fill=f);return s
    def line(s,p,w,f=255):
        s.d.line([(x*S,y*S) for x,y in p],fill=f,width=max(1,round(w*S)),joint='curve');[s.dot(x,y,w/2,f) for x,y in (p[0],p[-1])];return s
    def m(s):return np.asarray(s.i)/255.
def light(mask,bev,rough=0,grain=None,up=1.):       # a raised shape lit from the top left: 0-1
    d=nd.distance_transform_edt(mask>.5)/S;t=np.clip(d/bev,0,1);h=np.sin(t*math.pi/2)*bev*up*S
    if rough:h=h+rough*S*(grain if grain is not None else noise(mask.shape[1],mask.shape[0],14*S))
    h=nd.gaussian_filter(h,S*.45);gy,gx=np.gradient(h);n=np.sqrt(gx*gx+gy*gy+1)
    l=(-gx*-.5-gy*-.72+.48)/n if False else (gx*.5+gy*.72+.48)/n
    return np.clip(l*.62+.22,0,1),d
class Pic:                                          # colour and alpha, laid over one another
    def __init__(s,w,h):s.w,s.h=w,h;s.c=np.zeros((h*S,w*S,3));s.a=np.zeros((h*S,w*S))
    def put(s,col,a):
        a=np.clip(a,0,1);col=np.asarray(col,float);col=np.broadcast_to(col,s.c.shape)
        o=a+s.a*(1-a);s.c=np.where(o[...,None]>1e-6,(col*a[...,None]+s.c*(s.a*(1-a))[...,None])/np.maximum(o,1e-6)[...,None],s.c);s.a=o;return s
    def glow(s,mask,col,r,k=1.):return s.put(col,np.clip(nd.gaussian_filter(mask,r*S)*k,0,1))
    def save(s,skin,name):
        p=np.dstack([s.c*s.a[...,None],s.a*255]);p=np.clip(p,0,255)
        q=[Image.fromarray(p[...,i].astype(np.float32)).resize((s.w,s.h),Image.LANCZOS) for i in range(4)];q=[np.asarray(z) for z in q]
        a=np.clip(q[3],0,255);k=np.maximum(a/255,1e-3);o=np.dstack([np.clip(z/k,0,255) for z in q[:3]]+[a]).round().astype(np.uint8)
        os.makedirs(OUT+skin,exist_ok=True);Image.fromarray(o,'RGBA').save(OUT+skin+'/'+name+'.png',optimize=True)
# ---- the four materials
SK={
 'dynamis':dict(metal=[(0,(22,20,34)),(.3,(74,70,96)),(.55,(140,136,164)),(.8,(206,202,226)),(1,(250,246,255))],edge=(10,6,20),gem=[(0,(40,8,84)),(.45,(126,44,206)),(.8,(196,130,255)),(1,(250,232,255))],glow=(150,80,255),bar=[(0,(24,14,52)),(.5,(84,46,150)),(1,(128,84,204))],rough=.5),
 'bastok':dict(metal=[(0,(34,18,10)),(.3,(98,58,28)),(.55,(168,108,54)),(.8,(226,170,98)),(1,(255,232,176))],edge=(16,9,5),gem=[(0,(70,16,2)),(.45,(214,84,14)),(.8,(255,170,60)),(1,(255,240,190))],glow=(255,120,30),bar=[(0,(70,22,6)),(.5,(190,74,16)),(1,(232,122,38))],rough=.9),
 'shadow':dict(metal=[(0,(10,10,13)),(.3,(38,38,44)),(.55,(84,84,94)),(.8,(150,150,162)),(1,(226,224,232))],edge=(4,3,5),gem=[(0,(60,0,6)),(.45,(186,10,22)),(.8,(255,84,74)),(1,(255,220,206))],glow=(255,36,24),bar=[(0,(46,2,4)),(.5,(150,14,14)),(1,(206,34,26))],rough=.9),
 'parchment':dict(metal=[(0,(40,22,12)),(.3,(74,44,26)),(.55,(108,68,42)),(.8,(140,94,60)),(1,(176,130,90))],edge=(24,13,7),gem=[(0,(66,42,14)),(.45,(158,112,48)),(.8,(220,180,100)),(1,(255,240,196))],glow=(96,58,24),bar=[(0,(190,150,98)),(.5,(204,166,112)),(1,(222,188,134))],rough=1.1)}
def metal(p,k,shape,bev=5,edge=1.6,cols=None,rough=None,drop=True):
    m=shape.m() if isinstance(shape,Shape) else shape;K=SK[k]
    if drop:p.put((0,0,0),nd.gaussian_filter(nd.shift(m,(2*S,1*S)),2.2*S)*.55)
    out=nd.gaussian_filter((nd.distance_transform_edt(m<.5)<edge*S).astype(float),S*.4);p.put(K['edge'],out*.95)
    l,d=light(m,bev,K['rough'] if rough is None else rough);c=ramp(l,cols or K['metal'])
    if k in('shadow','bastok'):c=c*(.86+.24*noise(m.shape[1],m.shape[0],9*S,oct=3))[...,None]
    if k=='parchment' and cols is None:c=c*(.80+.34*noise(m.shape[1],m.shape[0],5*S,oct=3))[...,None]
    p.put(np.clip(c,0,255),nd.gaussian_filter(m,S*.3));return p
def gem(p,k,x,y,r,tall=1.,setting=True):
    q=lambda r:[(x,y-r*tall),(x+r,y),(x,y+r*tall),(x-r,y)]
    if k=='bastok':
        if setting:metal(p,k,gear(p.w,p.h,x,y,r*1.35),3)
        m=Shape(p.w,p.h).dot(x,y,r*.62)
    elif k=='parchment':
        m=Shape(p.w,p.h).dot(x,y,r*.6)
    else:
        if setting:metal(p,k,Shape(p.w,p.h).poly(q(r*1.45)),3)
        m=Shape(p.w,p.h).poly(q(r*.95))
    mm=m.m()
    if k!='parchment':p.glow(mm,SK[k]['glow'],r*.35,.55)
    yy,xx=np.mgrid[0:p.h*S,0:p.w*S];u,v=(xx/S-x)/r,(yy/S-y)/r/tall
    if k in('bastok','parchment'):t=np.clip(.62-(u+v)*.42-(u*u+v*v)*.12,0,1)
    else:t=np.where(v<0,np.where(u<0,.92,.62),np.where(u<0,.48,.24))+.16*(1-np.clip(np.abs(u)+np.abs(v),0,1))
    p.put(SK[k]['edge'],nd.gaussian_filter((nd.distance_transform_edt(mm<.5)<1.1*S).astype(float),S*.3)*.9);p.put(ramp(t,SK[k]['gem']),mm)
def gear(w,h,x,y,r,n=10,hole=0):
    s=Shape(w,h).dot(x,y,r*.84)
    for i in range(n):
        a=i*2*math.pi/n;c,d=math.cos(a),math.sin(a);b=r*.17
        s.poly([(x+c*r*.7-d*b*1.3,y+d*r*.7+c*b*1.3),(x+c*r*1.05-d*b,y+d*r*1.05+c*b),(x+c*r*1.05+d*b,y+d*r*1.05-c*b),(x+c*r*.7+d*b*1.3,y+d*r*.7-c*b*1.3)])
    if hole:s.dot(x,y,hole,0)
    return s
def rivet(p,k,x,y,r):metal(p,k,Shape(p.w,p.h).dot(x,y,r),r*.9,1.2,SK[k]['gem'] if k=='parchment' else None,0,False)
# ---- what the panels are made of
def cloth(k,w,h,dark=False):
    W,H=w*S,h*S;yy=np.linspace(0,1,H)[:,None]
    if k=='dynamis':
        a=noise(W,H,150*S,90*S,5,.6);b=noise(W,H,70*S,120*S,5,.6);t=np.clip(np.abs(a-b)*1.9,0,1);s=np.exp(-(t*5)**2)*(.35+.65*noise(W,H,170*S))
        c=ramp(np.clip(.25+.5*a+.12*(1-yy),0,1),[(0,(9,7,20)),(.5,(20,15,42)),(1,(38,28,74))])+s[...,None]*np.array((70,34,120))*(.22 if dark else .40)
    elif k=='bastok':
        a=noise(W,H,120*S,1.6*S,3,.7);b=noise(W,H,90*S);c=ramp(np.clip(.2+.3*a+.4*b+.12*(1-yy),0,1),[(0,(22,22,23)),(.5,(40,40,41)),(1,(62,61,60))])
        r=np.clip(noise(W,H,60*S)-.66,0,1)*3;c=c+r[...,None]*np.array((44,16,2))*(.4 if dark else .8)
    elif k=='shadow':
        a=noise(W,H,40*S,oct=5,fall=.62);c=ramp(a,[(0,(11,11,13)),(.6,(24,24,28)),(1,(42,41,47))])
        n=max(7,int(w*h/26000));pts=np.stack([rng.random(n)*H,rng.random(n)*W],1);small=4
        yy2,xx2=np.mgrid[0:H:small,0:W:small];wx,wy=(noise(xx2.shape[1],xx2.shape[0],16)-.5)*70*S,(noise(xx2.shape[1],xx2.shape[0],16)-.5)*70*S
        d=np.sort(np.stack([np.hypot(yy2+wy-q[0],xx2+wx-q[1]) for q in pts]),0)[:2];e=nd.zoom(d[1]-d[0],(H/d.shape[1],W/d.shape[2]),order=1)[:H,:W]
        part=np.clip(noise(W,H,110*S)*2.1-.75,0,1);cr=np.exp(-(e/(2.0*S))**2)*(.35+.65*part);gl=np.exp(-(e/(9*S))**2)*part*(.35 if dark else .62)
        c=c*(1-.7*cr[...,None])+gl[...,None]*np.array((112,12,8))+(cr*part)[...,None]*np.array((200,42,20))*(.45 if dark else .8)
    else:
        a=noise(W,H,130*S,oct=5,fall=.62);b=noise(W,H,3*S,oct=2);c=ramp(np.clip(a*.8+b*.2,0,1),[(0,(196,166,118)),(.5,(222,197,150)),(1,(238,218,176))])
        yy,xx=np.mgrid[0:H,0:W];e=np.minimum(np.minimum(xx,W-xx),np.minimum(yy,H-yy))/S;c=c*(1-.34*np.exp(-e/24.)*(.6+.8*noise(W,H,30*S)))[...,None]
        t=noise(W,H,90*S);c=c*(1-.10*np.exp(-((t-.5)/.012)**2))[...,None]
    return np.clip(c,0,255)
def shade_in(p,m,r,k):                              # darker just inside the frame
    d=nd.distance_transform_edt(m>.5)/S;p.put((0,0,0),m*np.exp(-d/r)*k)
# ---- a frame: its band, then its corners. big = corner size
def ring_of(w,h,o,i,r):return Shape(w,h).box(o,o,w-o,h-o,r).box(i,i,w-i,h-i,max(0,r-(i-o)),0)
def flips(w,h,pts):
    for fx in(0,1):
        for fy in(0,1):yield [((w-x) if fx else x,(h-y) if fy else y) for x,y in pts]
def corners(p,k,w,h,c,x0=0,y0=0,mids=True,g=1.):
    W,H=p.w,p.h;F=lambda pts:[[(x+x0,y+y0) for x,y in q] for q in flips(w,h,pts)]
    if k=='shadow':
        s=Shape(W,H)
        for q in F([(1,1),(c*.36,8*g),(c*.98,9*g),(c*.50,21*g),(c*.40,c*.40),(21*g,c*.50),(9*g,c*.98),(8*g,c*.36)]):s.poly(q)
        metal(p,k,s,6*g)
        for q in F([(c*.24,c*.24)]):gem(p,k,*q[0],8.5*g,1.,False)
    elif k=='dynamis':
        s=Shape(W,H)
        for q in F([(3+t*c*.95,(13+math.sin(t*9)*5*(1-t))*g) for t in np.linspace(0,1,30)]):s.line(q,3.6*g)
        for q in F([((13+math.sin(t*9)*5*(1-t))*g,3+t*c*.95) for t in np.linspace(0,1,30)]):s.line(q,3.6*g)
        for q in F([(20*g,c*.72),(24*g,c*.46),(c*.34,c*.34),(c*.46,24*g),(c*.72,20*g)]):s.line(q,2.6*g)
        for a in((c*.52,12*g,4),(c*.78,13*g,-3)):
            for q in F([(a[0]-4*g,a[1]),(a[0]+a[2]*g,a[1]-11*g),(a[0]+4*g,a[1])]):s.poly(q)
            for q in F([(a[1],a[0]-4*g),(a[1]-11*g,a[0]+a[2]*g),(a[1],a[0]+4*g)]):s.poly(q)
        metal(p,k,s,2.4*g)
        for q in F([(16*g,16*g)]):gem(p,k,*q[0],9.5*g)
    elif k=='bastok':
        s=Shape(W,H)
        for q in F([(4,4),(c*.62,4),(c*.70,12*g),(c*.62,27*g),(c*.40,27*g),(27*g,c*.40),(27*g,c*.62),(12*g,c*.70),(4,c*.62)]):s.poly(q)
        metal(p,k,s,3.2*g)
        for q in F([(c*.56,15.5*g),(15.5*g,c*.56)]):
            for x,y in q:rivet(p,k,x,y,4*g)
        for q in F([(20*g,20*g)]):gem(p,k,*q[0],10*g)
    else:
        s=Shape(W,H)
        for q in F([(3,3),(c*.66,3),(c*.58,24*g),(c*.36,27*g),(27*g,c*.36),(24*g,c*.58),(3,c*.66)]):s.poly(q)
        metal(p,k,s,3.4*g,cols=SK[k]['gem'],rough=.5)
        for q in F([(16*g,16*g),(c*.50,13*g),(13*g,c*.50)]):
            for x,y in q:rivet(p,k,x,y,3.4*g)
    if mids:
        for y in(14*g+y0,y0+h-14*g):
            x=x0+w/2;d=1 if y<y0+h/2 else -1
            if k=='shadow':metal(p,k,Shape(W,H).poly([(x-40*g,y),(x-12*g,y-7*g*d),(x,y-14*g*d),(x+12*g,y-7*g*d),(x+40*g,y),(x+12*g,y+9*g*d),(x,y+17*g*d),(x-12*g,y+9*g*d)]),5*g);gem(p,k,x,y+1*d,7*g,1.2,False)
            elif k=='dynamis':
                s=Shape(W,H)
                for f in(-1,1):s.line([(x+f*(6+t*32)*g,y+math.sin(t*6)*5*(1-t)*g*d) for t in np.linspace(0,1,16)],2.8*g)
                metal(p,k,s,2);gem(p,k,x,y,7.5*g,1.15)
            elif k=='bastok':metal(p,k,Shape(W,H).poly([(x-34*g,y-7*g),(x+34*g,y-7*g),(x+26*g,y+11*g*d),(x-26*g,y+11*g*d)] if d>0 else [(x-34*g,y+7*g),(x+34*g,y+7*g),(x+26*g,y-11*g),(x-26*g,y-11*g)]),3*g);[rivet(p,k,x+f*18*g,y+1*d,3.6*g) for f in(-1,1)];gem(p,k,x,y+1*d,7*g)
            else:metal(p,k,Shape(W,H).box(x-22*g,y-8*g,x+22*g,y+8*g,4),3*g,cols=SK[k]['gem'],rough=.5);[rivet(p,k,x+f*13*g,y,3*g) for f in(-1,1)]
BAND={'dynamis':(9,18,7,3),'bastok':(7,24,6,4),'shadow':(8,22,5,5),'parchment':(6,26,12,4)}
def band(p,k,w,h,x0=0,y0=0,g=1.):
    o,i,r,b=BAND[k];o,i,r=o*g,i*g,r*g
    s=Shape(p.w,p.h).box(x0+o,y0+o,x0+w-o,y0+h-o,r).box(x0+i,y0+i,x0+w-i,y0+h-i,max(1,r-i+o),0);metal(p,k,s,b*g)
    m=(o+i)/2
    q=Shape(p.w,p.h).box(x0+m-.8,y0+m-.8,x0+w-m+.8,y0+h-m+.8,r*.6).box(x0+m+.8,y0+m+.8,x0+w-m-.8,y0+h-m-.8,r*.5,0).m()
    if k=='parchment':p.put((206,164,104),q*.75)
    elif k=='shadow':p.put((0,0,0),q*.5)
    elif k=='bastok':p.put((30,16,8),q*.55)
def frame(k,name,w,h,c,dark,mids):
    p=Pic(w,h);i=(BAND[k][0]+BAND[k][1])/2;m=Shape(w,h).box(i,i,w-i,h-i,5).m();p.put(cloth(k,w,h,dark),m*(.97 if k=='parchment' else .95));shade_in(p,m,26 if k!='parchment' else 14,.5 if k!='parchment' else .22)
    band(p,k,w,h);corners(p,k,w,h,c,0,0,mids,1. if c>75 else .82);p.save(k,name)
def point_box(x0,y0,x1,y1,t):m=(y0+y1)/2;return [(x0+t,y0),(x1-t,y0),(x1,m),(x1-t,y1),(x0+t,y1),(x0,m)]
def tube(p,k,x0,y0,x1,y1,rim,tip,bev=3):            # rim round a hollow with pointed ends
    s=Shape(p.w,p.h)
    if k in('bastok','parchment'):s.box(x0-rim,y0-rim,x1+rim,y1+rim,rim+3).box(x0,y0,x1,y1,3,0)
    else:s.poly(point_box(x0-tip-rim,y0-rim,x1+tip+rim,y1+rim,tip+rim)).poly(point_box(x0-tip*.3,y0,x1+tip*.3,y1,tip*.6),0)
    metal(p,k,s,bev)
def ends(p,k,x0,x1,y,r):
    for x,f in((x0,-1),(x1,1)):
        if k=='shadow':metal(p,k,Shape(p.w,p.h).poly([(x+f*r*1.9,y),(x+f*r*.3,y-r*1.05),(x-f*r*1.5,y-r*.75),(x-f*r*.6,y),(x-f*r*1.5,y+r*.75),(x+f*r*.3,y+r*1.05)]),4);gem(p,k,x,y,r*.5,1,False)
        elif k=='dynamis':
            s=Shape(p.w,p.h).poly([(x+f*r*1.9,y),(x+f*r*.5,y-r*.32),(x+f*r*.5,y+r*.32)])
            for d in(-1,1):s.line([(x-f*(t*2.1-.2)*r,y+d*(math.sin(t*3.1)*.95)*r) for t in np.linspace(0,1,14)],r*.2)
            metal(p,k,s,2);gem(p,k,x,y,r*.55)
        elif k=='bastok':metal(p,k,Shape(p.w,p.h).box(min(x-f*r*1.3,x+f*r*1.0),y-r*.95,max(x-f*r*1.3,x+f*r*1.0),y+r*.95,3),3);gem(p,k,x,y,r*.62)
        else:metal(p,k,Shape(p.w,p.h).box(min(x-f*r*1.2,x+f*r*1.0),y-r*.92,max(x-f*r*1.2,x+f*r*1.0),y+r*.92,5),3,cols=SK[k]['gem'],rough=.5);rivet(p,k,x,y,r*.28)
def barfill(p,k,m,w,h,strong=1.):
    yy=np.linspace(0,1,h*S)[:,None]*np.ones((1,w*S));t=np.clip(.25+.75*np.exp(-((yy-.36)/.26)**2)*(.7+.3*noise(w*S,h*S,60*S,8*S)),0,1);p.put(ramp(t,SK[k]['bar']),m*strong)
def make(k):
    global rng
    def fresh(n):
        global rng
        rng=np.random.default_rng(1000+n)
    fresh(1);frame(k,'frame',549,533,85,False,True)
    fresh(2);frame(k,'frame_dark',536,368,67,True,False)
    fresh(3);w,h=449,122;p=Pic(w,h)                 # title plate
    b=point_box(28,18,w-28,h-18,26) if k in('shadow','dynamis') else None
    q=Shape(w,h).poly(b) if b else Shape(w,h).box(22,20,w-22,h-20,8)
    m=q.m();c=cloth('parchment' if False else k,w,h,True)
    if k=='parchment':l,_=light(m,6,1.4);c=ramp(l,SK[k]['metal'])*(.72+.3*noise(w*S,h*S,6*S))[...,None]
    else:
        t=np.linspace(0,1,h*S)[:,None];c=c+np.exp(-((t-.80)/.16)**2)[...,None]*np.array(SK[k]['glow'])*(.34 if k!='bastok' else .16)
        if k=='bastok':c=c*.8+ramp(np.full(m.shape,.36),SK[k]['metal'])*.45
    p.put(np.clip(c,0,255),m*.98)
    inner=Shape(w,h).poly(point_box(28,18,w-28,h-18,26)).poly(point_box(39,27,w-39,h-27,20),0) if b else Shape(w,h).box(22,20,w-22,h-20,8).box(30,28,w-30,h-28,5,0)
    if k=='parchment':
        a=Shape(w,h).box(29,27,w-29,h-27,6).box(31,29,w-31,h-29,5,0).m();p.put((206,164,104),a*.8);[rivet(p,k,x,y,5) for x in(48,w-48) for y in(61,)]
    else:metal(p,k,inner,4);ends(p,k,34,w-34,61,20)
    if k=='shadow':metal(p,k,Shape(w,h).poly([(w/2-34,19),(w/2,2),(w/2+34,19),(w/2,30)]),4) if False else None
    p.save(k,'plaque')
    fresh(4);w,h=787,62;p=Pic(w,h);r=point_box(24,11,w-24,h-11,16) if k in('shadow','dynamis') else None      # the bar on the row picked
    q=Shape(w,h).poly(r) if r else Shape(w,h).box(16,11,w-16,h-11,5);m=q.m()
    if k!='parchment':p.glow(m,SK[k]['glow'],4,.55)
    barfill(p,k,m,w,h,.96)
    o=nd.distance_transform_edt(m>.5)/S;p.put(SK[k]['metal'][3 if k!='parchment' else 1][1],((o>0)&(o<2.0)).astype(float)*.95);ends(p,k,30,w-30,31,14);p.save(k,'select')
    fresh(5);w,h=784,87;p=Pic(w,h);tube(p,k,95,34,714,58,9,16);ends(p,k,740,740.01,46,1) if False else None
    metal(p,k,(gear(w,h,46,45,41,12) if k=='bastok' else Shape(w,h).dot(46,45,34) if k=='parchment' else Shape(w,h).poly([(46,4),(66,25),(92,45),(66,65),(46,86),(26,65),(2,45),(26,25)])),5);gem(p,k,46,45,20,1,False)
    metal(p,k,Shape(w,h).poly([(712,24),(738,30),(780,46),(738,62),(712,68),(722,46)]) if k!='bastok' and k!='parchment' else Shape(w,h).box(712,22,752,70,5),4);gem(p,k,734,46,9,1,False);p.save(k,'cast')
    fresh(6);w,h=1000,66;p=Pic(w,h);tube(p,k,84,16,914,50,8,18);ends(p,k,48,w-48,33,22);p.save(k,'gauge_frame')
    fresh(7);w,h=1160,56;p=Pic(w,h)                 # experience
    metal(p,k,Shape(w,h).box(58,17,w-58,24,2).box(58,33,w-58,40,2),2.4)
    for n in range(1,10):
        x=66+(w-132)*n/10
        if k in('shadow','dynamis'):metal(p,k,Shape(w,h).poly([(x,14 if n!=5 else 6),(x+5,28),(x,43 if n!=5 else 50),(x-5,28)]),2.4)
        else:metal(p,k,Shape(w,h).box(x-4,15,x+4,42,2),2.4)
        if n==5:gem(p,k,x,28,9,1.2)
    s=Shape(w,h)
    for f in(0,1):
        X=lambda x:w-x if f else x
        if k=='shadow':[s.poly([(X(96),28-d*3),(X(70),28-d*14),(X(8),28-d*26),(X(40),28-d*7),(X(46),28)]) for d in(-1,1)]
        elif k=='dynamis':[s.line([(X(92-t*82),28-d*(math.sin(t*4.2)*13+t*8)) for t in np.linspace(0,1,24)],4-0) for d in(-1,1)]
        else:s.box(min(X(30),X(78)),12,max(X(30),X(78)),44,4)
    metal(p,k,s,3.4,cols=SK[k]['gem'] if k=='parchment' else None)
    for x in(62,w-62):gem(p,k,x,28,10)
    p.save(k,'xp')
    fresh(8);w=h=520;p=Pic(w,h);s=Shape(w,h)         # round the minimap
    n={'shadow':24,'dynamis':16,'bastok':28,'parchment':32}[k]
    for i in range(n):
        a=i*2*math.pi/n;c,d=math.cos(a),math.sin(a);R=259 if i%(n//4)==0 else 252 if i%(n//8 or 1)==0 else 247;b=7 if R==259 else 4.5
        if k=='bastok':R,b=257,9
        if k!='parchment':s.poly([(260+c*234-d*b*1.7,260+d*234+c*b*1.7),(260+c*R-d*(b if k=='bastok' else .5),260+d*R+c*(b if k=='bastok' else .5)),(260+c*R+d*(b if k=='bastok' else .5),260+d*R-c*(b if k=='bastok' else .5)),(260+c*234+d*b*1.7,260+d*234-c*b*1.7)])
    R0={'shadow':243,'dynamis':241,'bastok':250,'parchment':253}[k];s.dot(260,260,R0).dot(260,260,225,0);metal(p,k,s,5,cols=SK[k]['gem'] if k=='parchment' else None)
    q=Shape(w,h).dot(260,260,(R0+225)/2+1.2).dot(260,260,(R0+225)/2-1.2,0).m();p.put(SK[k]['glow'] if k!='bastok' else (40,22,10),q*(.35 if k!='bastok' else .6))
    for i in range(32 if k=='parchment' else 0):
        a=i*math.pi/16;L=9 if i%4 else 20;p.put((58,34,14),Shape(w,h).line([(260+math.cos(a)*(250-L),260+math.sin(a)*(250-L)),(260+math.cos(a)*250,260+math.sin(a)*250)],1.8).m()*.85)
    for x,y in((260,18),(260,502),(18,260),(502,260)):gem(p,k,x,y,11)
    p.save(k,'ring')
    fresh(9);w,h=1200,489;p=Pic(w,h)                 # the portrait and its three bars
    metal(p,k,Shape(w,h).box(470,152,1150,157,2),2)
    link=Shape(w,h).box(462,170,474,410,3)
    for a in(206,291,376):link.poly([(462,a-9),(500,a-6),(500,a+6),(462,a+9)])
    metal(p,k,link,3)
    for a,b in((185,227),(270,313),(355,398)):
        tube(p,k,534,a,1138,b,8,18)
        y=(a+b)/2
        for x in(508,1164):gem(p,k,x,y,13)
    X0,Y0=12,14;bw,bh=496-12-12,475-14
    hole=Shape(w,h).box(10,12,486,478,8).box(34,46,462,444,3,0);metal(p,k,hole,7)
    q=Shape(w,h).box(21,29,475,461,4).box(23,31,473,459,3,0).m();p.put((206,164,104) if k=='parchment' else (0,0,0),q*.6)
    corners(p,k,482,474,84,7,8,True,1.12);p.save(k,'vitals')
    fresh(10);w,h=700,280;p=Pic(w,h);m=Shape(w,h).box(2,2,w-2,h-2,12).m();p.put(cloth(k,w,h,True),m*.95);o=nd.distance_transform_edt(m>.5)/S;p.put(SK[k]['metal'][2][1],((o>0)&(o<2.2)).astype(float));p.save(k,'panel')
    ink=k=='parchment'
    def strip(n,name,w,h,r,stops,lo,hi,a,rim=True):  # rows and tabs
        fresh(n);p=Pic(w,h);m=Shape(w,h).box(1,1,w-1,h-1,r).m();x=np.interp(np.linspace(0,1,w*S),[s[0] for s in stops],[s[1] for s in stops])[None,:]
        yy=np.linspace(1,0,h*S)[:,None]*np.ones((1,w*S));t=np.clip(yy*.75+.35*(noise(w*S,h*S,40*S,6*S)-.4),0,1);p.put(ramp(t,[(0,lo),(1,hi)]),m*a*x)
        if rim:o=nd.distance_transform_edt(m>.5)/S;p.put(SK[k]['metal'][3 if not ink else 1][1],((o>0)&(o<1.4)).astype(float)*x*.8)
        p.save(k,name)
    B=[c[1] for c in SK[k]['bar']];mix=lambda a,b,t:tuple(a[i]+(b[i]-a[i])*t for i in range(3));z=[(0,0),(.3,.92),(1,1)] if not ink else [(0,0),(.05,.92),(1,1)]
    strip(11,'row_me',1100,54,12,z,B[0],mix(B[0],B[1],.8),.93)
    strip(12,'row_pick',1100,54,12,[(a,b*.62) for a,b in z],B[0],B[1],.93)
    d=(SK[k]['edge'],mix(SK[k]['edge'],SK[k]['metal'][1][1],.55)) if not ink else ((214,186,138),(232,210,166))
    strip(13,'row_dark',1100,54,10,[(0,0),(.3,.8),(.9,.8),(1,0)] if not ink else [(0,0),(.04,.86),(.96,.86),(1,0)],d[0],d[1],.95,False)
    L=SK['parchment']['metal']
    strip(14,'tab_on',160,34,8,[(0,1),(1,1)],B[0] if not ink else L[1][1],B[1] if not ink else L[3][1],.95)
    strip(15,'tab_off',160,34,8,[(0,.8),(1,.8)],SK[k]['edge'],mix(SK[k]['edge'],SK[k]['metal'][1][1],.7),.9)
    strip(16,'input',640,40,9,[(0,1),(1,1)],d[0],d[1],.97)
    fresh(17);p=Pic(700,49);metal(p,k,Shape(700,49).poly([(40,24.5),(330,22),(330,27)]).poly([(660,24.5),(370,22),(370,27)]),2);gem(p,k,350,24.5,11);ends(p,k,34,666,24.5,9);p.save(k,'divider')
    fresh(18);w,h=124,75;p=Pic(w,h);s=Shape(w,h)
    for f in(-1,1):[s.poly([(62+f*8,30+i*7),(62+f*(58-i*9),10+i*13),(62+f*(30-i*4),36+i*9),(62+f*8,44+i*5)]) for i in range(3)]
    metal(p,k,s,3,cols=SK[k]['gem'] if ink else None);gem(p,k,62,37,20,1.25);p.save(k,'crest')
    print(k,'done',flush=True)
if __name__=='__main__':
    for k in(sys.argv[1:] or SK):make(k)
