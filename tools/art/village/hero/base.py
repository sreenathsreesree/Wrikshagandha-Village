# The bare young man: MakeHuman base mesh (CC0) shaped with its own targets, then by hand. y forward is -y, z up, metres.
import numpy as np, gzip, json, os
D=os.environ['MPFB']+'/src/mpfb/data/'      # a checkout of makehumancommunity/mpfb2: only its CC0 data is read (see README.md)
def load():
    V=[];VT=[];F=[];FT=[];G=[];g=''
    for l in open(D+'3dobjs/base.obj'):
        p=l.split()
        if not p: continue
        if p[0]=='v': V.append([float(x) for x in p[1:4]])
        elif p[0]=='vt': VT.append([float(x) for x in p[1:3]])
        elif p[0]=='g': g=p[1]
        elif p[0]=='f': q=[x.split('/') for x in p[1:]]; F.append([int(x[0])-1 for x in q]); FT.append([int(x[1])-1 for x in q]); G.append(g)
    return np.array(V),np.array(VT),F,FT,np.array(G)
def target(name,V,w):
    if not w: return
    for l in gzip.open(D+'targets/'+name+'.target.gz','rt'):
        p=l.split()
        if len(p)==4 and p[0][0]!='#': V[int(p[0])]+=w*np.array([float(x) for x in p[1:]])
MACRO={'macrodetails/caucasian-male-young':.62,'macrodetails/african-male-young':.10,'macrodetails/asian-male-young':.28,'macrodetails/universal-male-young-averagemuscle-averageweight':.50,'macrodetails/universal-male-young-maxmuscle-averageweight':.22,'macrodetails/universal-male-young-averagemuscle-minweight':.28,
 'macrodetails/proportions/male-young-averagemuscle-averageweight-idealproportions':.55}
FACE={'head/head-oval':.35,'forehead/forehead-scale-vert-decr':.35,'head/head-triangular':.10,'head/head-fat-decr':.55,'head/head-scale-horiz-decr':.10,'eyes/{}-eye-scale-incr':.95,'eyes/{}-eye-height2-incr':.12,'eyes/{}-eye-height1-incr':.10,'eyes/{}-eye-height3-incr':.12,'eyes/{}-eye-bag-decr':.7,'eyes/{}-eye-corner2-up':.30,'eyebrows/eyebrows-trans-forward':.30,
 'nose/nose-width1-decr':.10,'nose/nose-width2-decr':.10,'nose/nose-width3-decr':.45,'nose/nose-point-width-decr':.25,'nose/nose-scale-depth-incr':.18,'nose/nose-scale-vert-incr':.18,'nose/nose-hump-incr':.10,'nose/nose-flaring-decr':.2,'nose/nose-volume-decr':.10,
 'mouth/mouth-angles-up':.85,'mouth/mouth-dimples-in':.15,'mouth/mouth-lowerlip-volume-incr':.20,'mouth/mouth-upperlip-volume-incr':.20,'mouth/mouth-lowerlip-height-incr':.25,'mouth/mouth-upperlip-height-incr':.20,'mouth/mouth-cupidsbow-incr':.35,'mouth/mouth-trans-up':.05,
 'chin/chin-bones-incr':.75,'chin/chin-width-decr':.10,'chin/chin-prominent-incr':.35,'chin/chin-jaw-drop-decr':.15,'chin/chin-height-incr':.12,'cheek/{}-cheek-bones-incr':.55,'cheek/{}-cheek-volume-decr':.30,'cheek/{}-cheek-inner-decr':.15,'neck/neck-scale-horiz-incr':.12}
EYE=1.17
def human(face=FACE,macro=MACRO):
    V,VT,F,FT,G=load()
    for k,w in {**macro,**face}.items():
        for s in (('l','r') if '{}' in k else ('',)): target(k.format(s),V,w)
    V=V*.1; V=np.c_[V[:,0],-V[:,2],V[:,1]]; body=np.unique([i for f,g in zip(F,G) if g=='body' for i in f]); V[:,2]-=V[body,2].min(); s=1.735/V[body,2].max(); V*=s
    # stand him with his feet under his hips, and give him a slightly fuller head
    x,y,z=V[:,0].copy(),V[:,1].copy(),V[:,2].copy(); k=np.clip((.93-z)/(.93-.07),0,1.05); w=np.clip(np.abs(x)/.05,0,1)*(np.abs(x)<.36); V[:,0]=x-np.sign(x)*w*k*.076*(z<.93)
    h=np.clip((z-1.47)/.07,0,1); h=h*h*(3-2*h)*(np.abs(x)<.2); c=np.array([0,-.02,1.50]); V+=(V-c)*(.055*h)[:,None]
    for sd,n in((1,'l'),(-1,'r')):                           # bigger, warmer eyes: the lids and the ball grow together
        ix=np.unique([i for f,g in zip(F,G) if g==f'helper-{n}-eye' for i in f]); e=(V[ix].min(0)+V[ix].max(0))/2; r=np.linalg.norm((V-e)*[1,.8,1.15],axis=1); w=np.clip((.040-r)/(.040-.021),0,1); w=w*w*(3-2*w); V[:]=V+(V-e)*((EYE-1)*w)[:,None]+np.array([0,.0016,0])*w[:,None]
    a=np.abs(V[:,0]); w=np.exp(-((a-.0245)**2+(V[:,2]-1.5565)**2)/.0095**2)*(V[:,1]<-.12)*(a>.004); V[:,2]+=.0018*w      # a gentle smile
    return V,VT,F,FT,G
