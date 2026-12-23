# Icon (the H of the logo) and the share picture, all from the game's own pictures.
from PIL import Image,ImageFilter,ImageDraw,ImageChops
import io,math,random,subprocess,sys
O=sys.argv[1]
# the letter comes from the painting as it was before it was cut into paper
T=Image.open(io.BytesIO(subprocess.run(['git','show','c5fca5d:art/ui/scene_title.webp'],capture_output=True,check=True).stdout)).convert('RGB')
box=(46,62,246,262)
S=6
crop=T.crop(box).resize((200*S,200*S),Image.LANCZOS)
r,g,b=crop.split()
warm=ImageChops.subtract(r,b)                       # gold is warm, the night is blue
mask=warm.point(lambda v:max(0,min(255,int((v-22)*7))))
mask=ImageChops.lighter(mask,crop.convert('L').point(lambda v:max(0,min(255,(v-140)*5))))   # and its highlights are bright
lim=Image.new('L',crop.size,255);d=ImageDraw.Draw(lim)
d.rectangle([(233-46)*S,0,200*S,(200-62)*S],fill=0) # the E
d.rectangle([0,(262-262)*S,1,1],fill=0)
for x in range(200*S):                               # the vine fades to the right
    k=(x/S+46-198)/34
    if k>0:d.line([(x,(196-62)*S),(x,200*S)],fill=int(255*max(0,1-k)))
mask=ImageChops.multiply(mask,lim)
# keep only pieces joined to the big letter
small=mask.resize((400,400)).point(lambda v:255 if v>110 else 0)
ImageDraw.floodfill(small,(int((205-46)*2),int((130-62)*2)),128,thresh=10)
print('seed',small.getpixel((int((205-46)*2),int((130-62)*2))))
keep=small.point(lambda v:255 if v==128 else 0).filter(ImageFilter.MaxFilter(7)).resize(mask.size,Image.BICUBIC).filter(ImageFilter.GaussianBlur(4))
mask=ImageChops.multiply(mask,keep)
H=crop.convert('RGBA');H.putalpha(mask)
bb=mask.point(lambda v:255 if v>60 else 0).getbbox();print(bb)
H=H.crop(bb)
def icon(n,pad,vine=True):
    N=1024
    im=Image.new('RGBA',(N,N));d=ImageDraw.Draw(im)
    for y in range(N):
        k=y/N;d.line([(0,y),(N,y)],fill=(int(38+70*k),int(34+26*k),int(92+36*k),255))
    glow=Image.new('L',(N,N),0);ImageDraw.Draw(glow).ellipse([170,150,860,840],fill=150)
    im.paste(Image.new('RGBA',(N,N),(150,110,200,255)),(0,0),glow.filter(ImageFilter.GaussianBlur(130)))
    random.seed(4);d=ImageDraw.Draw(im)
    def star(x,y,R,c):
        d.polygon([(x+(R if i%2==0 else R*.42)*math.sin(i*math.pi/5),y-(R if i%2==0 else R*.42)*math.cos(i*math.pi/5)) for i in range(10)],fill=c)
    for i in range(26):
        x,y=random.randint(50,970),random.randint(50,970);R=random.randint(3,8)
        d.ellipse([x-R,y-R,x+R,y+R],fill=(255,240,200,150))
    h=H.copy();k=min((N-2*pad)/h.width,(N-2*pad)/h.height);h=h.resize((int(h.width*k),int(h.height*k)),Image.LANCZOS)
    at=((N-h.width)//2,(N-h.height)//2)
    a=Image.new('L',(N,N),0);a.paste(h.getchannel('A'),at)
    out=a.filter(ImageFilter.GaussianBlur(17)).point(lambda v:max(0,min(255,(v-26)*9)))
    sh=ImageChops.offset(out,8,16).filter(ImageFilter.GaussianBlur(12)).point(lambda v:int(v*.55))
    im.paste((20,10,40,255),(0,0),sh)
    im.paste((255,247,228,255),(0,0),out)
    # deepen the gold so that it reads on the paper rim
    dark=Image.new('RGBA',(N,N),(92,48,30,255));rim=a.filter(ImageFilter.GaussianBlur(3)).point(lambda v:max(0,min(255,v*3)))
    im.paste(dark,(0,0),rim)
    im.alpha_composite(h,at)
    d=ImageDraw.Draw(im);star(812,806,104,(255,247,228,255));star(812,806,74,(246,186,60,255));star(806,798,38,(255,226,130,255))
    m=Image.new('L',(N,N),0);ImageDraw.Draw(m).rounded_rectangle([0,0,N-1,N-1],220,fill=255);im.putalpha(m)
    return im.resize((n,n),Image.LANCZOS)
icon(512,118).save('art/icon.png');icon(180,118).save('art/icon_180.png')
# share picture 1200x630
T=Image.open('art/ui/scene_title.webp').convert('RGB')
w,h=T.size;nh=int(w*630/1200);top=20
sh=T.crop((0,top,w,top+nh)).resize((1200,630),Image.LANCZOS);sh.save('art/share.jpg',quality=88);sh.save(O+'/share.png')
Z=Image.new('RGBA',(1000,560),(230,230,235,255));i=Image.open('art/icon.png');Z.alpha_composite(i,(10,20))
for n,x in((180,540),(64,740),(32,820),(16,870)):Z.alpha_composite(i.resize((n,n),Image.LANCZOS),(x,40))
Z.save(O+'/x.png')
