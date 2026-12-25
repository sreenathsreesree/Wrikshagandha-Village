"""The village slice's people, as sculpted for the game: the approved concept characters with their
arms lowered to a rigging pose. Tags name the pieces that build_people.py turns into game meshes."""
from sculpt import *
from hair import hair, curls, beard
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
    F=Fig(); H=np.array([0,-.012,1.516]); sk=SK["new"]; hc=lin("1b1311"); f,L=head(F,H,sk,hc,0,False,1.04)
    # hair: centre parting, soft volume, long braid over the right shoulder
    F.tag="hair"; hair(F,L,H,1.04,hc,"braid",.7); F.tag="braid"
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
        F.sdf(lambda p:chain(p,[(sx*.078,.005,.80),(sx*.083,-.004,.47),(sx*.088,.012,.115)],[.058,.076,.068],.05)+.0028*np.sin(p[...,0]*90+p[...,2]*14+sx),np.array([sx*.085-.11,-.11,.095]),np.array([sx*.085+.11,.11,.84]),.0055,lambda v:np.where((v[:,2]<.150)[:,None],lin("c9973f")*.8,MAROON*.95),"cloth")
    F.tag='foot_r'; foot(F,(-.088,.012,0),sk,.95,-.10); F.tag='foot_l'; foot(F,(.088,.012,0),sk,.95,.10)
    # small finery: bangles, a thin gold chain, a string of jasmine in the braid
    for E,W_,F.tag in((EL,WL,'arm_l_d'),(ER,WR,'arm_r_d')):
        E=np.array(E);W_=np.array(W_); d=(W_-E)/np.linalg.norm(W_-E); u=np.cross(d,[0,1.,0]); u/=np.linalg.norm(u); w=np.cross(d,u)
        for k in range(5): F.tube([W_-d*(.012+.0085*k)+.0272*(u*math.cos(a)+w*math.sin(a)) for a in np.linspace(0,2*np.pi,25)],.0032,MADDER if k in(1,3) else lin("d0a040"),"brass",6)
    F.tag='neck_d'; nk=lambda p:smin(cap(p,(0,.012,1.33),(0,.000,1.46),.045,.040),ell(p,(0,-.01,1.345),(.075,.055,.030)),.03); F.tube(project(nk,np.array([(.070*math.sin(a),.0-.09*math.cos(a),1.392-.034*max(0,math.cos(a))) for a in np.linspace(-2.2,2.2,41)]),.0025),.0024,lin("d9ab45"),"brass",6)
    F.tag='flowers'
    for k in range(34):
        t=k/33; a=math.pi*(2.0*t-1)*.92; q=np.array([.040*math.sin(a)+.004*math.sin(k*2.1),.118+.022*math.cos(a),1.452-.028*math.cos(a)*0-.030*abs(math.sin(a))]); F.sdf(lambda p:ell(p,q,(.0085,.0085,.0080)),q-.012,q+.012,.0036,lin("f6f0de"),"cloth")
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
def ring(F,z0,z1,rx,ry,cy,col,off=0,n=(64,7)):
    """A flat band round the body."""
    F.surf(lambda U,V:np.stack([(rx+off*np.sin(np.pi*V))*np.cos(2*np.pi*U),cy+(ry+off*np.sin(np.pi*V))*np.sin(2*np.pi*U),z0+(z1-z0)*V],-1),n[0],n[1],col,"cloth",closed=True)
