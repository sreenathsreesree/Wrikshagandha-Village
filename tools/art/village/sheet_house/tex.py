# Paints the house atlas (2048): base colour, normal, occlusion/roughness. Original, code-made; colours matched by eye to the concept sheet.
import numpy as np
from scipy.ndimage import gaussian_filter as gf
from PIL import Image
N=2048; R=np.random.default_rng(7)
alb=np.zeros((N,N,3)); hgt=np.zeros((N,N)); rgh=np.full((N,N),.85); occ=np.ones((N,N))
def noise(h,w,s,mode=('nearest','wrap'),asp=1.):
    a=gf(R.standard_normal((h,w)),(s,s*asp),mode=mode); a-=a.mean(); return a/(a.std()+1e-9)
def fbm(h,w,s,o=4,asp=1.):
    r=0
    for i in range(o): r=r+noise(h,w,max(s/2**i,.6),asp=asp)*.55**i
    return r/r.std()
C=lambda *c: np.array(c)/255.
def mix(a,b,t): t=np.clip(t,0,1)[...,None]; return a*(1-t)+b*t
def put(y,x,a,h,r,o=None):
    H,W=h.shape; alb[y:y+H,x:x+W]=np.clip(a,0,1); hgt[y:y+H,x:x+W]=h; rgh[y:y+H,x:x+W]=r
    if o is not None: occ[y:y+H,x:x+W]=o
sm=lambda e0,e1,x: (lambda t:t*t*(3-2*t))(np.clip((x-e0)/(e1-e0),0,1))
def plaster(h,w,base,dark,light):
    a=fbm(h,w,70,5); b=fbm(h,w,14,4); c=noise(h,w,1.2)
    col=mix(np.broadcast_to(base,(h,w,3)),dark,.33*sm(.2,2.2,a)+.16*sm(.6,2.4,b)); col=mix(col,light,.4*sm(.1,2.,-a))
    pits=sm(2.0,2.8,noise(h,w,2.2)); col=col*(1-.16*pits[...,None])+.008*c[...,None]
    return col, .5*b+.25*fbm(h,w,5,2)-1.0*pits, pits
# --- 0..512: red band .8 m tall, 2.6 m wrap (v grows downward: row 0 = top)
h,w=512,N; red,hr,_=plaster(h,w,C(160,68,40),C(118,44,26),C(184,88,54)); cream,hc,_=plaster(h,w,C(240,206,146),C(206,156,92),C(250,226,176))
yy,xx=np.mgrid[0:h,0:w].astype(float); mpp=2.6/w; ym=yy*.8/h; xm=xx*mpp
wob=.006*fbm(h,w,60,2); edge=sm(-.004,.004,ym-(.075+wob)); col=mix(cream,red,edge); hh=np.where(edge>.5,hr+.8,hc)
white=np.zeros((h,w)); n=10; p=2.6/n
def disc(cx,cy,rx,ry,ang):
    dx=(xm-cx+1.3)%2.6-1.3; dy=ym-cy; c,s=np.cos(ang),np.sin(ang); u=dx*c+dy*s; v=-dx*s+dy*c
    return 1-sm(.8,1.15,np.hypot(u/rx,v/ry))
for i in range(n):
    cx=(i+.5)*p+R.normal(0,.003); cy=.175+R.normal(0,.002); r0=R.uniform(0,.5)
    if i%2==0:
        for k in range(8):
            a=r0+k*np.pi/4; white=np.maximum(white,disc(cx+.047*np.cos(a),cy+.047*np.sin(a),.036,.0145,a))
    else:
        for k in range(6):
            a=r0+k*np.pi/3; white=np.maximum(white,disc(cx+.037*np.cos(a),cy+.037*np.sin(a),.029,.016,a))
    for sg in(-1,1): white=np.maximum(white,disc(cx+p/2,cy+sg*.034,.009,.009,0))
