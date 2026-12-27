# Stage 3: the light model, its one 2048 sheet, the baked relief and shade, bones, and his few movements.
#   python finish.py OUT_DIR
import sys; OUTD=sys.argv[1] if len(sys.argv)>1 else 'out'; sys.argv=sys.argv[:1]; from sit import *; import pickle,time; t0=time.time(); D_=pickle.load(open('robe.pkl','rb')); O_,PV=D_['OUT'],D_['PV']; T=seated(); TX=2048
from scipy.spatial import cKDTree
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; view=bpy.context.view_layer
def mk(n,v,f):
    me=bpy.data.meshes.new(n); me.from_pydata(np.asarray(v).tolist(),[],[list(map(int,q)) for q in f]); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); o=bpy.data.objects.new(n,me); sc.collection.objects.link(o); return o
def only(*o,active=None): bpy.ops.object.select_all(action='DESELECT'); [q.select_set(True) for q in o]; view.objects.active=active or o[-1]
def tris(o): return sum(len(p.vertices)-2 for p in o.data.polygons)
def dec(o,n): only(o); m=o.modifiers.new('d','DECIMATE'); m.ratio=min(1,n/tris(o)); m.use_collapse_triangulate=True; bpy.ops.object.modifier_apply(modifier='d')
# skin that can be seen: not what lies well inside the cloth or the hair
cloth=[BVHTree.FromPolygons([Vec(q) for q in O_[n][0]],O_[n][1].tolist()) for n in('dhoti','robe','hair','beard')]
def inside(t,p): c,n,_,r=t.find_nearest(Vec(p)); return r if (Vec(p)-c).dot(n)<0 else -r
cen=np.array([PV[f].mean(0) for f in BF]); hid=np.array([max(inside(t,p) for t in cloth)>.010 for p in cen]); HD=T['head'][1]; top=cen[:,2]>T['neck_01'][1][2]+.012
mouth=np.array([VT[t].mean(0) for t,g in zip(FT,G) if g=='body']); inner=(mouth[:,1]<.145)&(mouth[:,0]>.755)
def sub(sel): f=[BF[i] for i in np.nonzero(sel)[0]]; ix=np.unique([i for q in f for i in q]); m={i:k for k,i in enumerate(ix)}; return PV[ix],[[m[i] for i in q] for q in f]
low,high={},{}
for n,s,k in(('head',top&~hid&~inner,3600),('body',~top&~hid,3900)):
    v,f=sub(s); h=mk('H_'+n,v,f); m=h.modifiers.new('s','SUBSURF'); m.levels=2; only(h); bpy.ops.object.modifier_apply(modifier='s'); high[n]=h; low[n]=mk('L_'+n,v,f); dec(low[n],k)
for n,k in(('dhoti',3300),('robe',3900),('hair',2100),('beard',2900),('brows',420)): high[n]=mk('H_'+n,*O_[n]); low[n]=mk('L_'+n,*O_[n]); dec(low[n],k)
low['beads']=mk('L_beads',*O_['beads'])
eyes={}
for s,n in((1,'l'),(-1,'r')):
    f=[q for q,g in zip(F,G) if g==f'helper-{n}-eye']; ix=np.unique([i for q in f for i in q]); m={i:k for k,i in enumerate(ix)}; o=mk('L_eye_'+n,PV[ix],[[m[i] for i in q] for q in f]); Rh=T['head'][0]; q=(PV[ix]-HD)@Rh; c=(q.min(0)+q.max(0))/2; r=np.ptp(q[:,0])/2; u=o.data.uv_layers.new(name='UVMap').data; x0=1536 if s>0 else 1792
    for l in o.data.loops: a=q[l.vertex_index]; u[l.index].uv=((x0+6+244*(.5+(a[0]-c[0])/r*.5))/TX,1-(1500+256-6-244*(.5+(a[2]-c[2])/r*.5))/TX)
    import bmesh; bm=bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[w for w in bm.verts if (np.array(w.co)-HD)@Rh[:,1]>c[1]+.004],context='VERTS'); bm.to_mesh(o.data); bm.free(); low['eye_'+n]=o; eyes[n]=(c.tolist(),float(r))
