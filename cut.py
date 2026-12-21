"""Find (and with names given, cut) the separate pieces of a see-through sheet. usage: cut.py sheet.png [outdir name1 name2 ...]"""
import sys
from PIL import Image, ImageFilter
D=4
def pieces(im):
    a=im.getchannel('A').point(lambda v:255 if v>24 else 0)
    s=a.resize((im.width//D,im.height//D),Image.BOX).point(lambda v:255 if v else 0).filter(ImageFilter.MaxFilter(3))
    w,h=s.size;p=bytearray(s.tobytes());out=[]
    for i in range(w*h):
        if not p[i]:continue
        p[i]=0;st=[i];x0=x1=i%w;y0=y1=i//w
        while st:
            j=st.pop();x,y=j%w,j//w
            x0=min(x0,x);x1=max(x1,x);y0=min(y0,y);y1=max(y1,y)
            for X,Y in((x-1,y),(x+1,y),(x,y-1),(x,y+1)):
                if 0<=X<w and 0<=Y<h and p[Y*w+X]:p[Y*w+X]=0;st.append(Y*w+X)
        b=(x0*D,y0*D,min(im.width,(x1+1)*D),min(im.height,(y1+1)*D))
        if (b[2]-b[0])*(b[3]-b[1])>1500:out.append(b)
    rows=[]                                          # pieces whose middle falls inside a row's height belong to that row
    for b in sorted(out,key=lambda b:b[1]+b[3]):
        m=(b[1]+b[3])/2
        if rows and rows[-1][0][1]<=m<=rows[-1][0][3]:rows[-1].append(b)
        else:rows.append([b])
    return [b for r in rows for b in sorted(r)]
if __name__=='__main__':
    im=Image.open(sys.argv[1]).convert('RGBA');ps=pieces(im)
    h=im.getchannel('A').histogram();n=im.width*im.height
    print(im.size,'clear %d%% see-through %d%% solid %d%%'%(100*sum(h[:8])/n,100*sum(h[8:248])/n,100*sum(h[248:])/n))
    for i,b in enumerate(ps):print(i+1,b,'size',b[2]-b[0],'x',b[3]-b[1])
    if len(sys.argv)>3:
        names=sys.argv[3:];assert len(names)==len(ps),'%d names for %d pieces'%(len(names),len(ps))
        for nme,b in zip(names,ps):
            c=im.crop(b);c.crop(c.getchannel('A').getbbox()).save('%s/%s.png'%(sys.argv[2],nme))