white*=.93-.4*sm(.9,2.,fbm(h,w,5,3)); col=mix(col,C(247,236,214),white); hh+=white*1.1
damp=sm(.62,.8,ym+.05*fbm(h,w,40,3)); col=mix(col,C(104,50,32),.5*damp)
put(0,0,col,hh,.9-.05*white)
# --- 512..1024: plaster, 3 m tall, 5.2 m wrap
h=512; col,hh,_=plaster(h,w,C(241,207,147),C(205,154,90),C(251,228,180))
st=sm(.7,2.2,gf(R.standard_normal((h,w)),(60,5),mode=('nearest','wrap'))/gf(R.standard_normal((h,w)),(60,5),mode=('nearest','wrap')).std()); col=mix(col,C(196,142,82),.2*st)
put(512,0,col,hh,.92)
# --- 1024..1408: wood along u, 4 m wrap: beam / plank / dark
for k,(b,d,l) in enumerate([(C(128,78,43),C(74,41,21),C(166,108,64)),(C(146,93,54),C(86,50,27),C(184,126,78)),(C(92,53,30),C(52,29,17),C(122,75,44))]):
    h=128; y=np.mgrid[0:h,0:w][0]/h
    g=noise(h,w,1.3,asp=60); g2=noise(h,w,4.5,asp=40); g3=fbm(h,w,20,3,asp=5)
    wave=np.sin((y*9+1.1*gf(R.standard_normal((h,w)),(18,130),mode=('nearest','wrap'))*180)*2*np.pi/2.2)
    col=mix(np.broadcast_to(b,(h,w,3)),d,.42*sm(.0,2.,g)+.28*sm(0,2,g2)+.18*sm(.3,1,wave)); col=mix(col,l,.42*sm(.1,2.2,-g2)+.25*sm(.3,2,g3))
    crack=sm(2.1,2.7,noise(h,w,.9,asp=70)); col=mix(col,d*.6,.7*crack); put(1024+128*k,0,col,-1.3*g*.5-.6*g2-3*crack,.72+.08*sm(0,2,g))
# --- 1408..1664: 16 roof tiles, 128x256 each; top row = under the tile above, bottom = lip
for i in range(16):
    h2,w2=256,128; t=R.random(); base=mix(np.zeros((1,1,3))+C(212,122,78),C(178,90,58),np.array([[t]]))[0,0]
    if i%5==4: base=base*.55+C(150,92,70)*.45
    if i%7==3: base=base*.6+C(232,158,112)*.4
    a=fbm(h2,w2,22,4); b=noise(h2,w2,1.); y=np.mgrid[0:h2,0:w2][0]/h2
    col=mix(np.broadcast_to(base,(h2,w2,3)),base*.62,.5*sm(.2,2.2,a)); col=mix(col,np.minimum(base*1.28+.03,1),.5*sm(.2,2.,-a)); soot=sm(.9,2.4,fbm(h2,w2,12,3)); col=mix(col,C(84,50,40),.45*soot)
    lich=sm(1.9,2.4,fbm(h2,w2,7,3)); col=mix(col,C(202,168,122),.4*lich); col=mix(col,np.minimum(base*1.3+.05,1),.45*sm(.86,.95,y)); col=mix(col,C(66,32,24),.75*(1-sm(.0,.22,y)))+.012*b[...,None]
    put(1408,128*i,col,.7*a+.5*noise(h2,w2,2.5)+.25*b,.82,.45+.55*sm(0,.25,y))