RC=dict(head=(0,0,900,900),body=(0,904,900,592),robe=(904,0,1144,800),dhoti=(904,804,1144,692),beard=(0,1500,760,548),hair=(764,1500,560,548),brows=(1328,1500,200,200),beads=(1328,1704,200,200))
for n,(x,y,w,h) in RC.items():
    o=low[n]; only(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    if n not in('beads',): bpy.ops.mesh.normals_make_consistent(inside=False) if n not in('head','body') else None
    bpy.ops.uv.smart_project(angle_limit=math.radians(72),island_margin=.004); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=.005,rotate=True,margin_method='FRACTION'); bpy.ops.object.mode_set(mode='OBJECT'); l=o.data.uv_layers.active.data; u=np.empty(len(l)*2,'f'); l.foreach_get('uv',u); u=u.reshape(-1,2); a,b=u.min(0),u.max(0); u=(u-a)*min((w-8)/(b[0]-a[0]),(h-8)/(b[1]-a[1])); u=np.c_[(x+4+u[:,0])/TX,1-(y+h-4-u[:,1])/TX]; l.foreach_set('uv',u.astype('f').ravel())
print('triangles',{n:tris(o) for n,o in low.items()},sum(tris(o) for o in low.values()),round(time.time()-t0,1),flush=True)
# ---- baking: place, relief, shade
img={k:bpy.data.images.new(k,TX,TX,alpha=True,float_buffer=True,is_data=True) for k in 'PNA'}; lm=bpy.data.materials.new('low'); lm.use_nodes=True
for k in img: q=lm.node_tree.nodes.new('ShaderNodeTexImage'); q.name=k; q.image=img[k]
for o in low.values(): o.data.materials.clear(); o.data.materials.append(lm)
em=bpy.data.materials.new('src'); em.use_nodes=True; nt=em.node_tree; nt.nodes.clear(); O=nt.nodes.new('ShaderNodeOutputMaterial'); E=nt.nodes.new('ShaderNodeEmission'); g=nt.nodes.new('ShaderNodeNewGeometry'); nt.links.new(E.outputs[0],O.inputs[0]); nt.links.new(g.outputs['Position'],E.inputs[0])
for h in high.values(): h.data.materials.clear(); h.data.materials.append(em)
W=bpy.data.worlds.new('w'); sc.world=W; W.light_settings.distance=.14; bk=sc.render.bake; bk.use_clear=False; bk.margin=8; bk.margin_type='EXTEND'
def bake(n,kind,ty,ext,spp):
    lm.node_tree.nodes.active=lm.node_tree.nodes[kind]; sc.cycles.samples=spp; o=low[n]; src=high.get(n)
    for q in low.values(): q.hide_render=q is not o
    for h in high.values(): h.hide_render=(h is not src) if ty!='AO' else False
    if src: bk.use_selected_to_active=True; bk.cage_extrusion=ext; bk.max_ray_distance=ext*2.6; only(src,o,active=o)
    else: bk.use_selected_to_active=False; only(o)
    bpy.ops.object.bake(type=ty)
for n in RC:
    if n=='beads': continue
    ext=dict(robe=.008,dhoti=.009,hair=.006,beard=.006,brows=.003).get(n,.004); bake(n,'P','EMIT',ext,1); bake(n,'N','NORMAL',ext,1); bake(n,'A','AO',ext,14)
print('baked',round(time.time()-t0,1),flush=True); M={}
for k,i in img.items(): a=np.empty(TX*TX*4,'f'); i.pixels.foreach_get(a); M[k]=a.reshape(TX,TX,4)[::-1,:,:3].astype('f')
np.savez('maps.npz',**M); json.dump(dict(HD=HD.tolist(),Rh=T['head'][0].tolist(),eyes=eyes,RC=RC,SHL=T['upperarm_l'][1].tolist()),open('look.json','w'))
# ---- bones: a small set, lying unturned in the seated pose
G_=lambda p:np.array([p[0],p[2],-p[1]]); LUMP=dict(root=['pelvis','thigh_l','thigh_r','calf_l','calf_r','foot_l','foot_r','ball_l','ball_r'],spine=['spine_01','spine_02'],chest=['spine_03','clavicle_l','clavicle_r'],neck=['neck_01'],head=['head'],arm_l=['upperarm_l'],fore_l=['lowerarm_l'],hand_l=['hand_l'],arm_r=['upperarm_r'],fore_r=['lowerarm_r'],hand_r=['hand_r'])
for b in order:
    for s in 'lr':
        if b.endswith('_'+s) and b.split('_')[0] in('thumb','index','middle','ring','pinky'): LUMP['hand_'+s].append(b)
