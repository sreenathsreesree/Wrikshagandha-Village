"""The village slice's people, as sculpted for the game: the approved concept characters with their
arms lowered to a rigging pose. Tags name the pieces that build_people.py turns into game meshes."""
from sculpt import *
from hair import hair
ARM_DROP=math.radians(62); DIR=np.array([math.cos(ARM_DROP),0,-math.sin(ARM_DROP)])
SK=dict(new=lin("a67753"),newm=lin("966648"),old=lin("8c5f45"))
CREAM,INDIGO,MADDER,TURM,LEAF,MAROON=lin("ddcfb2"),lin("34506f"),lin("9a4630"),lin("c9973f"),lin("55703f"),lin("6e2b2a")
def braid(F,pts,r,c,n):
    P=np.array(pts,float); L=np.linspace(0,1,len(P)); 
    for k in range(n):
        t=k/(n-1); q=np.array([np.interp(t,L,P[:,i]) for i in range(3)]); rr=r*(1-.45*t); s=(-1)**k
        F.sdf(lambda p:ell((p-q-np.array([s*rr*.42,0,0]))@np.array([[math.cos(s*.6),0,math.sin(s*.6)],[0,1,0],[-math.sin(s*.6),0,math.cos(s*.6)]]),(0,0,0),(rr*.78,rr*.72,rr*1.25)),q-rr*2.1,q+rr*2.1,.0045,lambda v:c*(1+.25*np.sin(v@np.array([420*s,0,300.])))[:,None],"hair")
def lowered(S,upper,fore):
    """Elbows and wrists with the arms hanging a little out from the body (the pose they are rigged in)."""
    S=np.array(S,float); E=S+upper*DIR; W=E+fore*DIR; m=np.array([-1,1,1]); return tuple(E),tuple(E*m),tuple(W),tuple(W*m)
def hands(F,WL,WR,sk,size):
    F.tag='hand_l'; hand(F,WL,DIR,sk,size,.50,-1,(-.88,0,-.47)); F.tag='hand_r'; hand(F,WR,DIR*[-1,1,1],sk,size,.50,1,(.88,0,-.47))
