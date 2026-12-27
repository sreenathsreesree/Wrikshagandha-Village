# His clothes and hair, each as a detailed surface; colours come later. Everything original.
import bpy, sys, math, numpy as np; sys.path.insert(0,'.')
from base import *; from mathutils.bvhtree import BVHTree; from mathutils import Vector as Vec
from scipy.ndimage import map_coordinates; from skimage.measure import marching_cubes
st=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
smax=lambda a,b,k:-smin(-a,-b,k)
def cap(p,a,b,ra,rb): a=np.array(a,float);b=np.array(b,float);d=b-a;t=np.clip(((p-a)@d)/(d@d),0,1);return np.linalg.norm(p-a-t[...,None]*d,axis=-1)-(ra+(rb-ra)*t)
def ell(p,c,r): r=np.array(r,float);q=p-np.array(c,float);k0=np.linalg.norm(q/r,axis=-1);k1=np.linalg.norm(q/(r*r),axis=-1)+1e-9;return k0*(k0-1)/k1
def grad(f,p,e=.003): return np.stack([f(p+np.eye(3)[i]*e)-f(p-np.eye(3)[i]*e) for i in range(3)],-1)/(2*e)
def project(f,p,off,n=7):
    p=np.array(p,float)
    for _ in range(n): g=grad(f,p);g/=np.linalg.norm(g,axis=-1,keepdims=True)+1e-9;p-=(f(p)-off)[...,None]*g
    return p
V,VT,F,FT,G=human()
def joint(n): ix=np.unique([i for f,g in zip(F,G) if g=='joint-'+n for i in f]); return V[ix].mean(0)
J={n:joint(n) for n in ('head','neck','l-shoulder','l-elbow','l-hand','l-upper-leg','l-knee','l-ankle','pelvis','spine-1','spine-2','l-clavicle','l-foot-1','l-foot-2')}
BF=[f for f,g in zip(F,G) if g=='body']
tree=BVHTree.FromPolygons([Vec(v) for v in V],BF)
class Field:
    """Signed distance to the body on a grid, read back smoothly."""
    def __init__(s,lo,hi,h=.014):
        s.lo=np.array(lo);s.h=h; ax=[np.arange(l,u+h,h) for l,u in zip(lo,hi)]; g=np.stack(np.meshgrid(*ax,indexing='ij'),-1); q=g.reshape(-1,3); d=np.empty(len(q))
        for i,p in enumerate(q): c,n,_,r=tree.find_nearest(p); d[i]=r if (Vec(p)-c).dot(n)>0 else -r
        s.d=d.reshape(g.shape[:3])
    def __call__(s,p): q=(p-s.lo)/s.h; return map_coordinates(s.d,np.moveaxis(q,-1,0),order=1,mode='nearest')
import os,pickle
if os.path.exists('field.pkl'): body=pickle.load(open('field.pkl','rb'))
else: body=Field((-.62,-.22,.0),(.62,.24,1.62)); pickle.dump(body,open('field.pkl','wb'))
def outward(v,f):
    v=np.asarray(v);t=np.array([(q[0],q[i],q[i+1]) for q in f for i in range(1,len(q)-1)]); vol=np.einsum('ij,ij->i',v[t[:,0]],np.cross(v[t[:,1]],v[t[:,2]])).sum(); print('volume',round(float(vol)/6,4)); return f if vol>0 else [tuple(q)[::-1] for q in f]
def mc(f,lo,hi,h): ax=[np.arange(l,u+h,h) for l,u in zip(lo,hi)]; g=np.stack(np.meshgrid(*ax,indexing='ij'),-1); v,t,_,_=marching_cubes(f(g),0,spacing=(h,)*3); return v+np.array(lo),t[:,::-1]
P={}   # name -> (verts, faces, param uv per vertex)
def put(n,v,f,uv=None): P[n]=(np.asarray(v,float),[tuple(int(i) for i in q) for q in f],np.zeros((len(v),2)) if uv is None else np.asarray(uv,float))
def sheet(fn,nu,nv,closed=False):
    U,W=np.meshgrid(np.linspace(0,1,nu,endpoint=not closed),np.linspace(0,1,nv)); p=fn(U,W).reshape(-1,3); f=[(j*nu+i,j*nu+(i+1)%nu,(j+1)*nu+(i+1)%nu,(j+1)*nu+i) for j in range(nv-1) for i in range(nu if closed else nu-1)]; return p,f,np.c_[U.ravel(),W.ravel()]
