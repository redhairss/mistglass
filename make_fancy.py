"""The fancy skins: painted sheets (parts/fancy/<skin>/party menu portrait ring bars .png) cut into art/skins/<skin>/, and
addon/mistglass/mist/fancy.lua, which says where in each picture the window, slot or hole is.
usage: make_fancy.py [skin...]   (needs numpy, scipy, pillow)"""
import os,sys,json
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy import ndimage as nd
SRC,OUT='parts/fancy/','addon/mistglass/art/skins/'
# party, menu: (corner ends, middle starts) across, (top ends, bottom starts) down, as parts of the painted piece; what repeats is between them
SK=json.load(open('fancy.json'))
A=lambda im:np.asarray(im.getchannel('A'))
def load(k,n):
    im=Image.open(SRC+k+'/'+n+'.png').convert('RGBA');a=np.asarray(im).copy();a[a[...,3]<14]=0
    lab,m=nd.label(a[...,3]>40);sz=nd.sum(a[...,3]>40,lab,range(1,m+1))           # specks far from anything go
    if m>1:
        bad=np.isin(lab,[i+1 for i,s in enumerate(sz) if s<max(sz)*.0006]);a[bad]=0
    return Image.fromarray(a)
def crop(im,pad=4):
    b=im.getchannel('A').point(lambda v:255 if v>30 else 0).getbbox();return im.crop((max(0,b[0]-pad),max(0,b[1]-pad),min(im.width,b[2]+pad),min(im.height,b[3]+pad)))
def mirror(im,cx):                                  # the left half, and the same turned round: both halves join anywhere
    w=int(round(cx));l=im.crop((0,0,w,im.height));o=Image.new('RGBA',(w*2,im.height));o.paste(l,(0,0));o.paste(l.transpose(Image.FLIP_LEFT_RIGHT),(w,0));return o
def small(im,w):
    s=w/im.width;a=np.asarray(im).astype(np.float32);al=a[...,3:]/255;a=np.concatenate([a[...,:3]*al,a[...,3:]],-1)
    sz=(int(round(w)),int(round(im.height*s)));c=[np.asarray(Image.fromarray(a[...,i]).resize(sz,Image.LANCZOS)) for i in range(4)]
    q=np.clip(c[3],0,255);k=np.maximum(q/255,1e-3);return Image.fromarray(np.dstack([np.clip(z/k,0,255) for z in c[:3]]+[q]).round().astype(np.uint8),'RGBA')
def run(line,at):                                   # how far the same state goes on both sides of at
    l=r=at
    while l>0 and line[l-1]:l-=1
    while r<len(line)-1 and line[r+1]:r+=1
    return l,r+1
