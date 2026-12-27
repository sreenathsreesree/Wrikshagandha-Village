"""Builds the goshala's cow for the game (stage 1 of 2; generate_cow.gd is stage 2).

    python build_cow.py OUT_DIR

One original sculpt after the Ongole cattle of coastal Andhra (tall hump, long
dewlap, short horns, white coat greying at the neck and hump), lightened,
unwrapped, and painted in three coats: white, red-brown and a fawn for the calf.
Its small skeleton has no turned bones: each joint turns about the body's own
axes, which the game's VillageCow does by itself, so no two moments repeat.
"""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, bpy
from sculpt import *
OUT = sys.argv[1]; TEX = 1024
A = np.array

# ---- the shape (faces -y, z up, metres)
def legs(p, k=.06):
    d = None
    for sx in (-1, 1):
        q = p * A([sx, 1, 1])
        f = smin(ell(q, (.165, -.50, .93), (.095, .165, .26)), chain(q, [(.150, -.49, .76), (.146, -.515, .45), (.145, -.505, .15), (.146, -.530, .075)], [.088, .052, .034, .044], .03), .06); f = smin(f, ell(q, (.146, -.530, .45), (.050, .048, .062)), .03)
        h = smin(ell(q, (.165, .50, .90), (.105, .215, .29)), chain(q, [(.172, .43, .74), (.158, .645, .475), (.150, .605, .15), (.150, .580, .075)], [.112, .047, .036, .045], .035), .08); h = smin(h, ell(q, (.157, .668, .485), (.036, .044, .066)), .03)
        e = np.minimum(f, h); d = e if d is None else np.minimum(d, e)
    return d
def trunk(p):
    d = ell(p, (0, -.46, .99), (.235, .30, .335)); d = smin(d, ell(p, (0, .06, .925), (.285, .52, .315)), .14); d = smin(d, ell(p, (0, .52, 1.02), (.225, .29, .275)), .13)
    d = smin(d, cap(p, (0, -.35, 1.20), (0, .62, 1.215), .085, .075), .10)
    for sx in (-1, 1): d = smin(d, ell(p, (sx * .165, .43, 1.185), (.055, .075, .050)), .09); d = smin(d, ell(p, (sx * .085, .745, 1.10), (.045, .055, .055)), .07)
    d = smin(d, ell(p, (0, -.385, 1.330), (.092, .185, .155)), .075)
    n = chain(p, [(0, -.55, 1.10), (0, -.82, 1.285), (0, -1.00, 1.415)], [.205, .150, .118], .06); d = smin(d, n, .12)
    w = p.copy(); w[..., 0] = w[..., 0] + .012 * np.sin(p[..., 2] * 22 + p[..., 1] * 9) * st(1.05, .80, p[..., 2]); d = smin(d, chain(w, [(0, -.86, 1.06), (0, -.74, .85), (0, -.60, .70), (0, -.36, .66)], [.040, .036, .034, .040], .10), .10)
    d = smin(d, ell(w, (0, -.70, .92), (.034, .20, .22)), .07); return smin(d, ell(p, (0, .345, .655), (.100, .130, .085)), .05)
def skull(p):
    d = ell(p, (0, -1.02, 1.465), (.092, .100, .088)); d = smin(d, chain(p, [(0, -1.07, 1.435), (0, -1.21, 1.300), (0, -1.325, 1.215)], [.100, .084, .076], .03), .05); d = smin(d, ell(p, (0, -1.352, 1.182), (.086, .060, .070)), .035)
    d = smin(d, cap(p, (0, -1.08, 1.330), (0, -1.290, 1.145), .080, .058), .045)
    for sx in (-1, 1): d = smin(d, ell(p, (sx * .068, -1.105, 1.445), (.032, .044, .024)), .03); d = smin(d, ell(p, (sx * .062, -1.10, 1.345), (.036, .060, .055)), .04); d = smax(d, -ell(p, (sx * .100, -1.140, 1.402), (.022, .026, .019)), .012); d = smax(d, -ell(p, (sx * .040, -1.410, 1.190), (.016, .022, .012)), .008)
    return d
