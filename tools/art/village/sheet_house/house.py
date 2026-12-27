# Builds the concept house at three levels of detail plus simple collision shapes. x right, -y front, z up, metres.
import bpy, numpy as np, sys, os
from math import pi,sin,cos,hypot,atan2,ceil
from mathutils import Vector as V, Matrix
HERE=os.path.dirname(os.path.abspath(__file__)); T=2048.
FL=.8                      # verandah floor above ground
EX,EY,EZ=4.9,4.0,3.08      # eaves
RX,RZ=2.85,5.5             # ridge half length, height
GZ=4.32                    # foot of the little gable
SF=(RZ-EZ)/EY; GY=(RZ-GZ)/SF; SS=(GZ-EZ)/(EX-RX)
WX,WF,WB=3.7,-1.55,3.3     # walls: half width, front, back
PX,PY=4.3,3.55             # plinth
def zfront(y): return RZ-SF*abs(y)
def zside(x): return EZ+SS*(EX-abs(x))
def roofz(x,y): return zfront(y) if abs(x)<=RX else min(zfront(y),zside(x))
def sag(x,y): return .022*sin(x*1.3+.6)*cos(y*1.1)-.02*max(0,1-(x/3)**2)*(1-abs(y)/EY)

class M:
    def __init__(s,L): s.v=[];s.f=[];s.uv=[];s.sm=[];s.c=[];s.L=L;s.r=np.random.default_rng(11);s.tone=1.
    def add(s,vs,fs,uvs,smooth=False,tone=None):
        o=len(s.v); s.v+=[tuple(p) for p in vs]; t=s.tone if tone is None else tone
        for f,u in zip(fs,uvs): s.f.append([o+i for i in f]); s.uv.append(u); s.sm.append(smooth); s.c.append(t)
    def quad(s,a,b,c,d,uv,**k): s.add([a,b,c,d],[(0,1,2,3)],[uv],**k)
