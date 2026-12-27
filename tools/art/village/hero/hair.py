# One solid sculpted head of hair: a few big soft waves melted together into a single clean shape.
from wear import *; from scipy.interpolate import CubicSpline; from scipy.spatial import cKDTree
hv=V[np.unique([i for f in BF for i in f])]; top=hv[:,2].max(); C=np.array([0,-.012,top-.098])
if os.path.exists('hfield.pkl'): body=pickle.load(open('hfield.pkl','rb'))
else:
    q=Field((-.26,-.32,1.36),(.26,.26,1.96),.0105); body=Field.__new__(Field); body.__dict__=q.__dict__; pickle.dump(body,open('hfield.pkl','wb'))
def dirs(a,e): a,e=np.radians(a),np.radians(e); return np.stack([np.sin(a)*np.cos(e),-np.cos(a)*np.cos(e),np.sin(e)],-1)     # az 0 = front, + = his left
RS=np.array([.079,.104,.100])
def on(a,e,o):
    """a point `o` above the scalp; the skull is an egg, so ears never bump the hair"""
    d=dirs(a,e); r=1/np.linalg.norm(d/RS); p=C+d*r; n=d/RS**2; n/=np.linalg.norm(n); q=p+n*o; b_=abs(a) if abs(a)<=180 else 360-abs(a); o=o*(1-.40*float(st(95,135,b_))-.10*float(st(8,-28,e))); w=float(st(-14,-52,e))*float(st(95,120,abs(a) if abs(a)<=180 else 360-abs(a))); q=p+n*o*(1-.36*float(st(14,42,e))*float(st(130,85,b_))-.20*float(st(14,42,e))*float(st(85,130,b_))); w=max(w,float(st(20,6,e))*float(st(84,66,b_))); dz=.030*float(st(-36,-68,e))*float(st(105,128,b_)); return q if w==0 else q*(1-w)+project(body,(p-[0,0,dz])[None],o,16)[0]*w
L=[]
def lock(pts,w,h=.80,taper=(.50,.95,1.,.78,.15)):
    """pts: (az, el, height above scalp) from root to tip; w: half width; h: how thick against its width"""
    pts=[list(p) for p in pts]; pts[-1][1]=pts[-2][1]+(pts[-1][1]-pts[-2][1])*(.6 if pts[-1][1]>pts[-2][1] else 1.); pts[-1][2]=pts[-2][2]+(pts[-1][2]-pts[-2][2])*.55; g_=(1.10,.80,1.16,.88,1.04,.76)[len(L)%6] if w>.0175 else 1.; Q=np.array([on(p[0],p[1],p[2]*(1+(g_-1)*min(1,i/2))) for i,p in enumerate(pts)]); l=np.r_[0,np.cumsum(np.linalg.norm(np.diff(Q,axis=0),axis=1))]; t=np.linspace(0,1,120); c=CubicSpline(l/l[-1],Q)(t); d=np.gradient(c,axis=0); d/=np.linalg.norm(d,axis=1,keepdims=True); n=(c-C)/RS**2; n-=d*(n*d).sum(1,keepdims=True); n/=np.linalg.norm(n,axis=1,keepdims=True); L.append((c,np.cross(d,n),n,w*np.interp(t,[0,.2,.5,.8,1],taper),h,t))