mouth = lambda y, z: z - (1.146 + (y + 1.40) * .56)
hide = lambda p: smin(smin(trunk(p), skull(p), .05), legs(p), .055)
def wrinkle(p): return .0032 * np.sin(p[..., 2] * 60 + 14 * p[..., 1] + 2 * np.sin(p[..., 0] * 20)) * st(-.55, -.72, p[..., 1]) * st(1.25, .95, p[..., 2]) + .0022 * np.sin((p[..., 1] - p[..., 2] * .8) * 90) * st(-.62, -.75, p[..., 1]) * st(-1.02, -.94, p[..., 1])
def coat(kind):
    base, shade, belly = dict(white=("ebe3d3", "8f8a84", "f3ecdd"), red=("9a5432", "5a2c1c", "c08a5e"), fawn=("d6ae7c", "a87848", "ecd9b6"))[kind]; base, shade, belly = lin(base), lin(shade), lin(belly)
    def f(v):
        x, y, z = np.abs(v[:, 0]), v[:, 1], v[:, 2]; n = .5 + .5 * np.sin(v @ A([19, 11, 7.])) * np.sin(v @ A([5, -13, 17.])); c = np.tile(base, (len(v), 1))
        g = np.maximum.reduce([.75 * st(1.22, 1.44, z) * st(-.10, -.25, y) * st(-.75, -.55, y), .60 * st(-.45, -.80, y) * st(-1.03, -.92, y), .30 * st(.95, .60, z) * (np.abs(y) < .8) * (z < .9), .55 * st(.56, .40, z) * st(.10, .22, z)]) * (.70 + .5 * n); c = mix(c, shade, np.clip(g, 0, 1) * (1. if kind == "white" else .65))
        c = mix(c, belly, .6 * st(.80, .66, z) * (z > .58) * st(.30, .15, x)); c = mix(c, lin("d9a08c"), st(.012, -.012, ell(v, (0, .345, .650), (.092, .122, .085))) * .7)
        c = mix(c, lin("2a2422"), st(.020, -.004, ell(v, (0, -1.372, 1.180), (.084, .052, .064))) * .92); c = mix(c, lin("332a26"), st(.020, .0, ell(v * A([1, 1, 1]) * [0, 1, 1] + np.c_[x, 0 * x, 0 * x], (.092, -1.138, 1.402), (.026, .034, .021))) * .85); c = mix(c, lin("15100e"), st(.0075, .0035, np.abs(mouth(y, z))) * st(-1.16, -1.21, y) * (z < 1.30) * .9); c = mix(c, lin("241c18"), st(.086, .074, z)); return c * (.95 + .08 * n)[:, None]
    return f
