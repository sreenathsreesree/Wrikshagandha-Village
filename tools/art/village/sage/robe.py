# Stage 2: what he wears and his hair, each a shape grown round the seated body. Original work.
from sit import *; import pickle; from skimage.measure import marching_cubes
from scipy.spatial import cKDTree; from scipy.interpolate import CubicSpline
T=seated(); PV=deform(V,BW,T); ptree=BVHTree.FromPolygons([Vec(q) for q in PV],BF)
at=lambda b:T[b][1]
def grid(lo,hi,h): return np.stack(np.meshgrid(*[np.arange(a,b+h,h) for a,b in zip(lo,hi)],indexing='ij'),-1)
class PField:
    def __init__(s,lo,hi,h=.012):
        s.lo=np.array(lo);s.h=h;g=grid(lo,hi,h);q=g.reshape(-1,3);d=np.empty(len(q))
        for i,p in enumerate(q): c,n,_,r=ptree.find_nearest(p); d[i]=r if (Vec(p)-c).dot(n)>0 else -r
        s.d=d.reshape(g.shape[:3])
    def __call__(s,p): return map_coordinates(s.d,np.moveaxis((p-s.lo)/s.h,-1,0),order=1,mode='nearest')
if os.path.exists('pfield.pkl'): bod=pickle.load(open('pfield.pkl','rb'))
else: bod=PField((-.62,-.62,-.10),(.62,.42,1.12)); pickle.dump(bod,open('pfield.pkl','wb'))
HD=at('head'); Rh=T['head'][0]; hv=PV[np.unique([i for f in BF for i in f])]; TOP=hv[hv[:,2]>.7]; TOP=TOP[TOP[:,2].argmax()]
OUT={}
def keep(n,f,lo,hi,h,smooth=2):
    v,t,_,_=marching_cubes(f(grid(lo,hi,h)),0,spacing=(h,)*3); v=v+np.array(lo); t=t[:,::-1]
    import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components as cc
    A=sp.coo_matrix((np.ones(len(t)*6),(np.r_[t[:,0],t[:,1],t[:,2],t[:,1],t[:,2],t[:,0]],np.r_[t[:,1],t[:,2],t[:,0],t[:,0],t[:,1],t[:,2]])),(len(v),)*2).tocsr(); A.data[:]=1
    _,lab=cc(A); c=np.bincount(lab); big=np.isin(lab,np.nonzero(c>max(60,.03*c.max()))[0]); t=t[big[t[:,0]]]; W=sp.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
    for _ in range(smooth): v=.5*v+.5*(W@v)
    u=np.unique(t); m=np.zeros(len(v),int); m[u]=np.arange(len(u)); v,t=v[u],m[t]; t=np.array(outward(v,t.tolist())); OUT[n]=(v,t); print(n,len(t),v.min(0).round(3),v.max(0).round(3),flush=True)
