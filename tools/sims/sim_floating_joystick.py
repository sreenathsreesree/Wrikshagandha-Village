#!/usr/bin/env python3
"""The floating joystick (D-58): InputManager's touch handling (_unhandled_input and every helper it calls, the mode
switch, focus loss, set_move_vector) and the VirtualJoystick view, each translated from its GDScript with gd_port and
run together against scripted touch streams on a 1920×1080 canvas. Tap routing itself (_handle_tap) is a recorder here:
its rays are sim_tap_movement's and sim_interaction's subject.
1. A short touch anywhere — the left half included, jitter up to TAP_MAX_MOVE — is a tap and never a joystick; nothing
   moves while a finger is still within a tap's reach.
2. In Joystick mode a lone finger landing on the left half becomes the joystick once it has dragged past TAP_MAX_MOVE:
   no tap; the ring appears at the touch-down point; the thumb follows within knob_max_distance; direction is measured
   from the touch-down point (diagonals and every direction alike, length clamped to 1, the dead zone kept); release
   hides it and the movement returns to zero. The right half, Tap to Move mode, and the left/right boundary never start it.
3. Near a screen edge the ring is moved inward just enough to be seen whole, and the direction is unchanged.
4. Multitouch: while it is held, a right-side tap still taps and a two-finger pinch still zooms (its own drags never
   zoom); a second finger before it starts makes a pinch and no joystick; another left-side finger is no second joystick.
5. Mode switch, focus loss and a new press on its index (a lost release) end it; no stale deflection or tap is left.
6. The keyboard's share of move_vector is untouched by the joystick starting, moving and ending.
8. The dual joystick (M1): a lone right-half finger past TAP_MAX_MOVE (Joystick mode, standing) is the camera stick, from
   its touch-down point; both sticks at once; short touches tap, two fingers pinch; off seated, in Tap to Move, on a mode
   switch and focus loss; its look rests exactly at zero; movement turns with the camera's heading at once.
Broken designs (mutated sources) are shown to fail; kills by a crash are reported separately.
"""
import math, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gd_port

REPO = gd_port.REPO
def _src(*p): return open(os.path.join(REPO, *p), encoding="utf-8").read()
DT = 1 / 60
SCREEN = (1920.0, 1080.0)

class V2:
    def __init__(v, x=0.0, y=0.0): v.x, v.y = float(x), float(y)
    def __add__(v, o): return V2(v.x + o.x, v.y + o.y)
    def __sub__(v, o): return V2(v.x - o.x, v.y - o.y)
    def __mul__(v, k): return V2(v.x * k, v.y * k)
    def __truediv__(v, k): return V2(v.x / k, v.y / k) if isinstance(k, (int, float)) else V2(v.x / k.x, v.y / k.y)
    def __eq__(v, o): return isinstance(o, V2) and (v.x, v.y) == (o.x, o.y)
    def __ne__(v, o): return not v.__eq__(o)
    def __hash__(v): return id(v)
    def length(v): return math.hypot(v.x, v.y)
    def distance_to(v, o): return (v - o).length()
    def limit_length(v, n):
        l = v.length(); return v * (n / l) if l > n and l > 0 else V2(v.x, v.y)
    def lerp(v, o, t): return V2(v.x + (o.x - v.x) * t, v.y + (o.y - v.y) * t)
    def rotated(v, a): return V2(v.x * math.cos(a) - v.y * math.sin(a), v.x * math.sin(a) + v.y * math.cos(a))
    def is_finite(v): return math.isfinite(v.x) and math.isfinite(v.y)
    def __repr__(v): return f"({v.x:.4f}, {v.y:.4f})"
V2.ZERO = V2()

class Clock:
    def __init__(c): c.ms = 0
    def get_ticks_msec(c): return c.ms

class Ev:
    """An input event: kind touch / drag / wheel / mouse."""
    def __init__(e, kind, index=0, pressed=False, pos=(0, 0), button=0, device=0):
        e.kind, e.index, e.pressed, e.position, e.button_index, e.device = kind, index, pressed, V2(*pos), button, device

class Ctl:
    def __init__(c, size): c.size, c.position, c.visible = V2(*size), V2(), True
    @property
    def global_position(c): return c.position
    @global_position.setter
    def global_position(c, v): c.position = v

def prepare_im(src):
    src = re.sub(r"\\\n\s*", "", src)
    for a, b in ((r"event is InputEventScreenTouch", 'event.kind == "touch"'), (r"event is InputEventScreenDrag", 'event.kind == "drag"'),
                 (r"event is InputEventMouseButton and _is_wheel\(event as InputEventMouseButton\)", 'event.kind == "wheel"'),
                 (r"event is InputEventMouseButton and not _mouse_emulates_touch", 'event.kind == "mouse" and not _mouse_emulates_touch')):
        src = re.sub(a, b, src)
    return src

def build(S):
    clock = Clock()
    gd_port.NODE_METHODS[:] = ["get_tree", "get_node_or_null", "add_to_group", "get_viewport", "get_viewport_rect", "is_visible_in_tree"]
    gd_port.GDict.has = lambda d, k: k in d
    gd_port.GDict.erase = lambda d, k: d.pop(k, None)
    gd_port.GDict.size = lambda d: len(d)
    gd_port.GDict.values = lambda d: list(dict.values(d))
    slot = {}
    gd_port.HELPERS.update(V2=V2, clamp=lambda v, a, b: max(a, min(b, v)), clampf=lambda v, a, b: max(a, min(b, v)),
                           maxf=max, CLOCK=clock, IMI=gd_port.Mock(set_move_vector=lambda v: slot["im"].set_move_vector(v),
                                            set_look_vector=lambda v: slot["im"].set_look_vector(v)), is_finite=math.isfinite,
                           EVC=gd_port.Mock(DEVICE_ID_EMULATION=-1))
    ext = {"Vector2": "V2", "Time": "CLOCK", "InputEvent": "EVC", "MOUSE_BUTTON_WHEEL_UP": "4", "MOUSE_BUTTON_WHEEL_DOWN": "5",
           "MOUSE_BUTTON_LEFT": "1", "NOTIFICATION_APPLICATION_FOCUS_OUT": "2017"}
    IM, im_c = gd_port.translate(prepare_im(S["im"]), "InputManager", ext,
                                 ["set_move_vector", "_update_move_vector", "set_movement_mode", "set_tap_to_move", "is_tap_to_move",
                                  "_notification", "_unhandled_input", "_track_touch", "_track_pinch", "_two_finger_distance", "_track_tap",
                                  "_track_joystick_candidate", "_start_joystick", "_end_joystick", "set_joystick_enabled", "_track_drag", "_track_pan",
                                  "_track_camera_candidate", "_start_camera_stick", "_end_camera_stick", "set_view_yaw", "set_look_vector"])
    JOY, joy_c = gd_port.translate(S["joy"], "VirtualJoystick", {**ext, "InputManager": "IMI"},
                                   ["_on_visibility_changed", "_on_joystick_started", "_ring_centre", "_on_joystick_moved", "_release", "_process"])
    return dict(IM=IM, JOY=JOY, im=im_c, clock=clock, slot=slot)

