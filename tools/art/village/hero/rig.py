# Bones, weights and poses. A pose gives each bone a turn in the world; cloth ends hang by themselves.
import sys; from wear import *; from scipy.spatial import cKDTree
RD=json.load(open(D+'rigs/standard/rig.game_engine.json')); RB=RD.get('bones',RD); WD=json.load(open(D+'rigs/standard/weights.game_engine.json'))['weights']
NAMES=[b for b in RB if b!='Root']; order=[]; par={b:(RB[b]['parent'] if RB[b]['parent'] in NAMES else None) for b in NAMES}
while len(order)<len(NAMES): order+=[b for b in NAMES if b not in order and (par[b] is None or par[b] in order)]
def at(d): return joint(d['cube_name'][6:]) if d.get('strategy')=='CUBE' else (V[d['vertex_index']] if 'vertex_index' in d else V[d['vertex_indices']].mean(0))
HEADS={b:at(RB[b]['head']) for b in NAMES}; TAILS={b:at(RB[b]['tail']) for b in NAMES}
# the ends of the shoulder cloth get their own little chains
for s,y in(('f',-1),('b',1)):
    for k,z in enumerate((1.22,1.05,.89)): n=f'cloth_{s}{k+1}'; order.append(n); par[n]=f'cloth_{s}{k}' if k else 'spine_03'; HEADS[n]=np.array([-.108,(-.135 if y<0 else .115)+.0*k,z])
IX={b:i for i,b in enumerate(order)}; BW=np.zeros((len(V),len(order)))
for b,l in WD.items():
    if b in IX:
        for i,w in l: BW[i,IX[b]]=w
BW/=BW.sum(1,keepdims=True)+1e-9
def near(v):
    out=np.zeros((len(v),len(order)))
    for i,p in enumerate(v): c,n,fi,_=tree.find_nearest(Vec(p)); f=BF[fi]; d=1/(np.linalg.norm(V[f]-np.array(c),axis=1)+1e-4); out[i]=(BW[f]*d[:,None]).sum(0)/d.sum()
    return out/(out.sum(1,keepdims=True)+1e-9)
def smooth(W,f,n,it):
    import scipy.sparse as sp; e=np.array([(q[i],q[(i+1)%len(q)]) for q in f for i in range(len(q))]); A=sp.coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),(n,n)).tocsr(); A.data[:]=1; dg=np.asarray(A.sum(1)).ravel(); A=sp.diags(1/np.maximum(dg,1))@A
    for _ in range(it): W=.5*W+.5*(A@W)
    return W
def one(v,**k):
    W=np.zeros((len(v),len(order)))
    for b,w in k.items(): W[:,IX[b]]=w
    return W
def legs(v):
    x,y,z=v.T; wl=.035+.030*st(.45,.70,z); L=st(-wl,wl,x); W=np.zeros((len(v),len(order))); hip=st(.99,.80,z); knee=st(KN[2]+.09,KN[2]-.09,z)
    for s,m in(('l',L),('r',1-L)): W[:,IX['thigh_'+s]]=m*hip*(1-knee); W[:,IX['calf_'+s]]=m*hip*knee
    W[:,IX['pelvis']]=1-hip; return W
def torso(v):
    """nearest body, but never the arms"""
    W=near(v)
    for s in 'lr':
        for b in('upperarm_','lowerarm_','hand_'): W[:,IX['spine_03']]+=W[:,IX[b+s]]*.75; W[:,IX['clavicle_'+s]]+=W[:,IX[b+s]]*.25; W[:,IX[b+s]]=0
    return W
def weights(n,v,f):
    x,y,z=v.T
    if n in('hair','hairbase','eye_l','eye_r'): return one(v,head=1.)
    if n in('head','arm_l','arm_r','leg_l','leg_r'): return near(v)
    if n in('strap_l','strap_r','sole_l','sole_r'):
        s=n[-1]; ball=HEADS['ball_'+s][1]; b=st(ball+.02,ball-.03,y)*(1. if n[:2]=='so' else 1.); W=one(v); W[:,IX['ball_'+s]]=b; W[:,IX['foot_'+s]]=1-b; return W
    if n=='bracelet': return one(v,lowerarm_r=1.)
    if n.startswith('cuff'): W=near(CUFF[None]*[1 if n[-1]=='l' else -1,1,1]); W=np.repeat(W,len(v),0); return W
    if n in('dhoti','pleat'): return legs(v)
    if n in('shawl','fringe'):
        W=torso(v); t=st(1.24,1.14,z); W*=(1-t)[:,None]; k1,k2=st(1.10,1.00,z),st(.94,.84,z)
        for s,m in(('f',y<0),('b',y>=0)): W[:,IX[f'cloth_{s}1']]+=m*t*(1-k1); W[:,IX[f'cloth_{s}2']]+=m*t*k1*(1-k2); W[:,IX[f'cloth_{s}3']]+=m*t*k1*k2
        return W
    W=near(v); sk=st(1.04,.92,z)*(np.abs(x)<.30); S_=legs(v); W=W*(1-sk)[:,None]+S_*sk[:,None]
    if n=='button':                                          # each button stays a hard little disc
        k_=np.round(z/.035); 
        for u in np.unique(k_): W[k_==u]=W[k_==u].mean(0)
    if n=='kurta': W=smooth(W,f,len(v),7)
    return W