def vn3(p,s): return np.sin(p[...,0]*6.1/s+1.3*np.sin(p[...,1]*5.2/s))*np.sin(p[...,1]*5.7/s+1.7*np.sin(p[...,2]*4.9/s+.6))*np.sin(p[...,2]*6.6/s+1.1*np.sin(p[...,0]*4.3/s))
saw=lambda x:(.5+.5*np.sin(x-.45*np.sin(x)))
# ---- dhoti: over the hips and both thighs and shins, one cloth, its folds running out from the lap to the knees
SEAT=-.052                                               # the mat
def dhoti(p):
    x,y,z=p[...,0],p[...,1],p[...,2]; k=[]
    for s in 'lr': a,b,c=at('thigh_'+s),at('calf_'+s),at('foot_'+s); k+=[cap(p,a,b,.108,.082),cap(p,b,b*.18+c*.82,.080,.066)]
    d=k[0]
    for q in k[1:]: d=smin(d,q,.055)
    d=smin(d,ell(p,(0,.10,.07),(.168,.150,.165)),.07); lap=ell(p,(0,-.135,.030),(.27,.13,.085)); d=smin(d,lap,.06)
    ax_=np.abs(x); r=np.hypot(x*.9,y-.16); a=np.arctan2(y-.20,x); side=st(.05,.20,ax_)
    f=.0135*saw(2*np.pi*(np.hypot(ax_-.02,(z-.42)*1.0)+.05*np.sin(a*3+1)+.012*vn3(p,.8))/.062)*side*st(.30,.05,y)+.006*saw(2*np.pi*(r+.03*np.sin(a*5))/.031+1)*side      # curved pulls round each thigh
    f+=.010*saw(2*np.pi*(x+.12*y+.010*np.sin(y*30))/.036)*st(.13,.05,ax_)*st(-.02,-.10,y)                                       # pleats gathered in the lap
    d=d-f; d=smax(d,-(z-SEAT)+0*z,.014); d=smin(d,smax(bod(p)-.021-.004*saw(z*230),np.abs(z-.215)-.075,.01)+.6*np.maximum(0,np.abs(x)-.17),.02); d=smax(d,z-.285,.010); return np.maximum(d,-(bod(p)+.05))
keep('dhoti',dhoti,(-.60,-.50,SEAT-.02),(.60,.32,.31),.0082)
# ---- the upper cloth: over the left shoulder and arm, under the right arm, falling over the lap
SHL,SHR=at('upperarm_l'),at('upperarm_r'); ELl,WRl=at('lowerarm_l'),at('hand_l')
def robe(p):
    x,y,z=p[...,0],p[...,1],p[...,2]; b=bod(p); d=b-.013; d=smin(d,cap(p,SHL+[.0,.0,-.005],ELl+[.004,.01,0],.060,.066),.05); d=smin(d,cap(p,ELl,ELl*.42+WRl*.58,.064,.058),.04)
    d=smin(d,cap(p,(.10,.02,.42),ELl+[-.05,.03,.05],.09,.055),.10)                                                       # cloth hanging between arm and side
    d=smin(d,ell(p,(0,.075,.27),(.150,.112,.24)),.05)
    # folds fall from the left shoulder across the chest to the right hip
    u=np.array([-.62,-.0,-.78]); q=p-(SHL+[-.05,0,.05]); al=q@u; ac=np.linalg.norm(q-al[...,None]*u,axis=-1); an=np.arctan2(q[...,2]+.9*q[...,0],np.where(y<.06,-1,1)*(.12+al)); t=x*.78-z*.62
    f=.0125*saw(2*np.pi*(t+.012*np.sin(z*17+x*9)+.006*vn3(p,.6))/.058)+.0055*saw(2*np.pi*(t+.010*np.sin(z*23))/.027+1.); f=f*(1-.5*st(.22,.34,x)); ar=st(.19,.26,x); f=f*(1-ar)+ar*(.011*saw(2*np.pi*(z*.8+.25*y+.02*np.sin(y*22))/.052)); f=f*(1-st(.37,.27,z)*st(.02,.10,y)*.85); d=d-f
    edge=(z-.02*np.sin(x*9))-(.475+.98*(x+.02)); edge=np.where(y<.05,edge,(z)-(.505+.86*(x+.02))); d=smax(d,edge*.70,.012)                       # bare right shoulder and chest
    d=smax(d,-(x+.215)+.55*np.maximum(0,z-.40),.012); d=smax(d,.150-z+.62*np.maximum(0,np.abs(x-.02)-.10)*st(.40,.30,z),.012)
    neck=.082-np.hypot(x-.004,(y-.03)*.92); d=smax(d,np.where(z>.60,neck,-1),.012)
    arm=(ELl*.44+WRl*.56); n=WRl-ELl; n=n/np.linalg.norm(n); d=np.where(x>.22,smax(d,(p-arm)@n,.010),d); return np.maximum(d,-(b+.030))
