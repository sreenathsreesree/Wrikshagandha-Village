# Game mesh: lighten, unwrap into two 2048 sheets, bake shade/relief/position from the detailed pieces.
import sys,time; t0=time.time(); from wear import *
P.update(pickle.load(open('wear.pkl','rb'))); HA=pickle.load(open('hair.pkl','rb')); T=2048
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; view=bpy.context.view_layer
def mk(n,v,f,uv=None,per=None,smooth=True):
    me=bpy.data.meshes.new(n); me.from_pydata(np.asarray(v).tolist(),[],[list(q) for q in f]); me.polygons.foreach_set('use_smooth',[smooth]*len(me.polygons)); o=bpy.data.objects.new(n,me); sc.collection.objects.link(o)
    if uv is not None or per is not None:
        l=me.uv_layers.new(name='UVMap'); vi=np.empty(len(me.loops),int); me.loops.foreach_get('vertex_index',vi); q=np.asarray(uv)[vi] if per is None else np.asarray(per,float); l.data.foreach_set('uv',q.astype('f').ravel())
    return o
def only(*o,active=None): bpy.ops.object.select_all(action='DESELECT'); [q.select_set(True) for q in o]; view.objects.active=active or o[-1]
def dec(o,n): 
    only(o); m=o.modifiers.new('d','DECIMATE'); t=sum(len(p.vertices)-2 for p in o.data.polygons); m.ratio=min(1,n/t); m.use_collapse_triangulate=True; bpy.ops.object.modifier_apply(modifier='d')
def tris(o): return sum(len(p.vertices)-2 for p in o.data.polygons)
# ---- skin pieces from the body, with the maker's own texture coordinates kept for the masks
inside=[]; cen=np.array([V[f].mean(0) for f in BF]); BT=[t for t,g in zip(FT,G) if g=='body']
mouth_uv=np.array([VT[t].mean(0) for t in BT]); inner=(mouth_uv[:,1]<.145)&(mouth_uv[:,0]>.755)                      # the inside of the mouth has its own island
def take(sel): return [f for f,s in zip(BF,sel) if s],[t for t,s in zip(BT,sel) if s]
arm=(WR-EL)/np.linalg.norm(WR-EL); q=cen*[1,1,1]; ax=np.abs(cen[:,0]); reach=(np.c_[ax,cen[:,1:]]-CUFF)@arm
sel=dict(head=(cen[:,2]>1.375)&(ax<.105)&~inner|((cen[:,2]>1.285)&(ax<.036)&(cen[:,1]<0)&~inner))
ring_=collar_ring(np.linspace(0,1,120),-.004,.0115); ra_=np.arctan2(ring_[:,0],ring_[:,1]); o_=np.argsort(ra_); rh_=collar_ring(np.linspace(0,1,120),.034,.0085); rr_=np.minimum(np.hypot(ring_[:,0],ring_[:,1]),np.hypot(rh_[:,0],rh_[:,1])+.009)[o_]; aa_=np.arctan2(cen[:,0],cen[:,1]); rl_=np.interp(aa_,ra_[o_],rr_); zl_=np.interp(aa_,ra_[o_],ring_[o_,2]); rc_=np.hypot(cen[:,0],cen[:,1]); rout=(rc_>rl_-.009)|((rc_>rl_-.016)&(cen[:,2]<zl_+.003))|(cen[:,2]<zl_-.030)
sel['head']&=~(rout&(cen[:,2]<1.50)&~((ax<.036)&(cen[:,1]<0)))                     # no skin where the kurta covers him
for s,n in((1,'l'),(-1,'r')): sel['arm_'+n]=(cen[:,0]*s>.3)&(reach>-.035); sel['leg_'+n]=(cen[:,0]*s>0)&(cen[:,2]<.33)&(ax<.3)
high,low={},{}
def sub(f): ix=np.unique([i for q in f for i in q]); m={i:k for k,i in enumerate(ix)}; return V[ix],[[m[i] for i in q] for q in f]
for n,s in sel.items():
    f,t=take(s); v,g=sub(f); v=v.copy()
    if n=='head':                                            # skin under the collar steps back so it never shows through
        cb_=np.array([collar_base(x,y) for x,y,_ in v]); k_=.014*st(0,.022,cb_-v[:,2])*st(.045,.075,np.hypot(v[:,0],v[:,1])); r_=np.hypot(v[:,0],v[:,1])+1e-9; v[:,0]-=v[:,0]/r_*k_; v[:,1]-=v[:,1]/r_*k_; v[:,2]-=k_*.6
    per=[VT[i] for q in t for i in q]; h=mk('H_'+n,v,g,per=per); m=h.modifiers.new('s','SUBSURF'); m.levels=2; only(h); bpy.ops.object.modifier_apply(modifier='s'); high[n]=h
    o=mk('L_'+n,v,g,per=per); low[n]=o
