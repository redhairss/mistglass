"""The same maps in 256 colours (about a sixth of the size). usage: shrink_maps.py from_dir to_dir part parts"""
import sys,os
from PIL import Image
a,b,part,parts=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4])
for n,f in enumerate(sorted((f for f in os.listdir(a) if f.endswith('.png')),key=lambda f:-os.path.getsize(a+'/'+f))):
    if n%parts==part:Image.open(a+'/'+f).convert('RGBA').quantize(256,method=Image.Quantize.FASTOCTREE,dither=Image.Dither.NONE).save(b+'/'+f,compress_level=9)