keep('robe',robe,(-.28,-.40,.05),(.46,.30,.76),.0072,3)
# ---- white hair combed back into a knot on the crown, a long beard, moustache, brows
C0=(HD+TOP)/2+Rh@np.array([0,-.004,.012])
loc=lambda p:(p-HD)@Rh                                     # into the head's own directions (x his left, -y ahead, z up)
wld=lambda q:HD+np.asarray(q,float)@Rh.T
hl=(PV-HD)@Rh; ix=np.unique([i for f in BF for i in f]); hs=hl[ix]; hs=hs[(hs[:,2]>-.07)&(np.abs(hs[:,0])<.10)]; face=hs[(np.abs(hs[:,0])<.012)]; chin=face[(face[:,1]<-.05)&(face[:,2]<.045)]; print('head local: top',hs[:,2].max().round(3),'front',face[:,1].min().round(3))
lipsz=None
def lock(P,w,flat=.62,n=60,taper=(.55,1.,1.,.72,.10)):
    P=np.array(P,float); l=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; t=np.linspace(0,1,n); c=CubicSpline(l/l[-1],P)(t); return c,w*np.interp(t,np.linspace(0,1,len(taper)),taper),flat
def dist(p,L,k=.006,base=None):
    d=np.full(p.shape[:-1],9.) if base is None else base; q=p.reshape(-1,3); d=d.reshape(-1)
    for c,w,fl in L:
        i=np.nonzero(((q>c.min(0)-.03)&(q<c.max(0)+.03)).all(1))[0]
        if len(i): r,j=cKDTree(c).query(q[i]); e=r-w[j]; d[i]=smin(d[i],e,k)
    return d.reshape(p.shape[:-1])
rn=np.random.default_rng(3)
# the scalp, in the head's own directions: an egg as big as his skull
ez,ey=.112,.012; RS=np.array([.078,.101,.098]); zt=hs[:,2].max(); CE=np.array([0,ey,zt-.098+.002])
def scalp(q):
    e=q-CE; k0=np.linalg.norm(e/RS,axis=-1); k1=np.linalg.norm(e/RS**2,axis=-1)+1e-9; d=k0*(k0-1)/k1; az=np.degrees(np.abs(np.arctan2(e[...,0],-e[...,1]))); el=np.degrees(np.arcsin(np.clip(e[...,2]/(np.linalg.norm(e,axis=-1)+1e-9),-1,1)))
    low=np.interp(az,[0,25,45,62,75,95,115,140,180],[31,30,24,10,-6,2,-30,-44,-46]); up=el-low; cr=np.array([0,.050,CE[2]+.095]); v=q-cr; s=np.arctan2(v[...,0],-v[...,1]); comb=.0026*(saw(s*21+1.1*np.sin(s*5))+.5*saw(s*47+2*np.sin(s*7)))*st(.02,.05,np.linalg.norm(v,axis=-1))
    return smax(d-(.004+.0085*st(0,16,up)+.004*st(60,110,az))-comb*st(0,14,up),-np.radians(up)*.09,.006)
def hair(p):
    q=loc(p); d=scalp(q); c=np.array([0,.046,CE[2]+.108]); b=q-c; r=np.hypot(b[...,0],b[...,1]); a=np.arctan2(b[...,1],b[...,0]); kn=ell(q,c+[0,0,.014],(.040,.040,.036))-.0036*saw(a*2+b[...,2]*150+.0)-.0014*saw(a*13+b[...,2]*60)         # the wound knot
    tie=np.hypot(r-.027,b[...,2]+.018)-.0085; d=smin(smin(d,tie,.006),kn,.005); return d
