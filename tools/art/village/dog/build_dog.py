"""Builds the village's dog for the game (stage 1 of 2; generate_dog.gd is stage 2).

    python build_dog.py OUT_DIR

An original sculpt after the old country dog of India: lean, deep-chested, short
sandy coat, pale throat and feet, upright ears, a tail curled over the back, and a
red thread round the neck because the whole village looks after it. Made the way
the cow was (build_cow.py): sculpted, lightened, unwrapped, painted; joints without
turns of their own, moved by VillageDog. To be replaced by a better one later.
"""
import json, math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import numpy as np, bpy
from sculpt import *
OUT = sys.argv[1]; TEX = 1024
A = np.array

# ---- the shape (faces -y, z up, metres)
def legs(p):
    d = None
    for sx in (-1, 1):
        q = p * A([sx, 1, 1])
        f = smin(ell(q, (.060, -.165, .355), (.040, .062, .085)), chain(q, [(.062, -.165, .300), (.060, -.158, .225), (.059, -.170, .075), (.059, -.182, .030)], [.034, .0225, .0165, .019], .02), .03)
        f = smin(f, ell(q, (.059, -.200, .019), (.0225, .033, .019)), .018)
        for k in (-1, 0, 1): f = smin(f, ell(q, (.059 + k * .0125, -.226 + .004 * abs(k), .013), (.0085, .013, .0115)), .006)
        h = smin(ell(q, (.062, .180, .335), (.040, .076, .098)), chain(q, [(.066, .160, .275), (.061, .232, .172), (.059, .212, .055), (.059, .204, .026)], [.040, .0215, .0155, .0175], .02), .035)
        h = smin(h, ell(q, (.060, .243, .178), (.012, .014, .020)), .015); h = smin(h, ell(q, (.059, .186, .018), (.0215, .034, .018)), .018)
        for k in (-1, 0, 1): h = smin(h, ell(q, (.059 + k * .012, .158 + .004 * abs(k), .0125), (.0082, .013, .011)), .006)
        e = np.minimum(f, h); d = e if d is None else np.minimum(d, e)
    return d
def trunk(p):
    d = ell(p, (0, -.150, .375), (.086, .130, .118)); d = smin(d, ell(p, (0, .030, .400), (.072, .180, .080)), .06); d = smin(d, ell(p, (0, .185, .405), (.076, .105, .088)), .06)
    d = smin(d, cap(p, (0, -.150, .452), (0, .205, .455), .040, .036), .05); d = smin(d, ell(p, (0, -.245, .372), (.050, .050, .070)), .05)
    return smin(d, chain(p, [(0, -.205, .425), (0, -.285, .510), (0, -.335, .590)], [.076, .060, .050], .03), .05)
def skull(p):
    d = ell(p, (0, -.365, .628), (.056, .066, .050)); d = smin(d, chain(p, [(0, -.405, .612), (0, -.470, .597), (0, -.522, .592)], [.037, .0275, .0205], .015), .028)
    d = smin(d, cap(p, (0, -.415, .588), (0, -.505, .575), .022, .0135), .012)
    for sx in (-1, 1): d = smin(d, ell(p, (sx * .036, -.375, .604), (.022, .034, .026)), .02); d = smin(d, ell(p, (sx * .026, -.412, .652), (.016, .020, .010)), .014); d = smax(d, -ell(p, (sx * .036, -.428, .634), (.012, .014, .0105)), .008)
    d = smax(d, -ell(p, (0, -.500, .5835 ), (.030, .050, .0014)), .003)                      # the line of the mouth
    return smax(d, -ell(p, (0, -.420, .672), (.010, .040, .010)), .012)
