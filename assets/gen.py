# Generates Lunous OS artwork (wallpaper, logo, boot splashes) with Pillow.
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import random, math
BG=(13,17,36); BG2=(28,24,64); SILVER=(214,219,234); VIOLET=(150,124,246)
FB="/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"; FL="/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
def gradient(w,h):
    im=Image.new("RGB",(w,h)); px=im.load()
    for y in range(h):
        t=y/h
        c=tuple(int(BG[i]*(1-t)+BG2[i]*t) for i in range(3))
        for x in range(w): px[x,y]=c
    return im
def moon(size, glow=True):
    """crescent moon RGBA"""
    s=size; im=Image.new("RGBA",(s*2,s*2),(0,0,0,0))
    full=Image.new("L",(s*2,s*2),0); d=ImageDraw.Draw(full)
    r=s*0.5; c=s
    d.ellipse((c-r,c-r,c+r,c+r),fill=255)
    cut=Image.new("L",(s*2,s*2),0); ImageDraw.Draw(cut).ellipse((c-r+r*0.55,c-r-r*0.25,c+r+r*0.55,c+r-r*0.25),fill=255)
    from PIL import ImageChops
    mask=ImageChops.subtract(full,cut)
    if glow:
        g=mask.filter(ImageFilter.GaussianBlur(s*0.12))
        gl=Image.new("RGBA",im.size,VIOLET+(0,)); gl.putalpha(g.point(lambda v:int(v*0.8)))
        im=Image.alpha_composite(im,gl)
    body=Image.new("RGBA",im.size,SILVER+(255,)); body.putalpha(mask)
    # subtle violet shading on inner edge
    return Image.alpha_composite(im,body)
def wallpaper(w,h,name,text=True):
    random.seed(7); im=gradient(w,h).convert("RGBA"); d=ImageDraw.Draw(im)
    for _ in range(int(w*h/2500)):
        x,y=random.randrange(w),random.randrange(int(h*0.85)); b=random.randint(60,200); r=random.choice([0,0,0,1])
        d.ellipse((x-r,y-r,x+r,y+r),fill=(b,b,min(255,b+30),255))
    # soft hills
    hl=Image.new("RGBA",(w,h),(0,0,0,0)); hd=ImageDraw.Draw(hl)
    pts=[(0,h)]+[(x,int(h*0.82+math.sin(x/w*5.5)*h*0.035+math.sin(x/w*13)*h*0.012)) for x in range(0,w+9,8)]+[(w,h)]
    hd.polygon(pts,fill=(9,11,24,255))
    m=moon(int(h*0.32)); im.alpha_composite(m,(int(w*0.68)-m.width//2,int(h*0.30)-m.height//2))
    im=Image.alpha_composite(im,hl)
    if text:
        f=ImageFont.truetype(FL,int(h*0.045)); d=ImageDraw.Draw(im)
        d.text((int(w*0.06),int(h*0.88)),"L U N O U S",font=f,fill=SILVER+(200,))
    im.convert("RGB").save(name)
wallpaper(1920,1080,"lunous-wallpaper.png")
wallpaper(1366,768,"lunous-wallpaper-1366.png")
# login background (no text)
wallpaper(1920,1080,"lunous-login.png",text=False)
# logo
for s in (256,128,64,48,32):
    m=moon(s*2); S=s*2; m.crop((int(S*0.32),int(S*0.32),int(S*1.68),int(S*1.68))).resize((s,s),Image.LANCZOS).save(f"lunous-logo-{s}.png")
# logo with wordmark (installer/branding)
lw=Image.new("RGBA",(640,200),(0,0,0,0)); m=moon(200).crop((64,64,336,336)).resize((200,200),Image.LANCZOS); lw.alpha_composite(m,(0,0))
ImageDraw.Draw(lw).text((210,55),"Lunous OS",font=ImageFont.truetype(FB,72),fill=SILVER+(255,)); lw.save("lunous-wordmark.png")
# boot splash 640x480 for isolinux (gradient + moon) and GRUB 1024x768
for (w,h,n) in ((640,480,"splash.png"),(1024,768,"grub-bg.png")):
    im=gradient(w,h).convert("RGBA"); m=moon(int(h*0.22)); im.alpha_composite(m,(w//2-m.width//2,int(h*0.08)))
    if n=="splash.png": im.convert("RGB").save(n); continue
    d=ImageDraw.Draw(im); f=ImageFont.truetype(FL,int(h*0.06)); t="Lunous OS"; tw=d.textlength(t,font=f)
    d.text(((w-tw)/2,int(h*0.08)+m.height*0.78),t,font=f,fill=SILVER+(255,)); im.convert("RGB").save(n)
# calamares slide
im=gradient(800,440).convert("RGBA"); m=moon(160); im.alpha_composite(m,(40,60)); d=ImageDraw.Draw(im)
d.text((330,150),"Bienvenido a\nLunous OS",font=ImageFont.truetype(FB,44),fill=SILVER+(255,))
d.text((330,280),"Ligero. Nocturno. Tuyo.",font=ImageFont.truetype(FL,26),fill=VIOLET+(255,)); im.convert("RGB").save("slide1.png")
print("ok")
