# Paints both sheets by where each point lies on him. Original brushwork in numpy; palette read from the founder's sheet.
import numpy as np; from scipy.ndimage import gaussian_filter as gf; from PIL import Image
T=2048; R=np.random.default_rng(8); C=lambda *c:np.array(c,float)/255
M={k:np.load(f'm_{k}.npy') for k in('sP','sN','sA','sM','cP','cN','cA','cM')}; import json; K_=json.load(open('consts.json'))
from scipy.ndimage import distance_transform_edt as edt
for a in 'sc':                                             # points the bake missed take their nearest neighbour's value
    bad=np.abs(M[a+'P']).sum(-1)<1e-6; i=edt(bad,return_distances=True,return_indices=True); far=i[0]>40; ix=i[1]
    for k in [q for q in M if q[0]==a]:
        q=M[k][ix[0],ix[1]]; q[far]=0 if k[1]!='A' else 1; M[k]=q
    A_=M[a+'A'][...,0]; A_[A_<.02]=.85; from scipy.ndimage import median_filter as mf; M[a+'A']=np.repeat(gf(mf(A_,9),1.2)[...,None],3,-1)
st=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def mix(a,b,t): t=np.clip(t,0,1)[...,None]; return a*(1-t)+b*t
def nz(s,shape=(T,T)): a=gf(R.standard_normal(shape),s,mode='wrap'); return a/a.std()
def fbm(s,o=4): return sum(nz(max(s/2**i,.6))*.55**i for i in range(o))
G=lambda x,s:np.exp(-(x/s)**2)
def dtilt(x,y,z):
    AN,KN=K_['AN'],K_['KN']; q=np.abs(x); k=(np.clip(z,AN[2],KN[2])-AN[2])/(KN[2]-AN[2]); a=np.arctan2(y-(AN[1]+(KN[1]-AN[1])*k),q-(AN[0]+(KN[0]-AN[0])*k)); return (.034*(.5-.5*np.cos(a+.75))**1.4)*st(.52,.18,z)