mouth = lambda y, z: z - (.5835 + (y + .50) * .06)
hide = lambda p: smin(smin(trunk(p), skull(p), .03), legs(p), .028)
def fur(p): return .00030 * np.sin(p[..., 1] * 330 + 3 * np.sin(p[..., 0] * 160 + p[..., 2] * 120)) * np.sin(p[..., 2] * 250 + 4 * np.sin(p[..., 1] * 70)) + .0010 * np.sin(p[..., 1] * 75 + 1.2) * st(.30, .36, p[..., 2]) * st(.47, .42, p[..., 2]) * st(-.14, -.05, p[..., 1]) * st(.12, .02, p[..., 1])
TAN, DARK, PALE = lin("c18f58"), lin("8f6236"), lin("eadcc2")
def coat(v):
    x, y, z = np.abs(v[:, 0]), v[:, 1], v[:, 2]; n = .5 + .5 * np.sin(v @ A([31, 23, 11.])) * np.sin(v @ A([9, -27, 33.])); c = np.tile(TAN, (len(v), 1)); head = st(-.30, -.36, y) * st(.54, .58, z)
    c = mix(c, DARK, .62 * st(.40, .475, z) * (1 - head) * (.7 + .3 * n)); c = mix(c, DARK, .35 * st(.640, .672, z) * head)
    c = mix(c, PALE, .92 * st(.345, .285, z + .05 * n) * (z > .20) * st(.075, .035, x)); c = mix(c, PALE, .92 * st(-.225, -.265, y + .5 * (z - .40)) * st(.56, .50, z) * st(.055, .025, x))      # belly, chest and throat
    c = mix(c, PALE, .95 * st(.115, .070, z + .02 * n)); c = mix(c, PALE, .85 * head * st(-.440, -.475, y) * st(.606, .594, z)); c = mix(c, PALE, .7 * head * st(.018, .008, x) * st(-.40, -.43, y) * st(.60, .61, z))
    c = mix(c, lin("5b3d25"), .55 * head * st(-.485, -.515, y) * st(.592, .602, z)); line = np.abs(mouth(y, z)); c = mix(c, lin("2c1c14"), .85 * head * st(.0032, .0012, line) * st(-.435, -.450, y))
    e = np.linalg.norm((np.c_[x, y, z] - A([.036, -.428, .634])) / A([1, 1, .85]), axis=1); c = mix(c, lin("2a1a12"), .80 * st(.0185, .0130, e)); return c * (.93 + .12 * n)[:, None]
