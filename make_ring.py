"""The minimap's slim ring: a fine gold band with a dark blue line in it and the four small stones of the thick one."""
import math
from PIL import Image,ImageDraw,ImageFilter,ImageChops
N=520;Q=4;W=N*Q;c=W/2
def band(r0,r1):
    m=Image.new('L',(W,W));d=ImageDraw.Draw(m);d.ellipse([c-r1,c-r1,c+r1,c+r1],255);d.ellipse([c-r0,c-r0,c+r0,c+r0],0);return m.resize((N,N),Image.LANCZOS)
def shade(dark,light,turn):                       # lit from the top left, a second glint below
    im=Image.new('RGB',(N,N));p=im.load()
    for y in range(N):
        for x in range(N):
            a=math.atan2(y-N/2,x-N/2);t=.5+.5*math.cos(a+math.pi*.75+turn);t=max(t**1.6,.55*(.5+.5*math.cos(a-math.pi*.25+turn))**3)
            p[x,y]=tuple(int(u+(v-u)*t) for u,v in zip(dark,light))
    return im
R=N/2/1.10*Q                                      # where the map ends
out=Image.new('RGBA',(N,N),(0,0,0,0))
def lay(rgb,m):
    l=rgb.convert('RGBA') if isinstance(rgb,Image.Image) else Image.new('RGBA',(N,N),rgb+(255,));l.putalpha(m);out.alpha_composite(l)
lay((3,10,22),band(R-4*Q,R+13*Q).filter(ImageFilter.GaussianBlur(2.2)).point(lambda v:int(v*.75)))
lay(shade((92,62,24),(255,226,150),0),band(R-3*Q,R+9*Q))
lay((9,38,66),band(R-.2*Q,R+6*Q))
lay(shade((60,140,170),(150,225,240),.4),band(R+2.2*Q,R+3.8*Q))
old=Image.open('addon/mistglass/art/glass/ring.png').convert('RGBA') if not __import__('os').path.exists('parts/ring-thick.png') else Image.open('parts/ring-thick.png').convert('RGBA')
old.save('parts/ring-thick.png')
s=old.width/511
for (x0,y0,x1,y1),(px,py) in (((229,4,281,92),(0,-1)),((5,235,84,297),(-1,0)),((423,235,502,297),(1,0)),((229,426,281,516),(0,1))):
    g=old.crop([int(v*s) for v in(x0,y0,x1,y1)]);w,h=g.size;m=Image.new('L',(w*4,h*4));ImageDraw.Draw(m).polygon([(w*2,0),(w*4-w*(.9 if px==0 else 0),h*2),(w*2,h*4),(w*.9 if px==0 else 0,h*2)],255)
    g.putalpha(ImageChops.multiply(g.getchannel('A'),m.resize((w,h),Image.LANCZOS)));k=.42;g=g.resize((int(w*k),int(h*k)),Image.LANCZOS)
    r=R/Q+3;out.alpha_composite(g,(int(N/2+px*r-g.width/2),int(N/2+py*r-g.height/2)))
out.save('addon/mistglass/art/glass/ring.png')
