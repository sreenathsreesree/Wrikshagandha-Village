"""Builds one villager for the game (stage 1 of 2).

    python build_people.py NAME OUT_DIR SKELETON.json

NAME: woman, man or neighbour. The sculpt (people.py, about half a million
triangles) is lightened piece by piece, unwrapped, and its colour, soft shade
and fine form are baked into two 1024 textures; every vertex is weighted to the
bones of the game's existing animation skeleton (SKELETON.json: that skeleton's
bind pose, written by read_skeleton.py). generate_people.gd does the rest.
"""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, bpy
import people

NAME, OUT, SKEL = sys.argv[1:4]; os.makedirs(OUT, exist_ok=True)
#            skeleton scale, shoulder x, shoulder z, upper arm, forearm, hip x
BODY = dict(woman=(.907, .118, 1.320, .228, .220, .083), man=(.968, .156, 1.412, .243, .236, .088), neighbour=(.830, .116, 1.200, .208, .202, .080))[NAME]
K, SX, SZ, UP, FORE, HX = BODY
#      piece: (triangles, weighting)
BUDGET = dict(head=2300, hair=1250, bun=220, torso=2300, arm=330, neck=260, hand=460, skirt=1500, leg=620, foot=300, foot_sole=0, shawl=1000, flowers=420, cowl=700, belt=260, panel=900, strap=160, bag=260)
if NAME == "neighbour": BUDGET.update(skirt=2300, shawl=1500)
if NAME == "man": BUDGET.update(skirt=1900, hair=3000, shawl=1500, head=2600, bag=420)
base = lambda t: t.replace("_l", "").replace("_r", "")
TEX = 1024

fig = people.ALL[NAME](); bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"
w = bpy.data.worlds.new("w"); sc.world = w; w.light_settings.distance = .16
view = bpy.context.view_layer


def only(*objs, active=None):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    view.objects.active = active or objs[-1]


# ---- the sculpt, one object per tag, with its soft shade baked in
high = {}
for tag in dict.fromkeys(p[4] for p in fig.parts):
    V, F, C, k = [], [], [], 0
    for v, f, c, m, t in fig.parts:
        if t != tag: continue
        V.append(v); C.append(c * (1.0 if m != "glow" else 1.3)); F += [tuple(i + k for i in q) for q in f]; k += len(v)
    me = bpy.data.meshes.new("H_" + tag); me.from_pydata(np.vstack(V).tolist(), [], F); me.update(); me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool)); C = np.clip(np.vstack(C), 0, 1)
    a = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", np.c_[C, np.ones(len(C))].astype(np.float32).ravel()); b = me.color_attributes.new("AO", "FLOAT_COLOR", "POINT"); me.color_attributes.active_color = b
    o = bpy.data.objects.new("H_" + tag, me); sc.collection.objects.link(o); high[tag] = o
mat = bpy.data.materials.new("paint"); mat.use_nodes = True; n = mat.node_tree.nodes; l = mat.node_tree.links; n.clear(); out = n.new("ShaderNodeOutputMaterial"); em = n.new("ShaderNodeEmission"); at = n.new("ShaderNodeVertexColor"); at.layer_name = "Paint"; l.new(at.outputs["Color"], em.inputs[0]); l.new(em.outputs[0], out.inputs[0])
for o in high.values(): o.data.materials.append(mat)
sc.cycles.samples = 20
for o in high.values(): only(o); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode="OBJECT")      # every face looks outward
for o in high.values(): only(o); bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
for tag, o in high.items():
    me = o.data; N = len(me.vertices); c = np.empty(N * 4, np.float32); a = np.empty(N * 4, np.float32); me.color_attributes["Col"].data.foreach_get("color", c); me.color_attributes["AO"].data.foreach_get("color", a); c = c.reshape(-1, 4); ao = np.clip(a.reshape(-1, 4)[:, :1], 0, 1)
    q = me.color_attributes.new("Paint", "FLOAT_COLOR", "POINT"); s = 1 - (1 - ao) * np.array([[.50, .56, .60]]) * (.45 if base(tag).startswith(("head", "neck")) else 1); q.data.foreach_set("color", np.c_[c[:, :3] * s, np.ones(N)].astype(np.float32).ravel())


# ---- the light mesh
def lighten(tag, target):
    o = high[tag].copy(); o.data = high[tag].data.copy(); o.name = "L_" + tag; sc.collection.objects.link(o); o.data.materials.clear(); only(o)
    if target:
        m = o.modifiers.new("d", "DECIMATE"); m.ratio = min(1, target / sum(len(p.vertices) - 2 for p in o.data.polygons)); m.use_collapse_triangulate = True; bpy.ops.object.modifier_apply(modifier="d")
    return o


