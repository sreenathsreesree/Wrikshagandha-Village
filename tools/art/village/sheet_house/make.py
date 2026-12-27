import sys; sys.path.insert(0,'.'); from house import *; import time
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
def img(n,cs): i=bpy.data.images.load(os.path.join(HERE,n)); i.colorspace_settings.name=cs; return i
mat=bpy.data.materials.new('HouseConcept'); mat.use_nodes=True; nt=mat.node_tree; bs=nt.nodes['Principled BSDF']; new=nt.nodes.new
b=new('ShaderNodeTexImage'); b.image=img('house_basecolor.png','sRGB'); vc=new('ShaderNodeVertexColor'); vc.layer_name='Col'; mx=new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1
nt.links.new(b.outputs[0],mx.inputs[6]); nt.links.new(vc.outputs[0],mx.inputs[7]); nt.links.new(mx.outputs[2],bs.inputs['Base Color'])
n=new('ShaderNodeTexImage'); n.image=img('house_normal.png','Non-Color'); nm=new('ShaderNodeNormalMap'); nt.links.new(n.outputs[0],nm.inputs[1]); nt.links.new(nm.outputs[0],bs.inputs['Normal'])
o=new('ShaderNodeTexImage'); o.image=img('house_orm.png','Non-Color'); sp=new('ShaderNodeSeparateColor'); nt.links.new(o.outputs[0],sp.inputs[0]); nt.links.new(sp.outputs[1],bs.inputs['Roughness']); bs.inputs['Specular IOR Level'].default_value=.3
gm=bpy.data.materials.new('LanternGlow'); gm.use_nodes=True; g=gm.node_tree.nodes['Principled BSDF']; g.inputs['Base Color'].default_value=(1,.7,.3,1); g.inputs['Emission Color'].default_value=(1,.55,.18,1); g.inputs['Emission Strength'].default_value=4
def obj(m,name,mt):
    me=bpy.data.meshes.new(name); me.from_pydata(m.v,[],m.f); uv=me.uv_layers.new(name='UVMap'); uv.data.foreach_set('uv',np.array([c for f in m.uv for c in f],dtype='f').ravel())
    me.polygons.foreach_set('use_smooth',m.sm); ca=me.color_attributes.new('Col','BYTE_COLOR','CORNER'); t=np.repeat(np.array(m.c),[len(f) for f in m.f]); m.t=t
    ca.data.foreach_set('color',np.ones(len(t)*4,dtype='f')); me.materials.append(mt); ob=bpy.data.objects.new(name,me); sc.collection.objects.link(ob); me.validate(); return ob
sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.world=bpy.data.worlds.new('w'); sc.world.light_settings.distance=1.6
obs=[]
for L in range(3):
    t0=time.time(); m=build(L); ob=obj(m,f'House_LOD{L}',mat); 
    for x in obs: x.hide_render=True
    ob.select_set(True); bpy.context.view_layer.objects.active=ob; sc.cycles.samples=24; sc.render.bake.target='VERTEX_COLORS'
    bpy.ops.object.bake(type='AO',target='VERTEX_COLORS'); ob.select_set(False)
    ca=ob.data.color_attributes['Col']; k=len(ob.data.loops); a=np.empty(k*4,'f'); ca.data.foreach_get('color',a); a=a.reshape(-1,4)
    ao=a[:,:3].mean(1); ao=.3+.7*np.clip(ao*1.12,0,1)**.85; tone=np.clip(m.t if len(m.t)==k else 1,.3,1.6)*.97; c=(ao*tone)[:,None]*np.array([1,1,1]); warm=1-ao; c=c*np.stack([1+.10*warm,1-.0*warm,1-.12*warm],1)
    a[:,:3]=np.clip(c,0,1); a[:,3]=1; ca.data.foreach_set('color',a.ravel()); obs.append(ob); print(ob.name,'tris',tris(m),'%.1fs'%(time.time()-t0),flush=True)
gl=obj(glow(),'LanternGlow',gm)
for x in obs: x.hide_render=False
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE,'house.blend'))