PIECES = []       # tag, sdf, lo, hi, step, colours
def piece(tag, f, lo, hi, h, col): v, t = mesh(f, A(lo, float), A(hi, float), h); PIECES.append((tag, v, t, col))
piece("hide", lambda p: hide(p) + wrinkle(p), (-.36, -1.52, -.001), (.36, .88, 1.56), .0098, {k: coat(k) for k in ("white", "red", "fawn")})
for sx, n in ((-1, "r"), (1, "l")):
    def ear(p, sx=sx):
        q = p - A([sx * .085, -1.005, 1.455]); u = q[..., 0] * sx * .94 - q[..., 2] * .34; w = q[..., 0] * sx * .34 + q[..., 2] * .94; e = ell(np.stack([u, q[..., 1], w], -1), (.105, .0, .0), (.112, .020, .046)); return smax(e, -ell(np.stack([u, q[..., 1], w], -1), (.115, -.022, .002), (.080, .020, .029)), .006)
    piece("ear_" + n, ear, (min(0, sx * .33), -1.07, 1.30), (max(0, sx * .33), -.94, 1.54), .0042, {k: (lambda v, b=lin(b): mix(np.tile(b, (len(v), 1)), lin("c58f7c"), .8 * st(-1.012, -1.020, v[:, 1]))) for k, b in (("white", "cfc7b8"), ("red", "7d4028"), ("fawn", "c79c68"))})
    P = [(sx * .058, -1.015, 1.515), (sx * .100, -1.002, 1.575), (sx * .140, -1.000, 1.640), (sx * .158, -1.018, 1.710), (sx * .150, -1.040, 1.765)]
    def hc(v): t = v[:, 2]; c = mix(np.tile(lin("5e5348"), (len(v), 1)), lin("2c2622"), st(1.58, 1.72, t)); c[(t > 1.600) & (t < 1.636)] = lin("a8372a"); c[(t > 1.642) & (t < 1.652)] = lin("d9a53a"); c[t > 1.745] = lin("d0a040"); return c
    piece("horn_" + n, lambda p, P=P: chain(p, P, [.029, .025, .020, .013, .005], .012), (min(0, sx * .2), -1.07, 1.48), (max(0, sx * .2), -.95, 1.79), .0042, hc)
    e = A([sx * .083, -1.140, 1.403]); piece("eye_" + n, lambda p, e=e: ell(p, e, (.020, .023, .0165)), e - .03, e + .03, .0026, lambda v, e=e: np.where((np.linalg.norm((v - e - A([sx * .014, -.012, .006])), axis=1) < .0055)[:, None], A([1., 1, 1]), lin("17100c")))
T = [(0, .765, 1.170), (0, .845, 1.095), (0, .885, .950), (0, .893, .740), (0, .885, .560), (0, .880, .470)]
piece("tail", lambda p: chain(p, T, [.040, .031, .024, .018, .014, .012], .02), (-.06, .70, .44), (.06, .95, 1.23), .0058, {"white": lin("d9d1c1"), "red": lin("8a4a2c"), "fawn": lin("c99f6c")})
piece("tuft", lambda p: smin(ell(p, (0, .880, .385), (.034, .034, .120)), ell(p, (0, .882, .290), (.022, .022, .075)), .03) + .004 * np.sin(np.arctan2(p[..., 0], p[..., 1] - .88) * 9 + p[..., 2] * 14), (-.055, .82, .19), (.055, .94, .53), .0052, lin("1d1613"))
GA, GB = A([0, -.70, 1.14]), A([0, -.84, 1.235]); gn = (GB - GA) / np.linalg.norm(GB - GA); gc = A([0, -.775, 1.185]); gu = A([1., 0, 0]); gw = np.cross(gn, gu)
ring = project(lambda p: smin(trunk(p), skull(p), .05), np.stack([gc + .30 * (gu * math.cos(a) + gw * math.sin(a)) for a in np.linspace(0, 2 * np.pi, 34, endpoint=False)]), .018, 14); low = ring[np.argmin(ring[:, 2])]
r_ = np.random.default_rng(2)
def garl(p):
    d = np.full(p.shape[:-1], 9.)
    for q in ring: d = np.minimum(d, ell(p, q, (.030, .030, .028)))
    return d + .004 * np.sin(p[..., 0] * 240) * np.sin(p[..., 1] * 240 + 1) * np.sin(p[..., 2] * 240)
def gcol(v): k = np.argmin(np.linalg.norm(v[:, None] - ring[None], axis=2), 1); return np.where((k % 4 == 3)[:, None], lin("f0e6cc"), np.where((k % 2)[:, None], lin("e58a1c"), lin("e9ac2a"))) * (.8 + .4 * np.sin(v[:, 0] * 240)[:, None] ** 2)
piece("garland", garl, ring.min(0) - .045, ring.max(0) + .045, .0062, gcol)
b0 = low + A([0, -.012, -.075]); piece("bell", lambda p: np.minimum(smax(ell(p, b0, (.036, .036, .050)), b0[2] - .026 - p[..., 2], .004), np.minimum(cap(p, b0 + A([0, 0, .04]), b0 + A([0, 0, .075]), .007, .007), ell(p, b0 - A([0, 0, .030]), (.011, .011, .011)))), b0 - .06, b0 + .09, .0042, lin("c08a34"))