# ================================================= skin sheet
P=M['sP']; x,y,z=P[...,0],P[...,1],P[...,2]; ax=np.abs(x); on=np.abs(P).sum(-1)>1e-6; ao=np.where(on,M['sA'][...,0],1); lips,nails,ears=[M['sM'][...,i] for i in range(3)]
E=np.array(K_['E']); ER=K_['ER']; MZ=1.5655
lm=(lips>.5)&(z>1.5); MZ=float(z[lm].mean()) if lm.any() else MZ; print('lips z',MZ, 'x',float(ax[lm].max()) if lm.any() else 0,'y',float(y[lm].min()) if lm.any() else 0)
SKIN=C(205,133,84); f1=fbm(60); f2=fbm(14); col=mix(np.broadcast_to(SKIN,(T,T,3)),C(178,106,64),.22*st(.2,2,f1)+.10*st(.4,2,f2)); col=mix(col,C(228,160,110),.22*st(.2,2,-f1))
head=z>1.38; face=head&(y<-.05)
col=mix(col,C(205,104,70),head*(.42*G(np.hypot(ax-.047,(z-1.602)*1.0),.022)*st(-.06,-.10,y)+.38*G(np.hypot(ax,(z-1.592)),.013)*(y<-.155)+.45*ears*.8))                     # cheeks, nose, ears
col=mix(col,C(232,168,118),head*(.45*G(np.hypot(ax*.8,z-1.690),.028)*(y<-.10)+.40*G(ax,.0042)*st(1.60,1.612,z)*st(1.655,1.64,z)*(y<-.14)+.30*G(np.hypot(ax-.050,z-1.618),.013)*(y<-.10)))                 # light on the brow, bridge, cheekbone
dE=np.sqrt((ax-E[0])**2+(y-E[1])**2+(z-E[2])**2); ez=z-E[2]; ex=ax-E[0]
col=mix(col,C(150,84,52),face*(.55*G(np.hypot(ex*.75,ez-.0145),.0085)+.40*G(np.hypot(ex+.017,ez-.004),.008)+.28*G(np.hypot(ex*.7,ez+.014),.0075)))                                                   # round the eyes
# stubble: jaw, chin, upper lip; soft where it ends, darker under the jaw
edge=np.interp(ax,[0,.022,.036,.050,.062,.072,.082],[MZ-.004,MZ-.006,MZ-.004,MZ+.004,MZ+.022,MZ+.050,MZ+.085]); jaw=st(edge+.007,edge-.012,z)*st(1.492,1.528,z+.35*np.maximum(0,-y-.10)*0+.10*np.clip(y+.10,0,.2))*(y<.012)*head; jaw*=1-.75*G(np.hypot(ax-.030,z-(MZ-.006)),.010)
mou=G(np.interp(ax,[0,.030,.040],[0,.0035,.012])+(z-(MZ+.0135)),.0062)*st(.036,.028,ax)*(y<-.13)*head*(.72+.28*st(.002,.006,ax)); soul=G(np.hypot(ax*.8,z-(MZ-.0165)),.0062)*(y<-.13)*head
hairs=nz(.55); hairs2=nz(.62); soft=nz(6); den=np.clip(jaw*.86+mou*1.05+soul*.55,0,1)*(1-lips*1.0); den=np.clip(den*(1+.10*soft),0,1); col=mix(col,C(96,62,44),den*.80); col=mix(col,C(44,28,22),den*(.48*st(.2,1.7,hairs)+.26*st(.4,1.8,hairs2)))
# lips
LP=mix(np.broadcast_to(C(182,98,72),(T,T,3)),C(150,66,50),.6*st(MZ+.001,MZ+.007,z)); LP=mix(LP,C(216,132,104),.45*G(np.hypot(ax*.5,z-(MZ-.0050)),.0035)); col=mix(col,LP,lips*.88*head); col=mix(col,C(84,34,26),head*(y<-.135)*G(z-MZ-.0010-3.2*ax**2,.0008)*st(.030,.024,ax)*.55)
# brows: strong, straight, thinning outward, drawn hair by hair
bx=(ax-.0105)/.0510; bc=E[2]+.0180+np.interp(bx,[0,.25,.5,.68,.85,1.05],[.0,.0022,.0044,.0050,.0030,-.0016]); bh=.0062*np.interp(bx,[-.06,.03,.22,.55,.80,1.03],[.40,.78,1.02,.88,.62,.12])
hl_=gf(R.standard_normal((T,T)),.55); hl_/=hl_.std(); fr=gf(R.standard_normal((T,T)),2.2); fr/=fr.std(); lean=np.interp(bx,[0,.25,.6,1],[1.25,.75,.25,-.05]); q_=(ax*np.cos(np.arctan(lean))*0+(z-lean*ax)); strokes=.5+.5*np.sin(q_*2*np.pi/.00135+1.2*fr)
br=st(1.20,.66,np.abs(z-bc)/np.maximum(bh,1e-5)+0.028*fr+.03*hl_)*st(-.09,.02,bx+.02*fr)*st(1.08,.98,bx)*face*(y<-.09); col=mix(col,C(46,30,23),br*.90); col=mix(col,C(20,13,11),br*(.45+.40*strokes))
# lids
d=dE-ER; lid=st(.0024,.0006,d)*face; col=mix(col,C(120,62,44),lid*.5); up=st(-.004,.0025,ez); col=mix(col,C(24,14,11),st(.0030,.0017,d)*up*face*.97); col=mix(col,C(70,38,28),st(.0016,.0006,d)*(1-up)*face*.75); col=mix(col,C(96,50,34),face*G(d-.0068,.0011)*st(.004,.009,ez)*st(.022,.014,np.abs(ex))*.75)      # lash line, crease
# hairline and scalp
hl=np.interp(np.degrees(np.arctan2(ax,-(y+.012))),[0,22,40,55,66,78,95,180],[1.713,1.711,1.699,1.668,1.632,1.606,1.612,1.575]); col=mix(col,C(40,26,20),head*st(-.004,.007,z-hl+.0016*nz(3))*(1-ears)*.92)
# hands and feet: warmer knuckles and pads, pale nails
limb=~head&on; col=mix(col,C(190,104,68),limb*.22*st(.0,1.6,f2)); col=mix(col,C(226,166,132),limb*nails*.75)
a=np.clip(ao,0,1); a=np.where(head,a,np.maximum(a,.55)); sh=np.stack([1-(1-a)*k for k in(.55,.72,.80)],-1); col=col*sh
# eyes, painted flat from the front
for cx in(1792+128,1536+128):
    yy,xx=np.mgrid[1792:2048,cx-128:cx+128]; u,v=(xx-cx)/122.,(1920-yy)/122.; r=np.hypot(u,v); s=1 if cx>1900 else -1; rr=np.hypot(u+.02*s,v+.02); e=np.broadcast_to(C(236,224,210),(256,256,3))*(1-.22*st(.45,1.,r))[...,None]; e=mix(e,C(200,130,110),.35*st(.62,1.,np.abs(u))); th=np.arctan2(v,u); q=R.standard_normal(720); q=np.convolve(np.r_[q,q[:6]],np.ones(5)/5,'same')[:720]; fi=q[((th+np.pi)/(2*np.pi)*719).astype(int)]; I=.53
    ir=mix(np.broadcast_to(C(62,33,19),(256,256,3)),C(122,70,36),st(.42,.22,rr)*.7+.35*fi*.5); ir=mix(ir,C(30,17,11),st(I*.78,I,rr)); ir=mix(ir,C(160,96,50),.40*G(np.hypot(u+.02*s,v+.24),.16)*(rr<I)); e=mix(e,ir,st(I+.012,I-.018,rr)); e=mix(e,C(9,6,5),st(.205,.175,rr)); e=e*(1-.62*st(.05,.55,v+.10*u*u))[...,None]; e=mix(e,C(255,252,246),st(.085,.055,np.hypot(u-.13,v-.17))); e=mix(e,C(255,240,220),.55*st(.05,.03,np.hypot(u+.17,v+.16))); col[1792:2048,cx-128:cx+128]=e
