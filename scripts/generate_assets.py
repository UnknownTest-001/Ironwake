#!/usr/bin/env python3
from __future__ import annotations
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT=Path(__file__).resolve().parents[1]
ASSETS=ROOT/"assets"
ASSETS.mkdir(parents=True,exist_ok=True)
PALE=(228,226,212)
GOLD=(201,157,95)

def font(size,bold=False):
    names=["/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
           "/usr/share/fonts/truetype/liberation2/LiberationSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/liberation2/LiberationSans-Regular.ttf"]
    for name in names:
        if Path(name).exists(): return ImageFont.truetype(name,size)
    return ImageFont.load_default()

def gradient(size,top,bottom):
    w,h=size;image=Image.new("RGB",size);p=image.load()
    for y in range(h):
        t=y/max(1,h-1);c=tuple(round(top[i]*(1-t)+bottom[i]*t) for i in range(3))
        for x in range(w):p[x,y]=c
    return image

def wave(draw,w,y,amp,phase,color,width):
    points=[]
    for x in range(0,w+4,4):
        yy=y+math.sin(x*.012+phase)*amp+math.sin(x*.026+phase*.63)*amp*.28
        points.append((x,yy))
    draw.line(points,fill=color,width=width,joint="curve")

def vessel(draw,cx,water_y,scale=1.0):
    def p(x,y):return(cx+int(x*scale),water_y+int(y*scale))
    hull=[p(-150,0),p(132,0),p(92,54),p(-94,54)]
    draw.polygon(hull,fill=(32,42,43),outline=(205,166,111),width=max(1,int(3*scale)))
    draw.line([p(-105,26),p(80,26)],fill=(122,91,60),width=max(1,int(4*scale)))
    draw.line([p(-9,-8),p(-9,-203)],fill=(42,43,39),width=max(2,int(8*scale)))
    draw.polygon([p(-5,-190),p(111,-33),p(-5,-33)],fill=(218,211,190),outline=(245,229,199))
    draw.polygon([p(-15,-162),p(-109,-39),p(-15,-39)],fill=(190,185,164),outline=(245,229,199))
    draw.ellipse([p(-20,-219),p(2,-197)],fill=GOLD)

def make_icon():
    size=512;img=gradient((size,size),(7,21,31),(15,55,66)).convert("RGBA")
    glow=Image.new("RGBA",(size,size),(0,0,0,0));ImageDraw.Draw(glow).ellipse((90,35,435,380),fill=(57,193,205,68))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(48)))
    d=ImageDraw.Draw(img);d.ellipse((61,47,451,437),outline=(112,163,162,180),width=9);d.ellipse((86,72,426,412),outline=(78,120,122,160),width=3)
    for r in (128,168):
        pts=[(256+math.cos(math.radians(i*7.5))*r,246+math.sin(math.radians(i*7.5))*r*.54) for i in range(49)]
        d.line(pts,fill=(72,198,207,200),width=3)
    vessel(d,260,275,.62)
    flare=Image.new("RGBA",(size,size),(0,0,0,0));ImageDraw.Draw(flare).ellipse((335,137,393,195),fill=(89,229,229,165))
    img.alpha_composite(flare.filter(ImageFilter.GaussianBlur(25)))
    d=ImageDraw.Draw(img);d.ellipse((353,155,375,177),fill=(220,246,229,255))
    d.line((256,30,256,70),fill=GOLD,width=5);d.line((236,50,276,50),fill=GOLD,width=5)
    return img.convert("RGB")

def make_thumbnail():
    w,h=1280,720;img=gradient((w,h),(9,22,31),(14,68,79)).convert("RGBA")
    atmosphere=Image.new("RGBA",(w,h),(0,0,0,0));ImageDraw.Draw(atmosphere).ellipse((700,30,1250,500),fill=(73,186,193,74))
    img.alpha_composite(atmosphere.filter(ImageFilter.GaussianBlur(85)))
    d=ImageDraw.Draw(img);horizon=380
    for i in range(12):wave(d,w,horizon+i*21,7+i*1.2,i*.48,(39,119+i*3,127+i*2,125),2)
    d.polygon([(0,404),(130,322),(235,365),(340,315),(480,400),(480,470),(0,470)],fill=(24,43,44,255))
    d.polygon([(930,409),(1035,333),(1114,356),(1280,291),(1280,480),(930,480)],fill=(22,42,43,245))
    vessel(d,665,487,1.12)
    glow=Image.new("RGBA",(w,h),(0,0,0,0));gd=ImageDraw.Draw(glow)
    for x,y,r in ((205,400,28),(1045,388,36),(1178,442,19)):gd.ellipse((x-r,y-r,x+r,y+r),fill=(60,218,227,120))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(35)))
    d=ImageDraw.Draw(img)
    for x,y in ((205,400),(1045,388),(1178,442)):d.ellipse((x-5,y-5,x+5,y+5),fill=(218,249,239,255))
    d.rectangle((0,0,w,155),fill=(5,17,25,138))
    d.text((66,47),"IRONWAKE",font=font(58,True),fill=PALE)
    d.text((70,112),"COASTAL EXPLORATION  /  SAILING  /  ENGINEERING",font=font(17,True),fill=(126,198,199))
    d.rounded_rectangle((70,602,474,665),radius=12,fill=(11,31,40,210),outline=(90,166,167,200),width=2)
    d.text((94,620),"2D + 3D  ·  WEBASSEMBLY",font=font(21,True),fill=(220,230,219))
    d.text((968,639),"A SEA THAT KEEPS MOVING",font=font(14,True),fill=(193,197,184))
    return img.convert("RGB")

def main():
    icon=make_icon();icon.save(ASSETS/"icon.png",optimize=True)
    icon.save(ASSETS/"icon.ico",format="ICO",sizes=[(16,16),(32,32),(48,48),(64,64),(128,128),(256,256)])
    make_thumbnail().save(ASSETS/"thumbnail.png",optimize=True)
    print("Generated assets/icon.png, assets/icon.ico and assets/thumbnail.png")

if __name__=="__main__":main()
