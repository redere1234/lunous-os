# Lunous OS: «Eclipse» wallpaper - a neon ring (the moon in eclipse) crossed by an energy line.
from PIL import Image, ImageDraw, ImageFilter
import math, random
W,H=1920,1080
bg=Image.new("RGB",(W,H)); px=bg.load()
cx,cy=W/2,H/2+20
for y in range(H):
    for x in range(W):
        d=math.hypot((x-cx)/W,(y-cy)/H)
        t=min(1,d*1.6)
        px[x,y]=(int(44-30*t),int(16-9*t),int(66-46*t))
im=bg.convert("RGBA")
def glowlayer(draw_fn, blurs):
    # draw once in colour to learn the colour, then build glow from the alpha mask only
    base=Image.new("RGBA",(W,H),(0,0,0,0)); draw_fn(ImageDraw.Draw(base))
    mask=base.getchannel("A")
    out=Image.new("RGBA",(W,H),(0,0,0,0))
    for r,a in blurs:
        m=mask.filter(ImageFilter.GaussianBlur(r)) if r else mask
        m=m.point(lambda v,a=a,r=r:min(255,int(v*a*(1+r/18))))
        solid=Image.new("RGBA",(W,H),COL_ACTUAL[0]+(0,)); solid.putalpha(m)
        out=Image.alpha_composite(out,solid)
    return out
COL_ACTUAL=[(0,0,0)]
# energy line: a wavy path from bottom-left to top-right
pts=[]
for i in range(0,401):
    t=i/400; x=-40+t*(W+80)
    y=H*0.98 - t*H*0.98 + 60*math.sin(t*9.0)+25*math.sin(t*23+1)
    pts.append((x,y))
def line(d,col,w):
    d.line(pts,fill=col,width=w,joint="curve")
COL_ACTUAL[0]=(176,92,255); gl_=glowlayer(lambda d:line(d,(176,92,255,255),10),[(30,0.7),(12,0.8),(4,0.9)])
im=Image.alpha_composite(im,gl_)
COL_ACTUAL[0]=(240,190,255); im=Image.alpha_composite(im,glowlayer(lambda d:line(d,(240,190,255,255),3),[(2,1.0),(0,1.0)]))
# dark disc hides the line inside the ring
R=250
disc=Image.new("RGBA",(W,H),(0,0,0,0)); dd=ImageDraw.Draw(disc)
random.seed(3)
ring=[]
for i in range(361):
    a=math.radians(i); r=R*(1+0.018*math.sin(3*a+0.6)+0.01*math.sin(5*a))
    ring.append((cx+r*math.cos(a),cy+r*math.sin(a)))
dd.polygon(ring,fill=(8,3,14,255))
im=Image.alpha_composite(im,disc.filter(ImageFilter.GaussianBlur(6)))
im=Image.alpha_composite(im,disc)
# neon ring
COL_ACTUAL[0]=(214,96,255); g=glowlayer(lambda d:d.line(ring,fill=(214,96,255,255),width=14,joint="curve"),[(70,0.6),(30,0.8),(12,0.9),(4,1.0)])
im=Image.alpha_composite(im,g)
COL_ACTUAL[0]=(255,214,250); im=Image.alpha_composite(im,glowlayer(lambda d:d.line(ring,fill=(255,214,250,255),width=4,joint="curve"),[(1.5,1.0),(0,1.0)]))
# a few faint stars
d=ImageDraw.Draw(im)
for _ in range(160):
    x=random.randrange(W); y=random.randrange(H); b=random.randint(60,150)
    d.point((x,y),fill=(b,b-20,b+40,255))
im.convert("RGB").save("lunous-eclipse.png",optimize=True)