def L2W(L): return [(wld(c),w,f) for c,w,f in L]
fr=face[:,1].min(); z_=lambda y0:float(y0)
nose=face[face[:,1].argmin()]; print('nose',nose.round(3)); MZ=nose[2]-.036; ch=face[(face[:,2]<MZ-.025)&(face[:,1]<-.06)]; CH=ch[ch[:,1].argmin()] if len(ch) else np.array([0,-.10,MZ-.045]); print('mouth z',MZ,'chin',CH.round(3))
B_=[]
def surf(x,z):
    """the skin of the face straight ahead at (x, z)"""
    o=wld((x,-.30,z)); h=ptree.ray_cast(Vec(o),Vec(Rh@np.array([0,1.,0])),.5); return loc(np.array(h[0])) if h[0] is not None else np.array([x,-.07,z])
def jaw(t):
    """a point along the jaw from the ear (|t|=1) round to the chin (0)"""
    s=np.sign(t) or 1; a=abs(t); x=s*np.interp(a,[0,.2,.4,.6,.8,1],[0,.022,.042,.056,.064,.068]); z=np.interp(a,[0,.2,.4,.6,.8,1],[MZ-.034,MZ-.030,MZ-.018,MZ+.002,MZ+.028,MZ+.058]); y=np.interp(a,[0,.2,.4,.6,.8,1],[CH[1],CH[1]+.006,CH[1]+.024,CH[1]+.050,CH[1]+.074,CH[1]+.094]); return np.array([x,y,z])
D_=lambda x,z,o=0.:surf(x,z)+np.array([0,-o,0])
for lay,(n,L0,w0,up) in enumerate(((15,.235,.0125,0.),(13,.215,.0115,.010),(11,.17,.0105,.018))):                     # three layers: underneath first
    for i in range(n):
        t=-1+2*i/(n-1); a=abs(t); s=np.sign(t); r0=jaw(t*.97)+[0,.006 if lay==0 else -.002,up*(1-a*.3)]; L=L0*(1-.62*a**1.7)*rn.uniform(.90,1.08); tip=np.array([r0[0]*.56+s*.004+rn.normal(0,.004),CH[1]-.018-.012*lay+.045*a,CH[2]-L+.030*a]); wv=.0085*math.sin(i*1.9+lay); m1=r0*.72+tip*.28+[s*.011*a+wv,-.018,0]; m2=r0*.35+tip*.65+[s*.006-wv,-.014+.004*math.sin(i*2.1),0]; B_.append(lock([r0,m1,m2,tip],w0*rn.uniform(.85,1.15)))
for s in(1,-1):                                          # moustache, two combed halves joining the beard; hair before the ears
    for k,(o,w) in enumerate(((0,.0062),(.005,.0055),(-.0045,.0050))): B_.append(lock([D_(s*.003,MZ+.0135+o,.003),D_(s*.018,MZ+.011+o*.8,.006),D_(s*.032,MZ-.002+o*.6,.007),D_(s*.040,MZ-.022+o*.4,.010),np.array([s*.044,CH[1]+.008,CH[2]-.030])],w,taper=(.75,1.,1.,.8,.15)))
    for k in range(3): B_.append(lock([jaw(s)+[s*.001,.004+.010*k,.030-.004*k],jaw(s*.98)+[s*.004,.002+.010*k,.010],jaw(s*.86)+[s*.006,.008*k,-.004],jaw(s*.70)+[s*.004,.004*k,-.016]],.0068))
    B_.append(lock([D_(s*.006,MZ-.019,.002),D_(s*.004,MZ-.030,.008),np.array([s*.004,CH[1]-.012,CH[2]-.030])],.0062))
BL=L2W(B_)
def beard(p):
    q=loc(p); d=dist(p,BL,.0045); s=np.arctan2(q[...,0],-(q[...,1]-.03)); return d-.0012*saw(q[...,0]*620+3*np.sin(q[...,2]*38)+q[...,2]*60)