def newcomer_woman():
    F=Fig(); H=np.array([0,-.012,1.520]); sk=SK["new"]; hc=lin("1b1311"); f,L=head(F,H,sk,hc,0,False,1.10)
    # hair: centre parting, soft volume, long braid over the right shoulder
    F.tag="hair"; hair(F,L,H,1.10,hc,"braid",.7); F.tag="braid"
    braid(F,[(0,.095,1.455),(.004,.112,1.40),(.008,.122,1.30),(.010,.112,1.18),(.012,.108,1.06),(.014,.122,.97)],.034,hc,23); F.tube([(.014,.122,.955),(.014,.122,.930)],.014,MADDER,"cloth"); F.sdf(lambda p:ell(p,(.014,.124,.890),(.017,.014,.040)),np.array([-.02,.09,.84]),np.array([.05,.16,.94]),.004,hc,"hair")
    # torso and sleeves (kurta)
    SL,SR=(0.118,.005,1.32),(-0.118,.005,1.32); EL,ER,WL,WR=lowered(SL,0.228,0.22)
    def body(p):
        d=ell(p,(0,.004,1.225),(.118,.086,.135)); d=smin(d,ell(p,(0,.004,1.055),(.104,.078,.12)),.07); d=smin(d,cap(p,SL,SR,.044,.044),.07)
        for sx in(-1,1): d=smin(d,ell(p,(sx*.050,-.056,1.210),(.052,.045,.052)),.035)
        return d
    def shirt(p):
        d=body(p)-.006; d=smin(d,cap(p,SL,EL,.046,.043),.035); d=smin(d,cap(p,SR,ER,.046,.043),.035); 
        d=smin(d,cap(p,EL,np.array(EL)+(np.array(WL)-EL)*.42,.043,.046),.02); d=smin(d,cap(p,ER,np.array(ER)+(np.array(WR)-ER)*.42,.043,.046),.02); d=smax(d,-ell(p,(0,-.105,1.385),(.040,.07,.075)),.010); d=smax(d,-cap(p,(0,0,1.39),(0,0,1.6),.050,.055),.008)
        return d+.0035*np.sin(p[...,2]*70+p[...,0]*38+3*np.sin(p[...,1]*20))*st(1.3,1.05,p[...,2])
    print_c=lin("e8dcc0")
    def kcol(v):
        c=np.tile(INDIGO,(len(v),1)); u=np.floor(v[:,0]/.034+v[:,2]/.034),np.floor(v[:,2]/.034-v[:,0]/.034); a=(v[:,0]/.034+v[:,2]/.034)-u[0]-.5; b=(v[:,2]/.034-v[:,0]/.034)-u[1]-.5; c=mix(c,np.tile(print_c,(len(v),1)),st(.034,.016,a*a+b*b))
        for E,W_ in((EL,WL),(ER,WR)):
            E=np.array(E);W_=np.array(W_); t=(v-E)@(W_-E)/((W_-E)@(W_-E)); n=np.linalg.norm(v-E-np.outer(t,W_-E),axis=1)<.075; c[n&(t>.32)&(t<.7)]=MADDER; c[n&(t>.285)&(t<.305)]=print_c
        g=st(.0022,-.0022,ell(v,(0,-.105,1.385),(.040+.017,.087,.075+.017)))*(v[:,1]<0); return mix(c,np.tile(MADDER,(len(v),1)),g)
    F.tag='torso'; F.sdf(shirt,np.array([-.44,-.17,.90]),np.array([.44,.14,1.42]),.0028,kcol,"cloth")
    for S_,E,W_,F.tag in((SL,EL,WL,'arm_l'),(SR,ER,WR,'arm_r')): E=np.array(E);W_=np.array(W_); F.sdf(lambda p:chain(p,[E+(W_-E)*.25,E+(W_-E)*.5,W_],[.040,.034,.0225],.02),np.minimum(E,W_)-.05,np.maximum(E,W_)+.05,.0045,sk,"skin")
    F.tag='neck'; F.sdf(lambda p:smin(cap(p,(0,.012,1.33),(0,.000,1.46),.045,.040),ell(p,(0,-.01,1.345),(.075,.055,.030)),.03),np.array([-.09,-.08,1.30]),np.array([.09,.08,1.47]),.0034,sk,"skin")
    hands(F,WL,WR,sk,.92)
    def kp(U,V,c):
        a=U*40; b=V*17; d=((a-np.floor(a)-.5)**2+((b+.5*(np.floor(a)%2))%1-.5)**2)<.020; c[d&(V<.86)]=print_c; return c
    F.tag='skirt'; skirt(F,1.075,.545,0,.106,.082,.205,.150,INDIGO,MADDER,.055,0,7,.013,.004,"cloth",kp,3,.85)
    for sx,F.tag in((-1,'leg_r'),(1,'leg_l')):                                                      # loose cotton trousers
        F.sdf(lambda p:chain(p,[(sx*.078,.005,.80),(sx*.083,-.004,.47),(sx*.088,.012,.115)],[.058,.076,.068],.05)+.0028*np.sin(p[...,0]*90+p[...,2]*14+sx),np.array([sx*.085-.11,-.11,.095]),np.array([sx*.085+.11,.11,.84]),.0055,lambda v:np.where((v[:,2]<.155)[:,None],CREAM*.72,CREAM),"cloth")
    F.tag='foot_r'; foot(F,(-.088,.012,0),sk,.95,-.10); F.tag='foot_l'; foot(F,(.088,.012,0),sk,.95,.10)
    # chunni on the left shoulder, front and back
    F.tag='shawl'; full=lambda p:smin(smin(body(p)-.009,cap(p,(0,.012,1.33),(0,0,1.46),.045,.040),.03),ell(p,(0,.004,.86),(.165,.125,.30)),.06)
    drape(F,full,[(.070,-.17,.80,1,0,0,.12),(.075,-.17,.98,1,0,0,.12),(.082,-.17,1.10,1,.0,0,.12),(.085,-.14,1.24,1,.0,0,.12),(.092,-.05,1.385,1,.0,-.25,.10),(.092,.05,1.39,1,0,-.25,.10),(.095,.12,1.25,1,0,0,.12),(.10,.13,1.0,1,0,0,.14),(.10,.135,.80,1,0,0,.15)],.12,.010,TURM,MADDER,.03,4,.007,"cloth",(50,90),.035)
    # cloth bag, strap across the chest
    F.tag='strap'; drape(F,full,[(-.105,-.03,1.385,0,1,0),(-.05,-.14,1.27,.6,0,.7),(.03,-.15,1.16,.6,0,.7),(.11,-.12,1.04,.6,0,.8),(.175,-.04,.93,.4,0,.9),(.205,.0,.86,.4,0,.9)],.035,.020,lin("b59a6b"),lin("7a4a30"),.006,0,0,"cloth",(8,60))
    drape(F,full,[(-.105,-.02,1.388,0,1,0),(-.05,.11,1.27,.6,0,.7),(.06,.12,1.10,.6,0,.7),(.17,.06,.95,.4,0,.9),(.205,.02,.86,.4,0,.9)],.035,.018,lin("b59a6b"),lin("7a4a30"),.006,0,0,"cloth",(8,60))
    def bag(p): q=p-np.array([.225,.012,.755]); k=np.abs(q)-np.array([.018,.085,.085]); return np.linalg.norm(np.maximum(k,0),axis=-1)+np.minimum(np.max(k,axis=-1),0)-.028+.0025*np.sin(q[...,2]*60+q[...,1]*42)
    F.tag='bag'; F.sdf(bag,np.array([.17,-.14,.59]),np.array([.32,.16,.88]),.005,lambda v:np.where((((v[:,2]>.775)&(v[:,2]<.795))|((v[:,2]>.80)&(v[:,2]<.806)))[:,None],MADDER,lin("c4ab7c")),"cloth")
    F.tag='head_d'; F.sdf(lambda p:ell(p,L(0,-.0985,.040),(.0052,.003,.0052)),L(0,-.0985,.040)-.008,L(0,-.0985,.040)+.008,.0012,lin("7d1d1c"),"eye")
    for sx in(-1,1): F.sdf(lambda p:ell(p,L(sx*.091,.004,-.040),(.0045,.0045,.0065)),L(sx*.091,.004,-.040)-.01,L(sx*.091,.004,-.040)+.01,.0016,lin("c79a3a"),"brass")
    return F
