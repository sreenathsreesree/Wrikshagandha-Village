"""Original character sculpting for the village slice, with signed distance fields: no outside
meshes. Each piece added to a Fig is filed under the current tag; build_people.py makes one light
game mesh per tag and bakes this detail onto it."""
import numpy as np, math
from skimage.measure import marching_cubes
def lin(h): 
    c=np.array([int(h[i:i+2],16)/255 for i in (0,2,4)]); return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def smax(a,b,k): return -smin(-a,-b,k)
def cap(p,a,b,ra,rb):
    a=np.array(a,float);b=np.array(b,float); d=b-a; t=np.clip(((p-a)@d)/(d@d),0,1); return np.linalg.norm(p-a-t[...,None]*d,axis=-1)-(ra+(rb-ra)*t)
def ell(p,c,r):
    r=np.array(r,float); q=(p-np.array(c,float)); k0=np.linalg.norm(q/r,axis=-1); k1=np.linalg.norm(q/(r*r),axis=-1)+1e-9; return k0*(k0-1)/k1
def chain(p,pts,rs,k=.02):
    d=None
    for i in range(len(pts)-1): e=cap(p,pts[i],pts[i+1],rs[i],rs[i+1]); d=e if d is None else smin(d,e,k)
    return d
def grid(lo,hi,h):
    ax=[np.arange(l,u+h,h) for l,u in zip(lo,hi)]; return ax,np.stack(np.meshgrid(*ax,indexing="ij"),-1)
def mesh(f,lo,hi,h):
    ax,g=grid(lo,hi,h); v,t,_,_=marching_cubes(f(g),0,spacing=(h,)*3); return v+np.array(lo),t[:,::-1]
def grad(f,p,e=.002): return np.stack([f(p+np.eye(3)[i]*e)-f(p-np.eye(3)[i]*e) for i in range(3)],-1)/(2*e)
def project(f,p,off,n=6):
    p=p.copy()
    for _ in range(n): g=grad(f,p); g/=np.linalg.norm(g,axis=-1,keepdims=True)+1e-9; p-= (f(p)-off)[...,None]*g
    return p
class Fig:
    """parts: list of (verts, faces, colours, material)"""
    def __init__(s): s.parts=[]; s.tag='head'
    def add(s,v,f,c,m): v=np.asarray(v,float); c=np.asarray(c,float); s.parts.append((v,[tuple(int(i) for i in q) for q in f],np.tile(c,(len(v),1)) if c.ndim==1 else c,m,s.tag))
    def sdf(s,f,lo,hi,h,col,m): v,t=mesh(f,lo,hi,h); s.add(v,t,col(v) if callable(col) else col,m); return v
    def tube(s,pts,r,c,m,seg=8):
        P=np.array(pts,float); n=len(P); V=[]
        for k in range(n):
            d=P[min(k+1,n-1)]-P[max(k-1,0)]; d/=np.linalg.norm(d)+1e-9; u=np.cross(d,[.31,.2,.93]); u/=np.linalg.norm(u); w=np.cross(d,u); rr=r[k] if hasattr(r,"__len__") else r
            for i in range(seg): a=2*math.pi*i/seg; V.append(P[k]+rr*(u*math.cos(a)+w*math.sin(a)))
        F=[(k*seg+i,k*seg+(i+1)%seg,(k+1)*seg+(i+1)%seg,(k+1)*seg+i) for k in range(n-1) for i in range(seg)]+[tuple(range(seg)),tuple((n-1)*seg+i for i in range(seg))]
        s.add(V,F,c,m)
    def surf(s,fn,nu,nv,col,m,closed=False,thick=0):
        U,Vv=np.meshgrid(np.linspace(0,1,nu,endpoint=not closed),np.linspace(0,1,nv),indexing="xy"); P=fn(U,Vv).reshape(-1,3); C=col(U,Vv).reshape(-1,3)
        F=[(j*nu+i,j*nu+(i+1)%nu,(j+1)*nu+(i+1)%nu,(j+1)*nu+i) for j in range(nv-1) for i in range(nu if closed else nu-1)]; s.add(P,F,C,m)