sv=lambda q,n:Image.fromarray((np.clip(q,0,1)*255+.5).astype('uint8')).save(n)
def nrm(base,h,k):
    n=base*2-1; bad=np.abs(base).sum(-1)<1e-5; n[bad]=[0,0,1]; gx=(np.roll(h,-1,1)-np.roll(h,1,1))*.5; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*.5; n=n+np.stack([-gx*k,gy*k,0*gx],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True)+1e-9; return n*.5+.5
hs=.10*nz(1.0)*(1-lips)*on+den*.55*hairs*.5+br*strokes*1.2; hs[1792:,1536:]=0; sN=nrm(M['sN'].copy(),gf(hs,.5),.55); sN[1792:,1536:]=[.5,.5,1]
rough=np.where(on,.62-.10*lips-.06*G(ax,.012)*face+.10*den,.6); rough[1792:,1536:]=.12
sf=on.copy(); sf[1792:,1536:]=1; ix=edt(~sf,return_distances=False,return_indices=True); col=col[ix[0],ix[1]]; sv(col,'hero_skin.png'); sv(sN,'hero_skin_n.png'); sv(np.stack([np.ones((T,T)),rough,np.zeros((T,T))],-1),'hero_skin_r.png')
# ================================================= cloth sheet
P=M['cP']; x,y,z=P[...,0],P[...,1],P[...,2]; on=np.abs(P).sum(-1)>1e-6; ao=np.where(on,M['cA'][...,0],1); c=np.zeros((T,T,3))+.4; h=np.zeros((T,T)); ro=np.full((T,T),.92); Y,X=np.mgrid[0:T,0:T]
wv=np.sin(X*np.pi/1.5)*np.sin(Y*np.pi/1.5); slub=gf(R.standard_normal((T,T)),(.6,9),mode='wrap'); slub/=slub.std(); slubv=gf(R.standard_normal((T,T)),(9,.6),mode='wrap'); slubv/=slubv.std(); f1=fbm(50); f2=fbm(9)
def linen(base,dark,light,check=0):
    q=mix(np.broadcast_to(base,(T,T,3)),dark,.10*st(.3,2,f1)+.17*st(.6,2.2,slub)+.17*st(.6,2.2,slubv)); q=mix(q,light,.20*st(.3,2,-f1)+.12*st(.8,2.2,-slub)); q=q*(1+.022*wv)[...,None]
    if check: g=np.maximum(st(.82,.98,np.abs(((X/check)%1)*2-1)),st(.82,.98,np.abs(((Y/check)%1)*2-1))); q=mix(q,dark,g*(.17+.07*slub.clip(-1,1)))
    return q