PIECES = []
def even(v, t, n=5):
    from scipy.sparse import coo_matrix
    e = np.r_[t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]; m = coo_matrix((np.ones(len(e) * 2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), (len(v),) * 2).tocsr(); m.data[:] = 1; d = np.asarray(m.sum(1)); 
    for k in range(n * 2): v = v + (.5 if k % 2 == 0 else -.52) * (m @ v / d - v)
    return v
def piece(tag, f, lo, hi, h, col): v, t = mesh(f, A(lo, float), A(hi, float), h); v = even(v, t); PIECES.append((tag, v, t, col))
piece("hide", lambda p: hide(p) + fur(p), (-.125, -.570, -.006), (.125, .325, .705), .0036, {"tan": coat})
for sx, n in ((-1, "r"), (1, "l")):
    def ear(p, sx=sx):
        u = (p[..., 2] - .655) / .098; w = np.clip(.0285 * (1 - np.clip(u, 0, 1) ** 1.5) + .003, .003, 1); cx = sx * (.037 + .016 * u); cy = -.352 + .010 * u; dx = (p[..., 0] - cx) * .92 + (p[..., 1] - cy) * sx * .39; dy = -(p[..., 0] - cx) * sx * .39 + (p[..., 1] - cy) * .92
        d = (np.sqrt((dx / w) ** 2 + (dy / .0105) ** 2 + 1e-9) - 1) * np.minimum(w, .0105); d = smax(d, (np.abs(u - .46) - .54) * .098, .006); return smax(d, -ell(np.stack([dx, dy + .0125, p[..., 2]], -1), (0, 0, .692), (.0165, .0105, .040)), .004)
    piece("ear_" + n, ear, (min(sx * .005, sx * .095), -.385, .640), (max(sx * .005, sx * .095), -.315, .765), .0021, {"tan": lambda v, s=sx: mix(np.tile(TAN * .86, (len(v), 1)), lin("b98672"), .75 * (st(-.352, -.357, v[:, 1])) * st(.075, .06, np.abs(v[:, 0])) * st(.74, .72, v[:, 2]))})
    e = A([sx * .0325, -.4245, .634]); g = e + A([sx * .0035, -.0098, .0030])
    piece("eye_" + n, lambda p, e=e: ell(p, e, (.0098, .0108, .0092)), e - .014, e + .014, .0011, lambda v, e=e, g=g: np.where((np.linalg.norm(v - g, axis=1) < .0026)[:, None], A([1., 1, .97]), mix(np.tile(lin("4a2a14"), (len(v), 1)), lin("0d0806"), st(.0085, .0060, np.linalg.norm((v - e - A([0, -.0108, 0])), axis=1)))))
piece("nose", lambda p: smin(ell(p, (0, -.5400, .5985), (.0135, .0095, .0095)), ell(p, (0, -.5405, .5905), (.0060, .0070, .0070)), .006), (-.018, -.555, .578), (.018, -.525, .612), .0012, lin("17110f"))
T = [(0, .270, .448), (0, .318, .492), (0, .336, .552), (0, .312, .604), (0, .262, .618), (.004, .228, .590), (.010, .232, .560)]
piece("tail", lambda p: chain(p, T, [.0235, .0240, .0255, .0250, .0225, .0175, .0090], .018), (-.04, .235 - .06, .415), (.045, .372, .655), .0030, {"tan": lambda v: mix(np.tile(TAN * .92, (len(v), 1)), PALE, st(.262, .235, v[:, 1]) * st(.54, .56, v[:, 2]))})
gc = A([0, -.262, .487]); gn = A([0, -.085, .080]); gn = gn / np.linalg.norm(gn); gu = A([1., 0, 0]); gw = np.cross(gn, gu)
ring = project(lambda p: smin(trunk(p), skull(p), .03), np.stack([gc + .11 * (gu * math.cos(a) + gw * math.sin(a)) for a in np.linspace(0, 2 * np.pi, 40, endpoint=False)]), .0035, 14)
def thread(p):
    d = np.full(p.shape[:-1], 9.)
    for k in range(40): d = np.minimum(d, cap(p, ring[k], ring[(k + 1) % 40], .0062, .0062))
    return d
piece("thread", thread, ring.min(0) - .012, ring.max(0) + .012, .0024, lin("a5342a"))

# ---- lighten, unwrap, bake
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.world = bpy.data.worlds.new("w"); sc.world.light_settings.distance = .16; view = bpy.context.view_layer
def only(*o, active=None):
    bpy.ops.object.select_all(action="DESELECT"); [q.select_set(True) for q in o]; view.objects.active = active or o[-1]
BUDGET = dict(hide=3900, ear=150, eye=90, tail=520, nose=60, thread=260); COATS = ("tan",); high, low_ = {}, {}
mat = bpy.data.materials.new("p"); mat.use_nodes = True; n = mat.node_tree.nodes; l = mat.node_tree.links; n.clear(); o_ = n.new("ShaderNodeOutputMaterial"); em = n.new("ShaderNodeEmission"); at = n.new("ShaderNodeVertexColor"); l.new(at.outputs[0], em.inputs[0]); l.new(em.outputs[0], o_.inputs[0])
sc.cycles.samples = 16
for tag, v, t, col in PIECES:
    me = bpy.data.meshes.new("H_" + tag); me.from_pydata(v.tolist(), [], t.tolist()); me.update(); me.polygons.foreach_set("use_smooth", np.ones(len(t), bool)); ao = me.color_attributes.new("AO", "FLOAT_COLOR", "POINT"); me.color_attributes.active_color = ao; h = bpy.data.objects.new("H_" + tag, me); sc.collection.objects.link(h); high[tag] = h; me.materials.append(mat)
    only(h); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode="OBJECT")
for tag, v, t, col in PIECES:
    h = high[tag]; me = h.data; only(h); bpy.ops.object.bake(type="AO", target="VERTEX_COLORS"); a = np.empty(len(v) * 4, np.float32); me.color_attributes["AO"].data.foreach_get("color", a); s = 1 - (1 - np.clip(a.reshape(-1, 4)[:, :1], 0, 1)) * A([[.48, .54, .58]])
    for k in COATS:
        c = col[k] if isinstance(col, dict) else col; c = c(v) if callable(c) else np.tile(c, (len(v), 1)); q = me.color_attributes.new(k, "FLOAT_COLOR", "POINT"); q.data.foreach_set("color", np.c_[np.clip(c, 0, 1) * s, np.ones(len(v))].astype(np.float32).ravel())
    g = h.copy(); g.data = me.copy(); g.name = "L_" + tag; sc.collection.objects.link(g); g.data.materials.clear(); only(g); m = g.modifiers.new("d", "DECIMATE"); m.ratio = min(1, BUDGET[tag.split("_")[0]] / len(t)); bpy.ops.object.modifier_apply(modifier="d")
    for a_ in [q.name for q in me.color_attributes]: g.data.attributes.remove(g.data.attributes[a_])
    g.data.materials.append(bpy.data.materials.new("m_" + tag)); low_[tag] = g