NB=list(LUMP); PAR=dict(root='',spine='root',chest='spine',neck='chest',head='neck',arm_l='chest',fore_l='arm_l',hand_l='fore_l',arm_r='chest',fore_r='arm_r',hand_r='fore_r'); H={b:T[LUMP[b][0]][1] for b in NB}; H['root']=np.zeros(3)
SW=np.stack([BW[:,[IX[c] for c in LUMP[b]]].sum(1) for b in NB],1); kt=cKDTree(PV[np.unique([i for f in BF for i in f])]); bi=np.unique([i for f in BF for i in f])
def wt(n,v):
    r=np.zeros((len(v),len(NB)))
    if n in('hair','brows','eye_l','eye_r'): r[:,NB.index('head')]=1; return r
    if n=='beard': t=st(HD[2]-.02,HD[2]-.17,v[:,2]); r[:,NB.index('head')]=1-t*.75; r[:,NB.index('chest')]=t*.75; return r
    if n=='dhoti': t=st(.17,.27,v[:,2]); r[:,0]=1-t; r[:,1]=t; return r
    d,i=kt.query(v,k=6); w=1/(d+1e-3); r=(SW[bi[i]]*w[...,None]).sum(1)/w.sum(1,keepdims=True)
    if n=='beads': r[:,5:]=0
    if n=='robe':
        for a in('arm_r','fore_r','hand_r'): r[:,NB.index('chest')]+=r[:,NB.index(a)]; r[:,NB.index(a)]=0
    return r/r.sum(1,keepdims=True)
bl=bytearray()
def dump(a,t): o=len(bl); bl.extend(np.ascontiguousarray(a,t).tobytes()); return o
V_,N_,U_,J_,W_,I_,k=[],[],[],[],[],[],0
for n,o in low.items():
    me=o.data; v=np.array([q.co for q in me.vertices]); w=wt(n,v); me.calc_loop_triangles(); t=np.array([q.loops for q in me.loop_triangles]).ravel(); nr=np.array([c.vector for c in me.corner_normals]); vi=np.array([l.vertex_index for l in me.loops]); u=np.empty(len(me.loops)*2,'f'); me.uv_layers.active.data.foreach_get('uv',u); u=u.reshape(-1,2); key=np.c_[vi,np.round(u*32768),np.round(nr*24)]; _,first,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); inv=inv.ravel(); w4i=np.argsort(-w[vi[first]],1)[:,:4]; w4=np.take_along_axis(w[vi[first]],w4i,1); w4/=w4.sum(1,keepdims=True)
    V_.append(v[vi[first]]); N_.append(nr[first]); U_.append(np.c_[u[first,0],1-u[first,1]]); J_.append(w4i); W_.append(w4); I_.append(inv[t].reshape(-1,3)+k); k+=len(first)
V_,N_,U_,J_,W_,I_=map(np.vstack,(V_,N_,U_,J_,W_,I_)); g3=lambda q:np.c_[q[:,0],q[:,2],-q[:,1]]
mesh=dict(v=len(V_),t=len(I_),p=dump(g3(V_),'<f4'),n=dump(g3(N_),'<f4'),uv=dump(U_,'<f4'),j=dump(J_,'<i4'),w=dump(W_,'<f4'),i=dump(I_[:,[0,2,1]],'<i4'))
# ---- movement: the back breathes, both hands stay on the knees, and the right one can rise
from scipy.spatial.transform import Rotation as Ro
def frame(s): n='l' if s>0 else 'r'; h=T['hand_'+n][1]; a=T['middle_01_'+n][1]-h; a/=np.linalg.norm(a); k_=T['pinky_01_'+n][1]-T['index_01_'+n][1]; p=s*np.cross(k_,a); p-=a*(p@a); p/=np.linalg.norm(p); return np.stack([a,p,np.cross(a,p)],1)
FR={1:frame(1),-1:frame(-1)}; print('right palm at rest looks',FR[-1][:,1].round(2),'fingers',FR[-1][:,0].round(2))
def pose(breath=0,lean=(0,0,0),nod=(0,0,0),hand=None,mixh=0.):
    """world turns for every bone; nod: degrees down, to his left, tilt; hand: (place, fingers, palm) for the right one, mixh 0..1 from the knee"""
    R={'root':np.eye(3)}; R['spine']=ax(X_,-.45*breath+lean[0])@ax(Z_,lean[1]); R['chest']=ax(X_,-1.0*breath+lean[0]*1.6)@ax(Z_,lean[1]*1.8)@ax(Y_,lean[2]); R['neck']=ax(Z_,nod[1]*.45)@ax(X_,.35*breath+nod[0]*.4)@ax(Y_,nod[2]*.5); R['head']=ax(Z_,nod[1])@ax(X_,nod[0])@ax(Y_,nod[2]); P={'root':np.zeros(3)}
    for b in('spine','chest','neck','head','arm_l','arm_r'): P[b]=P[PAR[b]]+R[PAR[b]]@(H[b]-H[PAR[b]])
    for s,n in((1,'l'),(-1,'r')):
        tg=H['hand_'+n].copy(); Rh=np.eye(3); pole=np.array([s*.7,.75,-.1])
        if s<0 and hand is not None and mixh>0:
            q,f,pm=[np.array(z,float) for z in hand]; f/=np.linalg.norm(f); pm-=f*(pm@f); pm/=np.linalg.norm(pm); Rt=np.stack([f,pm,np.cross(f,pm)],1)@FR[s].T; Rh=Ro.from_rotvec(Ro.from_matrix(Rt).as_rotvec()*mixh).as_matrix(); tg=tg*(1-mixh)+q*mixh+np.array([-.03,-.06,.05])*math.sin(math.pi*mixh); pole=pole*(1-mixh)+np.array([-.75,.35,-.75])*mixh
        a=P['arm_'+n]; u0=H['fore_'+n]-H['arm_'+n]; f0=H['hand_'+n]-H['fore_'+n]; e=reach(a,tg,np.linalg.norm(u0),np.linalg.norm(f0),pole); R['arm_'+n]=rotv(u0,e-a); R['fore_'+n]=rotv(R['arm_'+n]@f0,tg-e)@R['arm_'+n]
        q_=Ro.from_matrix(R['fore_'+n].T@Rh).as_rotvec(); fa=f0/np.linalg.norm(f0); R['fore_'+n]=R['fore_'+n]@Ro.from_rotvec(fa*(q_@fa)*.5).as_matrix(); R['hand_'+n]=Rh; P['fore_'+n]=e; P['hand_'+n]=tg
    return R