K=linen(C(233,205,168),C(190,150,106),C(247,226,194),30); hK=.35*wv+.35*slub+.35*slubv
H=linen(C(228,196,156),C(182,140,98),C(244,220,186)); reg=lambda r:(slice(r[1],r[1]+r[3]),slice(r[0],r[0]+r[2]))
RC=dict(shawl=(0,1188,400,860),pleat=(404,1188,150,860),collar=(1184,870,864,70),cuff_l=(1184,945,430,100),cuff_r=(1618,945,430,100),placket=(1184,1050,300,40),strap=(1184,1096,430,80),sole=(1618,1050,120,120),bracelet=(1742,1050,60,120),button=(1806,1050,60,120),fringe=(1870,1050,60,120),hair=(558,1188,1490,860),hairbase=(1934,1050,110,120))
def uvof(r): x0,y0,w,hh=r; return (X[reg(r)]-x0)/w,(Y[reg(r)]-y0)/hh
c[:1184,:1184]=K[:1184,:1184]; c[:868,1184:]=H[:868,1184:]; h[:1184]=hK[:1184]
k=(X<1184)&(Y<1184)&on; stitch=k&(np.abs(z-.668)<.0011); c[stitch]*=.80; h[stitch]-=1.2; c=mix(c,C(196,150,104),k*.35*st(.74,.655,z)*st(-.5,1.5,f1)); d_=(X>=1184)&(Y<868)&on; c=mix(c,C(176,128,84),d_*.35*st(.26,.15,z)*st(-1.,1.2,f1)); hz=z-dtilt(x,y,z)-K_['DHEM']; hem=d_&((np.abs(hz-.015)<.0017)|(np.abs(hz-.0215)<.0008)); c=mix(c,C(168,62,38),hem*.75)
for n in('collar','cuff_l','cuff_r','placket'):
    r=reg(RC[n]); c[r]=K[r]*1.01; h[r]=hK[r]; u,v=uvof(RC[n]); e=np.minimum(v,1-v) if n!='placket' else np.minimum(u,1-u); q=np.abs(e-(.13 if n!='placket' else .14))<(.022 if n!='placket' else .03); dash=(((X if n!='placket' else Y)[r]//5)%3)>0; c[r]=np.where((q&dash)[...,None],c[r]*.72,c[r]); h[r]=h[r]-1.4*(q&dash)
u,v=uvof(RC['pleat']); r=reg(RC['pleat']); c[r]=H[r]; h[r]=hK[r]
for q,w,cc in((.62,.030,C(160,50,32)),(.72,.022,C(150,44,30)),(.82,.030,C(160,50,32))): c[r]=mix(c[r],cc,st(w,w*.6,np.abs(u-q))*(.88+.1*slubv[r].clip(-1,1)))
# the shoulder cloth: rust cotton, dark lines along it, cream bands across both ends
u,v=uvof(RC['shawl']); r=reg(RC['shawl']); rib=np.sin(X[r]*np.pi/2.2); q=mix(np.broadcast_to(C(172,76,44),v.shape+(3,)),C(118,42,26),.30*st(.2,2,slubv[r])+.22*st(.2,2,f1[r])+.12*(rib<0)); q=mix(q,C(204,108,68),.28*st(.4,2,-slubv[r])+.15*st(.6,2,slub[r]))
for a,w in((.055,.012),(.10,.006),(.33,.007),(.50,.012),(.545,.005),(.70,.007),(.90,.006),(.945,.012)): q=mix(q,C(74,26,20),.85*st(w,w*.5,np.abs(u-a)))
e=np.minimum(v,1-v)
for a,w,k_ in((.052,.0050,.9),(.064,.0022,.8),(.098,.0085,.95),(.114,.0022,.8),(.128,.0060,.95),(.140,.0020,.8)): t=st(w,w*.7,np.abs(e-a)); q=mix(q,C(226,184,128),t*(k_-.22*(np.sin(X[r]*np.pi/2.)>.3)))
c[r]=q; h[r]=.5*rib+.5*slubv[r]+.3*slub[r]
r=reg(RC['fringe']); c[r]=mix(np.broadcast_to(C(158,64,38),(120,60,3)),C(100,34,24),.5*st(0,1.5,nz(1.5)[r]))
u,v=uvof(RC['strap']); r=reg(RC['strap']); q=mix(np.broadcast_to(C(112,66,40),v.shape+(3,)),C(66,36,22),.45*st(0,2,f2[r])+.55*st(.18,.02,np.minimum(u*0+np.minimum(v,1-v),1))); q=mix(q,C(150,96,60),.30*st(.3,2,-f2[r])); s_=np.minimum(u,1-u); q=mix(q,C(150,104,66),st(.022,.010,np.abs(s_-.075))*.40); c[r]=q; h[r]=.8*f2[r]; ro[r]=.86
r=reg(RC['sole']); c[r]=mix(np.broadcast_to(C(84,48,30),(120,120,3)),C(52,29,18),.5*st(0,2,f2[r])); ro[r]=.7
r=reg(RC['bracelet']); u,v=uvof(RC['bracelet']); c[r]=mix(np.broadcast_to(C(78,42,26),(120,60,3)),C(38,20,14),.6*(np.sin((u*3+v*40)*np.pi)>.2)); ro[r]=.6
r=reg(RC['button']); c[r]=C(112,66,38); ro[r]=.4
# hair: painted from the sculpted strands: dark in the parts, warm on the crests, lighter toward the ends
r=reg(RC['hair']); sd,al,gr=[M['cM'][r][...,i] for i in range(3)]; hx,hy,hz_=x[r],y[r],z[r]; fine=gf(R.standard_normal((T,T)),1.0,mode='wrap')[r]; fine/=fine.std()
q=mix(np.broadcast_to(C(54,35,27),sd.shape+(3,)),C(27,18,14),.75*st(.50,.12,sd)); q=mix(q,C(118,78,53),.62*st(.52,.98,sd)*(.45+.55*st(1.60,1.76,hz_))); q=mix(q,C(98,64,43),.20*st(.62,.95,al)*st(.4,.9,sd)); q=mix(q,C(20,13,11),.80*st(.25,1.,gr)); q=q*(1+.03*fine.clip(-2,2))[...,None]; c[r]=q; h[r]=0; ro[r]=.74
heal=(Y<1184)&(X<1184)&on&(np.linalg.norm(P-np.array([.100,-.155,.705]),axis=-1)<.034); a=np.clip(ao,0,1); a=np.maximum(a,gf(heal.astype(float),5)*.97)
for n in('collar','cuff_l','cuff_r','placket'): a[reg(RC[n])]=np.maximum(a[reg(RC[n])],.90 if n=='collar' else .55)
a[reg(RC['pleat'])]=np.maximum(a[reg(RC['pleat'])],.72); a[reg(RC['strap'])]=np.maximum(a[reg(RC['strap'])],.7); a=np.maximum(a,.42); kd=on&((Y<1184)); a=np.where(kd,np.maximum(a,.66),a); hr=np.zeros((T,T),bool); hr[reg(RC['hair'])]=1; sh=np.stack([1-(1-a)*k for k in(.62,.74,.82)],-1); c=np.where(hr[...,None],c,c*sh)
# folds painted a touch deeper, crests a touch lighter, as in the drawing
for n in('strap','sole','bracelet'): M['cN'][reg(RC[n])]=[.5,.5,1]
N_=M['cN']*2-1; kr=(Y<1184)&~((X>=1184)&(Y>=868)); B_=gf(np.where(on[...,None],N_,[0,0,1]),(6,6,0)); B_/=np.linalg.norm(B_,axis=-1,keepdims=True)+1e-9; odd=gf(((N_*B_).sum(-1)<.80).astype(float)*(kr&on),2.0)*3; M['cN']=mix(M['cN'],B_*.5+.5,odd)     # stray marks from folded cloth
spot=kr&on&(np.linalg.norm(P-np.array([.100,-.155,.705]),axis=-1)<.030); print('healed',spot.sum()); wh=gf(spot.astype(float),5); B2=gf(np.where(on[...,None],N_,[0,0,1]),(22,22,0)); B2/=np.linalg.norm(B2,axis=-1,keepdims=True)+1e-9; M['cN']=mix(M['cN'],B2*.5+.5,np.clip(wh*1.6,0,1)); a=np.maximum(a,np.clip(wh*1.6,0,1)*.97)
md=np.stack([mf(M['cN'][:1184,:1184,i],9) for i in range(3)],-1); tk=(np.abs(md-M['cN'][:1184,:1184]).max(-1)>.05)&on[:1184,:1184]; M['cN'][:1184,:1184]=mix(M['cN'][:1184,:1184],md,np.clip(gf(tk.astype(float),1.2)*3,0,1))     # thin scratches
M['cN'][reg(RC['pleat'])]=gf(M['cN'][reg(RC['pleat'])],(3,1,0))
nn=M['cN']*2-1; flat=np.where(on,nn[...,2],1); c=c*(1-.16*st(.97,.72,flat)*(~hr))[...,None]
cN=nrm(M['cN'].copy(),gf(h,.45),.22); H2=M['cN'].copy(); cN[reg(RC['hair'])]=H2[reg(RC['hair'])]
for n in('fringe','button'): cN[reg(RC[n])]=[.5,.5,1]
full=np.zeros((T,T),bool); full[:1184,:1184]=on[:1184,:1184]; full[:868,1184:]=on[:868,1184:]
for n in RC:
    if n!='hairbase': full[reg(RC[n])]=on[reg(RC[n])] if n=='hair' else 1
ix=edt(~full,return_distances=False,return_indices=True); c=c[ix[0],ix[1]]; cN[~full]=[.5,.5,1]
sv(c,'hero_cloth.png'); sv(cN,'hero_cloth_n.png'); sv(np.stack([np.ones((T,T)),ro,np.zeros((T,T))],-1),'hero_cloth_r.png')
