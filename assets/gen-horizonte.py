# Lunous OS: «Horizonte» wallpaper (futuristic neon grid under the crescent moon). Pillow only.
from PIL import Image, ImageDraw, ImageFilter, ImageChops
import random, math
W,H=1920,1080
def lerp(a,b,t): return tuple(int(a[i]+(b[i]-a[i])*t) for i in range(3))
TOP=(6,8,22); MID=(24,18,58); HOR=(92,54,170)
im=Image.new("RGB",(W,H)); px=im.load()
hy=int(H*0.62)
for y in range(H):
    if y<hy:
        t=y/hy; c=lerp(TOP,MID,t**1.4) if t<0.85 else lerp(MID,HOR,(t-0.85)/0.15)
    else:
        t=(y-hy)/(H-hy); c=lerp((20,14,48),(6,8,22),t**0.7)
    for x in range(W): px[x,y]=c
im=im.convert("RGBA")
# stars
random.seed(11); st=ImageDraw.Draw(im)
for _ in range(420):
    x=random.randrange(W); y=random.randrange(int(hy*0.95)); b=random.randint(90,230); r=random.choice([0,0,0,1])
    st.ellipse((x-r,y-r,x+r,y+r),fill=(b,b,min(255,b+25),255))
# crescent moon with glow
S=300; cx,cy=int(W*0.70),int(H*0.30)
m=Image.new("L",(S*2,S*2),0); ImageDraw.Draw(m).ellipse((S-S//2,S-S//2,S+S//2,S+S//2),fill=255)
cut=Image.new("L",(S*2,S*2),0); ImageDraw.Draw(cut).ellipse((S-S//2+int(S*0.28),S-S//2-int(S*0.12),S+S//2+int(S*0.28),S+S//2-int(S*0.12)),fill=255)
mask=ImageChops.subtract(m,cut)
glow=Image.new("RGBA",(S*2,S*2),(150,124,246,0)); glow.putalpha(mask.filter(ImageFilter.GaussianBlur(28)).point(lambda v:int(v*0.9)))
body=Image.new("RGBA",(S*2,S*2),(214,219,234,255)); body.putalpha(mask)
im.alpha_composite(glow,(cx-S,cy-S)); im.alpha_composite(body,(cx-S,cy-S))
# horizon glow line
gl=Image.new("RGBA",(W,H),(0,0,0,0)); g=ImageDraw.Draw(gl)
g.rectangle((0,hy-3,W,hy+3),fill=(190,150,255,255))
im.alpha_composite(gl.filter(ImageFilter.GaussianBlur(10)))
im.alpha_composite(gl.filter(ImageFilter.GaussianBlur(2)))
# perspective grid
grid=Image.new("RGBA",(W,H),(0,0,0,0)); d=ImageDraw.Draw(grid)
vx=W//2
for i in range(-26,27):
    xb=vx+i*150
    d.line((vx+i*6,hy,xb,H),fill=(150,124,246,150),width=2)
for k in range(1,22):
    t=(k/22)**2.2; y=int(hy+(H-hy)*t)
    a=int(40+180*t); d.line((0,y,W,y),fill=(150,124,246,a),width=2)
im.alpha_composite(grid.filter(ImageFilter.GaussianBlur(3)))
im.alpha_composite(grid)
# faint silver mountains silhouette on the horizon
mt=Image.new("RGBA",(W,H),(0,0,0,0)); md=ImageDraw.Draw(mt); random.seed(5)
pts=[(0,hy)]; x=0
while x<W:
    x+=random.randint(40,120); pts.append((x,hy-random.randint(8,70)))
pts+=[(W,hy)]
md.polygon(pts,fill=(16,14,40,255))
im.alpha_composite(mt)
im.alpha_composite(gl.filter(ImageFilter.GaussianBlur(2)))
im.convert("RGB").quantize(colors=256,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.FLOYDSTEINBERG).convert("RGB").save("lunous-horizonte.png",optimize=True)
