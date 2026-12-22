# the paintings as the HTML shows them: grade, soft edges, over black. One picture for home, one for the pages.
from PIL import Image, ImageFilter, ImageOps
import numpy as np, os
R='../garden-of-eden/'   # the repo; the source pictures lie in paintings/ beside this script (see CREDITS.md)
CROP={'adam':(0,0,1,1),'nightwatch':(.015,.33,.985,.92),'babel':(0,.0,1,.72),'wrath':(0,.04,1,.86),'kanagawa':(.022,.10,.978,.852),'rebel':(.01,.03,.99,.75)}
LEVEL={}   # per painting: gain to bring dark or pale ones to the fresco's middle
def ramp(n,stops):
    x=(np.arange(n)+.5)/n; return np.interp(x,[s[0] for s in stops],[s[1] for s in stops])
def grade(g,c,b): return np.clip((np.clip(g,0,1)-.5)*c+.5,0,1)*b
ar={}
for k,c in CROP.items():
    p='paintings/%s.%s'%(k,'webp' if k=='adam' else 'jpg')
    im=ImageOps.exif_transpose(Image.open(p)).convert('RGB'); w,h=im.size
    im=im.crop((int(c[0]*w),int(c[1]*h),int(c[2]*w),int(c[3]*h))); w,h=im.size; ar[k]=w/h
    W=min(1498,708*w/h); H=W*h/w; s=min(1.15,max(w/W,1.0)); W2,H2=round(W*s),round(H*s)
    a=np.asarray(im.resize((W2,H2),Image.LANCZOS)).astype(float)/255
    g=a@np.array([.2126,.7152,.0722])
    m=g.mean()
    if k!='adam':
        gam=np.log(.44)/np.log(max(m,.02)); gam=min(max(gam,.55),1.5); g=g**gam
    mask=np.outer(ramp(H2,[(0,0),(.16,1),(.82,1),(1,0)]),ramp(W2,[(0,0),(.09,1),(.91,1),(1,0)]))
    home=grade(g,1.15,.82)*mask
    blur=np.asarray(Image.fromarray((g*255).astype('uint8')).filter(ImageFilter.GaussianBlur(1.5*s))).astype(float)/255
    page=grade(blur,1.1,.5)*mask
    os.makedirs(R+k+'/assets',exist_ok=True)
    rng=np.random.default_rng(1)
    def save(x,n,q,size=None):
        x=np.clip(x*255+rng.uniform(-.5,.5,x.shape),0,255).round().astype('uint8'); i=Image.fromarray(x)
        if size: i=i.resize(size,Image.LANCZOS)
        i.convert('RGB').save(n,quality=q,optimize=True); return os.path.getsize(n)//1024
    print(k,'ar %.4f mean %.2f'%(ar[k],m),(W2,H2),save(home,R+k+'/assets/painting.jpg',88),'KB',save(page,R+k+'/assets/painting-dim.jpg',82,(W2*2//3,H2*2//3)),'KB')
# vignettes: black with alpha, at half size, dithered so the slow falloff doesn't band
W,H=720,405
y,x=np.mgrid[0:H,0:W]; X=(x+.5)/W; Y=(y+.5)/H
def over(*l):
    a=np.zeros((H,W))
    for q in l: a=1-(1-a)*(1-q)
    return a
def rad(rx,ry,cx,cy,st): return np.interp(np.hypot((X-cx)/rx,(Y-cy)/ry),[s[0] for s in st],[s[1] for s in st])
v1=over(rad(.80,.72,.5,.44,[(0,0),(.38,0),(.72,.5),(1,1)]),np.interp(1-Y,[0,.09,.22,.36],[1,.82,.35,0]),np.interp(Y,[0,.16],[.65,0]))
v2=over(rad(.58,.62,.64,.5,[(0,.25),(.55,.72),(.96,1)]),np.interp(X,[0,.32,1],[.9,.45,.55]))
os.makedirs(R+'shared/assets/ui',exist_ok=True); rng=np.random.default_rng(2)
for n,v in(('vignette',v1),('vignette-dim',v2)):
    a=np.clip(v*255+rng.uniform(-.5,.5,v.shape),0,255).round().astype('uint8'); o=np.zeros((H,W,4),'uint8'); o[...,3]=a
    Image.fromarray(o).save(R+'shared/assets/ui/%s.png'%n,optimize=True); print(n,os.path.getsize(R+'shared/assets/ui/%s.png'%n)//1024,'KB')
g=np.random.default_rng(3).normal(.5,.16,(160,160)); a=np.clip((.5-g)*2*.05*255,0,60); o=np.zeros((160,160,4),'uint8'); o[...,3]=a.astype('uint8')
Image.fromarray(o).save(R+'shared/assets/ui/grain.png',optimize=True)
# sheet
s=Image.new('RGB',(1460,830),(0,0,0))
for n,k in enumerate(CROP):
    for j,f in enumerate(('painting.jpg',)):
        i=Image.open(R+k+'/assets/'+f); c=Image.new('RGB',(1440,810)); W1=min(1498,708*ar[k]); H1=W1/ar[k]; i=i.resize((round(W1),round(H1))); c.paste(i,(round(720-W1/2),round(364.5-H1/2)))
        v=Image.open(R+'shared/assets/ui/vignette.png').resize((1440,810)); c.paste(v,(0,0),v); s.paste(c.resize((720,405)),(n%2*730,n//2*415))
s.save('sheet.png')
