"""The fonts with even, same-width digits (the font's own lining figures) as its normal ones. OFL 1.1, no reserved name."""
from fontTools.ttLib import TTFont
for w in('Medium','Bold'):
    f=TTFont('font/AlegreyaSans-%s.ttf'%w);g=f['GSUB'].table;cm=f.getBestCmap();sub={}
    for tag in('lnum','tnum'):
        done=dict(sub)
        for r in g.FeatureList.FeatureRecord:
            if r.FeatureTag!=tag:continue
            for i in r.Feature.LookupListIndex:
                for t in g.LookupList.Lookup[i].SubTable:
                    t=getattr(t,'ExtSubTable',t)
                    for c in range(48,58):
                        n=done.get(c,cm[c])
                        if n in getattr(t,'mapping',{}):sub[c]=t.mapping[n]
    print(w,{chr(c):n for c,n in sub.items()})
    for t in f['cmap'].tables:
        for c,n in sub.items():
            if c in t.cmap:t.cmap[c]=n
    for r in f['name'].names:
        if r.nameID in(1,3,4,6,16):r.string=r.toUnicode().replace('Alegreya Sans','Mistglass Sans').replace('AlegreyaSans','MistglassSans')
    f.save('addon/mistglass/fonts/MistglassSans-%s.ttf'%w)
# the FFXIV-style skin's numbers and headings: the same letters, wider
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
f=TTFont('addon/mistglass/fonts/MistglassSans-Medium.ttf');cm=f.getBestCmap();gs=f.getGlyphSet();X=1.24;new={}
for c in [*range(48,58),*range(65,91),ord('/'),ord('%'),ord(','),ord('.'),ord('-'),ord('+'),ord(':')]:
    n=cm.get(c)
    if n and n not in new:
        r=DecomposingRecordingPen(gs);gs[n].draw(r);p=TTGlyphPen(None);r.replay(TransformPen(p,(X,0,0,1,0,0)));new[n]=(p.glyph(),round(f['hmtx'][n][0]*X))
for n,(g,w) in new.items():
    f['glyf'][n]=g;g.recalcBounds(f['glyf']);f['hmtx'][n]=(w,getattr(g,'xMin',0) or 0)
for t in('fpgm','prep','cvt ','GPOS','GSUB','GDEF','hdmx','LTSH','VDMX'):
    if t in f:del f[t]
for g in f['glyf'].glyphs.values():
    g.expand(f['glyf']);g.removeHinting() if hasattr(g,'removeHinting') else None
for r in f['name'].names:
    if r.nameID in(1,3,4,6,16):r.string=r.toUnicode().replace('Mistglass Sans','Mistglass Wide').replace('MistglassSans','MistglassWide')
f.save('addon/mistglass/fonts/MistglassWide-Medium.ttf')