# unwrap skin before lightening
def unwrap(o,seam=None,smart=False):
    only(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    if smart: bpy.ops.uv.smart_project(angle_limit=math.radians(75),island_margin=.004)
    else: bpy.ops.uv.unwrap(method='ANGLE_BASED',margin=.004)
    bpy.ops.object.mode_set(mode='OBJECT')
def seams(o,fn):
    for e in o.data.edges: a,b=[o.data.vertices[i].co for i in e.vertices]; e.use_seam=bool(fn(np.array(a),np.array(b)))
hz=V[np.unique([i for f in BF for i in f])][:,2].max()
seams(low['head'],lambda a,b: abs(a[0])<1e-4 and abs(b[0])<1e-4 and (a[1]+b[1])/2>-.03 and (a[2]+b[2])/2>1.3)
for n in('head','arm_l','arm_r','leg_l','leg_r'): unwrap(low[n],smart=n!='head')
dec(low['head'],5600)
for n in('arm_l','arm_r'): dec(low[n],1350)
for n in('leg_l','leg_r'): dec(low[n],850)
# ---- cloth
def clothlow(n,k): o=mk('L_'+n,P[n][0],P[n][1]); dec(o,k); low[n]=o; high[n]=mk('H_'+n,P[n][0],P[n][1])
clothlow('kurta',5200); clothlow('dhoti',5000)
def yseam(o): seams(o,lambda a,b: False)
def side(o,xc):
    """cut at the sides, front and back become two pieces"""
    yc=.012
for n in('kurta','dhoti'): unwrap(low[n],smart=True)
def gridlow(n,nu,nv,ku,kv,rect,closed=False):
    """a regular sheet, thinned to every ku-th / kv-th line, laid straight into its rectangle (px: x,y,w,h, v downwards)"""
    v=P[n][0][:nu*nv].reshape(nv,nu,3); iu=np.unique(np.round(np.linspace(0,nu-1 if not closed else nu,ku)).astype(int)); iv=np.unique(np.round(np.linspace(0,nv-1,kv)).astype(int)); q=np.array([[v[j,i%nu] for i in iu] for j in iv]); W,H=len(iu),len(iv); x,y,w,h=rect
    uv=np.array([[((x+4+(w-8)*i/(iu[-1]))/T,1-(y+4+(h-8)*j/(iv[-1]))/T) for i in iu] for j in iv]).reshape(-1,2); f=[(j*W+i,j*W+i+1,(j+1)*W+i+1,(j+1)*W+i) for j in range(H-1) for i in range(W-1)]; f=[t[::-1] for t in f] if n in('cuff_l',) else f; low[n]=mk('L_'+n,q.reshape(-1,3),f,uv); high[n]=mk('H_'+n,*P[n][:2]); return f
RC=dict(shawl=(0,1188,400,860),pleat=(404,1188,150,860),collar=(1184,870,864,70),cuff_l=(1184,945,430,100),cuff_r=(1618,945,430,100),placket=(1184,1050,300,40),strap=(1184,1096,430,80),sole=(1618,1050,120,120),bracelet=(1742,1050,60,120),button=(1806,1050,60,120),fringe=(1870,1050,60,120),hair=(558,1188,1490,860),hairbase=(1934,1050,110,120))
gridlow('shawl',49,190,17,58,RC['shawl']); gridlow('pleat',31,80,11,24,RC['pleat'])
for n in('cuff_l','cuff_r'): gridlow(n,64,34,17,10,RC[n],True)
def rectmap(n,k=None,reg=None):
    v,f,uv=P[n]; x,y,w,h=RC[reg or n.split('_')[0]]; u=np.c_[(x+3+(w-6)*np.clip(uv[:,0],0,1))/T,1-(y+3+(h-6)*np.clip(uv[:,1],0,1))/T]; o=mk('L_'+n,v,f,u); high[n]=mk('H_'+n,v,f); low[n]=o
    if k: dec(o,k)
rectmap('collar',620); rectmap('placket',200)
for s in 'lr': rectmap('strap_'+s,400); rectmap('sole_'+s,220)
rectmap('bracelet',260); rectmap('button',160); rectmap('fringe',340)
# ---- hair: the one sculpted piece, lightened; its strands live in the relief and the colour
low['hair']=mk('L_hair',HA['v'],HA['f']); dec(low['hair'],7600); unwrap(low['hair'],smart=True); high['hair']=mk('H_hair',HA['hi'],HA['f']); at_=high['hair'].data.attributes.new('strand','FLOAT_COLOR','POINT'); at_.data.foreach_set('color',HA['col'].astype('f').ravel())
# ---- eyes
for s,n in((1,'l'),(-1,'r')):
    f=[q for q,g in zip(F,G) if g==f'helper-{n}-eye']; v,g=sub(f); c=(v.min(0)+v.max(0))/2; r=np.ptp(v[:,0])/2; o=mk('L_eye_'+n,v,g,np.c_[.5+(v[:,0]-c[0])/r*.5,.5+(v[:,2]-c[2])/r*.5]); 
    import bmesh; bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm,geom=[q for q in bm.verts if q.co.y>c[1]+.004],context='VERTS'); bm.to_mesh(o.data); bm.free(); x,y=(1792,1792) if s>0 else (1536,1792); l=o.data.uv_layers.active.data
    for q in l: q.uv=((x+6+244*q.uv[0])/T,1-(y+256-6-244*q.uv[1])/T)
    low['eye_'+n]=o; print('eye',n,c.round(4),round(r,4))