class World:
    def __init__(w, K, mode="joystick"):
        w.K, w.clock = K, K["clock"]
        im = K["IM"](); K["slot"]["im"] = im
        im._mouse_emulates_touch = True
        im.get_viewport = lambda: gd_port.Mock(get_visible_rect=lambda: gd_port.Mock(size=V2(*SCREEN)))
        w.taps, w.zooms, w.events = [], [], []
        im._handle_tap = lambda p: w.taps.append((p.x, p.y))
        im.zoom_requested.connect(lambda f: w.zooms.append(f))
        im.joystick_started.connect(lambda o, p: w.events.append(("start", (o.x, o.y), (p.x, p.y))))
        im.joystick_moved.connect(lambda p: w.events.append(("move", (p.x, p.y))))
        im.joystick_ended.connect(lambda: w.events.append(("end",)))
        w.drags = []
        im.world_dragged.connect(lambda r: w.drags.append((r.x, r.y)))
        w.pans = []
        im.world_panned.connect(lambda r: w.pans.append((r.x, r.y)))
        w.im = im
        j = K["JOY"](); j.base, j.thumb = Ctl((160, 160)), Ctl((70, 70))
        j.shown = True
        j.is_visible_in_tree = lambda: j.shown
        j.get_viewport_rect = lambda: gd_port.Mock(size=V2(*SCREEN))
        j._release()
        im.joystick_started.connect(j._on_joystick_started)
        im.joystick_moved.connect(j._on_joystick_moved)
        im.joystick_ended.connect(j._release)
        w.joy = j
        # the camera stick (M1): its events, and the same view drawing it as a camera stick
        w.cam_events = []
        im.camera_stick_started.connect(lambda o, p: w.cam_events.append(("start", (o.x, o.y), (p.x, p.y))))
        im.camera_stick_moved.connect(lambda p: w.cam_events.append(("move", (p.x, p.y))))
        im.camera_stick_ended.connect(lambda: w.cam_events.append(("end",)))
        w.looks = []
        im.look_vector_changed.connect(lambda v: w.looks.append((v.x, v.y)))
        c = K["JOY"](); c.base, c.thumb = Ctl((160, 160)), Ctl((70, 70)); c.camera_stick = True
        c.shown = True
        c.is_visible_in_tree = lambda: c.shown
        c.get_viewport_rect = lambda: gd_port.Mock(size=V2(*SCREEN))
        c._release()
        im.camera_stick_started.connect(c._on_joystick_started)
        im.camera_stick_moved.connect(c._on_joystick_moved)
        im.camera_stick_ended.connect(c._release)
        w.cstick = c
        if mode == "tap": w.set_mode(True)
    # input
    def ev(w, e): w.im._unhandled_input(e)
    def down(w, i, x, y): w.ev(Ev("touch", i, True, (x, y)))
    def up(w, i, x, y): w.ev(Ev("touch", i, False, (x, y)))
    def drag(w, i, x, y): w.ev(Ev("drag", i, pos=(x, y)))
    def wait(w, ms): w.clock.ms += ms
    def frames(w, n=1):
        for _ in range(n): w.joy._process(DT); w.cstick._process(DT)
    def set_mode(w, tap):
        w.im.set_tap_to_move(tap); w.joy.shown = w.cstick.shown = not tap; w.joy._on_visibility_changed(); w.cstick._on_visibility_changed()
    def tap(w, i, x, y, jitter=(0, 0)):
        w.down(i, x, y); w.wait(80)
        if jitter != (0, 0): w.drag(i, x + jitter[0], y + jitter[1])
        w.up(i, x + jitter[0], y + jitter[1]); w.wait(20)
    def mv(w): return w.im.move_vector
    def ring_centre(w): return w.joy.base.position + w.joy.base.size / 2.0
    def thumb_centre(w): return w.joy.base.position + w.joy.thumb.position + w.joy.thumb.size / 2.0
    def starts(w): return [e for e in w.events if e[0] == "start"]

def close(a, b, eps=1e-9): return abs(a - b) <= eps
def vclose(v, x, y, eps=1e-9): return close(v.x, x, eps) and close(v.y, y, eps)