# ---- lighten, unwrap, bake
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.world = bpy.data.worlds.new("w"); sc.world.light_settings.distance = .30; view = bpy.context.view_layer
def only(*o, active=None):
    bpy.ops.object.select_all(action="DESELECT"); [q.select_set(True) for q in o]; view.objects.active = active or o[-1]
BUDGET = dict(hide=5200, ear=130, horn=130, eye=90, tail=170, tuft=150, garland=900, bell=150); COATS = ("white", "red", "fawn"); high, low_ = {}, {}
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
    e = .022 if tag == "hide" else .010; bk.cage_extrusion = e; bk.max_ray_distance = e * 2.4
    for k in img:
        at.layer_name = k if k != "form" else "white"
        for m in o.data.materials: m.node_tree.nodes.active = m.node_tree.nodes[k]
        only(high[tag], o, active=o); bpy.ops.object.bake(type="NORMAL" if k == "form" else "EMIT")
for k in img: img[k].filepath_raw = os.path.join(OUT, f"cow_{k}.png"); img[k].file_format = "PNG"; img[k].save()

# ---- joints and weights
J = dict(root=("", (0, 0, 0)), body=("root", (0, .10, 1.0)), belly=("body", (0, .06, .92)), neck_1=("body", (0, -.55, 1.12)), neck_2=("neck_1", (0, -.80, 1.27)), head=("neck_2", (0, -1.00, 1.42)), jaw=("head", (0, -1.10, 1.335)), garland=("neck_1", tuple(gc)), bell=("garland", tuple(low)), tail_1=("body", (0, .770, 1.170)), tail_2=("tail_1", (0, .880, .960)), tail_3=("tail_2", (0, .893, .720)), tuft=("tail_3", (0, .880, .480)))
for sx, n_ in ((1, "l"), (-1, "r")):
    J.update({"ear_" + n_: ("head", (sx * .085, -1.005, 1.455)), "horn_" + n_: ("head", (sx * .058, -1.015, 1.500)), "fore_1_" + n_: ("body", (sx * .155, -.49, .86)), "fore_2_" + n_: ("fore_1_" + n_, (sx * .146, -.515, .45)), "fore_3_" + n_: ("fore_2_" + n_, (sx * .145, -.505, .135)), "hind_1_" + n_: ("body", (sx * .165, .48, .95)), "hind_2_" + n_: ("hind_1_" + n_, (sx * .168, .42, .72)), "hind_3_" + n_: ("hind_2_" + n_, (sx * .158, .645, .475)), "hind_4_" + n_: ("hind_3_" + n_, (sx * .150, .605, .135))})