SK=['head','arm_l','arm_r','leg_l','leg_r','eye_l','eye_r']
# ---- pack the free pieces into their rectangles
def place(names,rect,scale):
    os_=[low[n] for n in names]
    for n,k in zip(names,scale):
        l=low[n].data.uv_layers.active.data; u=np.empty(len(l)*2,'f'); l.foreach_get('uv',u); u=u.reshape(-1,2); me=low[n].data; me.calc_loop_triangles(); t=np.array([q.loops for q in me.loop_triangles]); a=u[t]; A=abs((a[:,1,0]-a[:,0,0])*(a[:,2,1]-a[:,0,1])-(a[:,2,0]-a[:,0,0])*(a[:,1,1]-a[:,0,1])).sum()/2; S3=sum(p.area for p in me.polygons); u*=math.sqrt(S3/A)*k; l.foreach_set('uv',u.ravel())
    only(*os_); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(margin=.004,rotate=False,margin_method='FRACTION'); bpy.ops.object.mode_set(mode='OBJECT'); lo_=np.array([9.,9.]);hi_=-lo_
    for o in os_: l=o.data.uv_layers.active.data; u=np.empty(len(l)*2,'f'); l.foreach_get('uv',u); u=u.reshape(-1,2); lo_=np.minimum(lo_,u.min(0)); hi_=np.maximum(hi_,u.max(0))
    x,y,w,h=rect; k=min((w-8)/(hi_[0]-lo_[0]),(h-8)/(hi_[1]-lo_[1]))
    for o in os_: l=o.data.uv_layers.active.data; u=np.empty(len(l)*2,'f'); l.foreach_get('uv',u); u=u.reshape(-1,2); u=(u-lo_)*k; u=np.c_[(x+4+u[:,0])/T,1-(y+h-4)/T+u[:,1]/T]; l.foreach_set('uv',u.astype('f').ravel())
    print(names,'px/m',round(k*scale[0]))