def run(S):
    p_ = []
    K = build(S)
    TAP_MOVE, R = K["im"]["TAP_MAX_MOVE"], None
    w = World(K); R = w.joy.knob_max_distance; DZ = w.joy.dead_zone
    if not (0 < TAP_MOVE < R): p_.append(f"a tap's reach is inside the joystick radius ({TAP_MOVE} vs {R})")
    # 1. taps
    for (x, y), jit in (((300, 700), (0, 0)), ((120, 1000), (TAP_MOVE * 0.7, -TAP_MOVE * 0.7)), ((1500, 500), (0, 0)), ((900, 300), (TAP_MOVE, 0))):
        w = World(K); w.tap(0, x, y, jit); w.frames(30)
        if w.taps != [(x + jit[0], y + jit[1])] or w.events or w.joy.base.visible or w.mv() != V2.ZERO:
            p_.append(f"a short touch at {(x, y)} (jitter {jit}) is a tap and never a joystick (taps {w.taps}, events {w.events})")
    w = World(K); w.down(0, 400, 700)
    for k in range(1, 25):
        w.drag(0, 400 + TAP_MOVE * k / 25, 700); w.frames()
    if w.events or w.mv() != V2.ZERO or w.joy.base.visible:
        p_.append("nothing moves and nothing shows while the finger is still within a tap's reach")
    # 2. the joystick: start, follow, release
    w = World(K); w.down(3, 400, 700); w.wait(60); w.drag(3, 415, 700); w.drag(3, 430, 700)
    if w.starts() != [("start", (400.0, 700.0), (430.0, 700.0))] or not w.joy.base.visible:
        p_.append(f"past TAP_MAX_MOVE the finger becomes the joystick, its ring shown (events {w.events})")
    if not vclose(w.ring_centre(), 400, 700): p_.append(f"the ring appears at the touch-down point ({w.ring_centre()})")
    if not vclose(w.thumb_centre(), 430, 700): p_.append(f"the thumb is under the finger within the radius ({w.thumb_centre()})")
    w.drag(3, 400 + 3 * R, 700); w.frames(240)
    if not vclose(w.mv(), 1.0, 0.0, 1e-6) or not vclose(w.thumb_centre(), 400 + R, 700):
        p_.append(f"beyond the radius the deflection is clamped to 1 and the thumb to the rim (mv {w.mv()}, thumb {w.thumb_centre()})")
    w.up(3, 400 + 3 * R, 700); w.frames(240)
    if w.taps or w.events[-1:] != [("end",)] or w.joy.base.visible or w.mv().length() > 1e-6 or w.im._joystick_index != -1:
        p_.append(f"release hides the joystick, movement returns to zero, and it was never a tap (taps {w.taps}, mv {w.mv()})")
    # every direction alike; diagonals not faster; the dead zone
    for deg in range(0, 360, 15):
        w = World(K); w.down(0, 500, 600); a = math.radians(deg)
        w.drag(0, 500 + math.cos(a) * 0.7 * R, 600 + math.sin(a) * 0.7 * R); w.frames(240)
        v = w.mv()
        if not (close(v.length(), 0.7, 1e-6) and close(math.atan2(v.y, v.x) % math.tau, a % math.tau, 1e-6)):
            p_.append(f"direction {deg}°: the deflection points where the finger is, length 0.7 (got {v})"); break
    for sx, sy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
        w = World(K); w.down(0, 500, 600); w.drag(0, 500 + sx * 2 * R, 600 + sy * 2 * R); w.frames(240)
        if not vclose(w.mv(), sx / math.sqrt(2), sy / math.sqrt(2), 1e-6) or not close((w.thumb_centre() - w.ring_centre()).length(), R, 1e-6) \
           or not close(w.joy._raw_vector.length(), 1.0, 1e-9):
            p_.append(f"a diagonal beyond the radius is no faster than a straight push: length 1 at 45° (got {w.mv()})"); break
    w = World(K); w.down(0, 500, 600); w.drag(0, 500 + R, 600); w.drag(0, 500 + DZ * R * 0.5, 600 + DZ * R * 0.5); w.frames(240)
    if w.mv().length() > 1e-6 or not w.joy.base.visible: p_.append("back inside the dead zone the joystick, still held, gives no movement")
    # never from the right half, in Tap to Move, or across the boundary
    for (x, mode) in ((1500, "joystick"), (961, "joystick"), (SCREEN[0] / 2, "joystick"), (300, "tap")):
        w = World(K, mode); w.down(0, x, 600); w.drag(0, x + 2 * R, 640); w.frames(30); w.up(0, x + 2 * R, 640)
        if w.events or w.mv() != V2.ZERO or w.taps:
            p_.append(f"a drag from x={x} in {mode} mode never starts the joystick, and is no tap (events {w.events})")
    w = World(K); w.down(0, SCREEN[0] / 2 - 0.1, 600); w.drag(0, SCREEN[0] / 2 - 0.1 + R, 600)
    if len(w.starts()) != 1: p_.append("the left half reaches up to the middle of the screen")
    # 3. screen edges
    for (x, y), d in (((6, 1074), (R * 0.8, 0)), ((6, 1074), (R * 0.4, -R * 0.4)), ((955, 4), (0, R * 0.6)), ((40, 540), (-R * 0.5, R * 0.5))):
        w = World(K); w.down(0, x, y); w.drag(0, x + d[0] * 1.0001, y + d[1] * 1.0001); w.drag(0, x + d[0], y + d[1]); w.frames(240)
        c, half = w.ring_centre(), w.joy.base.size / 2.0
        on = half.x - 1e-9 <= c.x <= SCREEN[0] - half.x + 1e-9 and half.y - 1e-9 <= c.y <= SCREEN[1] - half.y + 1e-9
        want = V2(*d) / R
        if not on or not vclose(w.mv(), want.x, want.y, 1e-6) or (c - V2(x, y)).length() > half.length() + 1e-9:
            p_.append(f"near an edge at {(x, y)} the ring is whole on screen ({c}) and the direction unchanged ({w.mv()} vs {want})")
        if not vclose(w.thumb_centre() - c, d[0] if V2(*d).length() <= R else 0, d[1], 1e-6):
            p_.append(f"near an edge the thumb sits off the ring's centre by the finger's own offset ({w.thumb_centre() - c})")
    # 4. multitouch
    w = World(K); w.down(0, 300, 700); w.drag(0, 300 + R, 700)
    w.tap(1, 1500, 400)
    w.down(2, 1300, 500); w.down(4, 1500, 500)
    for k in range(1, 11): w.drag(4, 1500 + 10 * k, 500)
    w.drag(0, 300, 700 + R); w.drag(0, 300 - R, 700)
    z = list(w.zooms); w.up(4, 1600, 500); w.up(2, 1300, 500)
    w.frames(240)
    if w.taps != [(1500.0, 400.0)]: p_.append(f"while the joystick is held a right-side tap still taps ({w.taps})")
    if not z or not all(f < 1.0 for f in z) or abs(math.prod(z) - 200 / 300) > 1e-9:
        p_.append(f"while the joystick is held two other fingers still pinch, and only they zoom ({z})")
    if not vclose(w.mv(), -1.0, 0.0, 1e-6) or len(w.starts()) != 1: p_.append(f"…and the joystick keeps steering through it ({w.mv()})")
    w = World(K); w.down(0, 300, 700); w.down(1, 1400, 700); w.drag(0, 300 + R, 700); w.drag(0, 300 + 2 * R, 700)
    w.up(0, 300 + 2 * R, 700); w.up(1, 1400, 700)
    if w.events or not w.zooms or w.taps: p_.append(f"a second finger before the joystick starts makes a pinch, and no joystick (events {w.events})")
    w = World(K); w.down(0, 300, 700); w.drag(0, 300 + R, 700)
    w.down(1, 500, 500); w.drag(1, 500 + R, 500); w.drag(0, 300, 700 - R)
    if len(w.starts()) != 1 or w.taps or w.im._joystick_index != 0 or w.events[-1:] != [("move", (300.0, 700.0 - R))]:
        p_.append(f"another left-side finger is no second joystick, and the first keeps it ({w.events})")
    w.up(1, 500 + R, 500); w.tap(1, 700, 800)
    if w.taps != [(700.0, 800.0)]: p_.append("…and once lifted, a left-side tap still taps while the joystick is held")
    # 5. mode switch, focus loss, lost release
    w = World(K); w.down(0, 300, 700); w.drag(0, 300 + R, 700); w.frames(60)
    w.set_mode(True); w.frames(240)
    if w.events[-1:] != [("end",)] or w.mv().length() > 1e-6 or w.joy.base.visible or w.im._joystick_index != -1:
        p_.append("switching to Tap to Move ends the joystick, no deflection left")
    w.set_mode(False); n = len(w.events); w.drag(0, 300, 700 + R); w.frames(30); w.up(0, 300, 700)
    if len(w.events) != n or w.mv().length() > 1e-6 or w.taps or w.zooms:
        p_.append("…and the old finger, still down, neither steers, taps nor zooms afterwards")
    w = World(K); w.down(0, 300, 700); w.drag(0, 300 + R, 700); w.drag(0, 300 + R * 0.1, 700 + R * 0.1)
    w.set_mode(True); w.set_mode(False); w.up(0, 301, 701)
    if w.taps: p_.append("a joystick finger brought back to its start and lifted after the joystick ended is no tap")
    w = World(K); w.down(0, 300, 700); w.drag(0, 300 + R, 700); w.frames(60)
    w.joy.shown = False; w.joy._on_visibility_changed(); w.frames(10)
    if w.mv().length() > 1e-6 or w.joy.base.visible: p_.append("the joystick view hidden by itself leaves no deflection behind")
    w = World(K); w.down(0, 300, 700); w.drag(0, 300 + R, 700); w.frames(60)
    w.im._notification(2017); w.frames(240)
    if w.events[-1:] != [("end",)] or w.mv().length() > 1e-6 or w.joy.base.visible: p_.append("losing focus ends the joystick, no deflection left")
    n = len(w.events); w.drag(0, 300, 700 + R); w.frames(10)
    if len(w.events) != n or w.mv().length() > 1e-6: p_.append("…and its finger no longer steers")
    w.tap(1, 350, 650); w.down(2, 300, 700); w.drag(2, 300, 700 - R)
    if w.taps != [(350.0, 650.0)] or len(w.starts()) != 2: p_.append("after focus loss a tap taps and a new drag starts the joystick again")
    w = World(K); w.down(0, 300, 700); w.drag(0, 300 + R, 700)          # its release is lost ...
    w.tap(0, 320, 720); w.frames(240)                                     # ... the next touch reuses index 0
    if w.taps != [(320.0, 720.0)] or ("end",) not in w.events or w.mv().length() > 1e-6 or w.joy.base.visible:
        p_.append(f"a new press on the joystick's index (its release lost) ends it and is an ordinary touch (taps {w.taps})")
    # 6. the keyboard's share
    w = World(K); w.im._keyboard_vector = V2(0, -1); w.im._update_move_vector()
    w.down(0, 300, 700); w.drag(0, 300 + R, 700); w.frames(240)
    held = w.mv()
    w.up(0, 300 + R, 700); w.frames(240)
    if not vclose(held, 1 / math.sqrt(2), -1 / math.sqrt(2), 1e-6) or not vclose(w.mv(), 0, -1, 1e-6):
        p_.append(f"the keyboard's share combines with the joystick and survives its release ({held}, {w.mv()})")
    # 7. world drags (D-62 R3): a lone world finger past a tap reports how far it moved; with the joystick turned off
    # (seated) a left-half drag is one too, never the joystick; a pinch never drags; turned back on, the joystick returns
    # (M1: in Joystick mode a standing right-half drag is the camera stick — checked below — so this is Tap to Move's)
    w = World(K, mode="tap"); w.down(0, 1400, 600)
    for k in range(1, 11): w.drag(0, 1400 + 10 * k, 600)
    w.up(0, 1500, 600)
    if sum(d[0] for d in w.drags) != 100 - 20 or any(d[1] for d in w.drags) or w.taps or w.events or w.cam_events:
        p_.append(f"a right-half drag past a tap reports its motion from that point on, and is no tap or joystick (drags {w.drags}, taps {w.taps})")
    w = World(K); w.im.set_joystick_enabled(False); w.down(0, 300, 700)
    for k in range(1, 11): w.drag(0, 300 - 8 * k, 700)
    w.frames(60); w.up(0, 220, 700)
    if w.events or sum(d[0] for d in w.drags) != -80 + 24 or w.mv() != V2.ZERO or w.taps:
        p_.append(f"with the joystick off a left-half drag is a world drag, never the joystick (events {w.events}, drags {w.drags})")
    w = World(K); w.down(0, 300, 700); w.drag(0, 300 + R, 700); w.frames(60)
    w.im.set_joystick_enabled(False); w.frames(240)
    if w.events[-1:] != [("end",)] or w.mv().length() > 1e-6: p_.append("turning the joystick off lets go of one held")
    w.up(0, 300 + R, 700); w.im.set_joystick_enabled(True); w.down(1, 300, 700); w.drag(1, 300 + R, 700)
    if len(w.starts()) != 2 or w.drags: p_.append(f"turned back on, a left-half drag is the joystick again, no world drag ({w.events}, {w.drags})")
    w = World(K); w.down(0, 1300, 600); w.down(1, 1500, 600)
    for k in range(1, 6): w.drag(1, 1500 + 20 * k, 600)
    for k in range(1, 6): w.drag(0, 1300 - 20 * k, 600)
    if w.drags or not w.zooms: p_.append(f"two fingers pinch and never drag (drags {w.drags}, zooms {len(w.zooms)})")
    if abs(sum(x for x, _ in w.pans)) > 1e-9 or abs(sum(y for _, y in w.pans)) > 1e-9:
        p_.append(f"two fingers spreading apart about a fixed midpoint pan nothing overall ({w.pans})")
    w.up(1, 1600, 600); w.drag(0, 1150, 600)
    if w.drags: p_.append(f"the finger left after a pinch does not drag ({w.drags})")
    # two-finger pan (2026-12-03): two world fingers moving together report their midpoint's move; one finger, a third
    # finger and the joystick's finger never pan
    w = World(K); w.down(0, 1300, 600); w.down(1, 1500, 600)
    for k in range(1, 6): w.drag(0, 1300 - 12 * k, 600 - 30 * k); w.drag(1, 1500 - 12 * k, 600 - 30 * k)
    pan = (sum(x for x, _ in w.pans), sum(y for _, y in w.pans))
    if abs(pan[0] + 60) > 1e-9 or abs(pan[1] + 150) > 1e-9 or w.drags or w.taps or abs(math.prod(w.zooms) - 1.0) > 1e-9:
        p_.append(f"two fingers moving together pan by their midpoint's move, no drag, tap or net zoom ({pan}, zooms {w.zooms})")
    n = len(w.pans); w.down(2, 900, 300); w.drag(0, 1200, 400); w.drag(2, 950, 350)
    if len(w.pans) != n: p_.append(f"three fingers on the world never pan ({w.pans[n:]})")
    w = World(K); w.down(0, 1200, 600); w.drag(0, 1300, 600); w.drag(0, 1400, 650)
    if w.pans: p_.append(f"one finger never pans ({w.pans})")
    w = World(K); w.down(0, 300, 700); w.drag(0, 300 + R, 700); w.down(1, 1400, 600)
    for k in range(1, 6): w.drag(0, 300 + R + 10 * k, 700)
    if w.pans: p_.append(f"the joystick's finger and one world finger never pan ({w.pans})")
    # 8. the dual joystick (M1): a lone right-half finger past a tap is the camera stick (Joystick mode, standing); the left
    # one is still the joystick, both at once; short touches still tap; two fingers pinch; seated or in Tap to Move it is off;
    # its deflection reaches look_vector and rests exactly at zero once let go; movement turns with the camera's heading
    w = World(K); w.down(0, 1400, 600); w.drag(0, 1400 + R, 600); w.frames(60)
    if w.cam_events[:1] != [("start", (1400.0, 600.0), (1400.0 + R, 600.0))] or w.taps or w.drags or w.events or not w.looks or w.im.look_vector.x <= 0.9:
        p_.append(f"a right-half drag past a tap is the camera stick from its touch-down point, no tap, drag or joystick ({w.cam_events}, look {w.im.look_vector})")
    w.up(0, 1400 + R, 600); w.frames(120)
    if w.cam_events[-1:] != [("end",)] or w.im.look_vector != V2.ZERO or w.looks[-1] != (0.0, 0.0):
        p_.append(f"letting go ends the camera stick and the look rests exactly at zero ({w.cam_events[-1:]}, {w.im.look_vector})")
    w = World(K); w.tap(0, 1500, 500, jitter=(10, 5))
    if w.taps != [(1510.0, 505.0)] or w.cam_events: p_.append(f"a short right-half touch is still a tap, never the camera stick ({w.taps}, {w.cam_events})")
    w = World(K); w.down(0, 300, 700); w.drag(0, 300 + R, 700); w.down(1, 1400, 600); w.drag(1, 1400, 600 - R); w.frames(60)
    if len(w.starts()) != 1 or w.cam_events[:1] != [("start", (1400.0, 600.0), (1400.0, 600.0 - R))] or not vclose(w.mv(), 1.0, 0.0, 1e-6) \
       or abs(w.im.look_vector.y + 1.0) > 1e-6 or w.taps or w.drags or w.pans or w.zooms:
        p_.append(f"both sticks at once: the left moves, the right looks, neither taps, drags, pans or zooms ({w.mv()}, {w.im.look_vector})")
    w.drag(0, 300 - R, 700); w.drag(1, 1400 + R, 600); w.frames(60)
    if not vclose(w.mv(), -1.0, 0.0, 1e-6) or abs(w.im.look_vector.x - 1.0) > 1e-6: p_.append(f"each stick keeps steering its own way ({w.mv()}, {w.im.look_vector})")
    w.up(1, 1400 + R, 600); w.frames(120)
    if not vclose(w.mv(), -1.0, 0.0, 1e-6) or w.im.look_vector != V2.ZERO: p_.append("letting go of the camera stick leaves the joystick steering")
    w = World(K); w.down(0, 1300, 500); w.down(1, 1500, 500)
    for k in range(1, 6): w.drag(1, 1500 + 20 * k, 500)
    if w.cam_events or not w.zooms: p_.append(f"two right-half fingers pinch, never the camera stick ({w.cam_events})")
    w = World(K); w.im.set_joystick_enabled(False); w.down(0, 1400, 600)
    for k in range(1, 6): w.drag(0, 1400 + 20 * k, 600)
    if w.cam_events or sum(d[0] for d in w.drags) != 100 - 20: p_.append(f"seated (joystick off) a right-half drag is the seated orbit's drag, never the camera stick ({w.cam_events}, {w.drags})")
    w = World(K); w.down(0, 1400, 600); w.drag(0, 1400 + R, 600); w.frames(30); w.im.set_joystick_enabled(False); w.frames(120)
    if w.cam_events[-1:] != [("end",)] or w.im.look_vector != V2.ZERO: p_.append("sitting down lets go of a held camera stick")
    w = World(K, mode="tap"); w.down(0, 1400, 600); w.drag(0, 1400 + R, 600)
    if w.cam_events: p_.append(f"in Tap to Move there is no camera stick ({w.cam_events})")
    w = World(K); w.down(0, 1400, 600); w.wait(60); w.drag(0, 1400 + R, 600); w.wait(60); w.drag(0, 1403, 600); w.wait(60); w.up(0, 1403, 600)
    if w.taps or w.cam_events[-1:] != [("end",)]: p_.append(f"a quick camera-stick flick that comes back is never a tap ({w.taps})")
    w = World(K); w.down(0, 1400, 600); w.drag(0, 1400 + R, 600); w.frames(30); w.im._notification(2017); w.frames(120)
    if w.cam_events[-1:] != [("end",)] or w.im.look_vector != V2.ZERO: p_.append("losing focus lets go of a held camera stick")
    w = World(K); w.down(0, 1400, 600); w.drag(0, 1400 + R, 600); w.set_mode(True); w.frames(60)
    if w.cam_events[-1:] != [("end",)] or w.im.look_vector != V2.ZERO: p_.append("switching to Tap to Move ends a held camera stick")
    w = World(K); w.down(0, 300, 700); w.drag(0, 300, 700 - R); w.frames(240)
    ahead = (w.mv().x, w.mv().y); w.im.set_view_yaw(math.pi / 2)
    turned = (w.mv().x, w.mv().y); w.im.set_view_yaw(float("nan"))
    if not (close(ahead[0], 0, 1e-6) and close(ahead[1], -1, 1e-6)) or not (close(turned[0], -1, 1e-6) and close(turned[1], 0, 1e-6)) or not vclose(w.mv(), *turned, 1e-12):
        p_.append(f"movement follows the camera's heading: up walks away from the camera at any yaw, at once ({ahead} -> {turned})")
    # R3 input audit: a quick look-around that comes back near where it began, released at once, is a drag — its way back
    # reported too, so the view ends turned by the net motion — and, seated (joystick off), never a tap; standing, as before
    for seated in (True, False):
        w = World(K, mode="joystick" if seated else "tap"); w.im.set_joystick_enabled(not seated)
        w.down(0, 1400, 600); w.wait(60); w.drag(0, 1500, 600); w.wait(60); w.drag(0, 1405, 600); w.wait(60); w.up(0, 1405, 600)
        if sum(d[0] for d in w.drags) != 5 or w.taps != ([] if seated else [(1405.0, 600.0)]):
            p_.append(f"a drag out and back reports its net motion and is {'no tap seated' if seated else 'a tap standing, as before'} (drags {w.drags}, taps {w.taps})")
    # nothing stale: the drag finger's release lost, a new press on its index that only jitters is no drag (and taps)
    w = World(K); w.im.set_joystick_enabled(False)
    w.down(0, 1400, 600); w.drag(0, 1500, 600)                           # a drag; its release is lost ...
    w.down(0, 1300, 500); w.wait(40); w.drag(0, 1310, 500); w.wait(40); w.up(0, 1310, 500)   # ... the next touch reuses index 0
    if w.drags != [(100.0, 0.0)] or w.taps != [(1310.0, 500.0)]:
        p_.append(f"after a lost release a new touch on the same index starts fresh: a jitter is no drag, a tap taps (drags {w.drags}, taps {w.taps})")
    w = World(K); w.im.set_joystick_enabled(False)
    w.down(0, 1400, 600); w.drag(0, 1500, 600); w.down(1, 1200, 600); w.up(1, 1200, 600); w.drag(0, 1520, 600); w.up(0, 1520, 600)
    w.down(0, 1400, 600); w.wait(40); w.drag(0, 1410, 600); w.wait(40); w.up(0, 1410, 600)
    if w.drags != [(100.0, 0.0)] or w.taps != [(1410.0, 600.0)]:
        p_.append(f"a second finger ends the drag: the finger left drags no more, and the next touch starts fresh (drags {w.drags}, taps {w.taps})")
    return p_

