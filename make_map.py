"""Draw a zone's walkable land (the server's navmesh) as an FF12-style map: blue glass land, glowing cyan coast.
usage: make_map.py file.nav out.png [px_per_yalm]   (prints: x_min north_max px_per_yalm width height; north is up)"""
import sys,struct,math
from PIL import Image,ImageDraw,ImageFilter,ImageChops
def load(path):
    b=open(path,'rb').read();magic,ver,n=struct.unpack_from('<4sii',b,0);assert magic==b'TESM' and ver==1
    o=40;out=[]
    for _ in range(n):
        ref,size=struct.unpack_from('<Ii',b,o);o+=8
        if not ref or not size:break
        h=struct.unpack_from('<4s14i',b,o);assert h[0]==b'VAND',o;polys,verts=h[6],h[7]
        v=struct.unpack_from('<%df'%(verts*3),b,o+100);p=o+100+verts*12
        for i in range(polys):
            q=p+i*32;c,at=b[q+30],b[q+31]
            if at>>6:continue                       # an off-mesh link, not ground
            ids=struct.unpack_from('<%dH'%c,b,q+4);out.append([(v[k*3],v[k*3+2],v[k*3+1]) for k in ids])
        o+=size
    return out
HOLE=70                       # cells of 2 x 2 yalms
CHART=Image.open('parts/textures-01.png').convert('L').crop((1262,846,2482,1650))
CHART=ImageChops.subtract(CHART,CHART.filter(ImageFilter.GaussianBlur(24)),scale=.9,offset=128)
WEAVE=Image.open('parts/textures-01.png').convert('L').crop((14,14,1234,814))
WEAVE=ImageChops.subtract(WEAVE,WEAVE.filter(ImageFilter.GaussianBlur(18)),scale=1.1,offset=128)
def tiled(t,W,H):
    o=Image.new('L',(W,H));f=[t,t.transpose(Image.FLIP_LEFT_RIGHT),t.transpose(Image.FLIP_TOP_BOTTOM),t.transpose(Image.ROTATE_180)]
    for y in range(0,H,t.height):
        for x in range(0,W,t.width):o.paste(f[(x//t.width)%2+2*((y//t.height)%2)],(x,y))
    return o.convert('RGB')
def grow(m,r):return m.filter(ImageFilter.GaussianBlur(r)).point(lambda v:255 if v>70 else 0)
def tidy(m,k):
    """Smooth the coast, fill pinholes, and drop land that is tiny beside the biggest piece."""
    q=8;w,h=max(1,m.width//q),max(1,m.height//q);p=bytearray(m.resize((w,h),Image.BOX).point(lambda v:1 if v>40 else 0).tobytes())
    lab=bytearray(p);parts=[]
    for i in range(w*h):
        if lab[i]!=1:continue
        lab[i]=2;st=[i];c=[i]
        while st:
            j=st.pop();x=j%w
            for n in((j-1) if x else -1,(j+1) if x<w-1 else -1,j-w,j+w):
                if 0<=n<w*h and lab[n]==1:lab[n]=2;st.append(n);c.append(n)
        parts.append(c)
    big=max(map(len,parts));keep=bytearray(w*h)
    sea=bytearray(1-v for v in p);hole=bytearray(w*h)        # gaps in the land: small ones are filled (they drew as dots)
    for i in range(w*h):
        if sea[i]!=1:continue
        sea[i]=2;st=[i];c=[i]
        while st:
            j=st.pop();x=j%w
            for n in((j-1) if x else -1,(j+1) if x<w-1 else -1,j-w,j+w):
                if 0<=n<w*h and sea[n]==1:sea[n]=2;st.append(n);c.append(n)
        if len(c)>=HOLE:
            for j in c:hole[j]=255
    real=Image.frombytes('L',(w,h),bytes(hole)).filter(ImageFilter.MaxFilter(3)).resize(m.size,Image.BILINEAR).filter(ImageFilter.GaussianBlur(q))
    m=ImageChops.lighter(m,real.point(lambda v:255 if v<40 else 0))
    for c in parts:
        if len(c)>=max(6,big*.05):
            for j in c:keep[j]=255
    kp=Image.frombytes('L',(w,h),bytes(keep)).filter(ImageFilter.MaxFilter(5)).resize(m.size)
    return ImageChops.multiply(m,kp.point(lambda v:255 if v else 0))
def draw(polys,s=2.0,limit=2048,pad=24):
    xs=[p[0] for f in polys for p in f];zs=[p[1] for f in polys for p in f]
    x0,x1,z0,z1=min(xs),max(xs),min(zs),max(zs)
    s=min(s,(limit-2*pad)/max(x1-x0,z1-z0));k=2;S=s*k
    W=int((x1-x0)*s+2*pad)+1;H=int((z1-z0)*s+2*pad)+1
    m=Image.new('L',(W*k,H*k));d=ImageDraw.Draw(m);ht=Image.new('L',m.size,128);hd=ImageDraw.Draw(ht)
    ys=sorted(p[2] for f in polys for p in f);lo,hi=ys[len(ys)//50],ys[-len(ys)//50-1];span=max(6,hi-lo)
    for f in sorted(polys,key=lambda f:sum(p[2] for p in f)/len(f)):
        pts=[((p[0]-x0+pad/s)*S,(p[1]-z0+pad/s)*S) for p in f];y=sum(p[2] for p in f)/len(f)
        d.polygon(pts,255,255);g=int(max(0,min(255,(y-lo)/span*255)));hd.polygon(pts,g,g)
    m=tidy(grow(grow(m,1.1*S),1.6*S).filter(ImageFilter.GaussianBlur(1.0*S)).point(lambda v:max(0,min(255,(v-108)*6))),k).filter(ImageFilter.GaussianBlur(1.5*S)).point(lambda v:max(0,min(255,(v-116)*9))).resize((W,H),Image.LANCZOS);ht=ht.resize((W,H),Image.LANCZOS).filter(ImageFilter.GaussianBlur(2*s))
    # land: deep navy low, teal high; a brushed grain; brighter near the coast
    land=Image.composite(Image.new('RGB',(W,H),(46,122,140)),Image.new('RGB',(W,H),(9,38,84)),ht)
    inner=ImageChops.subtract(m,m.filter(ImageFilter.GaussianBlur(9)).point(lambda v:max(0,min(255,(v-128)*2))))
    land=Image.composite(Image.new('RGB',(W,H),(48,150,190)),land,inner.point(lambda v:int(v*.55)))
    land=ImageChops.overlay(land,tiled(WEAVE,W,H));land=Image.blend(land,ImageChops.overlay(land,tiled(CHART,W,H)),.7)
    steps=ht.filter(ImageFilter.GaussianBlur(3)).point(lambda v:v//24*24)                          # height lines, faint
    ridge=ImageChops.subtract(steps.filter(ImageFilter.MaxFilter(3)),steps).point(lambda v:70 if v else 0);land=Image.composite(Image.new('RGB',(W,H),(120,205,215)),land,ridge)
    edge=ImageChops.subtract(m.filter(ImageFilter.MaxFilter(3)),m.filter(ImageFilter.MinFilter(3)))
    g1=edge.filter(ImageFilter.GaussianBlur(5)).point(lambda v:min(255,int(v*2.6)));g2=edge.filter(ImageFilter.GaussianBlur(1.6)).point(lambda v:min(255,int(v*1.7)))
    out=Image.new('RGBA',(W,H),(60,190,235,0));out.putalpha(g1.point(lambda v:int(v*.8)))
    L=land.convert('RGBA');L.putalpha(m.point(lambda v:int(v*.80)));out.alpha_composite(L)
    for a,c in((g2,(70,215,250)),(edge,(214,252,255))):
        t=Image.new('RGBA',(W,H),c+(0,));t.putalpha(a);out.alpha_composite(t)
    return out,(x0-pad/s,-(z0-pad/s),s,W,H)
if __name__=='__main__':
    im,info=draw(load(sys.argv[1]),float(sys.argv[3]) if len(sys.argv)>3 else 2.0);im.save(sys.argv[2]);print(*('%.3f'%v for v in info))