C3=np.array([[1,0,0],[0,0,1],[0,-1,0.]])                                                                             # z up, front -y  ->  y up, front +z
def clip(name,secs,fn,loop,hz=12):
    n=int(secs*hz); q=[]
    for i in range(n+1): R=pose(**fn(i/n*secs)); q.append([Ro.from_matrix(C3@(R[PAR[b]].T@R[b] if PAR[b] else R[b])@C3.T).as_quat() for b in NB])
    return dict(name=name,secs=secs,hz=hz,n=n+1,loop=loop,q=dump(np.array(q).transpose(1,0,2),'<f4'))
s_=lambda t,T_,p=0.:math.sin(2*math.pi*t/T_+p); up=lambda t,a,b,c,d:float(st(a,b,t)*st(d,c,t))
idle=lambda t:dict(breath=s_(t,4.),lean=(.25*s_(t,12.),.5*s_(t,12.,1.),0),nod=(1.0*s_(t,4.,-.5)+.8*s_(t,12.),1.6*s_(t,12.,.8),.7*s_(t,6.)))
def talk(t): k=.86+.14*s_(t,3.); w=s_(t,6.); return dict(breath=s_(t,3.),lean=(1.6+.5*s_(t,6.,.5),-1.2+.8*w,0),nod=(2.5+2.4*s_(t,3.,.6),1.5*w,1.2*s_(t,6.,1.)),hand=((-.255+.035*w,-.395+.03*s_(t,3.),.315+.035*s_(t,3.,.9)),(.12+.25*w,-.90,.30+.15*s_(t,3.)),(.18,.10+.1*w,1.)),mixh=1.)
def greet(t): m=up(t,.1,1.15,2.5,3.7); return dict(breath=.5*s_(t,4.),lean=(1.2*m,0,0),nod=(5.*up(t,.4,1.3,2.3,3.4),0,0),hand=((-.275,-.255,.545),(-.02,-.10,1.),(.08,-1.,-.12)),mixh=max(m,0))
clips=[clip('idle',12.,idle,True),clip('talk',6.,talk,True),clip('greet',4.,greet,False)]
os.makedirs(OUTD,exist_ok=True); open(OUTD+'/sage.bin','wb').write(bl); json.dump(dict(mesh=mesh,bones=[dict(name=b,parent=PAR[b],at=G_(H[b]).tolist()) for b in NB],clips=clips),open(OUTD+'/sage.json','w')); print('done',round(time.time()-t0,1),'bones',len(NB),'verts',len(V_)); pickle.dump(dict(V=V_,I=I_,U=U_,J=J_,W=W_,H=H,NB=NB,PAR=PAR,poses={n:pose(**f) for n,f in(('idle',idle(1.)),('talk',talk(.5)),('greet',greet(1.8)))}),open('check.pkl','wb'))