def tube(pts,r,seg=8,flat=1.,up=None):
    Q=np.array(pts,float);n=len(Q);v=[];uv=[]
    for k in range(n):
        d=Q[min(k+1,n-1)]-Q[max(k-1,0)];d/=np.linalg.norm(d)+1e-9;a=np.cross(d,up[k] if up is not None else [.31,.2,.93]);a/=np.linalg.norm(a)+1e-9;b=np.cross(a,d);q=r[k] if hasattr(r,'__len__') else r
        for i in range(seg): t=2*math.pi*i/seg;v.append(Q[k]+a*q*math.cos(t)+b*q*flat*math.sin(t));uv.append((i/seg,k/(n-1)))
    f=[(k*seg+i,k*seg+(i+1)%seg,(k+1)*seg+(i+1)%seg,(k+1)*seg+i) for k in range(n-1) for i in range(seg)]; return v,f+[tuple(range(seg))[::-1],tuple((n-1)*seg+i for i in range(seg))],uv
SH,EL,WR=J['l-shoulder'],J['l-elbow'],J['l-hand']; HIP,KN,AN=J['l-upper-leg'],J['l-knee'],J['l-ankle']; M=np.array([-1,1,1.])
CUFF=EL+(WR-EL)*.10; HEM=.655; NECKZ=J['neck'][2]
def ease(p):
    """the kurta's loose shape: body with room to move, a flared skirt over the dhoti"""
    q=p.copy(); q[...,0]=np.abs(q[...,0]); arm=(WR-EL)/np.linalg.norm(WR-EL); z=p[...,2]
    d=body(p)-(.011+.007*st(1.25,1.0,z)); d=smin(d,cap(q,SH+[0,0,-.01],EL,.058,.052),.03); d=smin(d,cap(q,EL,CUFF+arm*.03,.052,.050),.02); d=d+.4*st(1.00,.88,z)+.4*st(1.02,.98,z)*st(.25,.29,q[...,0])
    rx=np.interp(z,[HEM,.80,.92,1.02,1.12,1.22,1.30],[.230,.217,.202,.186,.166,.140,.09]); ry=np.interp(z,[HEM,.80,.92,1.02,1.12,1.22,1.30],[.166,.157,.147,.134,.118,.095,.06]); e=(np.hypot(q[...,0]/rx,(p[...,1]-.008)/ry)-1)*ry; e=np.maximum(e,z-1.30); e=np.maximum(e,.58-z); return smin(d,e,.075)+.008*st(1.35,1.1,z)
