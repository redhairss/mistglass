"""The small pictures of the skins in the settings: art/thumbs/<skin>.png, from each skin's own window. usage: make_thumbs.py (needs pillow)"""
import os
from PIL import Image
A='addon/mistglass/art/';os.makedirs(A+'thumbs',exist_ok=True);W,H=300,190
for k in 'glass dynamis bastok shadow parchment wyrm sky cathedral startree xiv'.split():
    d=A+('glass/' if k=='glass' else 'skins/%s/'%k);n='frame_dark' if k in('wyrm','sky','cathedral','startree') else 'frame'
    im=Image.open(d+n+'.png').convert('RGBA');im=im.crop(im.getchannel('A').point(lambda v:255 if v>40 else 0).getbbox())
    if n=='frame':im=im.resize((W-16,H-16),Image.LANCZOS)
    else:s=min(W/im.width,H/im.height);im=im.resize((round(im.width*s),round(im.height*s)),Image.LANCZOS)
    o=Image.new('RGBA',(W,H));o.alpha_composite(im,((W-im.width)//2,(H-im.height)//2));o.save(A+'thumbs/'+k+'.png',optimize=True)
print(sum(os.path.getsize(A+'thumbs/'+f) for f in os.listdir(A+'thumbs'))//1024,'KB')