# ---- the front: every lock grows out of the hairline, rises, rolls over and falls back along his right side
F_=(.42,.95,1.,.80,.16)
lock([(28,20,.003),(24,32,.044),(12,44,.068),(-12,54,.074),(-45,54,.066),(-75,44,.054),(-95,32,.045),(-108,26,.056)],.0205,.8,F_)
lock([(14,20,.003),(8,31,.046),(-6,41,.068),(-28,46,.070),(-52,42,.060),(-73,31,.046),(-89,20,.036),(-102,15,.048)],.0205,.8,F_)
lock([(0,20,.003),(-7,30,.043),(-20,36,.060),(-38,36,.059),(-55,28,.047),(-70,17,.033),(-84,8,.027),(-97,6,.040)],.0200,.8,F_)
lock([(-14,19,.003),(-21,27,.036),(-33,29,.047),(-47,23,.041),(-59,12,.028),(-69,2,.020),(-80,-2,.024),(-90,2,.036)],.0185,.8,F_)
lock([(-29,16,.003),(-35,22,.026),(-45,20,.032),(-54,11,.024),(-62,2,.015),(-69,-4,.014),(-76,-3,.024)],.0150,.8,F_)
lock([(32,33,.008),(18,50,.056),(-20,66,.074),(-70,64,.068),(-100,50,.056),(-116,38,.044),(-128,32,.054)],.0230,.74,F_)
lock([(40,50,.010),(20,72,.056),(-80,76,.066),(-118,60,.058),(-132,46,.047),(-144,37,.052)],.0235,.74,F_)
# ---- his left: the short side of the parting
lock([(37,20,.003),(44,31,.038),(56,37,.050),(72,35,.050),(87,25,.039),(99,15,.032),(110,12,.044)],.0195,.8,F_)
lock([(48,16,.003),(54,25,.028),(64,26,.036),(76,18,.030),(85,8,.023),(94,2,.022),(103,5,.036)],.0170,.8,F_)
lock([(36,32,.008),(46,46,.050),(72,54,.060),(96,46,.053),(112,33,.040),(124,25,.042),(134,27,.056)],.0220,.74,F_)
lock([(56,60,.010),(80,72,.054),(112,64,.060),(127,50,.051),(138,38,.043),(148,32,.052)],.0235,.74,F_)
# ---- sides, over the tops of the ears and tucked behind them
for s in(1,-1):
    lock([(s*64,16,.006),(s*76,11,.021),(s*90,3,.026),(s*101,-6,.023),(s*110,-14,.021),(s*119,-14,.036)],.0175)
    lock([(s*88,22,.010),(s*101,10,.029),(s*112,-3,.029),(s*119,-17,.023),(s*124,-28,.022),(s*117,-36,.036)],.0195)
    lock([(s*110,4,.008),(s*119,-12,.024),(s*125,-27,.021),(s*129,-39,.017),(s*122,-48,.030)],.0165)
    lock([(s*60,10,.003),(s*67,1,.010),(s*71,-10,.007),(s*73,-19,.001)],.0095,.5)                                          # sideburn
# ---- the back: three layers of soft S-waves falling from the crown to the collar
for a,o in((-162,0),(-136,4),(136,-2),(160,3),(182,0)): s=1 if a>0 else -1; e=o; lock([(a*.97,76,.018),(a-s*5,58+e,.050),(a+s*4,41+e,.060),(a+s*9,26+e,.050),(a+s*2,13+e,.044),(a-s*9,5+e,.062)],.0240,.8)
for k,a in enumerate((136,154,172,189,206,224)): s=1 if a<180 else -1; e=(0,-7,4,-4,3,-6)[k]; lock([(a,36,.018),(a-s*5,20+e,.048),(a+s*4,4+e,.052),(a+s*8,-10+e,.043),(a+s*1,-22+e,.040),(a-s*11,-29+e,.060)],.0205,.8)
for k,a in enumerate((130,144,158,172,186,200,215,229)): s=1 if a<180 else -1; e=(4,-2,2,-3,0,3,-2,3)[k]; lock([(a,-2,.012),(a-s*4,-18+e,.044),(a+s*4,-33+e,.050),(a+s*7,-46+e,.043),(a+s*3,-57+e,.030),(a-s*6,-66+e,.036)],.0185,.85,(.5,.95,1.,.80,.22))
for k,a in enumerate((139,153,167,181,195,209,222)): s=-1 if k%2 else 1; lock([(a,-30,.020),(a+s*3,-43,.024),(a-s*2,-55,.019),(a+s*2,-64,.015),(a+s*8,-70,.024)],.0120,.85,(.5,1.,.95,.7,.16))
# ---- each big wave splits: a slimmer strand rides along it and leaves on its own, so nothing reads as a wrapped band
r_=np.random.default_rng(21)
for c,s_,n,w,h,t in list(L):
    W0=w.max()
    if W0<.018: continue
    for sg in ((-1,1) if W0>.022 else (r_.choice([-1,1]),)):
        a,b=r_.uniform(.10,.28),r_.uniform(.86,1.0); q=np.linspace(a,b,120); I=lambda x:np.stack([np.interp(q,t,x[:,k]) for k in range(3)],-1); u=np.linspace(0,1,120); spread=r_.uniform(.55,.80)+r_.uniform(.35,.85)*u**2.2; lift=.30*W0*np.sin(np.pi*np.minimum(u*1.2,1))**.8+r_.uniform(.004,.013)*u**3
        c2=I(c)+I(s_)*(sg*W0*spread)[:,None]+I(n)*lift[:,None]; d=np.gradient(c2,axis=0); d/=np.linalg.norm(d,axis=1,keepdims=True); n2=I(n); n2-=d*(n2*d).sum(1,keepdims=True); n2/=np.linalg.norm(n2,axis=1,keepdims=True); L.append((c2,np.cross(d,n2),n2,W0*r_.uniform(.36,.50)*np.interp(u,[0,.25,.6,.85,1],[.4,1,.9,.55,.10]),.85,u))