# ------------------------------------------------ kurta: eased from the body, then let fall as cloth
DH=None
def kurta_sim(frames=30):
    def f(p):
        q=p.copy(); q[...,0]=np.abs(q[...,0]); arm=(WR-EL)/np.linalg.norm(WR-EL); z=p[...,2]
        return ease(p)
    v,t=mc(f,(-.52,-.22,.59),(.52,.24,1.56),.0125); t=np.array(outward(v,t.tolist())); me=bpy.data.meshes.new('k'); me.from_pydata(v.tolist(),[],t.tolist()); me.update(); o=bpy.data.objects.new('k',me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active=o; o.select_set(True)
    import bmesh; bm=bmesh.new(); bm.from_mesh(me); arm=(WR-EL)/np.linalg.norm(WR-EL)
    def cut(c,n): bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=c,plane_no=n,clear_outer=True)
    cut((0,0,HEM),(0,0,-1))
    for s in(1,-1): c=CUFF*[s,1,1]; a=arm*[s,1,1]; g=[x for x in bm.faces if x.calc_center_median().x*s>.30]; gg=set(g); vs={q for x in g for q in x.verts}; es={q for x in g for q in x.edges}; bmesh.ops.bisect_plane(bm,geom=list(vs)+list(es)+g,plane_co=c,plane_no=a,clear_outer=True)
    # neck opening: a sloping ring
    vs=[q for q in bm.verts if (q.co.z>collar_base(q.co.x,q.co.y)+.004 and math.hypot(q.co.x,q.co.y)<.092) or q.co.z>1.485]; bmesh.ops.delete(bm,geom=vs,context='VERTS')
    lone=[q for q in bm.verts if not q.link_faces]; bmesh.ops.delete(bm,geom=lone,context='VERTS')
    bm.verts.ensure_lookup_table(); seen=set(); best=[]
    for q in bm.verts:
        if q in seen: continue
        part=[];todo=[q];seen.add(q)
        while todo:
            a=todo.pop(); part.append(a)
            for e in a.link_edges:
                b=e.other_vert(a)
                if b not in seen: seen.add(b); todo.append(b)
        best=max(best,part,key=len)
    keep=set(best); bmesh.ops.delete(bm,geom=[q for q in bm.verts if q not in keep],context='VERTS'); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.0008); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    rim=[q for q in bm.verts if q.is_boundary and q.co.z>1.36 and abs(q.co.x)<.15]
    for _ in range(14):
        new={q:sum((e.other_vert(q).co for e in q.link_edges if e.is_boundary),Vec())/max(1,sum(e.is_boundary for e in q.link_edges)) for q in rim}
        for q in rim: q.co=q.co*.5+new[q]*.5
    bmesh.ops.smooth_vert(bm,verts=bm.verts,factor=.5,use_axis_x=True,use_axis_y=True,use_axis_z=True); bm.to_mesh(me); bm.free()
    bpy.ops.object.quadriflow_remesh(target_faces=5200,use_preserve_boundary=True,seed=1); me=o.data
    pin=o.vertex_groups.new(name='pin'); co=np.empty(len(me.vertices)*3); me.vertices.foreach_get('co',co); co=co.reshape(-1,3)
    for i,p in enumerate(co):
        w=max(0,1-(collar_base(p[0],p[1])-p[2])/.045) if math.hypot(p[0],p[1])<.13 and p[2]>1.35 else 0; q=np.array([abs(p[0]),p[1],p[2]]); t=(q-CUFF)@arm; w=max(w,1. if t>-.012 and p[2]<1.4 and abs(p[0])>.3 else 0); pin.add([i],float(np.clip(w,0,1)),'REPLACE')
    m=o.modifiers.new('sub','SUBSURF'); m.levels=1; bpy.ops.object.modifier_apply(modifier='sub')
    bm_=bpy.data.meshes.new('b'); bm_.from_pydata(np.vstack([V,DH[0]]).tolist(),[],[list(f) for f in BF]+[[i+len(V) for i in f] for f in DH[1]]); b=bpy.data.objects.new('b',bm_); bpy.context.scene.collection.objects.link(b); cm=b.modifiers.new('c','COLLISION'); b.collision.thickness_outer=.006; b.collision.cloth_friction=8
    c=o.modifiers.new('cloth','CLOTH'); s=c.settings; s.quality=7; s.mass=.22; s.tension_stiffness=28; s.compression_stiffness=28; s.shear_stiffness=16; s.bending_stiffness=1.6; s.vertex_group_mass='pin'; s.shrink_min=-.012; c.collision_settings.distance_min=.004; c.collision_settings.collision_quality=3; c.point_cache.frame_end=frames; sc=bpy.context.scene; sc.frame_end=frames
    for i in range(1,frames+1): sc.frame_set(i)
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data; v=np.array([q.co for q in e.vertices]); f=[tuple(p.vertices) for p in e.polygons]; bpy.data.objects.remove(o); bpy.data.objects.remove(b); return v,f
def collar_base(x,y):
    t=math.atan2(abs(x),y-.0); return 1.476-.068*(.5-.5*math.cos(t))**2.6      # high at the nape, low at the throat
def collar_ring(U,up,off):
    """a line round the neck, `up` above the collar's seam"""
    t=-math.pi*.945+2*math.pi*.945*U; dr=np.stack([np.sin(t),np.cos(t),0*t],-1); z=1.476-.068*(.5-.5*np.cos(t))**2.6+up; c=np.stack([0*t,-.004-.10*(z-1.45),z],-1); r=np.full(t.shape,.03)
    for _ in range(40): d=body(c+dr*r[...,None]); r=r+np.clip(d*-1+off,-.004,.004)*1.0
    from scipy.ndimage import gaussian_filter1d as g1; r=g1(r,3,axis=-1,mode='nearest'); return c+dr*r[...,None]