# --- 1664..1920: 16 stones, 256x128
for i in range(16):
    h2,w2=128,256; t=R.random(); base=C(186,166,138)*(1-t)+C(152,136,116)*t
    if i%4==1: base=base*.6+C(190,150,108)*.4
    a=fbm(h2,w2,26,5); b=fbm(h2,w2,4,3); pit=sm(1.7,2.5,noise(h2,w2,2.))
    col=mix(np.broadcast_to(base,(h2,w2,3)),base*.68,.55*sm(.1,2,a)+.25*sm(.3,2,b)); col=mix(col,np.minimum(base*1.2,1),.55*sm(.1,2,-a)); col=mix(col,base*.45,.5*pit)
    yy,xx=np.mgrid[0:h2,0:w2]; e=np.minimum(np.minimum(xx,w2-1-xx),np.minimum(yy,h2-1-yy))/14.; ed=1-sm(0,1,e+.25*b); col=mix(col,np.minimum(base*1.22,1),.35*ed)
    moss=sm(.8,2.2,fbm(h2,w2,16,3)+1.2*(yy/h2-.6)); col=mix(col,C(112,112,66),.3*moss)
    put(1664+128*(i//8),256*(i%8),col,1.8*a+1.2*b-2.2*pit-2*ed,.93)
# --- 1920..2048: small things
def sw(x,w2,base,dark,s=14,r=.8,fn=None,asp=1.,amp=.8):
    h2=128; a=fbm(h2,w2,s,4,asp=asp); col=mix(np.broadcast_to(base,(h2,w2,3)),dark,.55*sm(0,2,a)); col=mix(col,np.minimum(base*1.22,1),.4*sm(.2,2,-a)); hh=amp*a
    if fn is not None:
        m,c,k=fn(*np.mgrid[0:h2,0:w2][::-1].astype(float)); col=mix(col,c,m); hh=hh+k*m
    put(1920,x,col,hh,r)
def potm(x,y):
    m=np.zeros_like(x); s=lambda d:1-sm(1.,2.2,d)
    for q in(30,34,62): m=np.maximum(m,s(abs(y-q)))
    u=(x%32)-16; m=np.maximum(m,s(abs(y-(48+6*np.cos(u/32*2*np.pi)))*1.0)); m=np.maximum(m,1-sm(1.6,3,np.hypot(u,y-41)))
    return m*.85,C(244,226,196),.6
sw(0,512,C(196,96,56),C(140,60,34),22,.7,potm)
def planter(x,y):
    m=np.zeros_like(x); s=lambda d:1-sm(1.2,2.4,d); dx,dy=x-64,y-66; r=np.hypot(dx,dy); a=np.arctan2(dy,dx)
    m=np.maximum(m,s(abs(r-(20+7*np.cos(8*a))))); m=np.maximum(m,1-sm(4,6,r)); m=np.maximum(m,s(abs(np.maximum(abs(dx),abs(dy))-44))); m=np.maximum(m,s(abs(abs(dx)+abs(dy)-68))*(r<62)); return m*.85,C(244,226,196),.6
sw(512,128,C(192,92,54),C(136,56,32),18,.8,planter)
def vein(x,y): return np.maximum(1-sm(.8,2.6,abs(y-64)),.55*(1-sm(.5,2,abs((abs(y-64)*.8+x)%16-8)))),C(170,196,92),.8
sw(640,128,C(104,156,54),C(58,108,32),20,.6,vein); sw(768,128,C(142,180,66),C(88,132,40),20,.6,vein)
sw(896,128,C(232,216,186),C(196,174,140),12,.95,lambda x,y:(np.maximum(1-sm(1,2.5,abs(abs(y-64)-46)),0)*.8,C(170,74,44),0.))
sw(1024,64,C(104,78,44),C(58,42,24),8,.45); sw(1088,64,C(44,28,19),C(26,16,11),10,.95)
def rings(x,y): r=np.hypot(x-64+4*np.sin(y/17),(y-62)*1.05); return np.maximum(.55*(1-sm(.6,2.2,abs((r+1.5*np.sin(np.arctan2(y-64,x-64)*3))%8-4)))*(r<54),sm(53,57,r)),C(110,66,36),-.8
for k in range(3): sw(1152+128*k,128,[C(214,162,104),C(200,144,88),C(224,178,122)][k],C(166,110,62),16,.9,rings)
sw(1536,256,C(112,74,46),C(60,38,24),5,.95,None,9.,2.2); sw(1792,256,C(140,104,70),C(98,70,46),14,.98)
# normals from the painted relief
H=gf(hgt,.6,mode='wrap'); gx=(np.roll(H,-1,1)-np.roll(H,1,1))*.5; gy=(np.roll(H,-1,0)-np.roll(H,1,0))*.5
k=.55; n=np.dstack([-gx*k,gy*k,np.ones_like(gx)]); n/=np.linalg.norm(n,axis=2,keepdims=True)
sv=lambda a,f: Image.fromarray((np.clip(a,0,1)*255+.5).astype('uint8')).save(f)
sv(alb,'house_basecolor.png'); sv(n*.5+.5,'house_normal.png'); sv(np.dstack([occ,rgh,np.zeros((N,N))]),'house_orm.png')
