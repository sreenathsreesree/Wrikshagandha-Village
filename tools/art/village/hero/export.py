# Stage 1 of putting the hero in the game: his mesh, weights and a skeleton with the game's own bone names and turns.
#   python export.py OUT_DIR SKELETON.json      (SKELETON.json: read_skeleton.py)
import sys; OUT,SKEL=sys.argv[1:3]; from rig import *; from scipy.spatial.transform import Rotation as Ro
bpy.ops.wm.open_mainfile(filepath=os.getcwd()+'/hero.blend')
SOLE=.0235; K=(HEADS['thigh_l'][2]+SOLE)/.971                      # his soles stand on the ground; the game's hips are at .971 of full size
sk=json.load(open(SKEL)); B={b:np.array(sk['bind'][b]) for b in sk['joints']}
g_=lambda p:np.array([p[0],p[2],-p[1]])                             # z up, front -y  ->  y up, front +z
me_=lambda b:{'Head':'head'}.get(b,b)
H={b:g_(HEADS[me_(b)]+[0,0,SOLE])/K for b in sk['joints'] if me_(b) in HEADS}; T_={b:g_(TAILS[me_(b)]+[0,0,SOLE])/K for b in sk['joints'] if me_(b) in TAILS}
H['root']=np.zeros(3); H['pelvis']=np.array([0,.949,H['thigh_l'][2]+.0041])
kid={}
for c,p in sk['parent'].items(): kid.setdefault(p,[]).append(c)
for b in sk['joints']:                                             # finger tips, toe tips, crown
    if b not in H: H[b]=T_[sk['parent'][b]]
drop=math.radians(0)
def rv(a,b): return rotv(a,b)
CH=dict(upperarm='lowerarm',lowerarm='hand',hand='middle_01',thigh='calf',calf='foot',**{f'{f}_0{i}':(f'{f}_0{i+1}' if i<3 else f'{f}_04_leaf') for f in('index','middle','ring','pinky','thumb') for i in(1,2,3)})
P0={b:B[b][:3,3] for b in B}; base={b:B[b][:3,:3].copy() for b in B}; R={}
for b in sk['joints']:
    n=b[:-2] if b[-2:] in('_l','_r') else b; s=b[-2:]; Q=np.eye(3)
    if n in CH:
        c=CH[n]+s; d0=P0[c]-P0[b]; d1=H[c]-H[b]; Q=rv(d0,d1)
        if n in('hand','lowerarm') or n.split('_')[0] in('index','middle','ring','pinky','thumb'):   # and the palm's own side
            h='hand'+s; d0=P0['middle_01'+s]-P0[h]; d1=H['middle_01'+s]-H[h]; q0=rv(d0,d1); a0=q0@(P0['index_01'+s]-P0['pinky_01'+s]); a1=H['index_01'+s]-H['pinky_01'+s]; u=d1/np.linalg.norm(d1); a0-=u*(a0@u); a1=a1-u*(a1@u); an=math.degrees(math.atan2(np.cross(a0,a1)@u,a0@a1))
            if n=='hand': Q=ax(u,an)@Q; print(b,'palm turn',round(an,1))
            else:
                e=(H[c]-H[b]); Q=ax(e,an*(.5 if n=='lowerarm' else 1.))@Q
    M=np.eye(4); M[:3,:3]=Q@base[b]; M[:3,3]=H[b]; R[b]=M
names=list(sk['joints']); parent=dict(sk['parent'])
for b in order:
    if b.startswith('cloth'): M=np.eye(4); M[:3,3]=g_(HEADS[b]+[0,0,SOLE])/K; R[b]=M; names.append(b); parent[b]=par[b]
IXN=[names.index({'head':'Head'}.get(b,b)) for b in order]
bl=bytearray()
def dump(a,t): o=len(bl); bl.extend(np.ascontiguousarray(a,t).tobytes()); return o
surf=[]; hi=0
for a,mat in(('skin','low_s'),('cloth','low_c')):
    V_,N_,U_,J_,W_,I_,k=[],[],[],[],[],[],0
    for o in bpy.data.objects:
        if not o.name.startswith('L_') or o.data.materials[0].name!=mat: continue
        me=o.data; n=o.name[2:]; v=np.array([q.co for q in me.vertices]); f=[tuple(p.vertices) for p in me.polygons]; W=weights(n,v,f); me.calc_loop_triangles(); t=np.array([q.loops for q in me.loop_triangles]).ravel(); nr=np.array([c.vector for c in me.corner_normals]); vi=np.array([l.vertex_index for l in me.loops]); u=np.empty(len(me.loops)*2,'f'); me.uv_layers.active.data.foreach_get('uv',u); u=u.reshape(-1,2)
        key=np.c_[vi,np.round(u*32768),np.round(nr*24)]; _,first,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); inv=inv.ravel(); p=v[vi[first]]; w=np.zeros((len(first),len(names))); w[:,IXN]=W[vi[first]]; top=np.argsort(-w,1)[:,:4]; w4=np.take_along_axis(w,top,1); w4/=w4.sum(1,keepdims=True)
        V_.append(p); N_.append(nr[first]); U_.append(np.c_[u[first,0],1-u[first,1]]); J_.append(top); W_.append(w4); I_.append(inv[t].reshape(-1,3)+k); k+=len(p)
    V_,N_,U_,J_,W_,I_=map(np.vstack,(V_,N_,U_,J_,W_,I_)); G=lambda q:np.c_[q[:,0],q[:,2],-q[:,1]]; hi=max(hi,V_[:,2].max()+SOLE); print(a,'vertices',len(V_),'triangles',len(I_),'lowest',round(V_[:,2].min()+SOLE,4))
    surf.append(dict(name=a,v=len(V_),t=len(I_),p=dump(G(V_+[0,0,SOLE])/K,'<f4'),n=dump(G(N_),'<f4'),uv=dump(U_,'<f4'),j=dump(J_,'<i4'),w=dump(W_,'<f4'),i=dump(I_[:,[0,2,1]],'<i4')))
os.makedirs(OUT,exist_ok=True); open(OUT+'/hero.bin','wb').write(bl); json.dump(dict(name='hero',scale=K,surfaces=surf,bones=[dict(name=b,parent=parent.get(b,''),g=R[b].T.ravel().tolist()) for b in names]),open(OUT+'/hero.json','w')); print('scale',round(K,4),'height',round(hi,3),'bones',len(names)); print({b:H[b].round(3).tolist() for b in('pelvis','thigh_l','calf_l','foot_l','ball_l','spine_01','spine_03','neck_01','Head','upperarm_l','hand_l')})
import shutil
for a in('skin','cloth'): shutil.copy(f'hero_{a}.png',f'{OUT}/hero_{a}.png'); shutil.copy(f'hero_{a}_n.png',f'{OUT}/hero_{a}_form.png')