def kurta():
    if os.path.exists('kurta.pkl'): v,f=pickle.load(open('kurta.pkl','rb'))
    else: v,f=kurta_sim(); pickle.dump((v,f),open('kurta.pkl','wb'))
    import bmesh; me=bpy.data.meshes.new('kc'); me.from_pydata(np.asarray(v).tolist(),[],[list(q) for q in f]); bm=bmesh.new(); bm.from_mesh(me); sl=.015/.16
    for sg in(1,-1):
        for sy in(1,-1):
            g=[x for x in bm.faces if x.calc_center_median().x*sg>.09 and x.calc_center_median().z<.835]; n=Vec((0,sy,sl)); bmesh.ops.bisect_plane(bm,geom=list({q for x in g for q in x.verts})+list({q for x in g for q in x.edges})+g,plane_co=(0,.012,.84),plane_no=n)
    def gone(x):
        c=x.calc_center_median(); w=.026*float(st(1.29,1.40,c.z)); return (c.z<.84 and abs(c.x)>.09 and abs(c.y-.012)<(.84-c.z)*sl) or (c.y<0 and abs(c.x-.004)<w and c.z>1.29)
    bmesh.ops.delete(bm,geom=[x for x in bm.faces if gone(x)],context='FACES'); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.0012); bmesh.ops.delete(bm,geom=[q for q in bm.verts if not q.link_faces],context='VERTS')
    hemv=[q for q in bm.verts if q.is_boundary and q.co.z<.70]
    for _ in range(10):                                      # an even hem
        new={q:sum((e.other_vert(q).co for e in q.link_edges if e.is_boundary),Vec())/2 for q in hemv if sum(e.is_boundary for e in q.link_edges)==2 and not any(abs(abs(q.co.y-.012)-(.84-q.co.z)*sl)<.002 and abs(q.co.x)>.09 for _ in (0,))}
        for q,c in new.items(): q.co=q.co*.4+c*.6
    bm.normal_update(); sharp={q for e in bm.edges if len(e.link_faces)==2 and e.link_faces[0].normal.dot(e.link_faces[1].normal)<.55 and e.verts[0].co.z<1.20 for q in e.verts}
    for _ in range(3): sharp|={e.other_vert(q) for q in sharp for e in q.link_edges}
    sharp=[q for q in sharp if not q.is_boundary]; print('ironed',len(sharp))
    for _ in range(40): bmesh.ops.smooth_vert(bm,verts=sharp,factor=.5,use_axis_x=True,use_axis_y=True,use_axis_z=True) if sharp else 0
    bm.verts.index_update(); v=np.array([q.co[:] for q in bm.verts]); keep=[tuple(q.index for q in x.verts) for x in bm.faces]; rim=[q.index for q in bm.verts if q.is_boundary]; bm.free()
    for i in rim:                                            # a clean edge at the throat
        x,y,z=v[i]
        if y<0 and abs(x)<.05 and 1.27<z<1.44: w=.026*float(st(1.29,1.40,z)); v[i,0]=.004+math.copysign(w+.0005,x-.004)
    rimset={int(i) for i in rim if v[i][2]>1.38 and math.hypot(v[i][0],v[i][1])<.15}
    put('kurta',v,keep); t=BVHTree.FromPolygons([Vec(q) for q in v],keep); v2=[];f2=[];u2=[]
    for s in(-1,1):                                          # the stitched placket
        zs=np.linspace(1.402,1.225,34); rows=[]
        for z in zs:
            w=.026*float(st(1.29,1.40,z)); x0=.004+s*w if z>1.29 else .004+s*.0; r=[]
            for a,h in((0.,.0004),(.0015,.0032),(.0185,.0032),(.0200,.0004)): 
                xx=x0+s*a; h_=t.ray_cast(Vec((xx,-.35,z)),Vec((0,1,0))); yy=h_[0].y if h_[0] is not None else r[-1][1]; r.append((xx,yy-h,z))
            rows.append(r)
        n0=len(v2); v2+=[p for r in rows for p in r]; u2+=[(a/3,j/33) for j in range(34) for a in range(4)]; g=[(n0+j*4+i,n0+j*4+i+1,n0+(j+1)*4+i+1,n0+(j+1)*4+i) for j in range(33) for i in range(3)]; f2+=g if s<0 else [q[::-1] for q in g]
    put('placket',v2,f2,u2)
    # standing collar, open at the throat
    U=np.linspace(0,1,72); hi=collar_ring(U,.034,.0085); lo=collar_ring(U,-.004,.0115); c=np.array([0,-.004]); rh=np.linalg.norm(hi[:,:2]-c,axis=1); rl=np.linalg.norm(lo[:,:2]-c,axis=1); lo[:,:2]=c+(lo[:,:2]-c)*(np.minimum(rl,rh+.009)/rl)[:,None]; q=np.vstack([lo*(1-w)+hi*w for w in np.linspace(0,1,6)]); _,f,uv=sheet(lambda a,b:np.stack([a,b,a],-1),72,6); inn=q.copy(); c_=np.array([0,-.005,0]); d=(q-c_)*[1,1,0]; d/=np.linalg.norm(d,axis=1,keepdims=True); N=len(q); vs=np.vstack([q+d*.0022,q-d*.0022]); b=[(j*72+i) for j in(5,) for i in range(72)]
    ff=[x[::-1] for x in f]+[tuple(i+N for i in x) for x in f]+[(5*72+i,5*72+i+1,N+5*72+i+1,N+5*72+i) for i in range(71)]; rows=[lo]
    for k in(.010,.020,.032):                                # a hidden facing under the kurta
        g=lo+(lo-c_)*[1,1,0]/np.linalg.norm((lo-c_)*[1,1,0],axis=1,keepdims=True)*k; g[:,2]-=k*.35
        for _ in range(24): g[:,2]-=np.clip(ease(g)+.012*min(1,k/.02),-.004,.004)
        rows.append(g)
    n1=len(vs); vs=np.vstack([vs]+rows); ff+=[(n1+j*72+i,n1+(j+1)*72+i,n1+(j+1)*72+i+1,n1+j*72+i+1) for j in range(3) for i in range(71)]; put('collar',vs,ff,np.vstack([uv,uv]+[np.c_[U,U*0]]*4)); kv,kf,ku=P['kurta']; low=lo+d[:72]*.001
    for i in range(len(kv)):                                 # the kurta's neckline is sewn to it
        if kv[i][2]>1.36 and math.hypot(kv[i][0],kv[i][1])<.17:
            D_=np.linalg.norm(low-kv[i],axis=1); j=int(np.argmin(D_)); w=float(st(.045,.004,D_[j]))
            if i in rimset: w=1. if D_[j]<.05 else w
            kv[i]=kv[i]*(1-w)+low[j]*w