def braid_tube():
    P = np.array([(0, .098, 1.462), (.004, .114, 1.40), (.008, .124, 1.30), (.010, .114, 1.18), (.012, .110, 1.06), (.014, .122, .965), (.014, .124, .90), (.014, .124, .852)]); R = [.030, .031, .029, .026, .022, .018, .017, .004]; sg = 8; v = []
    for i, p in enumerate(P): d = P[min(i + 1, 7)] - P[max(i - 1, 0)]; d /= np.linalg.norm(d); u = np.cross(d, [1, 0, 0]); u /= np.linalg.norm(u); q = np.cross(d, u); v += [p + R[i] * (1.15 * q * math.cos(2 * math.pi * k / sg) + u * math.sin(2 * math.pi * k / sg)) for k in range(sg)]
    f = [(i * sg + k, i * sg + (k + 1) % sg, (i + 1) * sg + (k + 1) % sg, (i + 1) * sg + k) for i in range(7) for k in range(sg)]; me = bpy.data.meshes.new("L_braid"); me.from_pydata([tuple(x) for x in v], [], f); me.update(); o = bpy.data.objects.new("L_braid", me); sc.collection.objects.link(o); return o


low = {}
for tag in high:
    if tag.endswith("_d"): continue
    low[tag] = braid_tube() if tag == "braid" else lighten(tag, BUDGET[base(tag)])
tags = list(low)
for i, t in enumerate(tags): low[t].data.materials.clear(); low[t].data.materials.append(bpy.data.materials.new("m_" + t)); low[t].data.polygons.foreach_set("use_smooth", np.ones(len(low[t].data.polygons), bool))
for t in tags:
    me = low[t].data
    for a in list(me.color_attributes): me.color_attributes.remove(a)
only(*low.values()); bpy.ops.object.join(); L = view.objects.active; L.name = "low"
only(L); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=.002); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode="OBJECT")
names = [m.name[2:] for m in L.data.materials]; mi = np.empty(len(L.data.polygons), int); L.data.polygons.foreach_get("material_index", mi); uvl = L.data.uv_layers.active.data; uv = np.empty(len(uvl) * 2, np.float32); uvl.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
ls = np.empty(len(mi), int); lt = np.empty(len(mi), int); L.data.polygons.foreach_get("loop_start", ls); L.data.polygons.foreach_get("loop_total", lt); lm = np.repeat(mi, lt)
detail = {"head": 2.1, "hand": 1.15, "hair": .8, "leg": .7, "bag": .8, "foot": .9}                               # faces get the texture they deserve
for i, t in enumerate(names): uv[lm == i] *= detail.get(base(t), 1.0)
uvl.foreach_set("uv", uv.ravel()); only(L); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.pack_islands(margin=.0035, rotate=True); bpy.ops.object.mode_set(mode="OBJECT")

# ---- bake each piece from its own sculpt, so nothing bleeds between them
img = {k: bpy.data.images.new(k, TEX, TEX, alpha=False, float_buffer=False, is_data=(k == "form")) for k in ("paint", "form")}
img["form"].generated_color = (.5, .5, 1, 1); img["paint"].generated_color = (.35, .28, .22, 1)
L.data.color_attributes.new("dummy", "BYTE_COLOR", "CORNER")
for m in L.data.materials:
    m.use_nodes = True
    for k in ("paint", "form"): t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.name = k; t.image = img[k]
only(L); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.separate(type="MATERIAL"); bpy.ops.object.mode_set(mode="OBJECT")
piece = {}
for o in [o for o in sc.objects if o.name.startswith("low")]: piece[o.data.materials[o.data.polygons[0].material_index if len(o.data.materials) > 1 else 0].name[2:]] = o
bk = sc.render.bake; bk.use_selected_to_active = True; bk.use_clear = False; bk.margin = 5; sc.cycles.samples = 1
for t, o in piece.items():
    src = [h for g, h in high.items() if g == t or (g.endswith("_d") and g[:-2] == t)]
    if t == "neck": src = [high["neck"]]
    ext = {"braid": .035, "hair": .012, "torso": .010, "head": .012}.get(base(t), .010); bk.cage_extrusion = ext; bk.max_ray_distance = ext * 2.4
    for h in high.values(): h.hide_render = h not in src
    for q in piece.values(): q.hide_render = q is not o
    for k, ty in (("paint", "EMIT"), ("form", "NORMAL")):
        for m in o.data.materials: m.node_tree.nodes.active = m.node_tree.nodes[k]
        only(*src, o, active=o); bpy.ops.object.bake(type=ty)
for k in img: img[k].filepath_raw = os.path.join(OUT, f"{NAME}_{k}.png"); img[k].file_format = "PNG"; img[k].save()

