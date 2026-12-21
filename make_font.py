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
