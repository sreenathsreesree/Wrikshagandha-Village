
import sys; sys.path.insert(0,'.'); from house import *
import bmesh
bpy.ops.wm.open_mainfile(filepath='house.blend'); sc=bpy.context.scene
for n,c in COL.items():
    pts=c if isinstance(c,list) else [[c[0][k]+s[k]*c[1][k]/2 for k in range(3)] for s in [(a,b,d) for a in(-1,1) for b in(-1,1) for d in(-1,1)]]
    bm=bmesh.new(); [bm.verts.new(p) for p in pts]; bmesh.ops.convex_hull(bm,input=bm.verts); me=bpy.data.meshes.new(n); bm.to_mesh(me); sc.collection.objects.link(bpy.data.objects.new('Col_'+n+'-convcolonly',me))
for o in sc.objects:
    if o.type=='MESH' and 'colonly' not in o.name:
        bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.triangulate(bm,faces=bm.faces); bm.to_mesh(o.data); o.data.update()
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath='house_concept.glb',use_selection=True,export_yup=True,export_tangents=True,export_image_format='AUTO',export_vertex_color='MATERIAL')
