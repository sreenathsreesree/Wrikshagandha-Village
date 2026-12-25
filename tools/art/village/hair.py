"""Hair as one even shell, cut cleanly at the hairline."""
from sculpt import *
from skimage.measure import marching_cubes
def hair(F,L,H,S,hc,style,streak):
    """one even shell over the skull, cut cleanly by a smooth face shape so the hairline has a real edge"""
    A=lambda *v:np.array(v)*S
    def skull(p):
        d=ell(p,L(0,.008,.03),A(.083,.095,.097)); return smin(d,ell(p,L(0,-.022,-.045),A(.056,.066,.070)),.05*S)
    def h(p):
        q=(p-H)/S; x,y,z=q[...,0],q[...,1],q[...,2]
        if style=="man":
            face=ell(p,L(0,-.112,-.030),A(.150,.110,.120)); face=smin(face,ell(p,L(0,-.05,-.075),A(.12,.085,.070)),.015*S)
        else: face=ell(p,L(0,-.110,-.020),A(.1635,.114,.114))
        away=st(.004,.030,face/S); top=st(.02,.115,z); a=np.arctan2(x,z+.02)
        if style=="man":
            t=.0060+.0125*top+.0030*st(.02,.09,y); g=np.sin(x*250+34*y+2.2*np.sin(y*46))*.0014*(.35+.65*top); part=.0034*np.exp(-((x+.034-.10*(y+.05))/.0045)**2)*st(.075,.105,z)*(y<.05)
            d=skull(p); d=smin(d,ell(p,L(0,.050,-.028),A(.066,.052,.058)),.03*S)
        else:
            t=.0080+.0050*top+.0030*st(.0,.08,y); g=np.sin(a*46+y*60)*.0013; part=.0048*np.exp(-(x/.0040)**2)*st(.070,.095,z)*st(.075,.045,y)
            d=skull(p); d=smin(d,ell(p,L(0,.055,-.030),A(.072,.058,.070)),.04*S)
        d=d-(t+g*away-part)*S
        d=smax(d,-face,.0042*S)
        d=smax(d,-(y+.90*z+.036)*S/1.345,.006*S)                                                   # nothing under the jaw
        for sx in(-1,1): d=smax(d,-ell(p,L(sx*.093,.006,-.016),A(.026,.027,.040)),.006*S)          # leave the ear free
        return d
    def col(v):
        k=.5+.5*np.sin(v@np.array([300,90,120.])); s=st(.0,.11,(v-H)[:,2]/S); return hc*(1+streak*s*k)[:,None] if streak>0 else mix(hc*.62,hc*1.32,.35+.65*k)
    F.sdf(h,H-S*np.array([.118,.112,.115]),H+S*np.array([.118,.150,.160]),.0023,col,"hair")

def curls(F,L,H,S,hc,seed=4):
    """Loose dark curls: a soft shell with short curled locks over it, longer at the crown and the nape."""
    r=np.random.default_rng(seed); A=lambda *v:np.array(v)*S; lo,hi=H-S*np.array([.128,.128,.120]),H+S*np.array([.128,.160,.170]); h=.0027; ax,g=grid(lo,hi,h)
    def skull(p): d=ell(p,L(0,.010,.032),A(.085,.097,.098)); return smin(d,ell(p,L(0,.050,-.040),A(.070,.056,.066)),.04*S)
    def face(p): return smin(ell(p,L(0,-.114,-.034),A(.142,.106,.112)),ell(p,L(0,-.050,-.082),A(.120,.082,.066)),.015*S)
    d=smax(skull(g)-.007*S,-face(g),.004*S); n=330; k=np.arange(n)+.5; z=1-2*k/n; a=np.pi*(1+5**.5)*k; dirs=np.c_[np.cos(a)*np.sqrt(1-z*z),np.sin(a)*np.sqrt(1-z*z),z]
    pts=project(skull,L(0,.012,.02)+dirs*.12*S,.006*S); nr=grad(skull,pts); nr/=np.linalg.norm(nr,axis=1,keepdims=True); m=face(pts)
    for q,nn,f in zip(pts,nr,m):
        rel=(q-H)/S
        if f<-.004 or rel[2]<-.088 or (rel[2]<-.045 and rel[1]<.030) or (abs(rel[0])>.074 and abs(rel[1]-.006)<.026 and rel[2]<.012): continue
        u=np.cross(nn,[.2,.1,1.]); u/=np.linalg.norm(u); w=np.cross(nn,u); a0=r.uniform(0,6.28); R=r.uniform(.0095,.0150)*S; big=(1.0+.35*max(rel[2],0)/.12); th=r.uniform(.0062,.0082)*S*big
        lock=[q+nn*(.004+.0065*math.sin(t*math.pi)*big)*S+R*(u*math.cos(a0+t*4.4)+w*math.sin(a0+t*4.4))+np.array([0,0,-.006*t])*S for t in np.linspace(0,1,6)]
        b0=np.floor((np.min(lock,0)-th*2-lo)/h).astype(int).clip(0); b1=np.ceil((np.max(lock,0)+th*2-lo)/h).astype(int)+1; sl=tuple(slice(i,j) for i,j in zip(b0,b1)); G=g[sl]
        if 0 in G.shape: continue
        d[sl]=smin(d[sl],chain(G,lock,[th*.75,th,th,th*.95,th*.8,th*.45],.002),.0032*S)
    d=smax(d,-(g[...,1]+.90*g[...,2]-(H[1]+.90*H[2])+.050*S)*1/1.345,.006*S)
    v,t,_,_=marching_cubes(d,0,spacing=(h,)*3); v=v+lo; sh=st(-.002,.014,skull(v)-.007*S)
    F.add(v,t[:,::-1],mix(hc*.45,hc*1.75,sh),"hair")
def beard(F,f,L,S,hc):
    """A short full beard that follows the jaw, clear of the lips, thinning to the cheek."""
    def b(p):
        q=(p-L(0,0,0))/S; x,y,z=np.abs(q[...,0]),q[...,1],q[...,2]; line=-.050+np.interp(x,[0,.030,.050,.066,.080],[.012,.0,.010,.034,.070]); d=f(p)-(.0050+.0030*st(-.06,-.10,z))*S+.0009*np.sin(p[...,0]*900+p[...,2]*260)*S
        d=smax(d,(z-line)*S,.004*S); d=smax(d,(y-.012)*S,.004*S); m=ell(q,(0,-.10,-.0665),(.0262,.040,.0130))*S; return smax(d,-m,.0025*S)
    lo,hi=L(-.10,-.125,-.135),L(.10,.03,.02); F.sdf(b,lo,hi,.0019*S,lambda v:mix(hc*.8,hc*1.5,.5+.5*np.sin(v@np.array([700,90,240.]))),"hair")