def brows(p):
    L=[]
    for s in(1,-1):
        for k in range(5): x=.011+.0085*k; z=E_Z+.0185+[.0030,.0052,.0056,.0036,-.0008][k]; L.append(lock([D_(s*x,z-.0015,-.001),D_(s*(x+.007),z+.001,.0024),D_(s*(x+.0145),z-.0015-.0006*k,.0020)],.0029,taper=(.6,1.,.25),n=24))
    return dist(p,L2W(L),.002)
E_=loc(PV[np.unique([i for f,g in zip(F,G) if g=='helper-l-eye' for i in f])]).mean(0); E_Z=E_[2]
b0,b1=wld((0,0,.05)),wld((0,0,.14))
keep('hair',hair,(-.13,HD[1]-.19,HD[2]-.06),(.13,HD[1]+.22,HD[2]+.36),.0042,3)
keep('beard',beard,(-.11,HD[1]-.28,HD[2]-.30),(.11,HD[1]+.08,HD[2]+.16),.0033,1)
keep('brows',brows,(-.07,HD[1]-.19,HD[2]+.03),(.07,HD[1]-.02,HD[2]+.18),.0017,1)
# ---- a string of wooden beads round the neck and on the chest
def beads():
    n=54; v=[];f=[]; a=np.linspace(0,2*np.pi,n,endpoint=False); P=[]
    for t in a:
        s=math.sin(t); c=math.cos(t); x=.088*s; z=np.interp(c,[-1,0,1],[.655,.600,.415]) if True else 0; w=(1-c)/2                      # t=0 at the lowest, in front
        o=Vec((x*(1 if c<0 else 1.05),-.6 if c>-.15 else .6,z)); d=Vec((0,1 if c>-.15 else -1,0)); h=wt.ray_cast(o,d,1.2); y=h[0].y if h[0] is not None else 0; P.append((o.x,y-(.006 if c>-.15 else -.006),z))
    P=np.array(P); 
    for _ in range(3): P=.5*P+.25*np.roll(P,1,0)+.25*np.roll(P,-1,0)
    for p in P:
        k=len(v); r=.0078; rows=3; seg=6
        for j in range(rows+1):
            for i in range(seg): th=math.pi*j/rows; u=2*math.pi*i/seg; v.append(p+r*np.array([math.sin(th)*math.cos(u),math.sin(th)*math.sin(u),math.cos(th)]))
        f+=[(k+j*seg+i,k+(j+1)*seg+i,k+(j+1)*seg+(i+1)%seg) for j in range(rows) for i in range(seg)]+[(k+j*seg+i,k+(j+1)*seg+(i+1)%seg,k+j*seg+(i+1)%seg) for j in range(rows) for i in range(seg)]
    return np.array(v),np.array(f)
rv,rf=OUT['robe']; wt=BVHTree.FromPolygons([Vec(q) for q in np.vstack([PV,rv])],[list(q) for q in BF]+[[int(i)+len(PV) for i in q] for q in rf]); OUT['beads']=beads()
pickle.dump(dict(OUT=OUT,PV=PV),open('robe.pkl','wb'))
if __name__=='__main__':
    from prev import shots; eye=[f for f,g in zip(F,G) if g.startswith('helper-') and g.endswith('-eye')]; col=dict(dhoti=(.80,.62,.40),robe=(.72,.25,.05),hair=(.8,.8,.78),beard=(.82,.82,.80),brows=(.8,.8,.78),beads=(.18,.07,.03)); C=HD+[0,-.03,.05]
    shots([(PV,BF,(.42,.22,.12)),(PV,eye,(.8,.8,.8))]+[(*OUT[n],c) for n,c in col.items()],'robe.png',[((0,-3.2,.8),(0,-.05,.40),80),((-2.2,-2.2,.95),(0,-.05,.40),80),((2.9,1.6,.9),(0,-.0,.40),80),((-.35,-1.5,C[2]+.10),(0,-.06,C[2]-.06),110),((-1.3,-.5,C[2]+.05),(0,-.03,C[2]-.03),110)],(400,470))
