# The sage under the banyan, stage 1: an old man's bare body (MakeHuman CC0 shapes, as for the hero) seated cross-legged.
import base
M_={'macrodetails/caucasian-male-old':.52,'macrodetails/african-male-old':.10,'macrodetails/asian-male-old':.38,'macrodetails/universal-male-old-averagemuscle-averageweight':.62,'macrodetails/universal-male-old-averagemuscle-minweight':.38,'macrodetails/proportions/male-old-averagemuscle-averageweight-idealproportions':.6}
F_=dict(base.FACE); F_.update({'head/head-fat-decr':.55,'eyes/{}-eye-bag-decr':0.,'eyes/{}-eye-scale-incr':.55,'nose/nose-scale-vert-incr':.35,'nose/nose-hump-incr':.25,'mouth/mouth-angles-up':1.0,'cheek/{}-cheek-bones-incr':.8,'cheek/{}-cheek-volume-decr':.2})
base.human.__defaults__=(F_,M_); base.EYE=1.10
from rig import *
def reach(a,b,l1,l2,pole):
    """where the elbow goes"""
    a,b,pole=np.array(a,float),np.array(b,float),np.array(pole,float); d=b-a; L=min(np.linalg.norm(d),(l1+l2)*.995); u=d/np.linalg.norm(d); x=(l1*l1-l2*l2+L*L)/(2*L); h=math.sqrt(max(0,l1*l1-x*x)); q=pole-u*(pole@u); q/=np.linalg.norm(q); return a+u*x+q*h
def seated():
    R={}; R['pelvis']=ax(X_,-6); R['spine_01']=ax(X_,-2); R['spine_02']=ax(X_,2); R['spine_03']=ax(X_,4); R['neck_01']=ax(X_,10); R['head']=ax(X_,5)
    hip=np.array([0,0,.115])-HEADS['pelvis']*[1,1,0]; root=(-HEADS['pelvis'][0],-HEADS['pelvis'][1]+.10,-HIP[2]+.105)
    for s,kn,sh,ft in((1,(.76,-.62,-.13),(-.96,-.22,-.06),(-.86,-.30,-.12)),(-1,(.77,-.60,-.12),(-.95,-.02,-.10),(-.88,.18,-.12))):
        n='l' if s>0 else 'r'; m=np.array([s,1,1.]); a=HEADS['calf_'+n]-HEADS['thigh_'+n]; b=HEADS['foot_'+n]-HEADS['calf_'+n]; Rt=rotv(a,np.array(kn)*m); R['thigh_'+n]=ax(np.array(kn)*m,s*38)@Rt; Rc=rotv(R['thigh_'+n]@b,np.array(sh)*m)@R['thigh_'+n]; R['calf_'+n]=ax(np.array(sh)*m,-s*20)@Rc
        f=HEADS['ball_'+n]-HEADS['foot_'+n]; R['foot_'+n]=rotv(R['calf_'+n]@f,np.array(ft)*m)@R['calf_'+n]; R['ball_'+n]=R['foot_'+n]
    T=solve(R,root)
    for s in(1,-1):
        n='l' if s>0 else 'r'; m=np.array([s,1,1.]); a=T['upperarm_'+n][1]; k=T['calf_'+n][1]; tgt=k+np.array([-s*.045,.055,.090]); l1=np.linalg.norm(HEADS['lowerarm_'+n]-HEADS['upperarm_'+n]); l2=np.linalg.norm(HEADS['hand_'+n]-HEADS['lowerarm_'+n]); e=reach(a,tgt,l1,l2,(s*.7,.75,-.1)); armpose(R,s,(e-a)*m,(tgt-e)*m,(.28,-.82,-.50),12,twist=-62)
    return solve(R,root)