def inside(im):                                     # the plain panel in the middle of a window
    a=np.asarray(im).astype(int);h,w=a.shape[:2];c=np.median(a[h//2-20:h//2+20,w//2-20:w//2+20].reshape(-1,4),0)
    ok=(np.abs(a[...,:3]-c[:3]).max(-1)<20)&(a[...,3]>200)
    X=[run(ok[int(h*f)],w//2) for f in(.50,.54,.58,.62)];x0,x1=int(np.median([x[0] for x in X])),int(np.median([x[1] for x in X]))
    Y=[run(ok[:,int(x0+(x1-x0)*f)],h//2) for f in(.10,.13,.16,.84,.87,.90)];return x0,int(np.median([y[0] for y in Y])),x1,int(np.median([y[1] for y in Y])),c
def hole(im,at=None):                               # a see-through opening: its box
    e=A(im)<60;h,w=e.shape;x,y=at or(w//2,h//2);X=[run(e[min(h-1,max(0,y+d))],x) for d in(-2,0,2)];x0,x1=int(np.median([q[0] for q in X])),int(np.median([q[1] for q in X]))
    Y=[run(e[:,int(x0+(x1-x0)*f)],y) for f in(.3,.4,.6,.7)];return x0,int(np.median([q[0] for q in Y])),x1,int(np.median([q[1] for q in Y]))
def save(k,n,im,colors=None):
    os.makedirs(OUT+k,exist_ok=True);im.save(OUT+k+'/'+n+'.png',optimize=True)
def window(k,n,name,w,pad,look):
    im=crop(load(k,n));x0,y0,x1,y1,c=inside(im);cx=(x0+x1)/2;s=w/im.width
    if SK[k][n].get('x'):im=mirror(im,cx);s=w/im.width;x1=2*cx-x0       # (one that never repeats sideways stays as painted)
    im=small(im,w);x0,y0,x1,y1=[v*s for v in(x0,y0,x1,y1)]
    q=SK[k][n];W,H=im.size
    # the panel itself: a quiet picture instead of one flat colour
    a=np.asarray(im).astype(float).copy();b=np.abs(a[...,:3]-c[:3]).max(-1)<9;b&=a[...,3]>200;yy,xx=np.mgrid[0:H,0:W];v=np.clip((yy-y0)/(y1-y0),0,1)
    top,bot=np.array(look['panel'][0]),np.array(look['panel'][1]);col=top*(1-v[...,None])+bot*v[...,None]
    soft=nd.gaussian_filter(b.astype(float),1.2)*b;a[...,:3]=a[...,:3]*(1-soft[...,None])+col*soft[...,None];a[...,3]=np.where(b,look.get('solid',238),a[...,3])
    im=Image.fromarray(np.clip(a,0,255).astype(np.uint8),'RGBA');save(k,name,im)
    Y=[q['y'][0]*H,q['y'][1]*H]
    if not q.get('x'):return dict(w=W,h=H,box=[x0-pad,y0-pad,x1+pad,y1+pad],y=[Y])   # (an arch from side to side: as wide as the window)
    X=[q['x'][0]*W,q['x'][1]*W]
    return dict(w=W,h=H,box=[x0-pad,y0-pad,x1+pad,y1+pad],x=[X,[W-X[1],W-X[0]]],y=[Y],mid=True)
def rows(k):                                        # the bars' sheet: its five shapes, from the top down
    im=load(k,'bars');a=np.asarray(im);m=a[...,3]>40;near=nd.binary_dilation(m[::4,::4],iterations=3);lab,n=nd.label(near);sz=nd.sum(near,lab,range(1,n+1))
    big=sorted(np.argsort(sz)[::-1][:5]+1,key=lambda i:nd.center_of_mass(lab==i)[0]);assert len(big)==5 and min(sz[i-1] for i in big)>max(sz)*.12,(k,sz)
    keep=np.zeros_like(lab);[keep.__setitem__(lab==i,i) for i in big];idx=nd.distance_transform_edt(keep==0,return_distances=False,return_indices=True);own=keep[tuple(idx)]
    own=np.kron(own,np.ones((4,4),int))[:a.shape[0],:a.shape[1]];o=[]
    for i in big:q=a.copy();q[own!=i]=0;o.append(crop(Image.fromarray(q)))
    return o
def slot(im):                                       # (the opening of a bar can be off the middle)
    e=A(im)<60;h,w=e.shape;best=None
    for y in range(int(h*.2),int(h*.92),2):
        if e[y,w//2] and not e[:y,w//2].all() and not e[y:,w//2].all():
            l,r=run(e[y],w//2)
            if l>4 and r<w-4 and(best is None or r-l>best[1]-best[0]):best=(l,r,y)
    l,r,y=best;Y=[run(e[:,int(l+(r-l)*f)],y) for f in(.3,.4,.6,.7)];return l,int(np.median([q[0] for q in Y])),r,int(np.median([q[1] for q in Y]))
def bar(k,name,im,w,fit,both=True,band=(.30,.40),mid=True):
    """fit: where the slot is in the place it's drawn at: left and right in heights of that place, or parts of its width; top, bottom"""
    l,t,r,b=slot(im)
    if both:im=mirror(im,(l+r)/2);r=int(round((l+r)/2))*2-l
    s=w/im.width;im=small(im,w);l,t,r,b=[v*s for v in(l,t,r,b)];save(k,name,im);W,H=im.size
    h=(b-t)/(fit['b']-fit['t']);y0=t-h*fit['t']
    if 'lh' in fit:x0,x1=l-h*fit['lh'],r+h*fit['rh']
    else:                                           # as wide as the place really is, when the slot fills it from l to r
        full=h*fit['wide'];x0=l-full*fit['l'];x1=r+full*(1-fit['r'])
    band=[l+(r-l)*band[0],l+(r-l)*band[1]]
    return dict(w=W,h=H,box=[x0,y0,x1,y0+h],x=[band,[l+r-band[1],l+r-band[0]]] if both else [band],mid=mid or None)
def stretch(im,l,r,w):                              # a bar's slot made w long: its ends kept, its middle repeated
    m0,m1=int(l+(r-l)*.32),int(l+(r-l)*.44);ends=(m0-l)+(r-m1);need=int(round(w-ends))
    if need<=0:
        half=int(round(w/2));o=Image.new('RGBA',(int(l)+half*2+im.width-int(r),im.height));o.paste(im.crop((0,0,int(l)+half,im.height)),(0,0));q=im.crop((int(r)-half,0,im.width,im.height));o.paste(q,(int(l)+half,0));return o
    t=im.crop((m0,0,m1,im.height));n=max(1,round(need/t.width));n+=n%2==0;o=Image.new('RGBA',(m0+need+im.width-m1,im.height));o.paste(im.crop((0,0,m0,im.height)),(0,0));x=m0
    for i in range(n):
        q=t if i%2==0 else t.transpose(Image.FLIP_LEFT_RIGHT);e=m0+round(need*(i+1)/n);o.paste(q.resize((e-x,im.height),Image.LANCZOS),(x,0));x=e
    o.paste(im.crop((m1,0,im.width,im.height)),(x,0));return o
def vitals(k,gauge,look):                           # portrait and three bars on the plate vitals.lua knows (600 wide), at 2 to 1
    S=2;PW,PH=600*S,600/2.4521*S;M=(120*S,120*S);o=Image.new('RGBA',(int(PW+M[0]*2),int(PH+M[1]*2)))
    F=[.0315*PW,.0922*PH,.3825*PW,.906*PH]
    l,t,r,b=slot(gauge)
    for y0,y1 in((.3812,.4619),(.5559,.6365),(.7296,.8112)):
        s=(y1-y0)*PH*1.03/(b-t);g=small(gauge,gauge.width*s);g=stretch(g,l*s,r*s,(.949-.444)*PW);o.alpha_composite(g,(int(M[0]+.444*PW-l*s),int(M[1]+y0*PH-t*s-1)))
    im=crop(load(k,'portrait'));x0,y0,x1,y1=hole(im);sx,sy=(F[2]-F[0])*.985/(x1-x0),(F[3]-F[1])*.985/(y1-y0)
    p=small(im,im.width*sx).resize((round(im.width*sx),round(im.height*sy)),Image.LANCZOS)
    o.alpha_composite(p,(max(0,int(M[0]+F[0]+(F[2]-F[0])*.0075-x0*sx)),max(0,int(M[1]+F[1]+(F[3]-F[1])*.0075-y0*sy))));save(k,'vitals',o);b=o.getchannel('A').point(lambda v:255 if v>60 else 0).getbbox()
    return dict(w=o.width,h=o.height,box=[M[0],M[1],M[0]+PW,M[1]+PH],over=[(M[0]-b[0])/PW,(M[1]-b[1])/PH])
def middle(im):                                     # the round opening: centre and radius
    e=A(im)<60;lab,n=nd.label(e);h,w=e.shape;c=next(lab[y,x] for y,x in((h//2,w//2),(int(h*.55),w//2),(int(h*.6),w//2),(int(h*.55),int(w*.42))) if lab[y,x] and lab[y,x]!=lab[0,0]);ys,xs=np.where(lab==c)
    x0,x1=np.percentile(xs,.2),np.percentile(xs,99.8);y0,y1=np.percentile(ys,.2),np.percentile(ys,99.8);return(x0+x1)/2,(y0+y1)/2,((x1-x0)+(y1-y0))/4
def widen(im,cx,cy,r,to,R):                         # a bigger opening: the ring between it and R gets slimmer, what is outside R stays
    a=np.asarray(im).astype(np.float32);a[...,:3]*=a[...,3:]/255;yy,xx=np.mgrid[0:im.height,0:im.width].astype(np.float32);dx,dy=xx-cx,yy-cy;d=np.maximum(np.hypot(dx,dy),1e-3)
    old=np.where(d<to,d*r/to,np.where(d<R,r+(d-to)*(R-r)/(R-to),d));f=old/d;q=[nd.map_coordinates(a[...,i],[cy+dy*f,cx+dx*f],order=1) for i in range(4)]
    al=np.clip(q[3],0,255);k=np.maximum(al/255,1e-3);return Image.fromarray(np.dstack([np.clip(z/k,0,255) for z in q[:3]]+[al]).round().astype(np.uint8),'RGBA')
def ring(k):
    im=crop(load(k,'ring'));cx,cy,r=middle(im);z=SK[k].get('widen')
    if z:im=widen(im,cx,cy,r,r*z[0],r*z[1]);r*=z[0]
    s=820/im.width;im=small(im,820);save(k,'ring',im);r*=1.10*SK[k].get('ring',1.0)   # the map is as big as 1/1.10 of the place
    b=im.getchannel('A').point(lambda v:255 if v>60 else 0).getbbox();x0,y0,x1=(cx-r)*s,(cy-r)*s,(cx+r)*s;d=2*r*s
    return dict(w=820,h=im.height,box=[x0,y0,x1,(cy+r)*s],over=[(x0-b[0])/d,(y0-b[1])/d,(b[2]-x1)/d])
def plaque(k,im):
    a=np.asarray(im).astype(int);im=mirror(im,im.width/2);q=SK[k]['plaque'];s=760/im.width;im=small(im,760);save(k,'plaque',im);W,H=im.size
    return dict(w=W,h=H,box=[q['box'][0]*W,q['box'][1]*H,(1-q['box'][0])*W,q['box'][2]*H],x=None if not q.get('x') else [[q['x'][0]*W,q['x'][1]*W],[W-q['x'][1]*W,W-q['x'][0]*W]],mid=True if q.get('x') else None)
def glow(w,h,cols,edge,fade=(0,0),solid=235,line=2):
    t=np.linspace(0,1,h)[:,None,None];c=np.array(cols[0])*(1-t)+np.array(cols[1])*t;c=np.broadcast_to(c,(h,w,3)).copy();a=np.full((h,w),float(solid));c[:line]=edge;c[-line:]=edge
    x=np.linspace(0,1,w)
    if fade[0]:a*=np.clip(x/fade[0],0,1)[None]**1.2
    if fade[1]:a*=np.clip((1-x)/fade[1],0,1)[None]**1.2
    return Image.fromarray(np.dstack([c,a]).clip(0,255).astype(np.uint8),'RGBA')
def plain(k,look):                                  # the quiet pieces: rows, tabs, boxes
    e,hi,lo,p=look['edge'],look['glow'][0],look['glow'][1],look['panel'];dim=lambda c,f:[v*f for v in c]
    save(k,'row_me',glow(1100,54,(hi,lo),e,(.14,.10)));save(k,'row_pick',glow(1100,54,(hi,lo),e,(.12,.12),170));save(k,'row_dark',glow(1100,54,p,dim(p[0],1.6),(.3,.12),215,1))
    save(k,'select',glow(787,62,(hi,lo),e,(.10,.10),225,3));save(k,'input',glow(640,40,(dim(p[1],.8),p[0]),dim(e,.7)))
    for n,c,f in(('tab_on',(hi,lo),1),('tab_off',(p[0],p[1]),.5)):
        t=glow(160*3,34*3,c,dim(e,f),(0,0),240,5);d=ImageDraw.Draw(t);d.rectangle((0,0,4,101),fill=tuple(int(v*f) for v in e)+(255,));d.rectangle((475,0,479,101),fill=tuple(int(v*f) for v in e)+(255,))
        m=Image.new('L',t.size,0);ImageDraw.Draw(m).polygon([(18,0),(462,0),(479,20),(479,102),(0,102),(0,20)],fill=255);t.putalpha(Image.fromarray(np.minimum(np.asarray(m),np.asarray(t.getchannel('A')))));save(k,n,small(t,160))
    g=glow(700,280,p,e,(0,0),236,3);d=ImageDraw.Draw(g);d.rectangle((0,0,2,279),fill=tuple(e)+(255,));d.rectangle((697,0,699,279),fill=tuple(e)+(255,));save(k,'panel',g)
def build(k):
    look=SK[k]['look'];R=rows(k);o={}
    o['frame_dark']=window(k,'party','frame_dark',1240,SK[k]['party']['pad'],look);o['frame_dark']['u']=SK[k]['party']['u']
    o['frame']=window(k,'menu','frame',900,SK[k]['menu']['pad'],look);o['frame']['u']=SK[k]['menu']['u']
    o['plaque']=plaque(k,R[0]);o['ring']=ring(k);o['vitals']=vitals(k,R[3],look)
    o['gauge_frame']=bar(k,'gauge_frame',R[1],1000,dict(l=.082,r=.918,t=.17,b=.83,wide=460/31),band=SK[k].get('target',[.30,.40]))
    z=SK[k].get('tall',1.6);o['xp']=bar(k,'xp',R[2],1400,dict(l=.058,r=.942,t=.51-.12*z,b=.51+.12*z,wide=1160/56),band=SK[k].get('xp',[.06,.12]));o['xp']['tall']=z;o['xp']['lift']=SK[k].get('lift',2);o['ring']['label']=SK[k].get('label',350)
    o['select']=dict(w=787,h=62,box=[-68,0,855,62],x=[[300,480]])
    o['cast']=bar(k,'cast',R[4],900,dict(lh=1.06,rh=.69,t=.35,b=.71),both=False,band=SK[k].get('cast',[.35,.55]))
    plain(k,look)
    im=crop(load(k,'party'));q=SK[k]['crest'];c=crop(im.crop([int(v*(im.width if i%2==0 else im.height)) for i,v in enumerate(q)]));c.thumbnail((372,225),Image.LANCZOS);z=Image.new('RGBA',(372,225));z.alpha_composite(c,((372-c.width)//2,225-c.height));save(k,'crest',z)
    d=glow(700,49,(look['edge'],look['edge']),look['edge'],(.3,.3),255);n=np.asarray(d).copy();n[:22,:,3]=0;n[27:,:,3]=0;save(k,'divider',Image.fromarray(n))
    return o
def lua(v):
    if isinstance(v,dict):return '{ '+', '.join('%s = %s'%(a,lua(b)) for a,b in v.items() if b is not None)+' }'
    if isinstance(v,(list,tuple)):return '{ '+', '.join(lua(b) for b in v)+' }'
    if isinstance(v,bool):return 'true' if v else 'false'
    return ('%.4f'%v if abs(v)<1 else '%.2f'%v).rstrip('0').rstrip('.') if isinstance(v,float) else str(v)
if __name__=='__main__':
    KEEP='parts/fancy/shapes.json';all=json.load(open(KEEP)) if os.path.exists(KEEP) else {}
    for k in sys.argv[1:] or SK:all[k]=build(k);print(k,sum(os.path.getsize(OUT+k+'/'+f) for f in os.listdir(OUT+k))//1024,'KB')
    json.dump(all,open(KEEP,'w'))
    with open('addon/mistglass/mist/fancy.lua','w') as f:
        f.write('-- Made by make_fancy.py: the shapes of the fancy skins\' pictures (see L.shaped in lib.lua).\nreturn {\n')
        for k in SK:
            if k in all:f.write('    %s = {\n'%k+''.join('        %s = %s,\n'%(n,lua(v)) for n,v in all[k].items())+'    },\n')
        f.write('}\n')