def rotv(a,b):
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);v=np.cross(a,b);c=a@b;K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+K+K@K/(1+c+1e-9)
def ax(axis,deg): a=np.radians(deg);k=np.array(axis,float);k/=np.linalg.norm(k);K=np.array([[0,-k[2],k[1]],[k[2],0,-k[0]],[-k[1],k[0],0]]);return np.eye(3)+math.sin(a)*K+(1-math.cos(a))*K@K
X_,Y_,Z_=(1,0,0),(0,1,0),(0,0,1)       # nod: +X turns the front down... (y- is ahead)
def solve(R,root=(0,0,0)):
    """R: world turns for the bones named; the others follow their parent. Returns turn and place of every bone."""
    T={}
    for b in order:
        p=par[b]; Rb=R.get(b,(np.eye(3) if b.startswith('cloth') else (T[p][0] if p else np.eye(3)))); h=HEADS[b]; 
        if p is None: T[b]=(Rb,h+np.array(root))
        else: T[b]=(Rb,T[p][0]@(h-HEADS[p])+T[p][1])
    return T
def deform(v,W,T,nrm=None):
    o=np.zeros_like(v); used=np.nonzero(W.max(0)>1e-5)[0]
    for i in used: b=order[i]; R,h=T[b]; o+=W[:,i:i+1]*((v-HEADS[b])@R.T+h)
    return o
def armpose(R,s,up,fore,hand=None,curl=18,twist=0):
    """up / fore: directions of the upper and lower arm"""
    n='l' if s>0 else 'r'; u=HEADS['lowerarm_'+n]-HEADS['upperarm_'+n]; f=HEADS['hand_'+n]-HEADS['lowerarm_'+n]; up=np.array(up,float)*[s,1,1]; fore=np.array(fore,float)*[s,1,1]
    Ru=rotv(u,up); Rl=rotv(Ru@f,fore)@Ru; R['upperarm_'+n]=Ru; R['lowerarm_'+n]=ax(fore,s*twist)@Rl; Rh=R['lowerarm_'+n] if hand is None else rotv(fore,np.array(hand,float)*[s,1,1])@R['lowerarm_'+n]; R['hand_'+n]=Rh
    k=Rh@(HEADS['pinky_01_'+n]-HEADS['index_01_'+n]); k/=np.linalg.norm(k)
    for j,a in((1,.8),(2,1.9),(3,2.7)):
        for q,m in(('index',.75),('middle',.95),('ring',1.1),('pinky',1.2)): R[f'{q}_0{j}_{n}']=ax(k,s*curl*a*m)@Rh
    return R
def foot(R,s,thigh,calf,ft=0,ball=None,out=0,spread=0):
    """degrees forward from hanging straight"""
    n='l' if s>0 else 'r'; o=ax(Z_,s*out); R['thigh_'+n]=o@ax(Y_,-s*spread)@ax(X_,-thigh); R['calf_'+n]=o@ax(Y_,-s*spread)@ax(X_,-calf); R['foot_'+n]=o@ax(X_,-ft); R['ball_'+n]=o@ax(X_,-(ft if ball is None else ball)); return R
def relaxed():
    R={}; R['pelvis']=ax(Y_,1.0); R['spine_01']=ax(Y_,-.5); R['spine_02']=ax(X_,-1); R['spine_03']=ax(Y_,-1.0); R['neck_01']=ax(X_,2); R['head']=ax(Z_,5)@ax(X_,-1)
    armpose(R,1,(.235,.02,-.97),(.10,-.17,-.98),(.03,-.20,-.98),15); armpose(R,-1,(.245,.02,-.97),(.12,-.20,-.97),(.05,-.24,-.97),17); foot(R,1,1,-1,0,out=8); foot(R,-1,3,-2,0,out=9); return R
