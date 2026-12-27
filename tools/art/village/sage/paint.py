# Stage 4: paints his one sheet by where each point lies on him. Original brushwork in numpy.  python paint.py OUT_DIR
import sys, json, numpy as np; from scipy.ndimage import gaussian_filter as gf, distance_transform_edt as edt, median_filter as mf; from PIL import Image
OUTD=sys.argv[1]; Z=np.load('maps.npz'); L=json.load(open('look.json')); T=2048; R=np.random.default_rng(8); C=lambda *c:np.array(c,float)/255
P,N,A=Z['P'].astype(float),Z['N'].astype(float),Z['A'].astype(float); on=np.abs(P).sum(-1)>1e-6; st=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1)); G=lambda x,s:np.exp(-(x/s)**2)
i=edt(~on,return_distances=False,return_indices=True); P,N,A=(q[i[0],i[1]] for q in(P,N,A)); ao=gf(mf(A[...,0],5),1.0)
def mix(a,b,t): t=np.clip(t,0,1)[...,None]; return a*(1-t)+b*t
def nz(s): a=gf(R.standard_normal((T,T)),s,mode='wrap'); return a/a.std()
f1=sum(nz(60/2**k)*.55**k for k in range(4)); f2=nz(9)+.5*nz(4); fine=nz(1.0); slub=gf(R.standard_normal((T,T)),(.6,9)); slub/=slub.std(); slubv=gf(R.standard_normal((T,T)),(9,.6)); slubv/=slubv.std()
Y,X=np.mgrid[0:T,0:T]; RC=L['RC']; reg=lambda n:(slice(RC[n][1],RC[n][1]+RC[n][3]),slice(RC[n][0],RC[n][0]+RC[n][2])); m={n:np.zeros((T,T),bool) for n in RC}
for n in RC: m[n][reg(n)]=1
col=np.zeros((T,T,3))+.4; h=np.zeros((T,T)); full=lambda c:np.broadcast_to(c,(T,T,3)); q=(P-np.array(L['HD']))@np.array(L['Rh']); x,y,z=q[...,0],q[...,1],q[...,2]; ax=np.abs(x)
# ---- skin: sun-browned and old
s=mix(full(C(186,122,80)),C(150,90,56),.26*st(.2,2,f1)+.14*st(.4,2,f2)); s=mix(s,C(212,150,106),.24*st(.2,2,-f1)); s=mix(s,C(142,88,58),.20*(fine>1.9))
E=L['eyes']['l'][0]; ER=L['eyes']['l'][1]; ex,ez=ax-E[0],z-E[2]; dE=np.sqrt(ex**2+(y-E[1])**2+ez**2); face=m['head']&(y<-.03)
f=s; f=mix(f,C(190,98,68),face*(.34*G(np.hypot(ax-.045,z-E[2]+.036),.020)+.30*G(np.hypot(ax,z+.009),.014)*(y<-.12)))
f=mix(f,C(222,162,118),face*(.38*G(np.hypot(ax*.7,z-E[2]-.055),.026)+.35*G(ax,.0045)*st(E[2]-.030,E[2]-.018,z)*st(E[2]+.02,E[2]+.004,z)*(y<-.11)+.25*G(np.hypot(ax-.048,z-E[2]+.024),.012)))
f=mix(f,C(128,74,50),face*(.55*G(np.hypot(ex*.75,ez-.0145),.0085)+.42*G(np.hypot(ex+.017,ez-.004),.008)+.42*G(np.hypot(ex*.7,ez+.0145),.007)))
line=np.zeros((T,T))                                                                                                  # brow lines, laughing lines, the fold beside the nose
for k,(zz,b) in enumerate(((.044,.0030),(.055,.0038),(.066,.0030))): line+=.62*G(z-E[2]-zz-b*np.sin(ax*52+k)-.0016*np.sin(x*90+k*2),.0013)*st(.052,.036,ax)
for a_ in(-.42,-.05,.32): d=(ex-.0195)*np.sin(a_)*-1+(ez-.001)*np.cos(a_); line+=.62*G(d,.0011)*st(.016,.021,ex)*st(.038,.028,ex)
fold=(z-(-.010))+1.55*(ax-.019); line+=.70*G(fold/1.85,.0017)*st(-.045,-.030,z)*st(-.002,-.012,z)*(ax>.016); line+=.45*G(ex*.35+ez+.0125+.0030*np.cos(ex*120),.0011)*st(.017,.010,np.abs(ex))
line=np.clip(line,0,1)*face; f=mix(f,C(112,62,42),line*.75); h-=line*1.7
ld=dE-ER; f=mix(f,C(104,56,42),st(.0024,.0006,ld)*face*.55); up=st(-.004,.0025,ez); f=mix(f,C(40,24,18),st(.0026,.0013,ld)*up*face*.92); f=mix(f,C(84,46,34),st(.0016,.0006,ld)*(1-up)*face*.7); f=mix(f,C(92,50,34),face*G(ld-.0062,.0012)*st(.003,.008,ez)*st(.024,.015,np.abs(ex))*.8)
# white hair begins softly: the hairline, the temples, under the beard and the brows
az=np.degrees(np.abs(np.arctan2(x,-(y-.012)))); e_=np.array([0,.012,0]); top=float(z[m['hair']].max()); cz=.160-.098+.002; el=np.degrees(np.arcsin(np.clip((z-cz)/(np.sqrt(x**2+(y-.012)**2+(z-cz)**2)+1e-9),-1,1))); low=np.interp(az,[0,25,45,62,75,95,115,140,180],[31,30,24,10,-6,2,-30,-44,-46]); f=mix(f,C(214,206,194),m['head']*st(-5,3,el-low+2.2*nz(3))*.9)
jw=np.interp(ax,[0,.022,.042,.056,.064,.070],[-.052,-.050,-.040,-.022,.006,.034]); f=mix(f,C(214,206,194),face*st(.010,-.004,z-jw+.002*nz(3))*st(.09,.05,y)*(z>-.12)*.75); f=mix(f,C(178,92,74),face*G(np.hypot(ax*.42,z+.049),.0052)*(y<-.10)*.8)
b=m['head']; col[b]=f[b]; b=m['body']; limb=mix(s,C(150,82,56),.20*st(0,1.6,f2)); limb=mix(limb,C(206,150,112),.25*st(.3,.9,N[...,2])*0); col[b]=limb[b]; h+=(m['head']|m['body'])*.10*fine
# ---- the saffron cloth, a deep border along its edges; the off-white dhoti with a thin one
Px,Py,Pz=P[...,0],P[...,1],P[...,2]; weave=np.sin(X*np.pi/1.5)*np.sin(Y*np.pi/1.5); nn=N*2-1; crest=gf(nn[...,2],1.5)
r=mix(full(C(222,112,34)),C(176,70,22),.22*st(.2,2,f1)+.16*st(.5,2.2,slub)+.16*st(.5,2.2,slubv)); r=mix(r,C(240,150,62),.22*st(.2,2,-f1)+.10*st(.7,2.2,-slub))
e1=np.where(Py<.05,(Pz-.02*np.sin(Px*9))-(.475+.98*(Px+.02)),Pz-(.505+.86*(Px+.02)))*.70; bd=lambda e,a,w:st(w,w*.55,np.abs(e-a))
r=mix(r,C(132,34,28),bd(e1,-.030,.0125)*.92); r=mix(r,C(226,176,84),(bd(e1,-.0125,.0022)+bd(e1,-.0475,.0022))*.9); dots=(np.sin((Px*.71+Pz*.70)*2*np.pi/.019)>.35)*bd(e1,-.030,.0042); r=mix(r,C(226,176,84),dots*.85)
b=m['robe']; col[b]=r[b]; h+=b*(.30*weave+.35*slub+.35*slubv)
d=mix(full(C(232,214,182)),C(196,166,126),.12*st(.3,2,f1)+.16*st(.6,2.2,slub)+.16*st(.6,2.2,slubv)); d=mix(d,C(246,234,208),.2*st(.3,2,-f1)); b=m['dhoti']; col[b]=d[b]; h+=b*(.30*weave+.35*slub+.35*slubv)
# ---- hair and beard: grey in the parts, white on the crests, a little yellow with age
strand=nz(.8); w=mix(full(C(226,220,208)),C(150,142,134),.55*st(.98,.72,crest)+.10*st(.5,2,strand)); w=mix(w,C(248,245,238),.55*st(.93,1.,crest)*st(-.5,1,f2)); w=mix(w,C(214,196,164),.22*st(.0,1.6,f1))
for n in('hair','beard','brows'): col[m[n]]=w[m[n]]
tie=m['hair']&(np.abs(z-(cz+.108-.018))<.0085)&(np.hypot(x,y-.046)<.046); col=mix(col,C(196,86,30),gf(tie.astype(float),1.2)*(m['hair'])*.9); col[m['beads']]=C(104,52,30); col[m['beads']]*=(1+.10*nz(6)[m['beads']])[:,None]
# ---- shade, warm in the depths
a=np.clip(ao,0,1); lo=np.where(m['head'],.50,np.where(m['body'],.50,np.where(m['hair']|m['beard']|m['brows'],.58,.46))); a=np.maximum(a,lo); a[m['beads']]=1; sh=np.stack([1-(1-a)*k for k in(.60,.76,.86)],-1); col=col*sh
fold=(1-.20*st(.96,.66,crest)); k=m['robe']|m['dhoti']; col[k]*=fold[k][:,None]
# ---- eyes, looked at from the front: brown, bright, a little hooded
for cx in(1536+128,1792+128):
    v0=1500; yy,xx=np.mgrid[v0:v0+256,cx-128:cx+128]; u,v=(xx-cx)/122.,(v0+128-yy)/122.; r_=np.hypot(u,v); s_=1 if cx<1800 else -1; rr=np.hypot(u+.02*s_,v+.02); mx=lambda a,b,t:a*(1-np.clip(t,0,1)[...,None])+b*np.clip(t,0,1)[...,None]; e=np.broadcast_to(C(228,214,198),(256,256,3))*(1-.24*st(.45,1.,r_))[...,None]; e=mx(e,C(196,128,108),.4*st(.62,1.,np.abs(u))); I=.54; ir=mx(np.broadcast_to(C(58,32,20),(256,256,3)),C(118,72,40),st(.42,.22,rr)*.8); ir=mx(ir,C(28,17,12),st(I*.78,I,rr)); ir=mx(ir,C(158,104,60),.42*G(np.hypot(u+.02*s_,v+.24),.17)*(rr<I)); e=mx(e,ir,st(I+.012,I-.018,rr)); e=mx(e,C(9,6,5),st(.205,.175,rr)); e=e*(1-.66*st(.0,.5,v+.10*u*u))[...,None]; e=mx(e,C(255,252,246),st(.090,.055,np.hypot(u-.13,v-.16))); e=mx(e,C(255,240,220),.5*st(.05,.03,np.hypot(u+.17,v+.16))); col[v0:v0+256,cx-128:cx+128]=e
flat=np.zeros((T,T),bool); flat[1500:1756,1536:2048]=1; flat|=m['beads']; hs=gf(h,.45); gx=(np.roll(hs,-1,1)-np.roll(hs,1,1))*.5; gy=(np.roll(hs,-1,0)-np.roll(hs,1,0))*.5; k=np.where(m['robe']|m['dhoti'],.20,.45); n_=nn+np.stack([-gx*k,gy*k,0*gx],-1); n_/=np.linalg.norm(n_,axis=-1,keepdims=True)+1e-9; n_[flat]=[0,0,1]
sv=lambda q,n:Image.fromarray((np.clip(q,0,1)*255+.5).astype('uint8')).save(f'{OUTD}/{n}.png'); sv(col,'sage_paint'); sv(n_*.5+.5,'sage_form'); print('painted')