only(*low_.values()); bpy.ops.object.join(); L = view.objects.active; bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=.002); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=.0035, rotate=True)
img = {k: bpy.data.images.new(k, TEX, TEX, alpha=False, is_data=k == "form") for k in COATS + ("form",)}; img["form"].generated_color = (.5, .5, 1, 1)
bpy.ops.object.mode_set(mode="OBJECT"); L.data.color_attributes.new("d", "BYTE_COLOR", "CORNER")
for m in L.data.materials:
    m.use_nodes = True
    for k in img: q = m.node_tree.nodes.new("ShaderNodeTexImage"); q.name = k; q.image = img[k]
only(L); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.separate(type="MATERIAL"); bpy.ops.object.mode_set(mode="OBJECT"); parts = {}
for o in [o for o in sc.objects if o.name.startswith("L_")]: parts[o.data.materials[o.data.polygons[0].material_index].name[2:]] = o
bk = sc.render.bake; bk.use_selected_to_active = True; bk.use_clear = False; bk.margin = 6; sc.cycles.samples = 1
for tag, o in parts.items():
    for h in high.values(): h.hide_render = h is not high[tag]
    for q in parts.values(): q.hide_render = q is not o
    e = .012 if tag == "hide" else .006; bk.cage_extrusion = e; bk.max_ray_distance = e * 2.4
    for k in img:
        at.layer_name = k if k != "form" else "tan"
        for m in o.data.materials: m.node_tree.nodes.active = m.node_tree.nodes[k]
        only(high[tag], o, active=o); bpy.ops.object.bake(type="NORMAL" if k == "form" else "EMIT")
for k in img: img[k].filepath_raw = os.path.join(OUT, f"dog_{k}.png"); img[k].file_format = "PNG"; img[k].save()

# ---- joints and weights
J = dict(root=("", (0, 0, 0)), body=("root", (0, .02, .42)), belly=("body", (0, .0, .38)), chest=("body", (0, -.10, .42)), neck_1=("chest", (0, -.215, .435)), neck_2=("neck_1", (0, -.290, .520)), head=("neck_2", (0, -.350, .605)), jaw=("head", (0, -.410, .592)), thread=("neck_1", tuple(gc)), tail_1=("body", (0, .272, .448)), tail_2=("tail_1", (0, .334, .545)), tail_3=("tail_2", (0, .300, .610)))
for sx, n_ in ((1, "l"), (-1, "r")):
    J.update({"ear_" + n_: ("head", (sx * .037, -.352, .660)), "fore_1_" + n_: ("chest", (sx * .061, -.165, .370)), "fore_2_" + n_: ("fore_1_" + n_, (sx * .060, -.158, .225)), "fore_3_" + n_: ("fore_2_" + n_, (sx * .059, -.172, .062)), "hind_1_" + n_: ("body", (sx * .062, .185, .385)), "hind_2_" + n_: ("hind_1_" + n_, (sx * .066, .160, .272)), "hind_3_" + n_: ("hind_2_" + n_, (sx * .061, .234, .172)), "hind_4_" + n_: ("hind_3_" + n_, (sx * .059, .212, .048))})