def kfield():
    """the kurta's shape, smoothed, for what lies on it"""
    from scipy.ndimage import gaussian_filter as gf
    lo,hi,h=np.array([-.34,-.30,.56]),np.array([.34,.32,1.60]),.014; ax=[np.arange(l,u+h,h) for l,u in zip(lo,hi)]; g=np.stack(np.meshgrid(*ax,indexing='ij'),-1); d=gf(ease(g),(1.6,1.6,3.2)); return lambda p: map_coordinates(d,np.moveaxis((p-lo)/h,-1,0),order=1,mode='nearest')
def cuffs():
    arm=(WR-EL)/np.linalg.norm(WR-EL)
    for s,n in((1,'l'),(-1,'r')):
        a=arm*[s,1,1]; c=CUFF*[s,1,1]; u=np.cross(a,[0,1,0]); u/=np.linalg.norm(u); w=np.cross(a,u)
        def fn(U,W):
            t=2*np.pi*U; prof=np.array([(-.052,.0535),(-.046,.0600),(-.030,.0620),(-.020,.0590),(-.0165,.0570),(-.012,.0600),(.004,.0615),(.016,.0590),(.021,.0530),(.016,.0470),(-.012,.0455)]); k=np.linspace(0,1,len(prof)); x=np.interp(W,k,prof[:,0]); r=np.interp(W,k,prof[:,1])*(1+.030*np.sin(3*t+1.+4*W)+.018*np.sin(7*t+9*W)); x=x+.005*np.sin(2*t+1)+.003*np.sin(5*t+3*W)
            return c+x[...,None]*a+(r*np.cos(t))[...,None]*u+(r*np.sin(t))[...,None]*w
        q,f,uv=sheet(fn,64,34,True); put('cuff_'+n,q,f if s<0 else [x[::-1] for x in f],uv)
# ------------------------------------------------ dhoti: two loose legs, cloth swinging round them in low curves
DHEM=.150
def dtilt(x,y,z,inv=False):
    """how far the cloth is lifted at each point round the leg: lowest at the outside back, highest at the inside front"""
    s=np.where(x>=0,1.,-1.); q=np.abs(x); zz=np.clip(z,AN[2],KN[2]); k=(zz-AN[2])/(KN[2]-AN[2]); cx=AN[0]+(KN[0]-AN[0])*k; cy=AN[1]+(KN[1]-AN[1])*k; a=np.arctan2(y-cy,q-cx); return (.034*(.5-.5*np.cos(a+.75))**1.4)*st(.52,.18,z)