# ---- loose ends: a few forelocks on the brow, and flicks that break the outline
TP=(.5,1.,.85,.5,.08)
lock([(9,24,.034),(0,31,.056),(-12,27,.054),(-21,17,.034),(-25,9,.017),(-22,3,.013),(-16,3,.018)],.0095,.8,TP)
lock([(-6,24,.034),(-16,28,.048),(-27,21,.040),(-34,11,.022),(-37,4,.013),(-34,-1,.016)],.0085,.8,TP)
for a,e,da,de,o in((-62,32,-15,-18,.050),(-80,46,-18,-17,.054),(-90,20,-15,-15,.042),(-104,40,-16,-15,.056),(-110,10,-13,-14,.040),(64,32,14,-17,.048),(84,44,17,-17,.052),(94,17,14,-14,.040),(108,34,15,-15,.052),(114,6,12,-14,.038),(-122,-14,-9,-16,.040),(124,-16,9,-16,.040),(-134,28,-10,-15,.066),(134,30,10,-15,.066),(-150,4,-9,-15,.062),(150,2,9,-15,.062),(-132,-38,-7,-14,.036),(132,-40,7,-14,.036),(168,14,8,-15,.066),(-158,48,-8,-15,.066),(26,56,-22,8,.060)):
    lock([(a,e,o*.8),(a+da*.5,e+de*.55,o),(a+da,e+de*.95,o+.003),(a+da*1.45,e+de*1.05,o+.015),(a+da*1.8,e+de*.66,o+.032)],.0120,.85,(.5,1.,.9,.55,.10))
def lockd(p):
    """distance to every lock, plus where on it (across, along)"""
    D=np.full((len(L),len(p)),9.);A=np.zeros_like(D);B=np.zeros_like(D)
    for i,(c,s,n,w,h,t) in enumerate(L):
        ix=np.nonzero(((p>c.min(0)-.05)&(p<c.max(0)+.05)).all(1))[0]
        if not len(ix): continue
        r,j=cKDTree(c).query(p[ix]); q=p[ix]-c[j]; a=(q*s[j]).sum(1); b=(q*n[j]).sum(1); e=(q*np.cross(s[j],n[j])).sum(1); W=w[j]; H=np.minimum(W*h,.0185); k=np.sqrt((a/W)**2+(b/H)**2+(e/W)**2); D[i,ix]=np.where(k>1e-3,(k-1)*r/np.maximum(k,1e-3),-H); A[i,ix]=a/W; B[i,ix]=t[j]
    return D,A,B
