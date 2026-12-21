# Eden's own cuts of Inter (SIL Open Font License): letter-spacing built in, and one line = one letter size, so TextSize is CSS pixels
# (run it in a folder with Inter-*.otf and PinyonScript-Regular.ttf; it writes the Eden*.ttf files of shared/assets/fonts)
from fontTools.ttLib import TTFont
from fontTools import subset
import os
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import newTable
def outlines(f):
    """CFF to TrueType outlines: a CFF font keeps every width twice, and who reads which differs"""
    if 'CFF ' not in f: return
    gs=f.getGlyphSet(); order=f.getGlyphOrder(); G={}
    for n in order:
        p=TTGlyphPen(gs); gs[n].draw(Cu2QuPen(p,1.4,reverse_direction=True)); G[n]=p.glyph()
    f['loca']=newTable('loca'); g=f['glyf']=newTable('glyf'); g.glyphOrder=order; g.glyphs=G
    for n in order: g[n].recalcBounds(g)
    m=f['maxp']; m.tableVersion=0x00010000
    for a in('maxZones','maxTwilightPoints','maxStorage','maxFunctionDefs','maxInstructionDefs','maxStackElements','maxSizeOfInstructions','maxComponentElements','maxPoints','maxContours','maxCompositePoints','maxCompositeContours','maxComponentDepth'): setattr(m,a,1 if a=='maxZones' else 0)
    m.recalc(f); f['head'].glyphDataFormat=0; f['post'].formatType=3.0; f['post'].glyphOrder=None
    h=f['hmtx']
    for n in order: h.metrics[n]=(h.metrics[n][0],getattr(g[n],'xMin',0) or 0)
    del f['CFF ']; f.sfntVersion='\000\001\000\000'
    if 'VORG' in f: del f['VORG']
UNI=list(range(0x20,0x17F))+list(range(0x370,0x400))+list(range(0x400,0x460))+list(range(0x2010,0x2040))+[0x20AC,0x2116,0x2122,0x2190,0x2191,0x2192,0x2193,0x2212,0x2248,0x2260,0x2264,0x2265,0x221E,0x2713,0x2715,0x25CF,0x2022,0x2026,0x203A,0x2039]
def cut(src,out,name,track,asc,desc,style):
    o=subset.Options(); o.layout_features=['kern','mark','mkmk','ccmp','locl'] ; o.name_IDs=['*']; o.notdef_outline=True; o.hinting=False; o.desubroutinize=True
    f=TTFont(src); s=subset.Subsetter(o); s.populate(unicodes=UNI); s.subset(f)
    u=f['head'].unitsPerEm; d=round(track*u); h=f['hmtx']
    for g,(a,l) in list(h.metrics.items()):
        if a>0: h.metrics[g]=(max(a+d,1),l)
    f['hhea'].ascent=round(asc*u); f['hhea'].descent=-round(desc*u); f['hhea'].lineGap=0
    q=f['OS/2']; q.sTypoAscender=round(asc*u); q.sTypoDescender=-round(desc*u); q.sTypoLineGap=0; q.usWinAscent=round(asc*u); q.usWinDescent=round(desc*u)
    for r in f['name'].names:
        if r.nameID in(1,16): r.string=name
        elif r.nameID in(4,): r.string=name+' '+style
        elif r.nameID==6: r.string=name.replace(' ','')+'-'+style
        elif r.nameID in(2,17): r.string=style
    outlines(f); f.save(out); print(out,os.path.getsize(out)//1024,'KB')
A,D=.8635,.1365                       # keeps capitals where CSS centres them
for src,style,t in (('Regular','Regular',0),('Medium','Medium',-.01),('SemiBold','SemiBold',-.025),('Bold','Bold',-.05)):
    cut(f'Inter-{src}.otf',f'EdenSans-{style}.ttf','Eden Sans',t,A,D,style)
cut('Inter-SemiBold.otf','EdenSans-Tab.ttf','Eden Sans Tab',-.035,A,D,'SemiBold')
cut('Inter-Bold.otf','EdenSans-Head.ttf','Eden Sans Head',-.065,A,D,'Bold')
# the script: CSS line box is ascent .863 descent .384 of an em, spacing .01
cut('PinyonScript-Regular.ttf','EdenScript-Regular.ttf','Eden Script',.01,.7395,.2605,'Regular')