def dhoti(plain=False):
    top=.99; hem=DHEM
    def leg(p,s):
        q=p*[s,1,1]; z=p[...,2]; zz=np.clip(z,hem,top); c=np.stack([np.interp(zz,[AN[2],KN[2],HIP[2],top],[AN[0],KN[0]+.004,HIP[0]*1.0,HIP[0]*.96]),np.interp(zz,[AN[2],KN[2],HIP[2],top],[AN[1]-.004,KN[1]+.004,HIP[1]+.006,HIP[1]+.006])],-1)
        x=q[...,0]-c[...,0]; y=q[...,1]-c[...,1]; a=np.arctan2(y,x); r=np.hypot(x,y); h=z
        R=np.interp(h,[hem,.19,.25,.33,.43,.54,.64,.72,.82,.95,1.],[.0520,.0580,.0710,.0890,.1030,.1075,.0980,.0850,.0700,.050,.030]); R=R*(1+.11*np.cos(a)*st(.24,.40,h)*st(.80,.62,h)+.05*np.cos(2*a)*st(.3,.5,h)*st(.8,.6,h))
        # long folds hang from the front middle, swing low round the outside and climb again behind
        side=np.cos(a*.5)**2; swing=h+.20*side**1.2-.02*np.sin(2*a+s); warp=swing+.010*np.sin(3*a+h*11+s)+.016*np.sin(1.3*a-h*7); ph=2*np.pi*(warp/.118)+.6*s; saw=(.5+.5*np.sin(ph-.35*np.sin(ph)))**1.5
        ph2=2*np.pi*(warp/.047)+1.7*s+2.2*np.sin(a*1.5); small_=(.5+.5*np.sin(ph2))**1.3; keep=st(.24,.38,h)*st(.665,.565,h)
        amp=(.0050+.0175*side)*keep; bunch=(.0062*(.5+.5*np.sin(2*np.pi*(h+.030*np.cos(a-.5)+.004*np.sin(5*a))/.031))**1.4)*st(.36,.25,h)*st(hem-.002,hem+.022,h)
        gather=.0022*np.sin(9*a+3*np.sin(h*20+s))*st(.30,.18,h); return r-(R+(amp*saw+.0040*small_*side*keep+bunch+gather if not plain else .006*st(.80,.70,h)+.008*st(.62,.56,h)))
    def f0(p):
        z=p[...,2]; A,B=leg(p,1),leg(p,-1); k=.030+.055*st(.42,.66,z); d=smin(A,B,k); d=smin(d,ell(p,(0,HIP[1]+.004,.86),(.112,.084,.17)),.05); return d*.8
    def f(p): q=p.copy(); q[...,2]=p[...,2]+dtilt(p[...,0],p[...,1],p[...,2]); return f0(q)
    v,t=mc(f,(-.40,-.22,.125),(.40,.24,.92),.0085)
    import bmesh; me=bpy.data.meshes.new('d'); me.from_pydata(v.tolist(),[],t.tolist()); bm=bmesh.new(); bm.from_mesh(me)
    for c,n in(((0,0,hem),(0,0,-1)),((0,0,.88),(0,0,1))): bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=c,plane_no=n,clear_outer=True)
    bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=.0006); bmesh.ops.smooth_vert(bm,verts=[q for q in bm.verts if not q.is_boundary],factor=.4,use_axis_x=True,use_axis_y=True,use_axis_z=True); bm.verts.index_update(); v=np.array([q.co[:] for q in bm.verts]); t=[[q.index for q in x.verts] for x in bm.faces]; E_=np.array([[q.index for q in e.verts] for e in bm.edges if e.is_boundary and e.verts[0].co.z<.3]); bm.free()
    for _ in range(12): m_=np.zeros_like(v); n_=np.zeros(len(v)); np.add.at(m_,E_[:,0],v[E_[:,1]]); np.add.at(m_,E_[:,1],v[E_[:,0]]); np.add.at(n_,E_.ravel(),1); i_=n_==2; v[i_]=.5*v[i_]+.5*m_[i_]/2
    v[:,2]+=dtilt(*v.T); t=outward(v,t)
    if plain: return v,t
    put('dhoti',v,t); return lambda p:f0(p-np.stack([0*p[...,0],0*p[...,0],dtilt(p[...,0],p[...,1],p[...,2])],-1))
def pleat(df):
    pts=np.array([(.034,-.2,.735),(.038,-.2,.70),(.046,-.2,.62),(.068,-.2,.47),(.090,-.2,.33),(AN[0]+.016,-.2,DHEM+.028)]); L=np.linspace(0,1,len(pts)); g=lambda p:df(p)
    def fn(U,W):
        c=np.stack([np.interp(W,L,pts[:,i]) for i in range(3)],-1); q=c+np.stack([(U-.5)*(.098-.052*W),0*U,.02*(U-.5)],-1); q[...,1]=-.24
        for _ in range(26): q[...,1]+=np.clip(g(q)*.9,-.02,.02)     # laid on the front, straight back
        from scipy.ndimage import gaussian_filter as gf2; q=gf2(q,(3.5,2.5,0),mode='nearest') if q.ndim==3 else q
        n=.0068+.0065*(.5+.5*np.sin(U*2*np.pi*2.5+.6))*(1-.5*W); q[...,1]-=n-.013*(1-st(.02,.16,W)); q[...,2]-=.006*np.sin(U*9)*W; return q
    q,f,uv=sheet(fn,31,80); put('pleat',q,f,uv)
