"""The hotbar's trays: parts/trays/sheet.png (nine painted trays on grey, two rows of six boxes) cut into tray.png and slot.png for
each skin, and addon/mistglass/mist/trays.lua, which says where in each the boxes are and what may repeat.
usage: make_trays.py   (needs numpy, scipy, pillow)"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from make_fancy import small,lua
ART='addon/mistglass/art/'
F=2.336                                     # numbers below: on the sheet at 2000 wide
XS,YS=(90,757,1424),(217,686,1157)
PITCH,SLOT=82.8,72.5
# x: what repeats left of the middle; y: what repeats down the sides (both from the boxes' corner); side = a jewel halfway down (its own piece); fill = behind the boxes, top and bottom
T={'glass':dict(x=(40,150),y=(40,58),side=1,fill=((8,44,66),(4,26,52))),'dynamis':dict(x=(40,150),y=(45,60),side=1,fill=((34,22,64),(20,12,42))),
'bastok':dict(x=(40,165),y=(24,34),side=1,clip=37,fill=((58,52,48),(40,35,32))),'shadow':dict(x=(40,150),y=(45,60),side=1,fill=((26,24,28),(18,12,14))),
'parchment':dict(x=(40,185),y=(20,42),side=1,fill=((206,182,136),(190,160,112))),'wyrm':dict(x=(48,112),y=(40,100),fill=((26,30,44),(30,22,24))),
'sky':dict(x=(4,62),y=(45,95),fill=((214,210,202),(196,192,186))),'cathedral':dict(x=(30,130),y=(40,100),fill=((66,62,58),(50,47,44))),
'startree':dict(x=(50,92),y=(45,78),fill=((14,42,26),(8,28,18)))}
def cut(im,keep):                           # the grey taken away
    a=np.asarray(im.convert('RGB')).astype(np.float32);bg=np.median(a[:40].reshape(-1,3),0);near=np.abs(a-bg).max(-1)<13
    lab,n=nd.label(near);rim=set(np.unique(np.r_[lab[0],lab[-1],lab[:,0],lab[:,-1]]))-{0};out=np.isin(lab,list(rim))
    sz=nd.sum(near,lab,range(1,n+1));sd=nd.standard_deviation(a.mean(-1),lab,range(1,n+1))
    for i,(s,d) in enumerate(zip(sz,sd)):
        if (i+1) not in rim and s>250 and d<keep:out|=lab==i+1
    al=nd.gaussian_filter((~nd.binary_dilation(out,iterations=2)).astype(np.float32),1.1)
    idx=nd.distance_transform_edt(nd.binary_dilation(out,iterations=3),return_distances=False,return_indices=True)   # (its edge takes the colour from further in)
    return Image.fromarray(np.dstack([a[tuple(idx)],al*255]).clip(0,255).astype(np.uint8),'RGBA')
def main():
    sheet=Image.open('parts/trays/sheet.png').convert('RGB');out={}
    for n,(k,q) in enumerate(T.items()):
        gx,gy=XS[n%3],YS[n//3];c=[max(0,(n%3)*667-0),max(0,[60,560,1020][n//3]),min(2000,(n%3+1)*667),[520,985,1440][n//3]]
        c[0]=max(c[0],gx-85);c[2]=min(c[2],gx+6*PITCH+72)
        im=cut(sheet.crop([round(v*F) for v in c]),1.6 if k in('cathedral','bastok') else 3.0);W,H=im.size
        a=np.asarray(im).astype(np.float32).copy();x0,y0=(gx-c[0])*F,(gy-c[1])*F;gw,gh=(6*PITCH-10.3)*F,(2*PITCH-10.3)*F;x1,y1=x0+gw,y0+gh
        s=[int(v) for v in(x0+2*PITCH*F-2*F,y0-2*F,x0+2*PITCH*F+(SLOT+2)*F,y0+(SLOT+2)*F)];slot=Image.fromarray(a[s[1]:s[3],s[0]:s[2]].astype(np.uint8),'RGBA')
        # behind the boxes: one quiet colour, soft into the painted rim
        yy,xx=np.mgrid[0:H,0:W].astype(np.float32);d=np.minimum(np.minimum(xx-x0,x1-xx),np.minimum(yy-y0,y1-yy));t=np.clip((d+7*F)/(5*F),0,1)[...,None];v=np.clip((yy-y0)/gh,0,1)[...,None]
        col=np.array(q['fill'][0])*(1-v)+np.array(q['fill'][1])*v;a[...,:3]=a[...,:3]*(1-t)+col*t;a[...,3:]=a[...,3:]*(1-t)+232*t
        cx=(x0+x1)/2;Y=[y0+q['y'][0]*F,y0+q['y'][1]*F]
        side=None
        if q.get('side'):                       # the jewel on the left comes off as a piece; a plain bit of side goes in its place
            m0,m1=int((y0+y1)/2-31*F),int((y0+y1)/2+31*F);sx=int(x0-6*F);side=a[m0:m1,:sx].copy();src=a[int(Y[0]):int(Y[1]),:sx];L=src.shape[0];rep=np.concatenate([src,src[::-1]]);need=m1-m0
            a[m0:m1,:sx]=np.concatenate([rep]*(need//(2*L)+1))[:need]
            f=np.clip((x0-8*F-np.arange(sx))/(7*F),0,1)[None,:]*np.clip(np.minimum(np.arange(need),np.arange(need)[::-1])/(4*F),0,1)[:,None];side[...,3]*=f
            if q.get('clip'):a[int(y0+18*F):int(y1-18*F),:int(x0-q['clip']*F),3]=0
        im=Image.fromarray(a.clip(0,255).astype(np.uint8),'RGBA')
        half=im.crop((0,0,int(round(cx)),H));m=Image.new('RGBA',(half.width*2,H));m.paste(half,(0,0));m.paste(half.transpose(Image.FLIP_LEFT_RIGHT),(half.width,0));W=m.width
        z=900/W;d=ART+('glass/' if k=='glass' else 'skins/%s/'%k);m=small(m,900);m.save(d+'tray.png',optimize=True);x0,y0,y1=x0*z,y0*z,y1*z;g=PITCH*F*z;pad=(PITCH-SLOT)/2*F*z
        X=[x0+q['x'][0]*F*z,x0+q['x'][1]*F*z];bb=m.getchannel('A').point(lambda v:255 if v>60 else 0).getbbox()
        o=dict(w=900,h=m.height,box=[x0-pad,y0-pad,900-x0+pad,y1+pad],x=[X,[900-X[1],900-X[0]]],y=[[Y[0]*z,Y[1]*z] if not q.get('side') else [Y[0]*z,y1-34*F*z]],mid=True,each=g,edge=[x0-pad-bb[0],y0-pad-bb[1],bb[3]-y1-pad])
        if side is not None:
            sd=Image.fromarray(side.clip(0,255).astype(np.uint8),'RGBA');w=round(sd.width*z);sd=small(sd,w);sd.save(d+'tray_side.png',optimize=True);o['side']=[w,sd.height,x0-pad-w]
        # the box: its rim alone
        b=np.asarray(slot).astype(np.float32).copy();h,w=b.shape[:2];yy,xx=np.mgrid[0:h,0:w];d2=np.minimum(np.minimum(xx,w-1-xx),np.minimum(yy,h-1-yy))/F
        rim=np.clip((q.get('rim',9.5)-d2)/2.5,0,1)*np.clip((d2-.6)/1.2,0,1);b[...,3]*=rim;small(Image.fromarray(b.clip(0,255).astype(np.uint8),'RGBA'),128).save(d+'slot.png',optimize=True)
        out[k]=o;print(k,m.size,os.path.getsize(d+'tray.png')//1024,'KB',[round(v) for v in o['edge']])
    with open('addon/mistglass/mist/trays.lua','w') as f:
        f.write('-- Made by make_trays.py: the hotbar\'s tray in each skin (see L.shaped in lib.lua). each = from one box to the next; edge = how far\n-- it stands out on the left, the top and the bottom; side = the jewel halfway down (width, height, left).\nreturn {\n'+''.join('    %s = %s,\n'%(k,lua(v)) for k,v in out.items())+'}\n')
main()