def newcomer_man():
    """Sree: loose curls and a short beard, a long cream kurta belted at the waist, a maroon shawl with a
    gold border over the left shoulder, a brass water pot on a strap (after the founder's concept pictures)."""
    F=Fig(); S=1.02; H=np.array([0,-.012,1.632]); sk=lin("9c6a49"); hc=lin("1a120e"); KUR=lin("d3c197"); MAR=lin("571b22"); GOLD=lin("cf9f46"); LEA=lin("4a2d1f"); f,L=head(F,H,sk,hc,0,True,S,0,.74)
    F.tag="hair"; curls(F,L,H,S,hc); F.tag="head_d"; beard(F,f,L,S,hc)
    xs=np.linspace(-1,1,33); M=project(f,np.array([L(.0330*x,-.112,-.0490-.0125*abs(x)**1.5) for x in xs]),.0010); F.tube(M,[S*(.0012+.0044*(1-abs(x)**2.2)*(1-.35*math.exp(-(x/.09)**2))) for x in xs],hc,"hair",12)
    SL,SR=(0.156,.005,1.412),(-0.156,.005,1.412); EL,ER,WL,WR=lowered(SL,0.243,0.236)
    def core(p):
        d=ell(p,(0,.004,1.318),(.150,.100,.150)); d=smin(d,ell(p,(0,.004,1.10),(.124,.092,.16)),.09); d=smin(d,cap(p,SL,SR,.055,.055),.08); return smin(d,cap(p,(-.03,.0,.97),(.03,.0,.97),.112,.112),.05)
    folds=lambda p:.0040*np.sin(p[...,2]*58+p[...,0]*36+3*np.sin(p[...,1]*18))*st(1.44,1.08,p[...,2])+.0030*np.sin(p[...,0]*75+p[...,2]*9)*st(1.16,1.0,p[...,2])
    def shirt(p):
        d=smax(core(p),.93-p[...,2],.01)
        for S_,E,W_ in((SL,EL,WL),(SR,ER,WR)):
            S_=np.array(S_);E=np.array(E);W_=np.array(W_); K=E+(W_-E)*.26; d=smin(d,chain(p,[S_,E,K],[.054,.050,.050],.02),.035); u=(W_-E)/np.linalg.norm(W_-E); t=(p-E)@u; rr=np.linalg.norm(p-E-t[...,None]*u,axis=-1); d=smin(d,np.maximum(np.abs(rr-.050)-.006,np.abs(t-.060)-.017),.006)
        d=smax(d,-ell(p,(0,-.108,1.462),(.030,.07,.108)),.008); d=smax(d,-cap(p,(0,0,1.478),(0,0,1.7),.054,.056),.008); return d+folds(p)
    def scol(v):
        c=np.tile(KUR,(len(v),1))*(1-.05*(np.sin(v[:,0]*420)*np.sin(v[:,2]*420)>.35))[:,None]; g=ell(v,(0,-.108,1.462),(.030+.016,.09,.108+.018)); c=mix(c,np.tile(GOLD*.62,(len(v),1)),st(.0016,-.0016,g)*(v[:,1]<0)*.8); return c
    F.tag='torso'; F.sdf(shirt,np.array([-.48,-.17,.90]),np.array([.48,.16,1.53]),.0032,scol,"cloth"); F.tag='torso_d'
    for z in(1.325,1.290,1.255): q=project(shirt,np.array([[0,-.16,z]]),.0012)[0]; F.sdf(lambda p:ell(p,q,(.0070,.0036,.0070)),q-.01,q+.01,.0011,lin("6b4630"),"cloth")
    for S_,E,W_,F.tag in((SL,EL,WL,'arm_l'),(SR,ER,WR,'arm_r')): S_=np.array(S_);E=np.array(E);W_=np.array(W_); F.sdf(lambda p:chain(p,[E+(W_-E)*.15,E+(W_-E)*.42,W_],[.042,.040,.0275],.02),np.minimum(E,W_)-.05,np.maximum(E,W_)+.05,.0045,sk,"skin")
    F.tag='arm_l_d'; E,W_=np.array(EL),np.array(WL); d=(W_-E)/np.linalg.norm(W_-E); u=np.cross(d,[0,1.,0]); u/=np.linalg.norm(u); w=np.cross(d,u)
    for j in(0,1): F.tube([W_-d*(.016+.013*j)+(.0318+.0012*math.sin(a*11))*(u*math.cos(a)+w*math.sin(a)) for a in np.linspace(0,2*np.pi,67)],[.0048+.0014*math.sin(k*1.9) for k in range(67)],lin("5a3522"),"cloth",6)
    F.tag='neck'; F.sdf(lambda p:smin(cap(p,(0,.012,1.42),(0,.002,1.57),.055,.051),ell(p,(0,-.01,1.44),(.085,.062,.03)),.03),np.array([-.10,-.08,1.39]),np.array([.10,.08,1.58]),.0034,sk,"skin"); F.tag='neck_d'
    F.tube([(.066*math.sin(a),.006-.062*math.cos(a),1.452-.028*max(0,math.cos(a))) for a in np.linspace(0,2*np.pi,49)],.0042,lin("6e4128"),"cloth",6)
    hands(F,WL,WR,sk,1.06)
    def kp(U,V,c): return c*(1-.05*(np.sin(U*900)*np.sin(V*300)>.35))[...,None]
    F.tag='skirt'; skirt(F,1.015,.500,0,.127,.107,.198,.168,KUR,GOLD*.62,.022,0,8,.016,.004,"cloth",kp,5,.85)
    F.tag='belt'; ring(F,.984,1.046,.148,.129,.004,lambda U,V:np.where(((np.abs(V-.5)>.36)|(np.abs((U*26)%1-.5)<.05))[...,None],LEA*.6,LEA),.004)
    F.tag='belt_d'; F.surf(lambda U,V:np.stack([(U-.5)*.052,-.1325+0*U,.996+.038*V],-1),4,4,lambda U,V:np.where(((np.abs(U-.5)>.28)|(np.abs(V-.5)>.28))[...,None],GOLD,LEA*.5),"brass")
    for sx,F.tag in((-1,'leg_r'),(1,'leg_l')):
        F.sdf(lambda p:chain(p,[(sx*.080,.005,.86),(sx*.087,-.004,.50),(sx*.090,.012,.150),(sx*.090,.013,.112)],[.068,.084,.070,.050],.03)+.0034*np.sin(p[...,0]*80+p[...,2]*16+sx)+.0030*np.sin(p[...,2]*75)*st(.30,.14,p[...,2]),np.array([sx*.087-.115,-.115,.085]),np.array([sx*.087+.115,.115,.90]),.0055,KUR*.93,"cloth")
    F.tag='foot_r'; foot(F,(-.09,.012,0),sk,1.08,-.10); F.tag='foot_l'; foot(F,(.09,.012,0),sk,1.08,.10)
    full=lambda p:smin(smin(core(p)-.010,cap(p,(0,.012,1.42),(0,0,1.56),.055,.052),.035),ell(p,(0,.0,.80),(.172,.146,.32)),.05)
    # the shawl: a wide fold down the front and the back of the left side, and a soft roll round the neck
    def buti(F0,U,V,c): return c
    F.tag='shawl'; drape(F,full,[(.112,-.19,.700,1,0,.0,.15),(.112,-.18,.90,1,0,.0,.16),(.108,-.17,1.12,1,.0,.0,.17),(.104,-.14,1.30,1,.0,-.05,.17),(.112,-.045,1.478,1,.0,-.32,.15),(.112,.05,1.485,1,0,-.32,.15),(.100,.13,1.32,1,0,-.05,.19),(.085,.16,1.05,1,0,0,.23),(.080,.18,.80,1,0,0,.25),(.080,.19,.565,1,0,0,.26)],.16,.013,MAR,GOLD,.030,4,.0085,"cloth",(80,170),.055,None,GOLD*.8)
    F.tag='cowl'
    def cw(U,V):
        a=2*np.pi*U; b=2*np.pi*V; fr=np.maximum(0,np.cos(a)); R1,R2=.092,.086; h=1.470-.052*fr+.012*np.sin(a)*1.0; t=.030+.010*fr; g=1+.16*np.sin(3*b+2.2*np.sin(a+.6))+.07*np.sin(7*b+a*3)
        return np.stack([np.sin(a)*(R1+t*np.cos(b)*g),.010-np.cos(a)*(R2+.014*fr+t*np.cos(b)*g),h+t*.85*np.sin(b)*g],-1)
    F.surf(lambda U,V:cw(U,V),72,30,lambda U,V:np.where((np.abs((V*3+.12*np.sin(2*np.pi*U))%1-.5)<.045)[...,None],GOLD*.8,MAR),"cloth",closed=True)
    # the strap and the brass pot at the right hip
    F.tag='strap'; S1=[(.100,-.06,1.470,0,1,0),(.055,-.16,1.34,.6,0,.7),(-.03,-.17,1.20,.6,0,.7),(-.13,-.13,1.06,.6,0,.8),(-.19,-.04,.98,.4,0,.9),(-.218,.045,.91,.4,0,.9)]; drape(F,full,[(a,b,c,-d,e,g) for a,b,c,d,e,g in S1],.026,.020,lin("a77a3e"),lin("6e4a26"),.006,0,0,"cloth",(8,60))
    drape(F,full,[(.100,.06,1.476,0,1,0),(.05,.13,1.34,-.6,0,.7),(-.07,.14,1.16,-.6,0,.7),(-.18,.06,1.0,-.4,0,.9),(-.222,.075,.91,-.4,0,.9)],.026,.016,lin("a77a3e"),lin("6e4a26"),.006,0,0,"cloth",(8,60))
    c=np.array([-.228,.085,.815]); br=lin("b98338")
    def pot(p):
        q=p-c; r=np.hypot(q[...,0],q[...,1]); d=ell(p,c,(.066,.066,.062)); d=smin(d,np.maximum(r-.030,np.abs(q[...,2]-.066)-.018),.010); d=smin(d,np.maximum(r-.041,np.abs(q[...,2]-.086)-.005),.004); return d-.0016*np.exp(-((q[...,2]-.012)/.004)**2)-.0016*np.exp(-((q[...,2]+.012)/.004)**2)
    F.tag='bag'; F.sdf(pot,c-np.array([.08,.08,.075]),c+np.array([.08,.08,.105]),.0036,lambda v:mix(br*.62,br*1.35,st(-.05,.07,(v-c)[:,2])),"brass")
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