# ------------------------------------------------ shoulder cloth
def shawl(k):
    path=np.array([(-.108,-.21,.760,.175),(-.108,-.21,.95,.175),(-.112,-.20,1.13,.172),(-.118,-.17,1.29,.170),(-.132,-.085,1.425,.165),(-.138,.000,1.462,.165),(-.136,.085,1.425,.165),(-.126,.16,1.29,.170),(-.114,.19,1.12,.175),(-.108,.20,.94,.175),(-.108,.20,.745,.175)]); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(path[:,:3],axis=0),axis=1))]; L/=L[-1]
    from scipy.interpolate import PchipInterpolator as pc; I=[pc(L,path[:,i]) for i in range(4)]
    def fn(U,W):
        c=np.stack([I[i](W) for i in range(3)],-1); w=I[3](W); over=np.exp(-((W-.5)/.14)**2); s=np.stack([np.ones_like(U),0*U,-.42*over],-1); s/=np.linalg.norm(s,axis=-1,keepdims=True); g=c+s*((U-.5)*w)[...,None]; q=project(k,g,.0185,10)
        keepx=st(.0,.25,np.abs(W-.5)); q[...,0]=q[...,0]*(1-keepx*.7)+g[...,0]*keepx*.7
        n=grad(k,q); n/=np.linalg.norm(n,axis=-1,keepdims=True)+1e-9; fo=.0105*(.5+.5*np.sin(U*2*np.pi*4.0+.8*np.sin(W*7)+.5))**1.3+.006*(.5+.5*np.sin(U*2*np.pi*1.5+2.2+1.2*np.sin(W*5))); hang=.004*np.sin(W*31+U*3)*st(.25,.42,np.abs(W-.5)); q=q+n*(fo+hang+.002)[...,None]; q[...,2]-=np.maximum(q[...,2]-1.482,0)*.75*st(-.105,-.072,q[...,0]); return q
    q,f,uv=sheet(fn,49,190); put('shawl',q,f,uv)
    v=[];ff=[];uu=[]; r=np.random.default_rng(3); Q=q.reshape(190,49,3)
    for e,row in((0,Q[0]),(1,Q[-1])):
        for i in range(19):
            b=row[int(round(i*48/18))]; ln=r.uniform(.040,.054); sw=r.uniform(-.006,.006); n0=len(v); t,g,u=tube([b+[0,0,.004],b+[sw*.4,0,-ln*.35],b+[sw,(-1 if e==0 else 1)*.003,-ln*.8],b+[sw*1.2,0,-ln]],[.0030,.0036,.0040,.0012],4); v+=t; ff+=[tuple(j+n0 for j in x) for x in g]; uu+=[(.5,.985)]*len(t)
    put('fringe',v,ff,uu)