def newcomer_man():
    F=Fig(); H=np.array([0,-.012,1.625]); sk=SK["newm"]; hc=lin("17100e"); f,L=head(F,H,sk,hc,0,True,1.08)
    F.tag="hair"; hair(F,L,H,1.08,hc,"man",.6); F.tag="head_d"
    xs=np.linspace(-1,1,33); M=project(f,np.array([L(.0340*x,-.112,-.0480-.0098*abs(x)**1.6) for x in xs]),.0012); F.tube(M,[1.08*(.0009+.0046*(1-abs(x)**2.0)*(1-.30*math.exp(-(x/.09)**2))) for x in xs],hc,"hair",12)     # full moustache, tapering past the lip
    SL,SR=(0.146,.005,1.408),(-0.146,.005,1.408); EL,ER,WL,WR=lowered(SL,0.243,0.236)
    def shirt(p):
        d=ell(p,(0,.004,1.310),(.140,.096,.150)); d=smin(d,ell(p,(0,.004,1.10),(.124,.090,.16)),.09); d=smin(d,cap(p,SL,SR,.052,.052),.08); d=smin(d,cap(p,(-.03,.0,.97),(.03,.0,.97),.115,.115),.05); d=smax(d,.90-p[...,2],.01)
        for S_,E in((SL,EL),(SR,ER)): S_=np.array(S_);E=np.array(E); d=smin(d,cap(p,S_,S_+(E-S_)*.80,.052,.057),.03)
        d=smax(d,-ell(p,(0,-.108,1.470),(.026,.07,.095)),.008); d=smax(d,-cap(p,(0,0,1.475),(0,0,1.7),.053,.055),.008); return d+.0038*np.sin(p[...,2]*62+p[...,0]*34+3*np.sin(p[...,1]*18))*st(1.42,1.1,p[...,2])
    def scol(v): 
        c=np.tile(CREAM*1.04,(len(v),1)); c=c*(1-.05*(np.sin(v[:,0]*330)>.6))[:,None]; x_=np.abs(v[:,0]); c[(v[:,1]<0)&(x_<.0625)&(v[:,2]>np.interp(x_,[0,.020,.036,.050,.0625],[1.385,1.394,1.424,1.455,1.472]))]=sk; 
        return c
    F.tag='torso'; F.sdf(shirt,np.array([-.45,-.16,.87]),np.array([.45,.16,1.52]),.0032,scol,"cloth")
    from scipy.interpolate import PchipInterpolator as pc; F.tag='torso_d'
    half=np.array([(0,-.125,1.402),(.020,-.116,1.410),(.036,-.094,1.438),(.050,-.052,1.466),(.0625,.004,1.480),(.048,.052,1.490),(0,.070,1.494)]); k=np.r_[half,half[-2::-1]*[-1,1,1]]; t=np.linspace(0,len(k)-1,110); nb=lambda p:smin(shirt(p),cap(p,(0,.010,1.42),(0,.004,1.52),.056,.056),.012)
    F.tube(project(nb,np.stack([pc(np.arange(len(k)),k[:,q])(t) for q in range(3)],-1),.0015),.0056,CREAM*.86,"cloth",9)                               # stitched neckband
    for z in(1.345,1.312,1.279): q=project(shirt,np.array([[0,-.16,z]]),.0012)[0]; F.sdf(lambda p:ell(p,q,(.0068,.0034,.0068)),q-.01,q+.01,.0011,lin("6b4630"),"wood" if False else "cloth")
    for S_,E,W_,F.tag in((SL,EL,WL,'arm_l'),(SR,ER,WR,'arm_r')): S_=np.array(S_);E=np.array(E);W_=np.array(W_); F.sdf(lambda p:chain(p,[S_+(E-S_)*.55,E,E+(W_-E)*.4,W_],[.046,.041,.039,.026],.02),np.minimum(S_,W_)-.05,np.maximum(np.maximum(E,W_),S_*[1,1,.93])+.05,.0048,sk,"skin")
    F.tag='neck'; F.sdf(lambda p:smin(cap(p,(0,.012,1.42),(0,.002,1.56),.052,.049),ell(p,(0,-.01,1.44),(.08,.06,.03)),.03),np.array([-.09,-.08,1.39]),np.array([.09,.08,1.57]),.0034,sk,"skin")
    hands(F,WL,WR,sk,1.06)
    # checked lungi to the ankle
    def lp(U,V,c):
        a=(U*22)%1; b=(V*13)%1; k=(a<.16)|(b<.16); c[k]=lin("8a4a3a"); c[(a<.16)&(b<.16)]=lin("6e2f28"); c[((a>.5)&(a<.54))|((b>.5)&(b<.55))]=CREAM*.9; return c
    F.tag='skirt'; skirt(F,1.00,.13,0,.128,.104,.165,.135,INDIGO*.9,lin("8a4a3a"),.03,.012,6,.013,.004,"cloth",lp,5,.8)
    F.tag='foot_r'; foot(F,(-.09,.012,0),sk,1.08,-.10); F.tag='foot_l'; foot(F,(.09,.012,0),sk,1.08,.10)
    def torso(p): d=ell(p,(0,.004,1.310),(.140,.096,.150)); d=smin(d,ell(p,(0,.004,1.10),(.124,.090,.16)),.09); d=smin(d,cap(p,SL,SR,.052,.052),.08); return smin(d,cap(p,(-.03,.0,.97),(.03,.0,.97),.115,.115),.05)
    full=lambda p:smin(smin(torso(p)-.003,cap(p,(0,.012,1.42),(0,0,1.56),.052,.049),.03),ell(p,(0,.0,.80),(.150,.125,.30)),.05)
    def tw(sx): return [(sx,-.17,1.08,1,0,0),(sx,-.15,1.28,1,0,0),(sx*.98,-.05,1.480,1,0,-.2),(sx*.98,.05,1.485,1,0,-.2),(sx,.14,1.30,1,0,0),(sx,.15,1.12,1,0,0)]
    F.tag='shawl'; drape(F,full,tw(-.092),.100,.010,lin("b5583c"),CREAM,.022,3,.006,"cloth",(40,80),.03)
    F.tag='strap'; S1=[(.115,-.03,1.480,0,1,0),(.06,-.16,1.34,.6,0,.7),(-.03,-.17,1.20,.6,0,.7),(-.13,-.13,1.06,.6,0,.8),(-.19,-.04,.98,.4,0,.9),(-.205,.0,.90,.4,0,.9)]; drape(F,full,[(a,b,c,-d,e,g) for a,b,c,d,e,g in S1],.036,.022,lin("b59a6b"),lin("7a4a30"),.006,0,0,"cloth",(8,60))
    drape(F,full,[(.115,-.02,1.482,0,1,0),(.05,.13,1.34,-.6,0,.7),(-.07,.14,1.16,-.6,0,.7),(-.18,.06,1.0,-.4,0,.9),(-.205,.02,.90,-.4,0,.9)],.036,.018,lin("b59a6b"),lin("7a4a30"),.006,0,0,"cloth",(8,60))
    def bag(p): q=p-np.array([-.215,.060,.790]); k=np.abs(q)-np.array([.020,.092,.092]); return np.linalg.norm(np.maximum(k,0),axis=-1)+np.minimum(np.max(k,axis=-1),0)-.030+.0025*np.sin(q[...,2]*60+q[...,1]*42)
    F.tag='bag'; F.sdf(bag,np.array([-.30,-.08,.62]),np.array([-.13,.23,.93]),.005,lambda v:np.where((((v[:,2]>.815)&(v[:,2]<.836))|((v[:,2]>.842)&(v[:,2]<.848)))[:,None],MADDER,lin("c4ab7c")),"cloth")
    return F
