# Lunous OS 1.0.3 artwork: aurora wallpaper (new default) + extra wallpapers (lunous-fondos-extra).
from PIL import Image, ImageDraw, ImageFilter
import random, math, sys
sys.path.insert(0, ".")
SILVER=(214,219,234); VIOLET=(150,124,246)
def grad(w,h,top,bot):
    im=Image.new("RGB",(w,h)); d=ImageDraw.Draw(im)
    for y in range(h):
        t=y/h; d.line([(0,y),(w,y)],fill=tuple(int(top[i]*(1-t)+bot[i]*t) for i in range(3)))
    return im.convert("RGBA")
def stars(im,seed,n):
    random.seed(seed); d=ImageDraw.Draw(im); w,h=im.size
    for _ in range(n):
        x,y=random.randrange(w),random.randrange(int(h*0.8)); b=random.randint(70,220); r=random.choice([0,0,0,1])
        d.ellipse((x-r,y-r,x+r,y+r),fill=(b,b,min(255,b+30),255))
def crescent(s):
    from PIL import ImageChops
    full=Image.new("L",(s*2,s*2),0); ImageDraw.Draw(full).ellipse((s/2,s/2,s*1.5,s*1.5),fill=255)
    cut=Image.new("L",(s*2,s*2),0); r=s/2; ImageDraw.Draw(cut).ellipse((s-r+r*0.55,s-r-r*0.25,s+r+r*0.55,s+r-r*0.25),fill=255)
    m=ImageChops.subtract(full,cut); im=Image.new("RGBA",(s*2,s*2),(0,0,0,0))
    g=Image.new("RGBA",im.size,VIOLET+(0,)); g.putalpha(m.filter(ImageFilter.GaussianBlur(s*0.12)).point(lambda v:int(v*0.8)))
    im=Image.alpha_composite(im,g); b=Image.new("RGBA",im.size,SILVER+(255,)); b.putalpha(m); return Image.alpha_composite(im,b)
def hills(im,col,base,amp,f):
    w,h=im.size; l=Image.new("RGBA",(w,h),(0,0,0,0)); d=ImageDraw.Draw(l)
    pts=[(0,h)]+[(x,int(h*base+math.sin(x/w*f)*h*amp+math.sin(x/w*f*2.3)*h*amp*0.35)) for x in range(0,w+9,8)]+[(w,h)]
    d.polygon(pts,fill=col); return Image.alpha_composite(im,l)
def aurora(im,colors,seed):
    w,h=im.size; random.seed(seed)
    for c in colors:
        l=Image.new("RGBA",(w,h),(0,0,0,0)); d=ImageDraw.Draw(l); ph=random.random()*6; y0=h*random.uniform(0.25,0.45)
        for x in range(0,w,3):
            y=y0+math.sin(x/w*4+ph)*h*0.08+math.sin(x/w*11+ph)*h*0.02
            d.line([(x,y-h*0.18),(x,y)],fill=c+(60,),width=3)
        im=Image.alpha_composite(im,l.filter(ImageFilter.GaussianBlur(28)))
    return im
W,H=1920,1080
# 1) aurora (lunous-themes 1.0.3 default)
im=grad(W,H,(10,14,32),(26,22,60)); stars(im,11,800); im=aurora(im,[(110,90,240),(60,200,190),(150,124,246)],5)
m=crescent(int(H*0.22)); im.alpha_composite(m,(int(W*0.78)-m.width//2,int(H*0.22)-m.height//2))
im=hills(im,(14,16,34,255),0.80,0.04,4.5); im=hills(im,(8,9,20,255),0.88,0.025,7)
im.convert("RGB").save("lunous-aurora.png", optimize=True)
# 2) extra: nebula
im=grad(W,H,(16,10,34),(40,16,52)); stars(im,23,1100)
l=Image.new("RGBA",(W,H),(0,0,0,0)); d=ImageDraw.Draw(l); random.seed(3)
for _ in range(40):
    x,y=random.gauss(W*0.4,W*0.15),random.gauss(H*0.45,H*0.12); r=random.randint(60,220)
    d.ellipse((x-r,y-r,x+r,y+r),fill=random.choice([(150,124,246,22),(220,120,200,18),(90,120,240,20)]))
im=Image.alpha_composite(im,l.filter(ImageFilter.GaussianBlur(60))); m=crescent(int(H*0.16)); im.alpha_composite(m,(int(W*0.8),int(H*0.12)))
im.convert("RGB").save("lunous-nebulosa.png", optimize=True)
# 3) extra: dawn
im=grad(W,H,(20,24,58),(120,80,150)); stars(im,31,300)
im=hills(im,(40,34,80,255),0.70,0.05,3.2); im=hills(im,(24,20,52,255),0.80,0.04,5.5); im=hills(im,(10,10,26,255),0.90,0.02,9)
m=crescent(int(H*0.14)); im.alpha_composite(m,(int(W*0.15),int(H*0.10)))
im.convert("RGB").save("lunous-amanecer.png", optimize=True)
print("ok")