# ------------------------------------------------ sandals, bracelets, buttons
def sandals():
    for s,n in((1,'l'),(-1,'r')):
        fv=np.unique([i for f in BF for i in f]); fv=V[fv]; fv=fv[(fv[:,0]*s>0)&(fv[:,2]<.11)]; low=fv[fv[:,2]<.035][:,:2]
        from scipy.spatial import ConvexHull; h=low[ConvexHull(low).vertices]; c=h.mean(0); ang=np.linspace(0,2*np.pi,44,endpoint=False); ex=np.array([np.max(h@np.array([math.cos(a),math.sin(a)])) for a in ang])
        # support lines -> smooth outline
        o=[]
        for i,a in enumerate(ang):
            best=1e9; d=np.array([math.cos(a),math.sin(a)])
            for b,e in zip(ang,ex): k=d@[math.cos(b),math.sin(b)]; best=min(best,(e-c@[math.cos(b),math.sin(b)])/k) if k>.05 else best
            o.append(c+d*(best+.006))
        o=np.array(o); o=(o+np.roll(o,1,0)+np.roll(o,-1,0))/3; T=.020; v=[];f=[]; m=len(o); rows=[(1.,-T),(1.012,-T*.55),(1.0,-T*.45),(1.012,-.003),(.985,.001)]
        for k,z in rows: v+=[(*(c+(q-c)*k),z) for q in o]
        for j in range(len(rows)-1): f+=[(j*m+i,j*m+(i+1)%m,(j+1)*m+(i+1)%m,(j+1)*m+i) for i in range(m)]
        f+=[tuple(range(m))[::-1],tuple((len(rows)-1)*m+i for i in range(m))]; put('sole_'+n,v,f,[(.5,.5)]*len(v))
        ay=AN[1]; ax=J['l-foot-1'][0]*.5+AN[0]*.5; toe=low[:,1].min(); heel=low[:,1].max(); Lf=heel-toe; g=lambda p:body(p)
        def cx(y): w=low[np.abs(low[:,1]-y)<.014]; return (w[:,0].min(),w[:,0].max()) if len(w) else (c[0]-.03,c[0]+.03)
        vs=[];fs=[];uu=[]
        def strap(A,B,zt,w,w2=None):
            """a band from the inner edge of the sole over the foot to the outer edge"""
            t=np.linspace(0,1,17); A=np.array(A);B=np.array(B); mid=(A+B)/2; ph=np.pi*t; base=np.stack([mid[0]+(A[0]-B[0])/2*np.cos(ph),mid[1]+(A[1]-B[1])/2*np.cos(ph),.0+(zt+.03)*np.sin(ph)],-1); q=project(g,base,.0045,12); q[0]=[A[0],A[1],.0];q[-1]=[B[0],B[1],.0]; q[1:-1,2]=np.maximum(q[1:-1,2],.004); from scipy.ndimage import gaussian_filter1d as g1; q[1:-1]=g1(q,1.6,axis=0,mode='nearest')[1:-1]; q=project(g,q,.0050,3); q[0]=[A[0],A[1],.0]; q[-1]=[B[0],B[1],.0]
            for k,wd in((0,w),): 
                d=np.gradient(q,axis=0); d/=np.linalg.norm(d,axis=1,keepdims=True); nn=grad(g,q); nn/=np.linalg.norm(nn,axis=1,keepdims=True)+1e-9; nn=g1(nn,2.2,axis=0,mode='nearest'); sd=np.cross(d,nn); sd=g1(sd/(np.linalg.norm(sd,axis=1,keepdims=True)+1e-9),2.5,axis=0,mode='nearest'); sd/=np.linalg.norm(sd,axis=1,keepdims=True)+1e-9; n0=len(vs)
                for i in range(len(q)):
                    for a_,b_ in((-1,0),(-.92,1),(.92,1),(1,0)): pp=q[i]+sd[i]*a_*w/2; pp=pp+nn[i]*(b_*.0042-.001); vs.append(pp); uu.append(((a_+1)/2,t[i]))
                for i in range(len(q)-1): fs.extend([(n0+i*4+j,n0+i*4+j+1,n0+i*4+j+5,n0+i*4+j+4) for j in range(3)])
        def at(k): y=toe+Lf*k; a,b=cx(y); return (a-.004,y),(b+.004,y)
        inner,outer=(0,1) if s>0 else (1,0)
        a,b=at(.25); strap(a,b,.05,.032); q0,q1=at(.44),at(.62); p=[None,None]; p[inner]=q0[inner]; p[outer]=q1[outer]; strap(p[0],p[1],.050,.030)
        # round the heel and the ankle
        t=np.linspace(0,1,25); zc=.058; cen=np.array([AN[0]*s,AN[1],zc]); an=2*np.pi*t; ring_=project(g,np.stack([cen[0]+.05*np.cos(an),cen[1]+.055*np.sin(an),zc+.014*np.sin(an)*-1+0*an],-1),.0045,12); n0=len(vs)
        for i in range(25):
            nn=grad(g,ring_[i:i+1])[0]; nn[2]=0; nn/=np.linalg.norm(nn)+1e-9
            for a_,b_ in((-1,0),(-.92,1),(.92,1),(1,0)): vs.append(ring_[i]+np.array([0,0,a_*.0075])+nn*(b_*.0042-.001)); uu.append(((a_+1)/2,t[i]))
        for i in range(24): fs.extend([(n0+i*4+j,n0+i*4+j+1,n0+i*4+j+5,n0+i*4+j+4) for j in range(3)])
        put('strap_'+n,vs,fs,uu)
def small():
    a=(WR-EL)/np.linalg.norm(WR-EL)*[-1,1,1]; w=WR*M; u=np.cross(a,[0,1,0]); u/=np.linalg.norm(u); q=np.cross(a,u); v=[];f=[];uu=[]
    for k,(d,r) in enumerate(((-.020,.0032),(-.033,.0028),(-.012,.0024))):
        c=w+a*d; ring_=project(body,np.array([c+.036*(u*math.cos(t)+q*math.sin(t)) for t in np.linspace(0,2*np.pi,29)[:-1]]),r*.8,8); ring_=np.vstack([ring_,ring_[:1]]); t_,g,uv=tube(ring_,r,6); n0=len(v); v+=t_; f+=[tuple(j+n0 for j in x) for x in g[:-2]]; uu+=[(x,(k+.5)/3) for x,_ in uv]
    put('bracelet',v,f,uu)
def buttons(k):
    v=[];f=[]
    for z in(1.385,1.350,1.315,1.275): 
        x=.034 if z>1.36 else (.024 if z>1.33 else (.013 if z>1.29 else .004)); q=project(k,np.array([[x,-.2,z]]),.002)[0]; n=grad(k,q[None])[0]; n/=np.linalg.norm(n); a=np.cross(n,[0,0,1]); a/=np.linalg.norm(a); b=np.cross(n,a); n0=len(v)
        for r,h in((.0066,0),(.0066,.0022),(.0048,.0034),(.0020,.0022)): v+=[q+a*r*math.cos(t)+b*r*math.sin(t)+n*h for t in np.linspace(0,2*np.pi,10,endpoint=False)]
        f+=[(n0+j*10+i,n0+j*10+(i+1)%10,n0+(j+1)*10+(i+1)%10,n0+(j+1)*10+i) for j in range(3) for i in range(10)]+[tuple(n0+30+i for i in range(10))]
    put('button',v,f)