HL_A=[0,20,38,50,62,74,88,104,118,150,180]; HL_E=[20,20,18,11,3,-4,-3,-28,-56,-66,-67]
def shell(p):
    q=p-C; q_z=p[...,2]; k0=np.linalg.norm(q/RS,axis=-1); k1=np.linalg.norm(q/RS**2,axis=-1)+1e-9; d=k0*(k0-1)/k1; a=np.degrees(np.abs(np.arctan2(q[...,0],-q[...,1]))); r=np.linalg.norm(q,axis=-1)+1e-9; e=np.degrees(np.arcsin(np.clip(q[...,2]/r,-1,1))); lo=np.interp(a,HL_A,HL_E); up=e-lo
    q=st(95,120,a)*st(-6,-26,e); d=d*(1-q)+body(p)*q
    return d-(.003+(.016+.013*st(62,88,a)*st(178,150,a))*st(0,24,up)+.012*st(35,60,e)+.007*st(95,130,a)*st(-20,10,e)+.006*st(12,30,up)*st(100,60,a)+.010*q*st(-62,-40,e)-.004*q), (1-st(112,134,a))*(-np.radians(up)*r)+st(112,134,a)*np.maximum(-np.radians(np.maximum(up,-1)+0)*0+(C[2]-.103-.010*np.cos(np.radians(180-a)*2.2)-q_z),-.05)
def field(p):
    D,_,_=lockd(p); s,c=shell(p); d=smax(s,c,.006)
    for i in range(len(L)): d=np.where(D[i]<.05,smin(d,D[i],.0020),d)
    return d
lo,hi,h=np.array([-.17,-.205,C[2]-.20]),np.array([.17,.175,C[2]+.17]),.0026
ax_=[np.arange(a,b+h,h) for a,b in zip(lo,hi)]; g=np.stack(np.meshgrid(*ax_,indexing='ij'),-1); d=np.concatenate([field(q) for q in np.array_split(g.reshape(-1,3),8)]).reshape(g.shape[:3])
v,t,_,_=marching_cubes(d,0,spacing=(h,)*3); v=v+lo; t=t[:,::-1]
# drop what sits inside the head and any loose crumb
ins=body(v)<-.0075; t=t[~ins[t].all(1)]
import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components as cc
n,lab=cc(sp.coo_matrix((np.ones(len(t)*2),(np.r_[t[:,0],t[:,1]],np.r_[t[:,1],t[:,2]])),(len(v),)*2)); big=np.argmax(np.bincount(lab[t[:,0]])); t=t[lab[t[:,0]]==big]; u=np.unique(t); m=np.zeros(len(v),int); m[u]=np.arange(len(u)); v,t=v[u],m[t]
A_=sp.coo_matrix((np.ones(len(t)*6),(np.r_[t[:,0],t[:,1],t[:,2],t[:,1],t[:,2],t[:,0]],np.r_[t[:,1],t[:,2],t[:,0],t[:,0],t[:,1],t[:,2]])),(len(v),)*2).tocsr(); A_.data[:]=1; A_=sp.diags(1/np.asarray(A_.sum(1)).ravel())@A_
for _ in range(3): v=.5*v+.5*(A_@v)
t=np.array(outward(v,t.tolist()))
D,A,B=lockd(v); i=D.argmin(0); R_=np.arange(len(v)); near=D[i,R_]; a,b=A[i,R_],B[i,R_]; on_=st(.010,.002,near); srt=np.sort(D,axis=0); groove=st(.0065,.0,srt[1]-srt[0])*on_
rnd=np.random.default_rng(4).random((len(L),3)); ph=rnd[i,0]*6; w=np.arcsin(np.clip(a,-1,1)); st1=.5+.5*np.cos(w*7+ph+1.2*np.sin(b*4+ph)); st2=.5+.5*np.cos(w*17+ph*3+1.6*np.sin(b*5)); strand=(.45*st1+.55*st2)*on_+.5*(1-on_)
no=np.zeros_like(v); fn=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); [np.add.at(no,t[:,k],fn) for k in range(3)]; no/=np.linalg.norm(no,axis=1,keepdims=True)+1e-12
fade=st(1.,.86,b)*st(1.,.75,np.abs(a)); hv_=v+no*((strand-.5)*.0026*on_*fade-.0022*groove)[:,None]
pickle.dump(dict(v=v,hi=hv_,f=t,col=np.c_[strand*on_+.35*(1-on_),b,groove,rnd[i,1]]),open('hair.pkl','wb')); print('waves',len(L),'faces',len(t),'box',v.min(0).round(3),v.max(0).round(3))