def rect(x,y,w,h,pad=3): return ((x+pad)/T,1-(y+h-pad)/T,(x+w-pad)/T,1-(y+pad)/T)
def ruv(r): return [(r[0],r[1]),(r[2],r[1]),(r[2],r[3]),(r[0],r[3])]
WOOD=lambda k: rect(0,1024+128*k,2048,128,8); TILE=lambda i: rect(128*(i%16),1408,128,256,4); STONE=lambda i: rect(256*(i%8),1664+128*((i//8)%2),256,128,4)
POT=rect(0,1920,512,128); PLANT=rect(512,1920,128,128); LEAF=[rect(640,1920,128,128),rect(768,1920,128,128)]; CLOTH=rect(896,1920,128,128); METAL=rect(1024,1920,64,128); DARK=rect(1088,1920,64,128); LOG=lambda k: rect(1152+128*(k%3),1920,128,128,2); BARK=rect(1536,1920,256,128,4); EARTH=rect(1792,1920,256,128,4)

def woodbox(m,c,size,k=0,rot=None,axis=None,bev=.012,tone=None):
    """A board: grain along its longest side."""
    c=V(c); h=V(size)/2; ax=axis if axis is not None else max(range(3),key=lambda i:size[i]); r=WOOD(k); u0=m.r.random(); 
    tone=tone or m.r.uniform(.86,1.1); R=rot or Matrix.Identity(3)
    for a in range(3):
        for sg in(-1,1):
            i,j=[q for q in range(3) if q!=a]
            if a!=ax and j==ax: i,j=j,i
            n=[0,0,0]; n[a]=sg*h[a]
            P=[]
            for si,sj in((-1,-1),(1,-1),(1,1),(-1,1)):
                p=[0,0,0]; p[a]=n[a]; p[i]=si*h[i]; p[j]=sj*h[j]; P.append(c+R@V(p))
            nn=(P[1]-P[0]).cross(P[2]-P[0]); 
            L=2*h[i]/4.; W=min(1,2*h[j]/.25); v0=m.r.uniform(0,1-W)
            uv=[(u0,r[1]+(r[3]-r[1])*v0),(u0+L,r[1]+(r[3]-r[1])*v0),(u0+L,r[1]+(r[3]-r[1])*(v0+W)),(u0,r[1]+(r[3]-r[1])*(v0+W))]
            if nn.dot(R@V([sg if q==a else 0 for q in range(3)]))<0: P=P[::-1]; uv=uv[::-1]
            m.quad(*P,uv,tone=tone)
def stone(m,o,ux,uz,n,w,h,d,i=None,bev=.028):
    """A dressed block: outer face at o (its lower left), facing n, bevelled."""
    r=ruv(STONE(m.r.integers(16) if i is None else i)); t=m.r.uniform(.84,1.12); o=V(o);ux=V(ux);uz=V(uz);n=V(n); j=lambda: m.r.uniform(-.008,.008)
    if m.L==2: m.quad(o,o+ux*w,o+ux*w+uz*h,o+uz*h,r,tone=t); return
    b=bev; A=[o,o+ux*w,o+ux*w+uz*h,o+uz*h]; B=[o+ux*b+uz*b,o+ux*(w-b)+uz*b,o+ux*(w-b)+uz*(h-b),o+ux*b+uz*(h-b)]
    B=[p+n*(b*.8+j())+ux*j()+uz*j() for p in B]; A=[p-n*.012 for p in A]
    s=lambda a,b_,k:(r[0][0]+(r[1][0]-r[0][0])*(k/w if a else 0),0)
    iu=lambda x,z:(r[0][0]+(r[1][0]-r[0][0])*x/w,r[0][1]+(r[3][1]-r[0][1])*z/h)
    ua=[iu(0,0),iu(w,0),iu(w,h),iu(0,h)]; ub=[iu(b,b),iu(w-b,b),iu(w-b,h-b),iu(b,h-b)]
    m.add(A+B,[(4,5,6,7)]+[(k,(k+1)%4,4+(k+1)%4,4+k) for k in range(4)],[ub]+[[ua[k],ua[(k+1)%4],ub[(k+1)%4],ub[k]] for k in range(4)],tone=t)
def lathe(m,c,prof,r,n=16,smooth=True,tone=None,sq=False,wrap=1,ends=True):
    """Turned (or, with sq, square with cut corners) shape; prof: (radius, z)."""
    c=V(c); vs=[];fs=[];uv=[]
    if sq:
        k=.24; pts=[(1,-1+k),(1,1-k),(1-k,1),(-1+k,1),(-1,1-k),(-1,-1+k),(-1+k,-1),(1-k,-1)]; n=8
        if m.L==2: pts=[(1,-1),(1,1),(-1,1),(-1,-1)]; n=4
    else: pts=[(cos(2*pi*i/n),sin(2*pi*i/n)) for i in range(n)]
    z0,z1=min(p[1] for p in prof),max(p[1] for p in prof)
    for ra,z in prof: vs+=[c+V((x*ra,y*ra,z)) for x,y in pts]
    for j in range(len(prof)-1):
        for i in range(n):
            a,b=j*n+i,j*n+(i+1)%n; fs.append((a,b,b+n,a+n)); va,vb=[(prof[q][1]-z0)/(z1-z0) for q in(j,j+1)]
            if r=='wood':
                w=WOOD(0); q=(i%4)/4*.8+.05; f=lambda t:w[1]+(w[3]-w[1])*t; uv.append([(prof[j][1]/4,f(q)),(prof[j][1]/4,f(q+.2)),(prof[j+1][1]/4,f(q+.2)),(prof[j+1][1]/4,f(q))])
            else:
                f=lambda i:r[0]+(r[2]-r[0])*(i*wrap/n); g=lambda t:r[1]+(r[3]-r[1])*t; uv.append([(f(i),g(va)),(f(i+1),g(va)),(f(i+1),g(vb)),(f(i),g(vb))])
    m.add(vs,fs,uv,smooth=smooth,tone=tone)
    if ends:
        for j,rev in((0,True),(len(prof)-1,False)):
            q=[c+V((x*prof[j][0],y*prof[j][0],prof[j][1])) for x,y in pts]; rr=WOOD(0) if r=='wood' else r
            u=[(rr[0]+.02+.02*x,(rr[1]+rr[3])/2+.012*y) for x,y in pts]
            if rev: q=q[::-1];u=u[::-1]
            m.add(q,[tuple(range(n))],[u],tone=tone)

def tiles(m,origin,across,down,up,width,length,lim,cw=.235,ex=.36):
    """Rows of wavy clay tiles laid on a slope, trimmed at lim(s along slope)->(lo,hi) across."""
    L=m.L; O=V(origin);A=V(across);D=V(down);U=V(up); rows=max(1,round(length/ex)); ex=length/rows; 
    if L==2:
        for k in range(rows):
            s0,s1=k*ex,(k+1)*ex+.03; a0,b0=lim(s0);a1,b1=lim(min(s1,length)); y0=TILE(0)[1];y1=TILE(0)[3]; f=lambda a:a/(cw*16)+k*.19
            P=[O+A*a1+D*s1+U*.075,O+A*b1+D*s1+U*.075,O+A*b0+D*s0+U*.02,O+A*a0+D*s0+U*.02]
            m.quad(*P,[(f(a1),y0),(f(b1),y0),(f(b0),y1),(f(a0),y1)],tone=1.); m.quad(P[0]-U*.06,P[1]-U*.06,P[1],P[0],[(f(a1),y0),(f(b1),y0),(f(b1),y0+.01),(f(a1),y0+.01)],tone=.6)
        return
    prof=[(0.,.0),(.1,.012),(.22,.062),(.38,.092),(.54,.062),(.66,.012),(.83,-.006),(1.,.0)] if L==0 else [(0,.0),(.38,.09),(.76,.0)]
    n=int(ceil(width/cw))
    for k in range(rows):
        s0,s1=k*ex-(.0 if k==0 else .03),(k+1)*ex+.035; mid=(k+.5)*ex; lo,hi=lim(mid); l1,h1=lim(min(s1,length)); l0,h0=lim(max(s0,0))
        rowj=m.r.uniform(-.012,.012)
        for q in range(-n//2-1,n//2+2):
            a=q*cw
            if a+cw*.5<min(lo,l1) or a+cw*.3>max(hi,h1): continue
            r=TILE(m.r.integers(16)); t=m.r.uniform(.82,1.14); lift=m.r.uniform(0,.016) if L==0 else 0; sl=m.r.uniform(-.018,.018)+rowj if L==0 else 0; tw=m.r.uniform(-.006,.006) if L==0 else 0
            top=[];bot=[];ua=[]
            for x,h in prof:
                x0=min(max(a+x*cw,l0-.02),h0+.02); x1=min(max(a+x*cw+tw,l1-.02),h1+.02)
                top.append(O+A*x0+D*s0+U*(h*.82)); bot.append(O+A*x1+D*(s1+sl)+U*(h+.034+lift)); ua.append(r[0]+(r[2]-r[0])*x)
            N=len(prof); vs=bot+top; fs=[(i,i+1,N+i+1,N+i) for i in range(N-1)]; uv=[[(ua[i],r[1]),(ua[i+1],r[1]),(ua[i+1],r[3]),(ua[i],r[3])] for i in range(N-1)]
            m.add(vs,fs,uv,smooth=True,tone=t)
            if L==1: continue
            lip=[p-U*.03-D*.004 for p in bot]; m.add(lip+bot,[(i,i+1,N+i+1,N+i) for i in range(N-1)],[[(ua[i],r[1]),(ua[i+1],r[1]),(ua[i+1],r[1]+.008),(ua[i],r[1]+.008)] for i in range(N-1)],tone=t*(.8 if L==0 else .75))
def caps(m,a,b,rad=.125,step=.36,up=V((0,0,1)),start=0,flip=False):
    """Half-round ridge tiles overlapping along a line, laid from b up to a."""
    a,b=V(a),V(b); d=(b-a); ln=d.length; d.normalize(); s=d.cross(up).normalized(); u=s.cross(d).normalized(); n=max(1,round(ln/step)); st=ln/n; seg=[8,5,3][m.L]
    if m.L==2: n=1; st=ln
    for k in range(n):
        p0=a+d*(k*st-.02); p1=a+d*((k+1)*st+.045); r=TILE(m.r.integers(16)); t=m.r.uniform(.84,1.1); r0,r1=rad*.86,rad*m.r.uniform(1.04,1.12); vs=[];uv=[];j=m.r.uniform(-.008,.008) if m.L==0 else 0
        for p,q in((p1,r1),(p0,r0)):
            for i in range(seg+1): w=pi*(-.12+1.24*i/seg); vs.append(p+s*(cos(w)*q+j)+u*(sin(w)*q))
        N=seg+1; f=lambda i:r[0]+(r[2]-r[0])*i/seg
        nrm=(vs[1]-vs[0]).cross(vs[N]-vs[0]); fl=nrm.dot(vs[0]-p1)<0
        F=[(i,i+1,N+i+1,N+i) for i in range(seg)]; W=[[(f(i),r[1]),(f(i+1),r[1]),(f(i+1),r[3]),(f(i),r[3])] for i in range(seg)]
        if fl: F=[x[::-1] for x in F]; W=[x[::-1] for x in W]
        m.add(vs,F,W,smooth=True,tone=t)
        ring=vs[:N]; e=[p1+(p-p1)*.80 for p in ring]; F=[(i,i+1,N+i+1,N+i) for i in range(seg)]; W=[[(f(i),r[1]),(f(i+1),r[1]),(f(i+1),r[1]+.01),(f(i),r[1]+.01)]]*seg
        nn=(e[1]-e[0]).cross(ring[1]-e[0])
        if nn.dot(d)<0: F=[x[::-1] for x in F]
        m.add(e+ring,F,W,tone=t*.92)
        if k==n-1: m.add(e if (e[1]-e[0]).cross(e[2]-e[0]).dot(d)>0 else e[::-1],[tuple(range(N))],[[((DARK[0]+DARK[2])/2,(DARK[1]+DARK[3])/2)]*N],tone=.5)
def wall(m,o,ux,n,xs,ztop,holes,thick=.24):
    """A plastered wall with openings; xs along, holes=(x0,x1,z0,z1) above the floor; ztop(x)."""
    o=V(o);ux=V(ux);n=V(n); g=set(xs)
    for a,b,c,d in holes: g|={a,b}
    step=[.42,.9,9][m.L]; xs=sorted(g); X=[]
    for a,b in zip(xs,xs[1:]): k=max(1,int(ceil((b-a)/step))); X+=[a+(b-a)*i/k for i in range(k)]
    X.append(xs[-1]); Z={0.,.8}|{z for h in holes for z in h[2:]}|({.4,1.4,2.3} if m.L==0 else set()); Z=sorted(Z)+['t']; u0=m.r.random()
    def uv(x,z):
        if z<=.8+1e-6: return None
    for a,b in zip(X,X[1:]):
        for z0,z1 in zip(Z,Z[1:]):
            ta,tb=(ztop(a),ztop(b)) if z1=='t' else (z1,z1)
            if any(a>=h[0]-1e-6 and b<=h[1]+1e-6 and z0>=h[2]-1e-6 and (z1!='t' and z1<=h[3]+1e-6) for h in holes): continue
            low=z1!='t' and z1<=.8+1e-6
            def U(x,z): return (u0+x/2.6,1-(4+(.8-z)/.8*504)/T) if low else (u0+x/5.2,1-(516+(3.8-z)/3.*504)/T)
            for off,flip in((0,False),(-thick,True)):
                P=[o+ux*x+V((0,0,z))+n*off for x,z in((a,z0),(b,z0),(b,tb),(a,ta))]; W=[U(a,z0),U(b,z0),U(b,tb),U(a,ta)]
                if flip and m.L==2: continue
                m.quad(*(P[::-1] if flip else P),W[::-1] if flip else W,tone=1. if not flip else .8)
    for a,b,c,d in holes:
        q=lambda x,z,k: o+ux*x+V((0,0,z))-n*(thick*k); U=[(.1,1-700/T),(.13,1-700/T),(.13,1-900/T),(.1,1-900/T)]
        for P in([q(a,c,0),q(a,c,1),q(a,d,1),q(a,d,0)],[q(b,c,1),q(b,c,0),q(b,d,0),q(b,d,1)],[q(a,d,0),q(a,d,1),q(b,d,1),q(b,d,0)],[q(a,c,1),q(a,c,0),q(b,c,0),q(b,c,1)]): m.quad(*P[::-1],U,tone=.85)
def window(m,o,ux,n,x,z,w,h):
    ux=V(ux);n=V(n);o=V(o)+ux*x+V((0,0,z)); R=Matrix((ux,-n,V((0,0,1)))).transposed(); P=lambda a,b,c:o+ux*a+n*b+V((0,0,c)); B=lambda a,b,c,s,k=0,**kw:woodbox(m,P(a,b,c),s,k,R,**kw)
    f=.085; B(-w/2-f/2+.02,.02,h/2,(f,.15,h+.04));B(w/2+f/2-.02,.02,h/2,(f,.15,h+.04)); B(0,.035,h+.05,(w+.34,.19,.1)); B(0,.045,-.05,(w+.36,.24,.085))
    p=[o+ux*a-n*.2+V((0,0,c)) for a,c in((-w/2,0),(w/2,0),(w/2,h),(-w/2,h))]; m.quad(*p,ruv(DARK),tone=.55)
    if m.L<2:
        for sg in(-1,1):   # half-open louvred shutters inside the frame
            B(sg*(w/2-.085),-.05,h/2,(.17,.035,h-.02),1)
            if m.L==0:
                for i in range(6): B(sg*(w/2-.085),-.026,h*(i+.7)/6.4,(.13,.02,.075),0)
        for i in range(3 if m.L==0 else 2): B((i-(1 if m.L==0 else .5))*.135,-.07,h/2,(.028,.028,h),2)
        B(0,-.07,h*.5,(w-.3,.03,.035),2)
def leafblade(m,base,d,ln,w,k,droop=.3,seg=3,tone=1.):
    base=V(base);d=V(d).normalized(); s=d.cross(V((0,0,1))); s=(s if s.length>.05 else V((1,0,0))).normalized(); vs=[];r=LEAF[k]; 
    if m.L: seg=2
    for i in range(seg+1):
        t=i/seg; p=base+d*ln*t-V((0,0,droop*ln*t*t)); q=w*(sin(pi*min(1,.12+t*.88))**.7) if i<seg else 0.01
        vs+=[p-s*q/2+V((0,0,q*.18)),p,p+s*q/2+V((0,0,q*.18))]
    F=[];W=[]
    u=lambda t:r[0]+(r[2]-r[0])*t; v=lambda t:r[1]+(r[3]-r[1])*t
    for i in range(seg):
        for j in(0,1): a=3*i+j; F.append((a,a+3,a+4,a+1)); W.append([(u(i/seg),v(j/2)),(u((i+1)/seg),v(j/2)),(u((i+1)/seg),v(j/2+.5)),(u(i/seg),v(j/2+.5))])
    m.add(vs,F,W,smooth=True,tone=tone); m.add(vs,[f[::-1] for f in F],[w_[::-1] for w_ in W],smooth=True,tone=tone*.72)
def plant(m,c,n,ln,w,k,up=.9):
    n=[n,n*2//3,n//3][m.L]
    for i in range(n):
        a=i*2.4+m.r.uniform(-.2,.2); e=up*(1-.75*i/n)+m.r.uniform(-.1,.15); leafblade(m,V(c)+V((cos(a)*.02,sin(a)*.02,0)),(cos(a)*(1-.5*e),sin(a)*(1-.5*e),e+.15),ln*m.r.uniform(.75,1.15),w*m.r.uniform(.8,1.15),(i%3==0)*1 if k is None else k,m.r.uniform(.25,.6),tone=m.r.uniform(.75,1.15))
def log(m,a,ax,ln,r):
    a=V(a);ax=V(ax);s=ax.cross(V((0,0,1))).normalized();u=s.cross(ax); n=[9,5,4][m.L]; ph=m.r.random()*6; t=m.r.uniform(.75,1.15); br=BARK; rr=[r*m.r.uniform(.9,1.06) for _ in range(n)]
    ring=[s*cos(ph+2*pi*i/n)*rr[i]+u*sin(ph+2*pi*i/n)*rr[i] for i in range(n)]; vs=[a+p for p in ring]+[a-ax*ln+p for p in ring]; F=[];W=[]
    for i in range(n): j=(i+1)%n; F.append((i,j,n+j,n+i)); x=lambda q:br[1]+(br[3]-br[1])*q/n; W.append([(br[0],x(i)),(br[0],x(i+1)),(br[2],x(i+1)),(br[2],x(i))])
    if (vs[1]-vs[0]).cross(vs[n]-vs[0]).dot(vs[0]-a)<0: F=[f[::-1] for f in F];W=[w[::-1] for w in W]
    m.add(vs,F,W,smooth=True,tone=t); L=LOG(m.r.integers(3)); cx,cy=(L[0]+L[2])/2,(L[1]+L[3])/2; q=[(cx+(L[2]-L[0])*.46*cos(2*pi*i/n+ph),cy+(L[3]-L[1])*.46*sin(2*pi*i/n+ph)) for i in range(n)]; e=vs[:n]
    if (e[1]-e[0]).cross(e[2]-e[0]).dot(ax)<0: e=e[::-1];q=q[::-1]
    m.add(e,[tuple(range(n))],[q],tone=t)

def build(L):
    m=M(L); r=m.r; Z=V((0,0,1))
    # plinth: three courses of dressed stone, corner to corner
    sides=[((-PX,-PY,0),(1,0,0),(0,-1,0),2*PX),((PX,-PY,0),(0,1,0),(1,0,0),2*PY),((PX,PY,0),(-1,0,0),(0,1,0),2*PX),((-PX,PY,0),(0,-1,0),(-1,0,0),2*PY)]
    for o,ux,n,w in sides:
        z=-.1
        for ch in(.34,.28,.28):
            x=0
            while x<w-1e-6:
                b=r.uniform(.42,.78) if L<2 else 2.2; b=w-x if w-x-b<.35 else b
                stone(m,V(o)+V(ux)*x+Z*z,ux,Z,n,b,ch,0); x+=b
            z+=ch
    # floor slabs, front verandah and rim
    def slab(x0,x1,y0,y1,z,sx,sy):
        nx,ny=(max(1,round((x1-x0)/sx)),max(1,round((y1-y0)/sy))) if L<2 else (max(1,round((x1-x0)/2.5)),1)
        for i in range(nx):
            for j in range(ny): 
                a,b=(x1-x0)/nx,(y1-y0)/ny; stone(m,(x0+i*a,y0+j*b,z-.02),(1,0,0),(0,1,0),(0,0,1),a,b,0,bev=.014)
    slab(-PX,PX,-PY,WF,FL,.86,.66); slab(-PX,-WX,WF,PY,FL,.6,.9); slab(WX,PX,WF,PY,FL,.6,.9); slab(-WX,WX,WB,PY,FL,1.2,.25)
    m.quad((-WX,WF,FL),(WX,WF,FL),(WX,WB,FL),(-WX,WB,FL),ruv(EARTH),tone=.6)
    # steps
    for i in range(3):
        h=.2*(3-i); y1=-PY-.02; y0=y1-.33*(i+1); w=1.15+.03*i
        for q,(a,b) in enumerate(((-w,-w*.28),(-w*.28,w*.36),(w*.36,w)) if i%2 else ((-w,-w*.4),(-w*.4,w*.22),(w*.22,w))):
            stone(m,(a,y0,h-.2),(1,0,0),Z,(0,-1,0),b-a,.2,0); stone(m,(a,y0,h),(1,0,0),(0,1,0),Z,b-a,.33,0,bev=.02)
        stone(m,(w,y0,h-.2),(0,1,0),Z,(1,0,0),.33*(i+1),.2,0); stone(m,(-w,y1,h-.2),(0,-1,0),Z,(-1,0,0),.33*(i+1),.2,0)
    # walls
    top=lambda f: (lambda x:f(x)-FL-.13)
    DW,DH=1.3,2.12; WW,WH,WZ=.7,.92,1.14; wx=2.3
    wall(m,(-WX,WF,FL),(1,0,0),(0,-1,0),[0,WX-RX,WX,WX+RX,2*WX],top(lambda x:roofz(x-WX,WF)),[(WX-DW/2,WX+DW/2,0,DH),(WX-wx-WW/2,WX-wx+WW/2,WZ,WZ+WH),(WX+wx-WW/2,WX+wx+WW/2,WZ,WZ+WH)])
    wall(m,(WX,WB,FL),(-1,0,0),(0,1,0),[0,2*WX],top(lambda x:min(roofz(WX-x,WB),9)),[(WX-wx-WW/2,WX-wx+WW/2,WZ,WZ+WH),(WX+wx-WW/2,WX+wx+WW/2,WZ,WZ+WH)])
    ys=lambda s:top(lambda t:min(zside(WX),zfront(s(t))))
    D=WB-WF
    wall(m,(WX,WF,FL),(0,1,0),(1,0,0),[0,D],ys(lambda t:WF+t),[])
    wall(m,(-WX,WB,FL),(0,-1,0),(-1,0,0),[0,D],ys(lambda t:WB-t),[(D*.5-WW/2,D*.5+WW/2,WZ,WZ+WH)])
    for s in(-1,1): window(m,(0,WF,FL),(1,0,0),(0,-1,0),s*wx,WZ,WW,WH); window(m,(0,WB,FL),(-1,0,0),(0,1,0),s*wx,WZ,WW,WH)
    window(m,(-WX,WB,FL),(0,-1,0),(-1,0,0),D*.5,WZ,WW,WH)
    # door: frame, one leaf shut, one leaf ajar
    B=lambda c,s,k=0,**kw: woodbox(m,c,s,k,**kw)
    for s in(-1,1): B((s*(DW/2+.03),WF-.03,FL+DH/2),(.13,.2,DH))
    B((0,WF-.04,FL+DH+.05),(DW+.36,.24,.15)); B((0,WF-.06,FL+.03),(DW+.14,.34,.07))
    def leaf(hinge,ang,sg):
        R=Matrix.Rotation(ang,3,'Z'); w=DW/2-.045; P=lambda x,y,z: V(hinge)+R@V((sg*x,y,z)); b=lambda x,y,z,s,k:woodbox(m,P(x,y,z),s,k,R)
        b(w/2,0,DH/2,(w,.045,DH-.05),2)
        if L<2:
            for y in(-.03,): 
                for x in(.05,w-.05): b(x,y,DH/2,(.1,.035,DH-.06),0)
                for z in(.1,DH*.36,DH*.64,DH-.1): b(w/2,y,z,(w-.18,.034,.12),0)
                if L==0:
                    for z0,z1 in((.16,DH*.36-.06),(DH*.36+.06,DH*.64-.06),(DH*.64+.06,DH-.16)): b(w/2,y+.004,(z0+z1)/2,(w-.27,.03,z1-z0-.07),1)
            lathe(m,P(w-.05,-.05,DH*.47),[(.028,0),(.034,.05),(.02,.09)],METAL,8 if L==0 else 5,tone=2.)
    leaf((-DW/2+.035,WF+.06,FL+.03),.0,1); leaf((DW/2-.035,WF+.06,FL+.03),-1.05,-1)
    m.quad((-1.6,WF+1.7,FL),(1.6,WF+1.7,FL),(1.6,WF+1.7,FL+2.6),(-1.6,WF+1.7,FL+2.6),ruv(EARTH),tone=.42)
    # carved posts on stone feet, brackets, beams
    PYy=-PY+.26; px=[-3.95,-1.26,1.26,3.95]; H=2.2
    for x in px:
        lathe(m,(x,PYy,FL),[(.215,0),(.225,.05),(.2,.33),(.17,.36)],STONE(1),sq=True,smooth=False,tone=1.05)
        pf=[(.135,.36),(.165,.40),(.165,.47),(.125,.51),(.165,.58),(.172,.68),(.128,.75),(.142,.79),(.142,.84),(.122,.87),(.105,H-.42),(.128,H-.40),(.128,H-.35),(.112,H-.32),(.125,H-.2),(.16,H-.16),(.16,H-.04),(.14,H)]
        lathe(m,(x,PYy,FL),[pf[0],pf[2],pf[3],pf[5],pf[6],pf[9],pf[10],pf[11],pf[-1]] if L==1 else [pf[0],pf[5],pf[9],pf[10],pf[-1]] if L==2 else pf,'wood',sq=True,smooth=False)
        B((x,PYy,FL+H+.05),(.62,.2,.12)); 
        if L<2:
            B((x,PYy,FL+H-.04),(.44,.17,.09)); B((x,PYy,FL+H+.05),(.2,.46,.12))
    bz=FL+H+.21
    B((0,PYy,bz),(8.35,.2,.2)); 
    for s in(-1,1): B((s*3.95,(PYy+PY)/2-.05,bz-.0),(.18,PY-PYy-.1,.18)) ; 
    if L<2:
        for x in px[1:3]: B((x,(PYy+WF)/2,bz),(.15,WF-PYy,.17))
    # roof: laths and rafters below, then the tiles
    U1=V((0,-SF,1)).normalized()
    lf=(EY**2+(RZ-EZ)**2)**.5; ls=((EX-RX)**2+(GZ-EZ)**2)**.5; sg_=(RZ-GZ)/(RZ-EZ)*lf; VX=RX+.13
    def limf(s): return (-RX-.06,RX+.06) if s<sg_ else (-(RX+(EX-RX)*(s-sg_)/(lf-sg_)),RX+(EX-RX)*(s-sg_)/(lf-sg_))
    def lims(s): t=s/ls; w=GY+(EY-GY)*t; return (-w,w)
    for sg in(-1,1):
        dn=V((0,sg*EY,EZ-RZ)).normalized(); up=V((0,sg*SF,1)).normalized(); ac=V((-sg,0,0)); tiles(m,(0,0,RZ),ac,dn,up,2*EX,lf,limf)
        dn=V((sg*(EX-RX),0,EZ-GZ)).normalized(); up=V((sg*SS,0,1)).normalized(); tiles(m,(sg*(RX-.32),0,GZ+.32*SS),V((0,sg,0)),dn,up,2*EY,ls+.32*(1+SS*SS)**.5,lambda s:lims(max(0,s-.32*(1+SS*SS)**.5)))
        # wooden underside
        w=WOOD(2); k=lambda x,y:(x/4,w[1]+(w[3]-w[1])*(abs(y)*1.0%1)); q=.035
        rf=lambda x,y,z:(x,y,z-q); a=[rf(-VX,0,RZ),rf(VX,0,RZ),rf(VX,sg*GY,GZ),rf(-VX,sg*GY,GZ)]; b=[rf(-RX,sg*GY,GZ),rf(RX,sg*GY,GZ),rf(EX,sg*EY,EZ),rf(-EX,sg*EY,EZ)]; c=[rf(sg*(RX-.3),-GY,GZ+.3*SS),rf(sg*(RX-.3),GY,GZ+.3*SS),rf(sg*EX,EY,EZ),rf(sg*EX,-EY,EZ)]
        for P,ud in((a,1),(b,1),(c,0)):
            P=[V(p) for p in P]
            if (P[1]-P[0]).cross(P[2]-P[0]).z>0: P=P[::-1]
            m.quad(*P,[(p[0]/4,w[1]+(w[3]-w[1])*min(1,abs(p[1])/4.1)) if ud else (p[1]/4,w[1]+(w[3]-w[1])*min(1,(abs(p[0])-2.5)/2.6)) for p in P],tone=.7)
        if L<2:   # rafter tails and the eaves board
            n=27 if L==0 else 13
            for i in range(n):
                x=-4.6+9.2*i/(n-1); R=Matrix.Rotation(-sg*atan2(RZ-EZ,EY),3,'X'); y=sg*(EY-.42); B((x,y,zfront(y)-.1),(.075,.95,.1),0,rot=R)
            n=22 if L==0 else 11
            for i in range(n):
                y=-3.7+7.4*i/(n-1); R=Matrix.Rotation(sg*atan2(GZ-EZ,EX-RX),3,'Y'); x=sg*(EX-.4); B((x,y,zside(x)-.1),(.9,.075,.1),0,rot=R)
        B((0,sg*(EY-.05),EZ-.03),(2*EX-.12,.035,.09),2); B((sg*(EX-.05),0,EZ-.03),(.035,2*EY-.12,.09),2)
        # little gable: boards, frame, king post
        gx=sg*(RX-.28); n=9 if L==0 else 5
        for i in range(n if L<2 else 0):
            y=-GY+.12+(2*GY-.24)*(i+.5)/n; h=zfront(y)-GZ-.02
            if h>.05: B((gx,y,GZ+h/2+.1),(.03,(2*GY-.24)/n-.012,h),2 if i%2 else 0,axis=2)
        P=[(gx-sg*.02,-GY,GZ),(gx-sg*.02,GY,GZ),(gx-sg*.02,0,RZ-.04)]; P=P if sg>0 else P[::-1]; m.add(P,[(0,1,2)],[[(DARK[0],DARK[1]),(DARK[2],DARK[1]),(DARK[2],DARK[3])]],tone=.7)
        for s2 in(-1,1):
            R=Matrix.Rotation(-s2*atan2(RZ-GZ,GY),3,'X'); B((sg*(RX+.06),s2*GY/2,(RZ+GZ)/2-.075),(.07,hypot(GY,RZ-GZ)-.02,.17),0,rot=R)
        if L<2: B((sg*(RX-.2),0,(RZ+GZ)/2),(.09,.12,RZ-GZ-.1),0); B((sg*(RX-.2),0,GZ+.42),(.08,GY*1.25,.1),0)
        # ridge tiles down the verge and the hips
        for s2 in(-1,1): caps(m,(sg*RX,s2*.05,RZ+.03),(sg*RX,s2*(GY+.1),GZ-.02),.13); caps(m,(sg*(RX-.04),s2*(GY-.04),GZ+.085),(sg*(EX+.02),s2*(EY+.02),EZ+.075),.145)
    caps(m,(0,0,RZ+.025),(-RX-.12,0,RZ+.025),.145); caps(m,(0,0,RZ+.025),(RX+.12,0,RZ+.025),.145)
    for sg in(-1,1):   # end finial: an upturned leaf-shaped tile
        t=TILE(3); pr=[(-.17,-.13),(.17,-.13),(.185,.05),(.12,.2),(.0,.31),(-.12,.2),(-.185,.05)]; x=sg*(RX+.14); f=lambda q,d:V((x+sg*d,q[0],RZ+.1+q[1])); n=len(pr)
        uv=[(t[0]+(t[2]-t[0])*(q[0]/.37+.5),t[1]+(t[3]-t[1])*(q[1]+.13)/.44) for q in pr]; a=[f(q,.07) for q in pr]; b=[f(q,-.05) for q in pr]
        if sg<0: m.add(a[::-1],[tuple(range(n))],[uv[::-1]]); m.add(b,[tuple(range(n))],[uv])
        else: m.add(a,[tuple(range(n))],[uv]); m.add(b[::-1],[tuple(range(n))],[uv[::-1]])
        for i in range(n): j=(i+1)%n; Q=[a[i],b[i],b[j],a[j]] if sg>0 else [a[j],b[j],b[i],a[i]]; m.quad(*Q,[uv[i],uv[i],uv[j],uv[j]],tone=.85)
        if L==0:
            for q in(-.03,.1): lathe(m,(x+sg*.07,0,RZ+.1+q),[(.05,-.03),(.055,0),(.03,.03)],TILE(5),10,tone=1.1)
    # firewood under its own little roof, right side
    sx0,sx1,sy0,sy1=PX+.03,PX+1.28,.75,2.75; zt=lambda x:2.72-(x-WX)*.36
    for y in(sy0,sy1):
        B((sx1,y,zt(sx1)/2-.03),(.11,.11,zt(sx1)-.1),1,axis=2); B((sx0+.06,y,zt(sx0)/2-.03),(.11,.11,zt(sx0)-.1),1,axis=2)
        R=Matrix.Rotation(atan2(.36,1),3,'Y'); B(((WX+sx1)/2+.05,y,zt((WX+sx1)/2+.05)-.07),(sx1-WX+.2,.08,.1),1,rot=R); B(((sx0+sx1)/2,y,.12),(sx1-sx0,.09,.1),1)
    B((sx1,(sy0+sy1)/2,zt(sx1)-.12),(.1,sy1-sy0+.3,.1),1); B((sx1,(sy0+sy1)/2,.12),(.09,sy1-sy0,.1),1)
    ln=hypot(1,.36); wd=sy1-sy0+.5; sl=(sx1+.3-WX)*ln; cy=(sy0+sy1)/2; dn=V((1,0,-.36)).normalized(); up=V((.36,0,1)).normalized()
    tiles(m,(WX+.02,cy,zt(WX)+.02),(0,1,0),dn,up,wd,sl,lambda s:(-wd/2,wd/2)); P=[V((WX,cy-wd/2,zt(WX)-.01)),V((WX,cy+wd/2,zt(WX)-.01)),V((sx1+.28,cy+wd/2,zt(sx1+.28)-.01)),V((sx1+.28,cy-wd/2,zt(sx1+.28)-.01))]; m.quad(*P,[(0,WOOD(2)[1]),(.6,WOOD(2)[1]),(.6,WOOD(2)[3]),(0,WOOD(2)[3])],tone=.7)
    for y in(cy-wd/2+.02,cy+wd/2-.02): caps(m,(WX+.03,y,zt(WX)+.05),(sx1+.3,y,zt(sx1+.3)+.05),.085)
    P=[(sx1-.12,sy0+.1,.1),(sx1-.12,sy1-.05,.1),(sx1-.12,sy1-.05,1.8),(sx1-.12,sy0+.1,1.8)]; m.quad(*P,ruv(DARK),tone=.6); m.quad((sx0,sy0+.1,.1),(sx1-.1,sy0+.1,.1),(sx1-.1,sy0+.1,1.75),(sx0,sy0+.1,1.9),ruv(DARK),tone=.6); m.quad((sx1-.1,sy1-.05,.1),(sx0,sy1-.05,.1),(sx0,sy1-.05,1.9),(sx1-.1,sy1-.05,1.75),ruv(BARK),tone=.8)
    def stack(o,ux,ax,w,h):
        d=[.158,.21,.34][L]; z=d*.5; row=0
        while z<h:
            x=d*.55+(row%2)*d*.5
            while x<w-d*.35: k=d*.5*r.uniform(.86,1.1); log(m,V(o)+V(ux)*(x+r.uniform(-.01,.01))+Z*(z+r.uniform(-.012,.012))+V(ax)*r.uniform(-.05,.04),ax,.22,k); x+=d
            z+=d*.87; row+=1
    stack((sx1-.02,sy0+.13,.17),(0,1,0),(1,0,0),sy1-sy0-.24,1.62); stack((sx0+.12,sy0+.0,.17),(1,0,0),(0,-1,0),sx1-sx0-.2,1.66)
    # things by the house
    pot=lambda c,s,t=1.:lathe(m,c,[(a*s,b*s) for a,b in ([(.17,0),(.27,.09),(.37,.27),(.385,.42),(.34,.56),(.25,.65),(.2,.69),(.2,.74),(.27,.79),(.265,.82),(.2,.8),(.17,.7),(.05,.68)] if L<2 else [(.17,0),(.38,.35),(.3,.62),(.2,.7),(.27,.8),(.1,.78)])],POT,[22,12,8][L],tone=t)
    pot((-3.05,-PY-.55,0),1.12); pot((-2.38,-PY-.62,0),.78,.95)
    lathe(m,(2.05,-PY-.5,0),[(.2,0),(.29,.45),(.33,.46),(.34,.56),(.29,.57),(.27,.5)],PLANT,sq=True,smooth=False) if 0 else None
    c=V((2.35,-PY-.52,0)); lo,hi=.21,.3
    for k in range(4):
        R=Matrix.Rotation(k*pi/2,3,'Z'); f=lambda x,y,z:c+R@V((x,y,z)); m.quad(f(-lo,-lo,0),f(lo,-lo,0),f(hi,-hi,.5),f(-hi,-hi,.5),ruv(PLANT)); e=hi+.035; q=[(PLANT[0]+.002,PLANT[1]+.001),(PLANT[2]-.002,PLANT[1]+.001),(PLANT[2]-.002,PLANT[1]+.006),(PLANT[0]+.002,PLANT[1]+.006)]
        m.quad(f(-e,-e,.48),f(e,-e,.48),f(e,-e,.6),f(-e,-e,.6),q,tone=1.1); m.quad(f(-e,-e,.6),f(e,-e,.6),f(hi-.03,-hi+.03,.6),f(-hi+.03,-hi+.03,.6),q,tone=1.1); m.quad(f(-e,-e,.48),f(-hi,-hi,.48),f(hi,-hi,.48),f(e,-e,.48),q,tone=.6)
    m.quad(c+V((-.27,-.27,.55)),c+V((.27,-.27,.55)),c+V((.27,.27,.55)),c+V((-.27,.27,.55)),ruv(EARTH),tone=.45)
    plant(m,c+Z*.55,34,.95,.2,None,1.35); plant(m,(-PX-.15,-PY-.3,0),24,.95,.17,None,1.1); plant(m,(PX+.05,-PY-.2,0),24,.85,.16,None,1.1); plant(m,(PX+.2,-PY+.55,0),18,.65,.14,None,1.05)
    # bench with a folded cloth, left of the door
    bx,by=-2.45,WF-.42
    B((bx,by,FL+.47),(1.5,.4,.07),1); B((bx,by-.17,FL+.4),(1.36,.04,.09),0); 
    for sx in(-1,1):
        for sy in(-1,1): B((bx+sx*.62,by+sy*.14,FL+.22),(.075,.075,.44),0)
        if L==0: B((bx+sx*.62,by,FL+.14),(.045,.24,.05),0)
    cw=.17; path=[(by+.19,.56),(by+.15,.525),(by-.0,.52),(by-.19,.518),(by-.216,.48),(by-.222,.33),(by-.216,.19)] if L<2 else [(by+.15,.525),(by-.21,.52),(by-.216,.19)]; vs=[]; n=6 if L==0 else 2
    for i,(y,z) in enumerate(path):
        for j in range(n+1): vs.append((bx+.12+cw*(2*j/n-1),y-(.012*sin(j*2.3) if i>3 else 0),FL+z+(.008*sin(j*2.1+i) if i<3 else -.012*sin(j*1.3))))
    F=[];W=[]; k=lambda j,i:(CLOTH[0]+(CLOTH[2]-CLOTH[0])*i/(len(path)-1),CLOTH[1]+(CLOTH[3]-CLOTH[1])*j/n)
    for i in range(len(path)-1):
        for j in range(n): a=i*(n+1)+j; F.append((a,a+n+1,a+n+2,a+1)); W.append([k(j,i),k(j,i+1),k(j+1,i+1),k(j+1,i)])
    m.add(vs,F,W,smooth=True)
    # mango-leaf toranam over the way in
    N=[21,13,9][L]; pts=[V((-1.2+2.4*i/(N-1),PYy-.12,FL+H+.03-.1*(1-(2*((i/(N-1)*2)%1)-1)**2))) for i in range(N)]
    for a,b in zip(pts,pts[1:]): mid=(a+b)/2; B(mid,((b-a).length+.01,.016,.016),1,axis=0,rot=Matrix.Rotation(-atan2(b.z-a.z,b.x-a.x),3,'Y'))
    for i,p in enumerate(pts): leafblade(m,p,(r.uniform(-.12,.12),-.12+r.uniform(-.06,.06),-1),r.uniform(.27,.37),.11,i%2,0.,tone=r.uniform(.85,1.2))
    if L==0:
        for p in pts[::2]: leafblade(m,p+V((.05,-.02,0)),(r.uniform(-.5,.5),-.2,-.9),.2,.075,1,0.,tone=1.1)
    # hanging lantern right of the door
    lx,ly,lz=1.62,WF-.26,FL+1.52; n=8 if L==0 else 6; me=lambda p,**k:lathe(m,(lx,ly,lz),p,METAL,n,smooth=False,tone=1.25,**k)
    me([(.1,0),(.115,.03),(.095,.06)]); me([(.12,.36),(.125,.38),(.05,.48),(.03,.5),(.035,.54),(.01,.57)]); me([(.012,-.1),(.035,-.06),(.02,-.03),(.07,0)]); me([(.006,.55),(.006,1.05)],ends=False)
    B((lx,WF-.13,lz+1.05),(.025,.3,.025),2,axis=1)
    if L<2:
        for i in range(6): a=pi/3*i; B((lx+cos(a)*.1,ly+sin(a)*.1,lz+.21),(.014,.014,.32),2,axis=2,tone=.8)
    return m
GLOW=lambda n: (1.62,WF-.26,FL+1.52)
def glow(n=8):
    m=M(0); lathe(m,GLOW(0),[(.07,.06),(.08,.2),(.065,.36)],CLOTH,n); return m
def tris(m): return sum(len(f)-2 for f in m.f)
COL=dict(  # simple solids: name -> convex points or (centre,size)
 plinth=((0,0,FL/2-.05),(2*PX,2*PY,FL+.1)), wall_l=((-WX+.12,(WF+WB)/2,FL+1.6),(.24,WB-WF,3.2)), wall_r=((WX-.12,(WF+WB)/2,FL+1.6),(.24,WB-WF,3.2)), wall_b=((0,WB-.12,FL+1.6),(2*WX,.24,3.2)),
 wall_f1=((-(WX+.65)/2,WF+.12,FL+1.6),(WX-.65,.24,3.2)), wall_f2=(((WX+.65)/2,WF+.12,FL+1.6),(WX-.65,.24,3.2)), lintel=((0,WF+.12,FL+2.7),(1.3,.24,1.1)), door_shut=((-.33,WF+.06,FL+1.05),(.62,.08,2.1)),
 door_open=((.62,WF+.36,FL+1.05),(.09,.6,2.1)), post1=((-3.95,-PY+.26,FL+1.2),(.4,.4,2.4)), post2=((-1.26,-PY+.26,FL+1.2),(.4,.4,2.4)), post3=((1.26,-PY+.26,FL+1.2),(.4,.4,2.4)), post4=((3.95,-PY+.26,FL+1.2),(.4,.4,2.4)),
 firewood=((PX+.68,1.75,1.05),(1.32,2.15,2.1)), bench=((-2.45,WF-.42,FL+.25),(1.5,.42,.5)), pot1=((-3.05,-PY-.55,.45),(.8,.8,.9)), pot2=((-2.38,-PY-.62,.32),(.55,.55,.64)), planter=((2.35,-PY-.52,.3),(.66,.66,.6)),
 steps=[(x,y,z) for x in(-1.2,1.2) for y,z in((-PY+.1,0),(-PY+.1,FL+.02),(-PY,FL+.02),(-PY-1.45,0))],
 roof_f=[(sx*a,-b,c) for sx in(-1,1) for a,b,c in((RX,0,RZ+.1),(EX,EY,EZ+.1),(EX,EY,EZ-.1),(RX,0,RZ-.15))], roof_b=[(sx*a,b,c) for sx in(-1,1) for a,b,c in((RX,0,RZ+.1),(EX,EY,EZ+.1),(EX,EY,EZ-.1),(RX,0,RZ-.15))])