def st(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mix(a,b,t): return np.asarray(a)*(1-t[...,None])+np.asarray(b)*t[...,None]
def head(F,c,sk,hair,age=0,male=False,scale=1.0,look=0,eye=.80):
    """face towards -y; c = centre of the skull"""
    c=np.array(c,float); S=scale
    L=lambda x,y,z:c+np.array([x,y,z])*S
    jaw=.056 if male else .046
    def f(p):
        d=ell(p,L(0,.008,.03),np.array([.083,.095,.097])*S); d=smin(d,ell(p,L(0,-.022,-.045),np.array([.056 if not male else .063,.066,.070])*S),.05*S); d=smin(d,ell(p,L(0,-.058,-.092),np.array([jaw*.62,.024,.022])*S),.035*S)
        for sx in(-1,1): d=smin(d,ell(p,L(sx*.037,-.057,-.024),np.array([.026,.022,.022])*S),.03*S)               # cheeks
        d=smin(d,cap(p,L(0,-.083,.012),L(0,-.104,-.024),.0075*S,.0125*S),.018*S)                                    # nose
        for sx in(-1,1): d=smin(d,ell(p,L(sx*.0125,-.092,-.029),np.array([.0085,.0095,.0075])*S),.008*S)
        for sx in(-1,1): d=smax(d,-ell(p,L(sx*.034,-.104,.008),np.array([.024,.020,.0125])*S),.016*S)               # eye sockets
        m=p.copy(); m[...,2]=m[...,2]-9.0/S*(m[...,0]-c[0])**2
        d=smin(d,ell(m,L(0,-.081,-.0615),np.array([.0235,.0095,.0058])*S),.008*S); d=smin(d,ell(m,L(0,-.079,-.0705),np.array([.0195,.0105,.0068])*S),.007*S); d=smax(d,-ell(m,L(0,-.0925,-.0655),np.array([.0255,.006,.0013])*S),.003*S)
        for sx in(-1,1): d=smin(d,smax(ell(p,L(sx*.085,.012,-.012),np.array([.011,.021,.031])*S),-ell(p,L(sx*.097,.004,-.010),np.array([.010,.012,.020])*S),.006*S),.008*S)
        return d
    F.tag='head_d'; m0=np.linspace(-1,1,15); mp=project(f,np.array([L(.0262*x,-.10,-.0660+9.0*(.0262*x)**2+.0012*abs(x)**3) for x in m0]),.0002*S); F.tube(mp,[(.0005+.0011*(1-x*x))*S for x in m0],lin("4a211a"),"hair",6)
    if age:
        for sx in(-1,1): q=project(f,np.array([L(sx*(.026+.012*k),-.11,-.032-.030*k) for k in np.linspace(0,1,8)]),-.0002*S); F.tube(q,[.0010*S*math.sin(math.pi*(k*.9+.05)) for k in np.linspace(0,1,8)],np.asarray(sk)*.62,"skin",6)
    lip=lin("a85a4c") if not male else lin("96584a")
    def col(v):
        q=(v-c)/S; k=np.tile(sk,(len(v),1)); 
        for sx in(-1,1): b=np.exp(-(((q[:,0]-sx*.046)/.022)**2+((q[:,2]+.03)/.02)**2))*(q[:,1]<-.02); k=mix(k,np.asarray(sk)*np.array([1.22,.82,.78]),b*.55)
        zz=q[:,2]-9.0*q[:,0]**2; l=st(1.12,.86,(q[:,0]/.0235)**2+((zz+.0658)/.0108)**2)*(q[:,1]<-.070); k=mix(k,lip,l*.85)
        k*= (1-.10*st(.0,.05,q[:,2]*0+np.exp(-(((np.abs(q[:,0])-.034)/.020)**2+((q[:,2]-.010)/.013)**2))*(q[:,1]<-.05)))[:,None]
        if age: k*= (1-.07*(np.sin(q[:,2]*520)>.72)*(q[:,2]>.045)*(q[:,1]<-.05)*(np.abs(q[:,0])<.045))[:,None]
        return k
    lo=c-np.array([.115,.135,.135])*S; hi=c+np.array([.115,.125,.145])*S; F.tag='head'; F.sdf(f,lo,hi,.0028*S,col,"skin"); F.tag='head_d'
    for sx in(-1,1):                                                                                                 # eyes
        e=L(sx*.0335,-.0755,.0065); F.sdf(lambda p:ell(p,e,np.array([.0164,.0122,.0100*eye])*S),e-.02*S,e+.02*S,.0014*S,lin("f3ece0"),"eye")
        i=e+np.array([-sx*.0012+look*.004,-.0082,-.0006])*S; F.sdf(lambda p:ell(p,i,np.array([.0098,.0046,.0094])*S),i-.012*S,i+.012*S,.0010*S,lambda v:mix(lin("3d2414"),lin("120b08"),(np.linalg.norm((v-i)[:,[0,2]]/S,axis=1)<.0050).astype(float)),"eye")
        g=i+np.array([.0026,-.0044,.0032])*S; F.sdf(lambda p:ell(p,g,np.array([.0017,.0010,.0017])*S),g-.003*S,g+.003*S,.0005*S,np.array([1.,1,1]),"glow")
        t=np.linspace(-1,1,13); F.tube([e+np.array([sx*x*.0178,-.0118+.0052*abs(x)**2.2,.0080*eye*(1-abs(x)**2.0)+.0006-(.002*(x<0))*abs(x)])*S for x in t],[(.0008+.0024*(1-abs(x)**3)+.0004*(x>.4))*S for x in t],lin("1d120d"),"hair",6)
        F.tube([L(sx*(.016+.034*k),-.0935+.030*k**2.2,.0355+.0052*math.sin(math.pi*k)-.0080*k*k) for k in np.linspace(0,1,11)],[(.0012+.0019*math.sin(math.pi*min(1,k*.8+.2))) *S*(1.25 if male else 1) for k in np.linspace(0,1,11)],hair if age<2 else lin("8f877e"),"hair",7)
    return f,L
def hand(F,w,d,sk,S=1.0,curl=.5,side=1,fwd=(0,-1,0)):
    """w wrist, d direction of the fingers"""
    w=np.array(w,float); d=np.array(d,float); d/=np.linalg.norm(d); n=np.array(fwd,float); a=np.cross(d,n); a/=np.linalg.norm(a); n=np.cross(a,d); parts=[]
    for k in range(4):
        o=w+d*.070*S+a*(k-1.5)*.0165*S; l=[.034,.039,.037,.029][k]*S; m=o+d*l*math.cos(curl*.5)+n*l*math.sin(curl*.5); e=m+(d*math.cos(curl*1.5)+n*math.sin(curl*1.5))*l*.85; parts.append((o,m,e))
    th=w+d*.022*S-a*side*.026*S; tm=th+(d*.55-a*side*.55+n*.35)*.036*S; te=tm+(d*.85+n*.35-a*side*.1)*.026*S
    def f(p):
        q=ell(p@np.eye(3),w+d*.042*S,np.array([.040,.040,.040])*S); B=np.stack([a,d,n]); q=ell((p-(w+d*.040*S))@B.T,(0,0,0),np.array([.0355,.046,.0165])*S); q=smin(q,cap(p,w-d*.02*S,w+d*.02*S,.021*S,.022*S),.02*S)
        for (o,m,e) in parts: q=smin(q,smin(cap(p,o-d*.012*S,m,.0098*S,.0088*S),cap(p,m,e,.0088*S,.0072*S),.003),.0055*S)
        return smin(q,smin(cap(p,th,tm,.0125*S,.0100*S),cap(p,tm,te,.0100*S,.0080*S),.004),.012*S)
    c=w+d*.05*S; F.sdf(f,c-.115*S,c+.115*S,.0036*S,sk,"skin")
def foot(F,a,sk,S=1.0,yaw=0,sole="6b4630",strap="4d2f1f"):
    a=np.array(a,float); R=np.array([[math.cos(yaw),-math.sin(yaw),0],[math.sin(yaw),math.cos(yaw),0],[0,0,1]]); T=lambda x,y,z:a*np.array([1,1,0])+R@np.array([x,y,z])*S
    def f(p):
        d=smin(cap(p,T(0,.012,.10),T(0,.012,.045),.031*S,.032*S),cap(p,T(0,.03,.036),T(0,-.105,.030),.029*S,.031*S),.04*S)
        for k in range(5): d=smin(d,cap(p,T((k-2)*.0145,-.112,.026),T((k-2)*.0165,-.150+.010*abs(k-1.2),.022),.0118*S,.0105*S),.010*S)
        return smax(d,-(p[...,2]-.012*S),.003)
    c=T(0,-.05,.05); F.sdf(f,(c-np.array([.10,.15,.055])*S),(c+np.array([.10,.15,.075])*S),.0042*S,sk,"skin")
    if sole:
        T0=F.tag; F.tag=T0+'_sole'
        t=np.linspace(0,2*np.pi,28,endpoint=False); o=[T(.041*math.sin(x)*(1+.18*math.cos(x+math.pi)),-.055-.115*math.cos(x),0) for x in t]; F.add([q+np.array([0,0,z]) for z in(.001,.014) for q in o],[(i,(i+1)%28,28+(i+1)%28,28+i) for i in range(28)]+[tuple(range(27,-1,-1)),tuple(range(28,56))],lin(sole),"cloth")
        F.tag=T0+'_d'; F.tube([T(-.040,-.045,.016),T(-.030,-.070,.052),T(0,-.105,.058),T(.030,-.070,.052),T(.040,-.045,.016)],.0075*S,lin(strap),"cloth"); F.tag=T0
def strands(v,k,a): return 1+a*np.sin(v@np.array(k))
# ------------------------------------------------------------------ garments
def skirt(F,z0,z1,cx,rx0,ry0,rx1,ry1,cl,border=None,bw=.07,pleat=0,folds=10,amp=.012,cy=0,m="cloth",pattern=None,seed=1,flare=1.0,ripple=1.0,n=(300,120)):
    r=np.random.default_rng(seed); ph=r.uniform(0,6.28,4)
    def fn(U,V):
        a=2*np.pi*U; t=V**flare; w=st(.05,.9,V); rx=rx0+(rx1-rx0)*t; ry=ry0+(ry1-ry0)*t
        fo=amp*w*(np.sin(folds*a+ph[0]+1.2*np.sin(3*V+ph[1]))*.6+.4*np.sin((folds*1.7)*a+ph[2]))*ripple
        fr=np.exp(-((np.abs(np.angle(np.exp(1j*(a+np.pi/2)))))/.42)**2); fo=fo*(1-fr*bool(pleat))+fr*pleat*(.35+.65*w)*(.9+np.sin(a*44)*.55)
        x=cx+(rx+fo)*np.cos(a); y=cy+(ry+fo)*np.sin(a); return np.stack([x,y,z0+(z1-z0)*V+.006*np.sin(folds*a+ph[0])*w],-1)
    def col(U,V):
        c=np.tile(np.asarray(cl),U.shape+(1,)); 
        if pattern: c=pattern(U,V,c)
        if border is not None: b=(V>1-bw/abs(z1-z0)); c[b]=border; e=(np.abs(V-(1-bw*1.18/abs(z1-z0)))<.0055/abs(z1-z0)*1.6); c[e]=border
        return c
    F.surf(fn,n[0],n[1],col,m,closed=True)
def drape(F,f,path,width,off,cl,border,bw=.045,folds=4,amp=.006,m="cloth",n=(60,90),end=None,free=None,thread=None):
    """ribbon of cloth laid on the surface f along guide points; free=t after which it hangs"""
    P=np.array(path,float); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P[:,:3],axis=0),axis=1))]; L/=L[-1]
    def fn(U,V):
        c=np.stack([np.interp(V,L,P[:,i]) for i in range(3)],-1); s=np.stack([np.interp(V,L,P[:,3+i]) for i in range(3)],-1); s/=np.linalg.norm(s,axis=-1,keepdims=True)+1e-9
        w=np.interp(V,L,P[:,6]) if P.shape[1]>6 else width; g=c+s*((U-.5)*w)[...,None]; q=project(f,g,off,7); h=0 if free is None else st(free-.05,free+.06,V); q=q*(1-np.asarray(h)[...,None])+g*np.asarray(h)[...,None] if free is not None else q
        nrm=grad(f,q); nrm/=np.linalg.norm(nrm,axis=-1,keepdims=True)+1e-9; return q+nrm*(amp*(1+np.sin(U*2*np.pi*folds+1.5*np.sin(V*5))))[...,None]
    def col(U,V):
        c=np.tile(np.asarray(cl),U.shape+(1,)); w=np.interp(V,L,P[:,6]) if P.shape[1]>6 else np.full(U.shape,width); k=np.minimum(U,1-U)*w; c[k<bw*.55]=border
        if thread is not None: c[(k>bw*.7)&(k<bw*.85)]=thread
        if end: c[(V>1-end)]=border; c[(V>1-end*1.45)&(V<1-end*1.25)]=border
        return c
    F.surf(fn,n[0],n[1],col,m)