def neighbour():
    F=Fig(); H=np.array([0,-.040,1.405]); sk=SK["old"]; hc=lin("8d857b"); f,L=head(F,H,sk,hc,2,False,1.08)
    F.tag="hair"; hair(F,L,H,1.08,hc,"bun",-1); F.tag="bun"
    b=H+np.array([0,.166,-.034]); F.sdf(lambda p:ell(p,b,(.052,.040,.050))+.0028*np.sin(np.arctan2((p-b)[...,0],(p-b)[...,2])*2+np.linalg.norm(p-b,axis=-1)*330),b-.07,b+.07,.0034,lambda v:mix(hc*.6,hc*1.3,.5+.5*np.sin(np.linalg.norm(v-b,axis=1)*330)),"hair")
    F.tag='bun_d'
    for k in range(19):                                                                              # jasmine round the bun
        a=math.pi*(k/18)*1.45-.225*math.pi; q=b+np.array([.056*math.cos(a),-.006,.054*math.sin(a)]); F.sdf(lambda p:ell(p,q,(.0085,.0085,.0075)),q-.012,q+.012,.0026,lin("f4efdf"),"cloth")
    SL,SR=(0.116,.005,1.2),(-0.116,.005,1.2); EL,ER,WL,WR=lowered(SL,0.208,0.202)
    def body(p):
        d=ell(p,(0,.000,1.105),(.126,.098,.130)); d=smin(d,ell(p,(0,.000,.93),(.132,.108,.13)),.08); d=smin(d,cap(p,SL,SR,.046,.046),.07)
        for sx in(-1,1): d=smin(d,ell(p,(sx*.056,-.070,1.085),(.056,.046,.052)),.035)
        return d
    def blouse(p):
        d=body(p)-.004
        for S_,E in((SL,EL),(SR,ER)): S_=np.array(S_);E=np.array(E); d=smin(d,cap(p,S_,S_+(E-S_)*.72,.046,.045),.03)
        d=smax(d,-ell(p,(0,-.10,1.275),(.052,.08,.065)),.010); d=smax(d,-cap(p,(0,0,1.265),(0,0,1.5),.056,.056),.008); return d
    def bcol(v):
        c=np.tile(MAROON,(len(v),1)); c[(v[:,2]<1.010)&(np.abs(v[:,0])<.155)]=sk
        for S_,E in((SL,EL),(SR,ER)): S_=np.array(S_);E=np.array(E); t=(v-S_)@(E-S_)/((E-S_)@(E-S_)); c[(np.abs(v[:,0])>.15)&(t>.80)&(np.linalg.norm(v-S_-np.outer(t,E-S_),axis=1)<.07)]=TURM
        return c
    F.tag='torso'; F.sdf(blouse,np.array([-.40,-.18,.80]),np.array([.40,.15,1.29]),.0032,bcol,"cloth")
    for S_,E,W_,T_ in((SL,EL,WL,'arm_l'),(SR,ER,WR,'arm_r')):
        F.tag=T_; S_=np.array(S_);E=np.array(E);W_=np.array(W_); pts=[S_+(E-S_)*.5,E,E+(W_-E)*.35,W_]; F.sdf(lambda p:chain(p,pts,[.043,.038,.036,.0235],.02),np.min(pts,0)-.055,np.max(pts,0)+.055,.0045,sk,"skin")
        d=(W_-E)/np.linalg.norm(W_-E)
        F.tag=T_+'_d'
        for k in range(7):
            q=W_-d*(.012+.0085*k); u=np.cross(d,[0,0,1.]) if abs(d[2])<.9 else np.cross(d,[0,1.,0]); u/=np.linalg.norm(u); w=np.cross(d,u); r=.0290+.0008*k; F.tube([q+r*(u*math.cos(a)+w*math.sin(a)) for a in np.linspace(0,2*np.pi,25)],.0032,lin("2f6b4a") if k not in(0,6) else lin("c79a3a"),"brass",6)
    F.tag='neck'; F.sdf(lambda p:smin(cap(p,(0,.004,1.20),(0,-.022,1.34),.047,.042),ell(p,(0,-.02,1.215),(.08,.06,.035)),.03),np.array([-.09,-.09,1.17]),np.array([.09,.07,1.35]),.0034,sk,"skin")
    hands(F,WL,WR,sk,.93)
    # handloom saree: pleated lower drape with a wide border
    chk=lin("6f8a4e")
    def sp(U,V,c): a=(U*48)%1; b_=(V*17+.3)%1; k=np.maximum(st(.10,.04,np.abs(a-.5)),st(.075,.03,np.abs(b_-.5)))*(V<.89)*.8; return mix(c,np.broadcast_to(chk,c.shape),k)
    F.tag='skirt'; skirt(F,.905,.045,0,.135,.112,.200,.175,LEAF,MADDER,.085,.026,8,.011,-.002,"cloth",sp,9,.75,1.0,(432,300))
    full=lambda p:smin(smin(body(p)-.006,cap(p,(0,.004,1.20),(0,-.022,1.34),.047,.042),.03),ell(p,(0,.0,.72),(.172,.150,.30)),.05)
    F.tag='shawl'; drape(F,full,[(-.165,.04,.885,0,.15,1,.10),(-.13,-.10,.945,.30,0,1,.17),(-.055,-.16,1.030,.45,0,.9,.235),(.020,-.17,1.105,.68,0,.75,.235),(.070,-.09,1.215,.95,0,.30,.175),(.098,.0,1.275,1,0,-.15,.135),(.098,.085,1.225,1,0,.0,.145),(.09,.13,1.06,1,0,0,.18),(.08,.145,.85,1,0,0,.20),(.075,.155,.62,1,0,0,.21)],.18,.010,LEAF,MADDER,.040,4,.0065,"cloth",(90,170),.05,None,TURM)
    # the pallu's lower layer: covers midriff and most of the chest, edge running up to the left shoulder
    F.tag='panel'; line=lambda p:(p[...,2]-(1.090+.80*p[...,0]))/1.28
    def panel(p):
        o=.0035+.0085*st(.885,.95,p[...,2]); d=body(p)-o-.0030*(1+np.sin(line(p)*190+2.2*np.sin(p[...,0]*16)))*st(.90,.97,p[...,2]); d=smax(d,line(p),.005); d=smax(d,p[...,1]-.075,.006); return smax(d,.872-p[...,2],.004)
    def pcol(v): k=line(v); q=mix(np.tile(LEAF,(len(v),1)),np.tile(MADDER,(len(v),1)),st(-.036,-.033,k)); return mix(q,np.tile(TURM,(len(v),1)),st(.0045,.0025,np.abs(k+.043)))
    F.sdf(panel,np.array([-.20,-.17,.865]),np.array([.21,.10,1.27]),.0030,pcol,"cloth")
    F.tag='skirt_d'; F.tube([(-.13+.0*k,-.02,.0) if False else (.137*math.cos(a),.114*math.sin(a),.905+.004*math.sin(3*a)) for k,a in enumerate(np.linspace(0,2*np.pi,49))],.0075,LEAF*.85,"cloth",7)
    F.tag='foot_r'; foot(F,(-.082,.012,0),sk,.92,-.10,None); F.tag='foot_l'; foot(F,(.082,.012,0),sk,.92,.10,None)
    F.tag='torso_d'; nk=lambda p:smin(body(p)-.003,smin(cap(p,(0,.004,1.20),(0,-.022,1.34),.047,.042),ell(p,(0,-.02,1.215),(.08,.06,.035)),.03),.02)
    F.tube(project(nk,np.array([(.088*math.sin(a),-.015-.12*math.cos(a),1.262-.052*max(0,math.cos(a))) for a in np.linspace(-1.9,1.9,41)]),.0035),.0026,lin("c79a3a"),"brass",7)
    F.tag='head_d'; F.sdf(lambda p:ell(p,L(0,-.0985,.038),(.0085,.003,.0085)),L(0,-.0985,.038)-.012,L(0,-.0985,.038)+.012,.0014,lin("8c1c1c"),"eye"); F.sdf(lambda p:ell(p,L(-.0175,-.0985,-.0265),(.0030,.0025,.0030)),L(-.0175,-.0985,-.0265)-.005,L(-.0175,-.0985,-.0265)+.005,.0009,lin("d9ab45"),"brass")
    for sx in(-1,1): F.sdf(lambda p:ell(p,L(sx*.090,.004,-.040),(.0075,.005,.0085)),L(sx*.090,.004,-.040)-.012,L(sx*.090,.004,-.040)+.012,.0018,lin("c79a3a"),"brass")
    return F
ALL=dict(woman=newcomer_woman,man=newcomer_man,neighbour=neighbour)