S0 = {"im": _src("scripts", "autoload", "input_manager.gd"), "joy": _src("scripts", "ui", "virtual_joystick.gd")}
S = dict(S0)
bad = run(S)
for b in bad: print("FAIL:", b)
assert not bad, "floating joystick simulation failed"

def mutate(key, old, new):
    s = dict(S0); assert old in s[key], (key, old); s[key] = s[key].replace(old, new, 1); return s
MUTANTS = {
    "im: the whole screen starts it": mutate("im", "const JOYSTICK_ZONE_FRACTION := 0.5", "const JOYSTICK_ZONE_FRACTION := 1.0"),
    "im: the right half starts it": mutate("im", "if screen_position.x < get_viewport", "if screen_position.x >= get_viewport"),
    "im: starts at once (no tap reach)": mutate("im", "drag.position.distance_to(_joystick_origin) > TAP_MAX_MOVE", "drag.position.distance_to(_joystick_origin) > 0.0"),
    "im: starts in Tap to Move too": mutate("im", "if movement_mode != MovementMode.JOYSTICK or _joystick_index != NO_TOUCH or not _joystick_enabled:", "if _joystick_index != NO_TOUCH or not _joystick_enabled:"),
    "im: a second joystick while one is held": mutate("im", "if movement_mode != MovementMode.JOYSTICK or _joystick_index != NO_TOUCH or not _joystick_enabled:", "if movement_mode != MovementMode.JOYSTICK or not _joystick_enabled:"),
    "im: the joystick starts while turned off (D-62 R3)": mutate("im", "if movement_mode != MovementMode.JOYSTICK or _joystick_index != NO_TOUCH or not _joystick_enabled:", "if movement_mode != MovementMode.JOYSTICK or _joystick_index != NO_TOUCH:"),
    "im: turning it off keeps one held": mutate("im", "\t_joystick_enabled = enabled\n\tif not enabled:\n\t\t_end_joystick()\n\t\t_end_camera_stick()\n", "\t_joystick_enabled = enabled\n\tif not enabled:\n\t\t_end_camera_stick()\n"),
    "im: a pinch finger drags": mutate("im", "\tif _world_touches.size() != 1 or not _world_touches.has(index):", "\tif not _world_touches.has(index):"),
    "im: no world drags": mutate("im", "\t\t\t_track_drag(drag.index, drag.position)\n", ""),
    "im: no pan": mutate("im", "\t\t\t_track_pan(drag.index, drag.position)\n", ""),
    "im: no camera stick": mutate("im", "\t\t_track_camera_candidate(touch.index, touch.pressed, touch.position)\n", ""),
    "im: the camera stick on the left half": mutate("im", "if screen_position.x >= get_viewport().get_visible_rect().size.x * JOYSTICK_ZONE_FRACTION:", "if screen_position.x < get_viewport().get_visible_rect().size.x * JOYSTICK_ZONE_FRACTION:"),
    "im: the camera stick at once (no tap reach)": mutate("im", "drag.position.distance_to(_camera_origin) > TAP_MAX_MOVE", "drag.position.distance_to(_camera_origin) > 0.0"),
    "im: the camera stick while seated": mutate("im", "if movement_mode != MovementMode.JOYSTICK or _camera_index != NO_TOUCH or not _joystick_enabled:", "if movement_mode != MovementMode.JOYSTICK or _camera_index != NO_TOUCH:"),
    "im: the camera stick in Tap to Move": mutate("im", "if movement_mode != MovementMode.JOYSTICK or _camera_index != NO_TOUCH or not _joystick_enabled:", "if _camera_index != NO_TOUCH or not _joystick_enabled:"),
    "im: the camera stick still a tap": mutate("im", "\t_camera_index = index\n\t_tap_starts.erase(index)\n", "\t_camera_index = index\n"),
    "im: sitting keeps the camera stick": mutate("im", "if not enabled:\n\t\t_end_joystick()\n\t\t_end_camera_stick()", "if not enabled:\n\t\t_end_joystick()"),
    "im: focus loss keeps the camera stick": mutate("im", "\t\t_end_joystick()\n\t\t_end_camera_stick()\n\t\t_update_move_vector()", "\t\t_end_joystick()\n\t\t_update_move_vector()"),
    "im: the mode switch keeps the camera stick": mutate("im", "\t_end_joystick()\n\t_end_camera_stick()\n\t_joystick_vector", "\t_end_joystick()\n\t_joystick_vector"),
    "im: movement ignores the camera's heading": mutate("im", ".limit_length(1.0).rotated(-_view_yaw)", ".limit_length(1.0)"),
    "im: movement turned the wrong way": mutate("im", ".limit_length(1.0).rotated(-_view_yaw)", ".limit_length(1.0).rotated(_view_yaw)"),
    "im: the heading applied only on the next input": mutate("im", "\t_view_yaw = yaw\n\t_update_move_vector()", "\t_view_yaw = yaw"),
    "joy: the camera stick never rests (creeps)": mutate("joy", "\t\tif _raw_vector == Vector2.ZERO and _smoothed_vector.length() < 0.02:\n\t\t\t_smoothed_vector = Vector2.ZERO\n", ""),
    "im: the pan reports a finger's whole move": mutate("im", "world_panned.emit((screen_position - previous) / 2.0)", "world_panned.emit(screen_position - previous)"),
    "im: a lone finger pans": mutate("im", "\tif _world_touches.size() != 2 or not _world_touches.has(index):\n\t\treturn\n\tvar previous: Vector2 = _world_touches[index]\n\tworld_panned", "\tif not _world_touches.has(index):\n\t\treturn\n\tvar previous: Vector2 = _world_touches[index]\n\tworld_panned"),
    "im: the pan read after the pinch stores the new position": mutate("im", "\t\t\t_track_pan(drag.index, drag.position)\n\t\t\t_track_pinch(drag.index, drag.position)", "\t\t\t_track_pinch(drag.index, drag.position)\n\t\t\t_track_pan(drag.index, drag.position)"),
    "im: a drag reported within a tap's reach": mutate("im", "if not _tap_starts.has(index) or screen_position.distance_to(_tap_starts[index][0]) <= TAP_MAX_MOVE:", "if not _tap_starts.has(index):"),
    "im: a seated drag that comes back taps (before the R3 audit)": mutate("im", "\t\tif not _joystick_enabled:\n\t\t\t_tap_starts.erase(index)\n", ""),
    "im: a drag's way back not reported": mutate("im", "\t\t_drag_index = index\n", "\t\tpass\n"),
    "im: the drag never forgotten": mutate("im", "\tif index == _drag_index or _world_touches.size() != 1:\n\t\t_drag_index = NO_TOUCH", "\tpass"),
    "im: the drag kept when its index is pressed again": mutate("im", "\tif index == _drag_index or _world_touches.size() != 1:", "\tif _world_touches.size() != 1:"),
    "im: a standing drag that comes back no tap either": mutate("im", "\t\tif not _joystick_enabled:\n\t\t\t_tap_starts.erase(index)\n", "\t\t_tap_starts.erase(index)\n"),
    "im: drags reported as positions, not motion": mutate("im", "\tvar previous: Vector2 = _world_touches[index]", "\tvar previous: Vector2 = Vector2.ZERO"),
    "im: the joystick finger stays a world finger": mutate("im", "\t_world_touches.erase(index)\n\tjoystick_started", "\tjoystick_started"),
    "im: the joystick finger keeps its tap start": mutate("im", "\t_joystick_index = index\n\t_tap_starts.erase(index)\n", "\t_joystick_index = index\n"),
    "im: a pinch keeps the candidate": mutate("im", "\t\t\t_tap_starts.clear()\n\t\t\t_joystick_candidate = NO_TOUCH\n", "\t\t\t_tap_starts.clear()\n"),
    "im: a lifted candidate stays one": mutate("im", "\t\tif index == _joystick_candidate:\n\t\t\t_joystick_candidate = NO_TOUCH\n", "\t\tpass\n"),
    "im: the joystick's drags also pinch": mutate("im", "\t\t\tjoystick_moved.emit(drag.position)\n", "\t\t\tjoystick_moved.emit(drag.position)\n\t\t\t_track_pinch(drag.index, drag.position)\n"),
    "im: a mode switch keeps it": mutate("im", "\tmovement_mode = mode\n\t_end_joystick()\n", "\tmovement_mode = mode\n"),
    "im: focus loss keeps it": mutate("im", "\t\t_keyboard_vector = Vector2.ZERO\n\t\t_end_joystick()\n", "\t\t_keyboard_vector = Vector2.ZERO\n"),
    "im: a new press on its index keeps it": mutate("im", "\t\t\t_end_joystick()\n\t\t\tif not touch.pressed:\n\t\t\t\treturn\n", "\t\t\tif not touch.pressed:\n\t\t\t\t_end_joystick()\n\t\t\t\treturn\n"),
    "im: its release also taps": mutate("im", "\t\t\t_end_joystick()\n\t\t\tif not touch.pressed:\n\t\t\t\treturn\n", "\t\t\t_end_joystick()\n\t\t\tif not touch.pressed:\n\t\t\t\t_handle_tap(touch.position)\n\t\t\t\treturn\n"),
    "im: the ended signal never sent": mutate("im", "\t_joystick_index = NO_TOUCH\n\tjoystick_ended.emit()", "\t_joystick_index = NO_TOUCH"),
    "im: started from the current point": mutate("im", "joystick_started.emit(_joystick_origin, screen_position)", "joystick_started.emit(screen_position, screen_position)"),
    "im: the joystick clears the keyboard": mutate("im", "func _start_joystick(index: int, screen_position: Vector2) -> void:\n", "func _start_joystick(index: int, screen_position: Vector2) -> void:\n\t_keyboard_vector = Vector2.ZERO\n"),
    "joy: direction from the shifted ring": mutate("joy", "var offset := (screen_position - _origin)", "var offset := (screen_position - _ring_centre(_origin))"),
    "joy: no edge clamp": mutate("joy", "base.global_position = _ring_centre(origin) - base.size / 2.0", "base.global_position = origin - base.size / 2.0"),
    "joy: no radius clamp": mutate("joy", ".limit_length(knob_max_distance)", ""),
    "joy: no dead zone": mutate("joy", "_raw_vector = normalized if normalized.length() >= dead_zone else Vector2.ZERO", "_raw_vector = normalized"),
    "joy: release keeps the deflection": mutate("joy", "\tbase.visible = false\n\tthumb.position = base.size / 2.0 - thumb.size / 2.0\n\t_raw_vector = Vector2.ZERO", "\tbase.visible = false\n\tthumb.position = base.size / 2.0 - thumb.size / 2.0"),
    "joy: release keeps the ring shown": mutate("joy", "\t_active = false\n\tbase.visible = false\n", "\t_active = false\n"),
    "joy: never shown": mutate("joy", "\tbase.visible = true\n", ""),
    "joy: hiding keeps the joystick": mutate("joy", "\tif not is_visible_in_tree():\n\t\t_release()\n\t\t_smoothed_vector", "\tif not is_visible_in_tree():\n\t\t_smoothed_vector"),
    "joy: diagonals faster (per-axis clamp)": mutate("joy", "var offset := (screen_position - _origin).limit_length(knob_max_distance)", "var offset := (screen_position - _origin)\n\toffset = V2(clampf(offset.x, -knob_max_distance, knob_max_distance), clampf(offset.y, -knob_max_distance, knob_max_distance))"),
}
# Equivalent by construction (shown to change nothing observable, so not counted): no drag ever follows a release, so a
# lifted candidate left set is never read; the joystick's finger is no world finger, so _track_pinch ignores its drags;
# a second finger clears every tap start, so _track_drag's one-finger check is a redundant guard (D-62 R3).
EQUIVALENT = {
    "im: a pinch finger drags": mutate("im", "\tif _world_touches.size() != 1 or not _world_touches.has(index):", "\tif not _world_touches.has(index):"),

    "im: a lifted candidate stays one": mutate("im", "\t\tif index == _joystick_candidate:\n\t\t\t_joystick_candidate = NO_TOUCH\n", "\t\tpass\n"),
    "im: the joystick's drags also pinch": mutate("im", "\t\t\tjoystick_moved.emit(drag.position)\n", "\t\t\tjoystick_moved.emit(drag.position)\n\t\t\t_track_pinch(drag.index, drag.position)\n"),
    # (M1) the camera stick's own release returns before any tap tracking and a new press on its index replaces the start,
    # so a tap start left behind is never read — erasing it is tidiness, as for the joystick's lifted candidate.
    "im: the camera stick still a tap": MUTANTS["im: the camera stick still a tap"],
}
for name in EQUIVALENT: MUTANTS.pop(name)
for name, src in EQUIVALENT.items(): assert not run(src), f"{name} is meant to be equivalent"
caught = crash = 0; survivors, crashes = [], []
for name, src in MUTANTS.items():
    try:
        if run(src): caught += 1
        else: survivors.append(name)
    except Exception as ex:                      # a crash is a kill, but not a behavioural one: reported separately
        crash += 1; crashes.append(f"{name}: {type(ex).__name__}")
print("floating joystick: short touches tap anywhere and never move; a lone left-half finger past TAP_MAX_MOVE (Joystick mode) "
      "is the joystick — ring at the touch-down point, kept whole on screen, direction from that point, clamped, dead zone; "
      "right-side taps and pinch kept while held; mode switch / focus loss / lost release end it; keyboard share kept; "
      "a right-half camera stick alongside it (M1), movement relative to the camera's heading")
print(f"broken designs: {caught + crash} caught — {caught} by behaviour, {crash} by a crash {crashes}; "
      f"{len(EQUIVALENT)} equivalent (not counted)")
if survivors:
    print("SURVIVED:", survivors); sys.exit(1)
print("ALL FLOATING JOYSTICK SIMULATIONS PASSED")
