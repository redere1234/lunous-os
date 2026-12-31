# Lunous OS: login, boot (GRUB/isolinux) and installer artwork in the «Eclipse» style.
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageEnhance
E=Image.open("lunous-eclipse.png").convert("RGB")
FB="/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"; FL="/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
SILVER=(236,230,255); DIM=(143,134,173); ACC=(185,140,255)
logo=Image.open("lunous-logo-256.png").convert("RGBA")
def fit(w,h):
    s=max(w/E.width,h/E.height); im=E.resize((int(E.width*s)+1,int(E.height*s)+1),Image.LANCZOS)
    x=(im.width-w)//2; y=(im.height-h)//2; return im.crop((x,y,x+w,y+h))
def dim(im,f): return ImageEnhance.Brightness(im).enhance(f)
def text_c(d,w,y,t,font,fill):
    tw=d.textlength(t,font=font); d.text(((w-tw)/2,y),t,font=font,fill=fill)
# LightDM / lock screen: the wallpaper softened so the login card stands out
im=dim(fit(1920,1080).filter(ImageFilter.GaussianBlur(6)),0.72); im.save("lunous-login.png",optimize=True)
# GRUB (1024x768) and isolinux (640x480): dim eclipse, wordmark on top
for name,(w,h),fs in [("grub-bg.png",(1024,768),40),("splash.png",(640,480),28)]:
    im=dim(fit(w,h),0.55).convert("RGBA"); d=ImageDraw.Draw(im)
    lg=logo.resize((fs*2,fs*2),Image.LANCZOS); im.alpha_composite(lg,((w-lg.width)//2,int(h*0.05)))
    text_c(d,w,int(h*0.05)+lg.height+4,"Lunous OS",ImageFont.truetype(FB,fs),SILVER+(255,))
    im.convert("RGB").save(name,optimize=True)
# Calamares welcome banner 640x200
im=dim(fit(640,200),0.38).convert("RGBA"); d=ImageDraw.Draw(im)
lg=logo.resize((120,120),Image.LANCZOS); im.alpha_composite(lg,(40,40))
d.text((180,58),"Lunous OS",font=ImageFont.truetype(FB,44),fill=SILVER+(255,))
d.text((182,116),"Ligero. Nocturno. Tuyo.",font=ImageFont.truetype(FL,20),fill=ACC+(255,))
im.convert("RGB").save("welcome.png",optimize=True)
# Calamares slide 800x440
im=dim(fit(800,440),0.6).convert("RGBA"); d=ImageDraw.Draw(im)
card=Image.new("RGBA",(560,150),(18,14,30,215)); m=Image.new("L",card.size,0); ImageDraw.Draw(m).rounded_rectangle((0,0,559,149),24,fill=255); card.putalpha(m)
im.alpha_composite(card,(120,145))
text_c(d,800,170,"Instalando Lunous OS",ImageFont.truetype(FB,34),SILVER+(255,))
text_c(d,800,224,"Escritorio Eclipse · Tienda Lunous · Actualizaciones seguras",ImageFont.truetype(FL,17),DIM+(255,))
im.convert("RGB").save("slide1.png",optimize=True)