# ---- weights
sk = json.load(open(SKEL)); bones = [b for b in sk["joints"]]; B = {b: np.array(sk["bind"][b]) for b in bones}; idx = {b: i for i, b in enumerate(bones)}
S = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
D = people.DIR; SHO = np.array([SX, .005, SZ]); ELB = SHO + UP * D; WRI = ELB + FORE * D
HIPZ, KNEEZ, ANKZ = .971 * K, .542 * K, .086 * K
SPINE = [("pelvis", .949 * K), ("spine_01", 1.072 * K), ("spine_02", 1.178 * K), ("spine_03", 1.311 * K)]


def add(W, b, w): W[:, idx[b]] += w


def torso(P, W, share=1.0):
    z = P[:, 2]; left = share * np.ones(len(z)); q = [S(a, b, z) for a, b in ((.985 * K, 1.075 * K), (1.10 * K, 1.18 * K), (1.21 * K, 1.31 * K))]
    add(W, "pelvis", left * (1 - q[0])); add(W, "spine_01", left * q[0] * (1 - q[1])); add(W, "spine_02", left * q[1] * (1 - q[2])); add(W, "spine_03", left * q[2])


def arm_part(P):
    """How far out along the arm each point is: share of upper arm, forearm, hand."""
    A = P * [1, 1, 1]; A[:, 0] = np.abs(A[:, 0]); t = (A - SHO) @ D; off = np.linalg.norm(A - SHO - t[:, None] * D, axis=1); reach = S(-.035, .055, t) * S(.135, .085, off)
    # the shoulder's top moves half with the arm, so the cloth does not tear there
    fore = S(UP - .035, UP + .035, t); hand = S(UP + FORE - .018, UP + FORE + .014, t); return reach, fore, hand


def limb(P, W, tag):
    side = np.where(P[:, 0] > 0, 1, 0); reach, fore, hand = arm_part(P)
    if tag.startswith("arm"): reach = np.ones(len(P))
    T = np.zeros_like(W); torso(P, T); cl = .35 * S(.25, 1.0, reach) * (1 - reach); W += T * (1 - reach)[:, None]
    for s, n in ((1, "l"), (0, "r")): m = (side == s) * reach; add(W, "upperarm_" + n, m * (1 - fore)); add(W, "lowerarm_" + n, m * fore * (1 - hand)); add(W, "hand_" + n, m * hand)


def leg(P, W, n):
    z = P[:, 2]; hip = S(HIPZ - .015, HIPZ - .13, z); knee = S(KNEEZ + .05, KNEEZ - .05, z); ank = S(ANKZ + .035, ANKZ - .005, z); toe = S(-.055, -.095, P[:, 1]) * ank
    add(W, "pelvis", 1 - hip); add(W, "thigh_" + n, hip * (1 - knee)); add(W, "calf_" + n, hip * knee * (1 - ank)); add(W, "foot_" + n, hip * knee * ank * (1 - toe)); add(W, "ball_" + n, hip * knee * ank * toe)


def skirt(P, W):
    """Cloth to the knee or ankle: carried by both legs, more by the nearer one, and by the hips at the back."""
    z, x, y = P[:, 2], P[:, 0], P[:, 1]; hip = S(HIPZ + .015, HIPZ - .16, z); front = S(.09, -.06, y); hold = hip * (.60 + .36 * front); lft = S(-.085, .085, x); knee = S(KNEEZ + .07, KNEEZ - .09, z) * .92
    T = np.zeros_like(W); torso(P, T); W += T * (1 - hold)[:, None]
    for n, s in (("l", lft), ("r", 1 - lft)): add(W, "thigh_" + n, hold * s * (1 - knee)); add(W, "calf_" + n, hold * s * knee)


def weigh(tag, P):
    W = np.zeros((len(P), len(bones))); b = base(tag)
    if b in ("head", "hair", "bun", "flowers"): add(W, "Head", 1)
    elif b == "neck": z = P[:, 2]; a = S(1.45 * K, 1.53 * K, z); h = S(1.545 * K, 1.61 * K, z); add(W, "spine_03", 1 - a); add(W, "neck_01", a * (1 - h)); add(W, "Head", h)
    elif b == "braid": z = P[:, 2]; a = S(1.60 * K, 1.48 * K, z); c = S(1.30 * K, 1.10 * K, z); add(W, "Head", 1 - a); add(W, "spine_03", a * (1 - c)); add(W, "spine_02", a * c)
    elif b in ("torso", "arm"): limb(P, W, tag)
    elif b == "hand": add(W, "hand" + tag[-2:], 1)
    elif b.startswith("foot"): leg(P, W, "l" if "_l" in tag else "r")
    elif b == "leg": leg(P, W, tag[-1])
    elif b == "skirt": skirt(P, W)
    elif b in ("panel", "strap", "cowl", "belt"): torso(P, W)
    elif b == "shawl":
        torso(P, W); low_ = S(.97 * K, .80 * K, P[:, 2]) * S(.02, -.06, P[:, 1]) * .55                         # its hanging front end follows the thighs a little
        W *= (1 - low_)[:, None]; add(W, "thigh_l", low_ * .7); add(W, "thigh_r", low_ * .3)
    elif b == "bag": add(W, "pelvis", .75); add(W, "spine_01", .25)
    return W / W.sum(1, keepdims=True)