names = list(J); ix = {b: i for i, b in enumerate(names)}
def weigh(tag, P):
    W = np.zeros((len(P), len(names))); add = lambda b, w: W.__setitem__((slice(None), ix[b]), W[:, ix[b]] + w)
    if tag == "hide":
        x, y, z = P.T; a, b = A([-.52, 1.10]), A([-1.0, 1.42]); d = b - a; u = ((y - a[0]) * d[0] + (z - a[1]) * d[1]) / (d @ d); n1 = st(-.10, .34, u); n2 = st(.36, .74, u); hd = st(.84, 1.04, u); line = mouth(y, z); jw = hd * st(.006, -.006, line) * st(-1.10, -1.17, y)
        low = np.abs(x); fr = st(.90, .66, z) * st(-.22, -.34, y) * st(.045, .095, low) * (1 - n1); hn = st(1.02, .72, z) * st(.20, .36, y) * st(.055, .115, low); rest = (1 - n1) * (1 - fr) * (1 - hn); be = .85 * np.exp(-((y - .05) / .33) ** 2) * st(1.18, .92, z) * rest
        add("body", rest - be); add("belly", be); add("neck_1", n1 * (1 - n2)); add("neck_2", n1 * n2 * (1 - hd)); add("head", n1 * n2 * (hd - jw)); add("jaw", n1 * n2 * jw)
        for q, m in (("l", x > 0), ("r", x <= 0)):
            k1, k2 = st(.50, .40, z), st(.17, .11, z); add("fore_1_" + q, m * fr * (1 - k1)); add("fore_2_" + q, m * fr * k1 * (1 - k2)); add("fore_3_" + q, m * fr * k1 * k2)
            s1, s2, s3 = st(.80, .64, z), st(.53, .43, z), st(.17, .11, z); add("hind_1_" + q, m * hn * (1 - s1)); add("hind_2_" + q, m * hn * s1 * (1 - s2)); add("hind_3_" + q, m * hn * s1 * s2 * (1 - s3)); add("hind_4_" + q, m * hn * s1 * s2 * s3)
    elif tag.startswith("eye"): add("head", 1)
    elif tag == "tail": z = P[:, 2]; a, b, c, e = st(1.19, 1.12, z), st(1.02, .90, z), st(.78, .66, z), st(.51, .46, z); add("body", 1 - a); add("tail_1", a * (1 - b)); add("tail_2", a * b * (1 - c)); add("tail_3", a * b * c * (1 - e)); add("tuft", a * b * c * e)
    else: add(tag, 1)
    return W / W.sum(1, keepdims=True)
V, N, UV, JJ, WT, I, k = [], [], [], [], [], [], 0
for t, o in parts.items():
    me = o.data; me.calc_loop_triangles(); T_ = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get("loops", T_); co = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3); no = np.empty_like(co).ravel(); me.vertices.foreach_get("normal", no); no = no.reshape(-1, 3); vi = np.empty(len(me.loops), int); me.loops.foreach_get("vertex_index", vi); u = np.empty(len(me.loops) * 2, np.float32); me.uv_layers.active.data.foreach_get("uv", u); u = u.reshape(-1, 2)
    _, first, inv = np.unique(np.c_[vi, np.round(u * 65536)], axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); P = co[vi[first]].astype(float); W = weigh(t, P); top = np.argsort(-W, 1)[:, :4]; w4 = np.take_along_axis(W, top, 1); w4 /= w4.sum(1, keepdims=True); V.append(P); N.append(no[vi[first]]); UV.append(np.c_[u[first, 0], 1 - u[first, 1]]); JJ.append(top); WT.append(w4); I.append(inv[T_].reshape(-1, 3) + k); k += len(P)
V, N, UV, JJ, WT, I = map(np.vstack, (V, N, UV, JJ, WT, I)); G = lambda a: np.c_[a[:, 0], a[:, 2], -a[:, 1]]; bl = bytearray()
def dump(a, t): o = len(bl); bl.extend(np.ascontiguousarray(a, t).tobytes()); return o
meta = dict(v=len(V), t=len(I), p=dump(G(V), "<f4"), n=dump(G(N), "<f4"), uv=dump(UV, "<f4"), j=dump(JJ, "<i4"), w=dump(WT, "<f4"), i=dump(I[:, [0, 2, 1]], "<i4"), bones=[dict(name=b, parent=J[b][0], at=[J[b][1][0], J[b][1][2], -J[b][1][1]]) for b in names]); open(os.path.join(OUT, "cow.bin"), "wb").write(bl); json.dump(meta, open(os.path.join(OUT, "cow.json"), "w")); print("cow vertices", len(V), "triangles", len(I))
