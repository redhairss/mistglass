"""The other letterings of the settings window, from the open (OFL 1.1) fonts in font/more: one plain and one bold of each, the
signs Mistglass uses, same-width digits, and measures that put their capitals exactly where Mistglass Sans has them, so a
changed font moves nothing. Every one is renamed. Also tests/widths.lua (how wide each really is). usage: make_fonts.py"""
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools import subset
here=Path(__file__).parent;S=here/'font/more';O=here/'addon/mistglass/fonts'
base=TTFont(O/'MistglassSans-Medium.ttf')
def measures(f):
    u=f['head'].unitsPerEm;h=f['hhea'];gs=f.getGlyphSet();from fontTools.pens.boundsPen import BoundsPen
    p=BoundsPen(gs);gs[f.getBestCmap()[72]].draw(p);return p.bounds[3]/u,h.ascent/u,-h.descent/u
CAP,ASC,DES=measures(base);SIGNS=set(base.getBestCmap())
# key: files (plain, bold) and weights; names in the add-on are our own
FONTS={'Clear':('atkinson',500,'atkinson',800),'Open':('lexend',400,'lexend',700),'Screen':('inter',500,'inter',750),'Round':('nunito',600,'nunito',850),'Scholar':('source',500,'source',750),
 'Sturdy':('fira',None,'fira-bold',None),'Plain':('noto',500,'noto',750),'Soft':('rubik',400,'rubik',650),'Primer':('andika',None,'andika-bold',None),'Journal':('merri',400,'merri',700)}
def cut(f,signs):
    o=subset.Options();o.layout_features=[];o.hinting=False;o.notdef_outline=True;o.name_IDs=[0,1,2,3,4,6,13,14];o.drop_tables+=['GSUB','GPOS','GDEF','DSIG','STAT','MVAR','HVAR','avar','meta','Silf','Glat','Gloc','Feat','Sill']
    s=subset.Subsetter(o);s.populate(unicodes=signs);s.subset(f)
def name(f,n,bold):
    full='Mistglass '+n+(' Bold' if bold else '')
    for r in f['name'].names:
        v={1:full,2:'Regular',3:full,4:full,6:full.replace(' ','')}.get(r.nameID)
        if v:r.string=v
def digits(f):
    if 'GSUB' not in f:return
    g=f['GSUB'].table;cm=f.getBestCmap();sub={}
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
    for t in f['cmap'].tables:
        for c,n in sub.items():
            if c in t.cmap:t.cmap[c]=n
def even(f):                                  # digits of different widths: all in the middle of the widest one's room
    cm=f.getBestCmap();g=[cm[c] for c in range(48,58)];m=f['hmtx'];w=max(m[n][0] for n in g)
    if len({m[n][0] for n in g})==1:return
    for n in g:
        s=(w-m[n][0])//2;q=f['glyf'][n];q.coordinates.translate((s,0));q.recalcBounds(f['glyf']);m[n]=(w,q.xMin)
def fit(f):
    cap=measures(f)[0];u=f['head'].unitsPerEm;a,d=round(ASC*cap/CAP*u),round(DES*cap/CAP*u)
    h,o=f['hhea'],f['OS/2'];h.ascent,h.descent,h.lineGap=a,-d,0;o.sTypoAscender,o.sTypoDescender,o.sTypoLineGap=a,-d,0;o.usWinAscent,o.usWinDescent=a,d
def load(n,w):
    f=TTFont(S/(n+'.ttf'))
    if 'fvar' in f:f=instantiateVariableFont(f,{a.axisTag:(w or 400) if a.axisTag=='wght' else a.defaultValue for a in f['fvar'].axes})
    return f
W={}
def width(f,file):
    u=f['hhea'].ascent-f['hhea'].descent;cm=f.getBestCmap();W[file]={c:f['hmtx'][cm[c]][0]/u for c in range(32,127) if c in cm}
for n,(a,aw,b,bw) in FONTS.items():
    for bold,(s,w) in enumerate(((a,aw),(b,bw))):
        f=load(s,w);digits(f);cut(f,SIGNS);even(f);fit(f);name(f,n,bold);file='Mistglass%s-%s.ttf'%(n,'Bold' if bold else 'Medium');f.save(O/file);width(f,file)
        dg={f['hmtx'][f.getBestCmap()[c]][0] for c in range(48,58)};print(file,(O/file).stat().st_size//1024,'KB','digits same width' if len(dg)==1 else 'DIGITS DIFFER',sorted(SIGNS-set(f.getBestCmap()))[:3],len(SIGNS-set(f.getBestCmap())),'signs missing')
# the joke: letters as little pictures, in the places people know them from. Digits and marks stay readable.
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.cu2quPen import Cu2QuPen
JOKE={'A':0x270C,'B':0x1F44C,'C':0x1F44D,'D':0x1F44E,'E':0x261C,'F':0x261E,'G':0x261D,'H':0x261F,'I':0x270B,'J':0x263A,'K':0x1F610,'L':0x2639,'M':0x1F4A3,'N':0x2620,'O':0x1F3F3,'P':0x1F6A9,'Q':0x2708,'R':0x2600,'S':0x1F4A7,'T':0x2744,
 'U':0x2694,'V':0x265E,'W':0x265B,'X':0x2693,'Y':0x1F514,'Z':0x26A1,'a':0x264B,'b':0x264C,'c':0x264D,'d':0x264E,'e':0x264F,'f':0x2650,'g':0x2651,'h':0x2652,'i':0x2653,'j':0x2648,'k':0x2649,'l':0x25CF,'m':0x274D,'n':0x25A0,'o':0x25A1,'p':0x2660,
 'q':0x2751,'r':0x2752,'s':0x2666,'t':0x2663,'u':0x25C6,'v':0x2756,'w':0x2665,'x':0x2327,'y':0x2605,'z':0x2318}
src=[load(n,600) for n in('sym2','sym1','emoji')]
for bold in(0,1):
    f=TTFont(O/('MistglassPlain-%s.ttf'%('Bold' if bold else 'Medium')));u=f['head'].unitsPerEm;cap=measures(f)[0]*u;cm=f.getBestCmap()
    for ch,code in JOKE.items():
        s=next((x for x in src if code in x.getBestCmap()),None);assert s,(ch,hex(code))
        gs=s.getGlyphSet();gn=s.getBestCmap()[code];b=BoundsPen(gs);gs[gn].draw(b);x0,y0,x1,y1=b.bounds;z=min(cap*1.16/(y1-y0),cap*1.3/(x1-x0));w=(x1-x0)*z
        r=DecomposingRecordingPen(gs);gs[gn].draw(r);t=TTGlyphPen(None);r.replay(TransformPen(Cu2QuPen(t,1),(z,0,0,z,cap*.09-x0*z,cap/2-(y0+y1)/2*z)))
        g=cm[ord(ch)];f['glyf'][g]=t.glyph();f['glyf'][g].recalcBounds(f['glyf']);f['hmtx'][g]=(round(w+cap*.18),f['glyf'][g].xMin)
    name(f,'Secret Code',bold);file='MistglassSecretCode-%s.ttf'%('Bold' if bold else 'Medium');f.save(O/file);width(f,file);print(file,(O/file).stat().st_size//1024,'KB')
(here/'tests/widths.lua').write_text('-- made by make_fonts.py: letter widths, as a part of the size asked for\nreturn {\n'+''.join("    ['%s'] = { %s },\n"%(k,', '.join('[%d]=%.3f'%i for i in v.items())) for k,v in W.items())+'}\n')