names = list(J); ix = {b: i for i, b in enumerate(names)}
def weigh(tag, P):
    W = np.zeros((len(P), len(names))); add = lambda b, w: W.__setitem__((slice(None), ix[b]), W[:, ix[b]] + w)
    if tag == "hide":
        x, y, z = P.T; a, b = A([-.195, .420]), A([-.345, .600]); d = b - a; u = ((y - a[0]) * d[0] + (z - a[1]) * d[1]) / (d @ d); n1 = st(-.05, .34, u) * st(.385, .43, z + .3 * (-.19 - y)); n2 = st(.34, .72, u) * n1; hd = np.maximum(st(.86, 1.04, u), st(-.395, -.420, y)) * n1; line = mouth(y, z); jw = hd * st(.0016, -.0016, line) * st(-.425, -.450, y)
        low = np.abs(x); fr = st(.365, .285, z) * st(-.065, -.100, y) * st(.012, .034, low) * (1 - n1); hn = st(.415, .300, z) * st(.080, .135, y) * st(.016, .044, low); rest = np.clip((1 - n1) * (1 - fr) * (1 - hn), 0, 1); ch = rest * st(.00, -.12, y); be = .8 * np.exp(-((y - .03) / .11) ** 2) * st(.45, .36, z) * (rest - ch)
        add("chest", ch); add("body", rest - ch - be); add("belly", be); add("neck_1", n1 * (1 - n2)); add("neck_2", n1 * n2 * (1 - hd)); add("head", n1 * n2 * (hd - jw)); add("jaw", n1 * n2 * jw)
        for q, m in (("l", x > 0), ("r", x <= 0)):
            k1, k2 = st(.250, .200, z), st(.078, .046, z); add("fore_1_" + q, m * fr * (1 - k1)); add("fore_2_" + q, m * fr * k1 * (1 - k2)); add("fore_3_" + q, m * fr * k1 * k2)
            s1, s2, s3 = st(.300, .245, z), st(.196, .150, z), st(.066, .036, z); add("hind_1_" + q, m * hn * (1 - s1)); add("hind_2_" + q, m * hn * s1 * (1 - s2)); add("hind_3_" + q, m * hn * s1 * s2 * (1 - s3)); add("hind_4_" + q, m * hn * s1 * s2 * s3)
    elif tag.startswith("eye") or tag == "nose": add("head", 1)
    elif tag == "tail":
        L = A(T)[:, 1:]; q = P[:, 1:]; s = np.zeros(len(P)); best = np.full(len(P), 9.)
        for k in range(len(L) - 1): d = L[k + 1] - L[k]; t = np.clip(((q - L[k]) @ d) / (d @ d), 0, 1); e = np.linalg.norm(q - L[k] - t[:, None] * d, axis=1); s = np.where(e < best, k + t, s); best = np.minimum(best, e)
        a, b, c = st(.0, .45, s), st(1.4, 2.4, s), st(2.8, 3.7, s); add("body", 1 - a); add("tail_1", a * (1 - b)); add("tail_2", a * b * (1 - c)); add("tail_3", a * b * c)
    else: add(tag, 1)
    return W / W.sum(1, keepdims=True)
V, N, UV, JJ, WT, I, k = [], [], [], [], [], [], 0
for t, o in parts.items():
    me = o.data; me.calc_loop_triangles(); T_ = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get("loops", T_); co = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3); no = np.empty_like(co).ravel(); me.vertices.foreach_get("normal", no); no = no.reshape(-1, 3); vi = np.empty(len(me.loops), int); me.loops.foreach_get("vertex_index", vi); u = np.empty(len(me.loops) * 2, np.float32); me.uv_layers.active.data.foreach_get("uv", u); u = u.reshape(-1, 2)
    _, first, inv = np.unique(np.c_[vi, np.round(u * 65536)], axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); P = co[vi[first]].astype(float); W = weigh(t, P); top = np.argsort(-W, 1)[:, :4]; w4 = np.take_along_axis(W, top, 1); w4 /= w4.sum(1, keepdims=True); V.append(P); N.append(no[vi[first]]); UV.append(np.c_[u[first, 0], 1 - u[first, 1]]); JJ.append(top); WT.append(w4); I.append(inv[T_].reshape(-1, 3) + k); k += len(P)
V, N, UV, JJ, WT, I = map(np.vstack, (V, N, UV, JJ, WT, I)); G = lambda a: np.c_[a[:, 0], a[:, 2], -a[:, 1]]; bl = bytearray()
def dump(a, t): o = len(bl); bl.extend(np.ascontiguousarray(a, t).tobytes()); return o
meta = dict(v=len(V), t=len(I), p=dump(G(V), "<f4"), n=dump(G(N), "<f4"), uv=dump(UV, "<f4"), j=dump(JJ, "<i4"), w=dump(WT, "<f4"), i=dump(I[:, [0, 2, 1]], "<i4"), bones=[dict(name=b, parent=J[b][0], at=[J[b][1][0], J[b][1][2], -J[b][1][1]]) for b in names]); open(os.path.join(OUT, "dog.bin"), "wb").write(bl); json.dump(meta, open(os.path.join(OUT, "dog.json"), "w")); print("dog vertices", len(V), "triangles", len(I))