place(['head'],(0,0,1530,2048),[1]); place(['arm_l','arm_r','leg_l','leg_r'],(1534,0,514,1780),[1,1,1,1]); place(['kurta'],(0,0,1180,1184),[1]); place(['dhoti'],(1184,0,864,866),[1]); place(['hair'],RC['hair'],[1])
for n,o in low.items():                          # every face looks outward
    if n in('shawl','pleat','placket','hair','eye_l','eye_r','cuff_l','cuff_r','collar','kurta'): continue
    only(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
print('triangles',{n:tris(o) for n,o in low.items()},'sum',sum(tris(o) for o in low.values()),round(time.time()-t0,1),flush=True)
# ---- baking
img={k:bpy.data.images.new(k,T,T,alpha=True,float_buffer=True,is_data=True) for k in('sP','sN','sA','sM','cP','cN','cA','cM')}
mats={}
for a in 'sc':
    m=bpy.data.materials.new('low_'+a); m.use_nodes=True; mats[a]=m
    for k in img:
        if k[0]==a: q=m.node_tree.nodes.new('ShaderNodeTexImage'); q.name=k; q.image=img[k]
for n,o in low.items(): o.data.materials.clear(); o.data.materials.append(mats['s' if n in SK else 'c'])
em=bpy.data.materials.new('src'); em.use_nodes=True; nt=em.node_tree; nt.nodes.clear(); O=nt.nodes.new('ShaderNodeOutputMaterial'); E=nt.nodes.new('ShaderNodeEmission'); nt.links.new(E.outputs[0],O.inputs[0]); g=nt.nodes.new('ShaderNodeNewGeometry'); D_=nt.nodes.new('ShaderNodeBsdfDiffuse')
mt={k:nt.nodes.new('ShaderNodeTexImage') for k in('lips','fingernails','toenails','ears')}; cb=nt.nodes.new('ShaderNodeCombineColor'); mx=nt.nodes.new('ShaderNodeMath'); mx.operation='MAXIMUM'
for k,q in mt.items(): q.image=bpy.data.images.load(D+f'textures/mpfb_{k}.jpg'); q.image.colorspace_settings.name='Non-Color'
nt.links.new(mt['lips'].outputs[0],cb.inputs[0]); nt.links.new(mt['fingernails'].outputs[0],mx.inputs[0]); nt.links.new(mt['toenails'].outputs[0],mx.inputs[1]); nt.links.new(mx.outputs[0],cb.inputs[1]); nt.links.new(mt['ears'].outputs[0],cb.inputs[2])
for h in high.values(): h.data.materials.clear(); h.data.materials.append(em)
W=bpy.data.worlds.new('w'); sc.world=W; W.light_settings.distance=.16; bk=sc.render.bake; bk.use_clear=False; bk.margin=8; bk.margin_type='EXTEND'
def bake(n,kind,ty,src,ext,samples):
    o=low[n]; a='s' if n in SK else 'c'; m=mats[a]; m.node_tree.nodes.active=m.node_tree.nodes[a+kind]; sc.cycles.samples=samples
    for q in low.values(): q.hide_render=q is not o
    if src is not None:
        for k,h in high.items(): h.hide_render=(h is not src) if ty!='AO' else False
        bk.use_selected_to_active=True; bk.cage_extrusion=ext; bk.max_ray_distance=ext*2.6; only(src,o,active=o)
    else:
        for h in high.values(): h.hide_render=ty!='AO'
        bk.use_selected_to_active=False; only(o)
    bpy.ops.object.bake(type=ty)
lm=mats
for n in low:
    src=high.get(n); a='s' if n in SK else 'c'; ext=dict(head=.004,kurta=.009,dhoti=.011,shawl=.007,pleat=.007,hair=.007,cuff_l=.006,cuff_r=.006).get(n,.004)
    if n in('eye_l','eye_r'): continue
    for l in list(nt.links):
        if l.to_node is E: nt.links.remove(l)
    nt.links.new(g.outputs['Position'],E.inputs[0]); bake(n,'P','EMIT',src,ext,1); bake(n,'N','NORMAL',src,ext,1)
    if n=='hair': sa=nt.nodes.new('ShaderNodeAttribute'); sa.attribute_name='strand'; nt.links.new(sa.outputs['Color'],E.inputs[0]); bake(n,'M','EMIT',src,ext,1)
    if n in('head','arm_l','arm_r','leg_l','leg_r'): nt.links.new(cb.outputs[0],E.inputs[0]); bake(n,'M','EMIT',src,ext,1)
print('maps',round(time.time()-t0,1),flush=True)
for n in low:
    if n in('eye_l','eye_r','fringe','button'): continue
    bake(n,'A','AO',high[n],.004 if n not in('kurta','dhoti') else .009,12)
print('shade',round(time.time()-t0,1),flush=True)
for k,i in img.items(): a=np.empty(T*T*4,'f'); i.pixels.foreach_get(a); np.save(f'm_{k}.npy',a.reshape(T,T,4)[::-1,:,:3].astype('f'))
# shade for the hair, kept in the vertices
for q in high.values(): q.hide_render=True
high['head'].hide_render=False
for o in low.values(): 
    c=o.data.color_attributes.new('Shade','BYTE_COLOR','CORNER'); o.data.color_attributes.active_color=c; c.data.foreach_set('color',np.ones(len(o.data.loops)*4,'f'))
W.light_settings.distance=.07; sc.cycles.samples=48
for h in high.values(): bpy.data.objects.remove(h)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('hero.blend')); print('done',round(time.time()-t0,1))