V, N, UV, J, WT, I, k = [], [], [], [], [], [], 0
for t, o in piece.items():
    me = o.data; me.calc_loop_triangles(); T = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get("loops", T); co = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3); no = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("normal", no); no = no.reshape(-1, 3)
    vi = np.empty(len(me.loops), int); me.loops.foreach_get("vertex_index", vi); u = np.empty(len(me.loops) * 2, np.float32); me.uv_layers.active.data.foreach_get("uv", u); u = u.reshape(-1, 2)
    key = np.c_[vi, np.round(u * 65536)]; _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); P = co[vi[first]].astype(float); W = weigh(t, P); top = np.argsort(-W, 1)[:, :4]; w4 = np.take_along_axis(W, top, 1); w4 /= w4.sum(1, keepdims=True)
    V.append(P); N.append(no[vi[first]]); UV.append(np.c_[u[first, 0], 1 - u[first, 1]]); J.append(top); WT.append(w4); I.append(inv[T].reshape(-1, 3) + k); k += len(P)
V, N, UV, J, WT, I = map(np.vstack, (V, N, UV, J, WT, I)); G = lambda a: np.c_[a[:, 0], a[:, 2], -a[:, 1]]


# ---- the skeleton in this body's proportions, in its rigging pose
def turned(M, a): c, s = math.cos(a), math.sin(a); R = np.eye(4); R[:2, :2] = [[c, -s], [s, c]]; q = M.copy(); q[:3, :3] = R[:3, :3] @ M[:3, :3]; return q


POS = dict(pelvis=(0, .0, .949 * K), spine_01=(0, .0, 1.072 * K), spine_02=(0, .0, 1.178 * K), spine_03=(0, .004, 1.311 * K), neck_01=(0, .008, 1.50 * K), Head=(0, .0, 1.60 * K))
for n, m in (("l", 1), ("r", -1)): POS.update({"clavicle_" + n: (.026 * m, -.004, 1.485 * K), "upperarm_" + n: SHO * [m, 1, 1], "lowerarm_" + n: ELB * [m, 1, 1], "hand_" + n: WRI * [m, 1, 1], "thigh_" + n: (HX * m, .004, HIPZ), "calf_" + n: (HX * m, .000, KNEEZ), "foot_" + n: (HX * 1.04 * m, .016, ANKZ), "ball_" + n: (HX * 1.1 * m, -.085, .015 * K)})
rest = {}
for b in bones:
    M = B[b].copy(); limb_ = b.endswith(("_l", "_r")) and any(q in b for q in ("upperarm", "lowerarm", "hand", "index", "middle", "pinky", "ring", "thumb"))
    if limb_: M = turned(M, -people.ARM_DROP if b.endswith("_l") else people.ARM_DROP)
    if b in POS: p = np.array(POS[b], float); M[:3, 3] = np.array([p[0], p[2], -p[1]]) / K
    elif b != "root":                                                                                              # fingers and tips keep their place relative to their parent
        pa = sk["parent"][b]; M[:3, 3] = (rest[pa] @ np.linalg.inv(turned(B[pa], 0)) @ np.r_[B[b][:3, 3], 1])[:3]
    rest[b] = M
bl = bytearray()
def dump(a, t): o = len(bl); bl.extend(np.ascontiguousarray(a, t).tobytes()); return o
meta = dict(name=NAME, scale=K, v=len(V), t=len(I), p=dump(G(V) / K, "<f4"), n=dump(G(N), "<f4"), uv=dump(UV, "<f4"), j=dump(J, "<i4"), w=dump(WT, "<f4"), i=dump(I[:, [0, 2, 1]], "<i4"), bones=[dict(name=b, parent=sk["parent"].get(b, ""), g=rest[b].T.ravel().tolist()) for b in bones])
open(os.path.join(OUT, NAME + ".bin"), "wb").write(bl); json.dump(meta, open(os.path.join(OUT, NAME + ".json"), "w")); print(NAME, "vertices", len(V), "triangles", len(I), "height", round(V[:, 2].max() - V[:, 2].min(), 3), {t: len(o.data.polygons) for t, o in piece.items()})
