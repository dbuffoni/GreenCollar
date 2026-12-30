"""Modelling kit for weapons, traps and bombs: shapes from side profiles and lathes, and one baked texture per object.
Metres. Blender axes: weapons have the origin in the fist, barrel +Y, up +Z; what stands on the floor has the front at -Y."""
import bpy, math, os, random
from mathutils import Vector, Matrix

R = math.radians
# colour, roughness, metal, kind, how worn the edges are, colour under the paint
STEEL, DARK, BRASS = (.42, .43, .45), (.10, .10, .11), (.70, .47, .17)
PAL = {
    "gun": ((.050, .054, .062), .42, .55, "metal", .75, STEEL), "steel": ((.33, .35, .38), .34, .82, "metal", .5, (.6, .62, .65)),
    "bright": ((.58, .60, .63), .28, .65, "metal", .2, (.8, .8, .8)), "blade": ((.27, .29, .31), .72, .25, "metal", .5, (.42, .44, .46)), "brass": (BRASS, .32, .75, "metal", .4, (.9, .68, .32)), "copper": ((.62, .25, .12), .34, .75, "metal", .3, (.85, .45, .28)),
    "poly": ((.017, .018, .021), .66, 0, "poly", .25, (.12, .12, .13)), "rubber": ((.020, .021, .023), .88, 0, "poly", .15, (.07, .07, .07)),
    "hole": ((.004, .004, .005), .95, 0, "flat", 0, DARK), "grey": ((.20, .215, .23), .55, .1, "paint", .5, STEEL),
    "walnut": ((.19, .072, .028), .42, 0, "wood", .5, (.40, .20, .09)), "walnut_up": ((.19, .072, .028), .42, 0, "wood_up", .5, (.40, .20, .09)), "ash": ((.50, .30, .14), .5, 0, "wood", .4, (.62, .43, .24)),
    "red": ((.46, .022, .018), .36, 0, "paint", .6, STEEL), "yellow": ((.64, .33, .012), .42, 0, "paint", .6, DARK), "olive": ((.085, .11, .045), .6, 0, "paint", .6, STEEL),
    "blue": ((.025, .12, .33), .45, 0, "paint", .4, STEEL), "white": ((.63, .63, .60), .45, 0, "paint", .35, (.35, .35, .35)), "cream": ((.60, .55, .42), .5, 0, "paint", .35, (.4, .36, .28)),
    "paper": ((.74, .71, .62), .9, 0, "flat", 0, DARK), "note": ((.86, .67, .10), .9, 0, "flat", 0, DARK), "ink": ((.02, .025, .035), .8, 0, "flat", 0, DARK),
    "brand": ((.05, .36, .17), .55, 0, "flat", 0, DARK), "tape": ((.05, .052, .056), .75, 0, "poly", .3, (.16, .16, .16)), "cloth": ((.42, .37, .28), .95, 0, "poly", .3, (.55, .5, .4)),
    "liquid": ((.050, .017, .006), .10, 0, "flat", 0, DARK), "water": ((.05, .17, .24), .05, 0, "flat", 0, DARK), "slick": ((.005, .005, .008), .05, .3, "flat", 0, DARK),
    "tan": ((.33, .235, .125), .6, 0, "paint", .45, (.12, .11, .10)), "film": ((.012, .010, .016), .05, .35, "film", 0, DARK), "oak_x": ((.40, .235, .115), .5, 0, "wood_x", .35, (.55, .38, .22)), "oak_z": ((.40, .235, .115), .5, 0, "wood_up", .35, (.55, .38, .22)), "dark_x": ((.175, .072, .030), .45, 0, "wood_x", .4, (.34, .19, .10)), "dark_z": ((.175, .072, .030), .45, 0, "wood_up", .4, (.34, .19, .10)),
    "navy": ((.040, .085, .165), .95, 0, "weave", .2, (.09, .15, .25)), "sky": ((.060, .175, .335), .95, 0, "weave", .2, (.12, .26, .42)), "felt": ((.165, .225, .240), .97, 0, "weave", .15, (.24, .30, .31)), "mustard": ((.50, .27, .035), .95, 0, "weave", .2, (.6, .38, .10)),
    "soil": ((.035, .020, .012), 1, 0, "poly", 0, DARK), "leaf1": ((.045, .165, .035), .5, 0, "poly", 0, DARK), "leaf2": ((.085, .235, .050), .5, 0, "poly", 0, DARK), "green": ((.045, .16, .05), .6, 0, "poly", .3, (.12, .25, .12)), "maroon": ((.20, .03, .035), .6, 0, "poly", .3, (.3, .12, .1)), "card": ((.36, .225, .12), .85, 0, "poly", .5, (.5, .36, .22)),
    "enamel": ((.60, .62, .61), .32, 0, "paint", .22, (.30, .31, .31)), "file": ((.245, .275, .29), .5, .1, "paint", .45, (.45, .47, .48)), "terra": ((.60, .59, .55), .6, 0, "poly", .3, (.4, .38, .34)), "tin": ((.20, .22, .24), .45, .5, "metal", .4, (.45, .47, .5)), "orange": ((.80, .20, .02), .45, 0, "paint", .4, DARK), "ceramic": ((.55, .22, .10), .22, 0, "poly", .2, (.7, .4, .25)), "led": ((.03, .16, .06), .3, 0, "flat", 0, DARK),
}
GLOW = {"cyan": ((.03, .42, 1), 1.9), "redglow": ((1, .015, .008), 1.7), "green_on": ((.03, .9, .14), 1.4), "flame": ((.04, .25, 1), 2.6), "amber": ((1, .28, .01), 1.5), "lime": ((.10, 1, .12), 1.6), "violet": ((.40, .16, 1), 2.0), "pink": ((1, .06, .25), .5), "alarm": ((1, .012, .006), 2.4), "way_out": ((.015, .85, .15), 1.8), "night": ((.03, .08, .13), .9), "ui_blue": ((.03, .14, .36), .45), "ui_white": ((.34, .42, .45), .35), "ui_green": ((.04, .36, .16), .45), "desktop": ((.035, .085, .11), .45), "screen": ((.08, .42, .36), 1.4)}
GLASS = {"glass": (.10, .15, .16, .28), "lens": (.75, .05, .04, .55), "lensblue": (.10, .25, .45, .75), "coat": (.02, .05, .09, .60), "puddle": (.09, .24, .33, .50), "deep": (.03, .12, .20, .45), "shine": (.80, .93, 1, .42), "window": (.10, .22, .26, .30)}
MATS = {}
SCALE = [1.0, 2]     # how coarse stains and wear are (1 = held in the hand, 3 = furniture), and the segments of a bevel


def _n(t, kind, x=0, y=0, **v):
    n = t.nodes.new(kind)
    for k, a in v.items():
        if k in n.inputs: n.inputs[k].default_value = a
        else: setattr(n, k, a)
    return n


def _math(t, op, a, b=None, clamp=True):
    n = t.nodes.new("ShaderNodeMath"); n.operation = op; n.use_clamp = clamp
    for i, v in enumerate((a, b)):
        if v is None: continue
        if hasattr(v, "is_output"): t.links.new(v, n.inputs[i])
        else: n.inputs[i].default_value = v
    return n.outputs[0]


def _ramp(t, v, lo, hi):
    n = t.nodes.new("ShaderNodeMapRange"); n.clamp = True
    n.inputs[1].default_value, n.inputs[2].default_value = lo, hi
    t.links.new(v, n.inputs[0]); return n.outputs[0]


def _mix(t, f, a, b, mode="MIX"):
    n = t.nodes.new("ShaderNodeMix"); n.data_type = "RGBA"; n.blend_type = mode
    for s, v in ((n.inputs[0], f), (n.inputs[6], a), (n.inputs[7], b)):
        if hasattr(v, "is_output"): t.links.new(v, s)
        elif isinstance(v, tuple): s.default_value = (*v[:3], 1)
        else: s.default_value = v
    return n.outputs[2]


def mat(n):
    if n in MATS: return MATS[n]
    k = bpy.data.materials.new(n); k.use_nodes = True; t = k.node_tree; b = t.nodes["Principled BSDF"]
    if n in GLOW:
        c, e = GLOW[n]
        b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Emission Color"].default_value = (*c, 1); b.inputs["Emission Strength"].default_value = e
        k["keep"] = 1
    elif n in GLASS:
        c = GLASS[n]
        b.inputs["Base Color"].default_value = (*c[:3], 1); b.inputs["Alpha"].default_value = c[3]; b.inputs["Roughness"].default_value = .06
        k.surface_render_method = "BLENDED"; k["keep"] = 1
    else:
        c, rough, metal, kind, wear, under = PAL[n]
        tc = _n(t, "ShaderNodeTexCoord").outputs["Object"]
        def noise(scale, detail=4, stretch=None):
            v = tc
            if stretch:
                m = _n(t, "ShaderNodeMapping"); m.inputs["Scale"].default_value = stretch; t.links.new(tc, m.inputs[0]); v = m.outputs[0]
            q = _n(t, "ShaderNodeTexNoise", Scale=scale / (SCALE[0] ** .5 if kind.startswith("wood") else SCALE[0]), Detail=detail); t.links.new(v, q.inputs["Vector"]); return q.outputs["Fac"]
        big, fine = noise(14), noise(170, 6)
        col = _mix(t, _ramp(t, big, .3, .7), tuple(x * .82 for x in c), tuple(min(1, x * 1.16) for x in c))
        if kind.startswith("wood"):
            along = kind == "wood_up"; grain = cross = kind == "wood_x"; grain = noise(26, 8, (3.2, 3.2, .22) if along else (.22, 3.2, 3.2) if cross else (3.2, .22, 3.2)); veins = noise(95, 5, (3, 3, .10) if along else (.10, 3, 3) if cross else (3, .10, 3))
            col = _mix(t, _ramp(t, grain, .38, .64), tuple(x * (.42 if SCALE[0] == 1 else .58) for x in c), col); col = _mix(t, _math(t, "MULTIPLY", _ramp(t, veins, .52, .66), .45 if SCALE[0] == 1 else .22), col, tuple(x * .25 for x in c))
        elif kind == "weave":                      # cloth: threads both ways
            a, b2 = noise(900, 2, (.2, 1, 1)), noise(900, 2, (1, .2, .2)); w = _math(t, "MULTIPLY", _ramp(t, a, .38, .62), _ramp(t, b2, .38, .62))
            col = _mix(t, w, tuple(x * .84 for x in c), tuple(min(1, x * 1.16) for x in c))
        elif kind == "film":                       # the colours oil takes on a wet floor
            q = _n(t, "ShaderNodeValToRGB"); t.links.new(_ramp(t, noise(3.2, 3), .32, .68), q.inputs[0]); e = q.color_ramp.elements
            e[0].color = (*c, 1); e[1].position = 1; e[1].color = (*c, 1)
            for at, k3 in ((.36, (.012, .010, .016)), (.43, (.022, .012, .034)), (.50, (.010, .030, .044)), (.56, (.036, .030, .012)), (.61, (.030, .012, .022)), (.66, (.012, .010, .016))): e.new(at).color = (*k3, 1)
            col = q.outputs[0]
        elif kind != "flat":
            col = _mix(t, _math(t, "MULTIPLY", _ramp(t, fine, .45, .75), .22), col, tuple(min(1, x * 1.9 + .01) for x in c))
        rou = _math(t, "ADD", rough - .09, _math(t, "MULTIPLY", big, .18))
        met = metal
        if wear:
            geo = _n(t, "ShaderNodeNewGeometry"); bev = _n(t, "ShaderNodeBevel"); bev.samples = 8; bev.inputs["Radius"].default_value = .0022 * SCALE[0]
            dot = _n(t, "ShaderNodeVectorMath"); dot.operation = "DOT_PRODUCT"; t.links.new(bev.outputs[0], dot.inputs[0]); t.links.new(geo.outputs["Normal"], dot.inputs[1])
            edge = _ramp(t, _math(t, "SUBTRACT", 1.0, dot.outputs["Value"]), .012, .11)
            spots = _ramp(t, noise(48, 7), .42, .62)
            mask = _math(t, "MULTIPLY", _math(t, "MULTIPLY", edge, spots), wear)
            scr = _math(t, "MULTIPLY", _ramp(t, noise(60, 3, (1, .06, 5)), .70, .74), wear * (.35 if not kind.startswith("wood") else .12))      # long scratches
            mask = _math(t, "MAXIMUM", mask, scr)
            col = _mix(t, mask, col, under)
            rou = _math(t, "SUBTRACT", rou, _math(t, "MULTIPLY", mask, .12))
            if kind == "paint" and under == STEEL: met = _math(t, "MAXIMUM", mask, metal)
        ao = _n(t, "ShaderNodeAmbientOcclusion", Distance=.035 * SCALE[0]); ao.samples = 12
        dirt = _ramp(t, ao.outputs["AO"], .15, .85)
        col = _mix(t, _math(t, "MULTIPLY", _math(t, "SUBTRACT", 1.0, dirt), .72), col, (.012, .010, .008))
        rou = _math(t, "ADD", rou, _math(t, "MULTIPLY", _math(t, "SUBTRACT", 1.0, dirt), .25))
        orm = _n(t, "ShaderNodeCombineColor"); t.links.new(dirt, orm.inputs[0]); t.links.new(rou, orm.inputs[1])
        if hasattr(met, "is_output"): t.links.new(met, orm.inputs[2])
        else: orm.inputs[2].default_value = met
        em = _n(t, "ShaderNodeEmission"); em.name = "EM"; k["keep"] = 0
        a = _n(t, "NodeReroute"); a.name = "COL"; t.links.new(col, a.inputs[0]); o = _n(t, "NodeReroute"); o.name = "ORM"; t.links.new(orm.outputs[0], o.inputs[0])
        t.links.new(em.outputs[0], t.nodes["Material Output"].inputs[0])
    img = t.nodes.new("ShaderNodeTexImage"); img.name = "BAKE"
    MATS[n] = k
    return k


# ---------- shapes ----------
def _done(o, m, bev=0, seg=None):
    o.data.materials.clear(); o.data.materials.append(mat(m))
    if bev:
        b = o.modifiers.new("b", "BEVEL"); b.width = bev; b.segments = seg or SCALE[1]; b.limit_method = "ANGLE"; b.angle_limit = R(40)
    return o


def _mesh(vs, fs, m, bev=0):
    d = bpy.data.meshes.new("p"); d.from_pydata([tuple(v) for v in vs], [], fs); d.validate(); d.update()
    o = bpy.data.objects.new("p", d); bpy.context.collection.objects.link(o)
    return _done(o, m, bev)


def fillet(pts, r=0.0, seg=5):
    """Corners rounded by r, or by the third number of a point."""
    out = []; n = len(pts)
    for i, p in enumerate(pts):
        rr = p[2] if len(p) > 2 else r
        a, b, c = Vector(pts[i - 1][:2]), Vector(p[:2]), Vector(pts[(i + 1) % n][:2])
        u, v = (a - b), (c - b)
        if rr <= 0 or u.length < 1e-6 or v.length < 1e-6: out.append(tuple(b)); continue
        ang = u.angle(v)
        if ang > R(172): out.append(tuple(b)); continue
        cut = min(rr / math.tan(ang / 2), u.length * .48, v.length * .48)
        p0, p1 = b + u.normalized() * cut, b + v.normalized() * cut
        for k in range(seg + 1):
            t = k / seg; out.append(tuple((1 - t) ** 2 * p0 + 2 * t * (1 - t) * b + t * t * p1))
    return out


PLANES = {"X": Matrix(((0, 0, 1), (1, 0, 0), (0, 1, 0))), "Y": Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0))), "Z": Matrix.Identity(3)}


def plate(pts, wide, m, bev=.002, r=.004, holes=(), at=(0, 0, 0), axis="X", rot=(0, 0, 0), res=1):
    """A flat outline, thick along an axis. X: points are (y, z), a side view. Y: (x, z), a front view. Z: (x, y), from above."""
    bev = min(bev, wide * .49)
    c = bpy.data.curves.new("c", "CURVE"); c.dimensions = "2D"; c.fill_mode = "BOTH"; c.extrude = max(wide / 2 - bev, 0); c.bevel_depth = bev; c.bevel_resolution = res; c.offset = -bev
    for loop in [fillet(pts, r)] + [h if len(h) > 9 else fillet(h, r * .7) for h in holes]:
        s = c.splines.new("POLY"); s.points.add(len(loop) - 1); s.use_cyclic_u = True
        for q, p in zip(s.points, loop): q.co = (p[0], p[1], 0, 1)
    o = bpy.data.objects.new("p", c); bpy.context.collection.objects.link(o)
    turn = Matrix.Rotation(R(rot[2]), 3, "Z") @ Matrix.Rotation(R(rot[1]), 3, "Y") @ Matrix.Rotation(R(rot[0]), 3, "X")
    o.matrix_world = Matrix.Translation(at) @ (turn @ PLANES[axis]).to_4x4()
    c.materials.append(mat(m))
    return o


def cushion(c, s, m, r=.05, puff=.02, rot=(0, 0, 0), n=6):
    """Something stuffed: rounded on every side, fuller in the middle."""
    h = [a / 2 for a in s]; vs, fs = [], []; r = min(r, min(h) * .98)
    for ax in range(3):
        for sg in (-1, 1):
            o = len(vs)
            for i in range(n + 1):
                for j in range(n + 1):
                    u, v = math.sin((i / n - .5) * math.pi) * .5 + (i / n - .5), math.sin((j / n - .5) * math.pi) * .5 + (j / n - .5); q = [0, 0, 0]; q[ax] = sg; q[(ax + 1) % 3] = u; q[(ax + 2) % 3] = v
                    p = Vector([q[k] * h[k] for k in range(3)]); core = Vector([max(-(h[k] - r), min(h[k] - r, p[k])) for k in range(3)]); d = p - core
                    p = core + d.normalized() * r if d.length > 1e-9 else p; p[ax] += sg * puff * (1 - u * u) * (1 - v * v) * (1 if s[ax] == min(s) else .35); vs.append(p)
            for i in range(n):
                for j in range(n): a, b = o + i * (n + 1) + j, o + (i + 1) * (n + 1) + j; f = (a, b, b + 1, a + 1); fs.append(f if sg > 0 else f[::-1])
    o = _mesh(vs, fs, m); o.location = c; o.rotation_euler = [R(a) for a in rot]
    return o


def ring(cx, cy, r, n=14):
    return [(cx + math.cos(-i * math.tau / n) * r, cy + math.sin(-i * math.tau / n) * r) for i in range(n)]


def box(c, s, m, bev=.002, rot=(0, 0, 0)):
    x, y, z = (a / 2 for a in s)
    o = _mesh([(i * x, j * y, k * z) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], m, min(bev, min(s) * .3))
    o.rotation_euler = [R(a) for a in rot]; o.location = c
    return o


AX = {"Z": (0, 0, 0), "Y": (-90, 0, 0), "X": (0, 90, 0)}


def lathe(prof, m, at=(0, 0, 0), axis="Y", n=20, rot=None, wob=None):
    """prof: (radius, distance along the axis). wob(angle) multiplies the radius: flutes, petals."""
    vs, fs = [], []
    for r, t in prof:
        for i in range(n):
            a = i * math.tau / n; q = max(r, 1e-5) * (wob(a, t) if wob else 1); vs.append((math.cos(a) * q, math.sin(a) * q, t))
    for j in range(len(prof) - 1):
        for i in range(n):
            k = (i + 1) % n; fs.append((j * n + i, j * n + k, (j + 1) * n + k, (j + 1) * n + i))
    fs.append(tuple(range(n - 1, -1, -1))); fs.append(tuple(range((len(prof) - 1) * n, len(prof) * n)))
    o = _mesh(vs, fs, m); o.rotation_euler = [R(a) for a in (rot or AX[axis])]; o.location = at
    return o


def rod(at, r, h, m, axis="Y", n=18, bev=.0015, r2=None, rot=None):
    """Cylinder centred in at, with softened rims."""
    r2 = r if r2 is None else r2; b = min(bev, r * .4, h * .3) if bev else 0
    p = [(r - b, -h / 2), (r, -h / 2 + b), (r2, h / 2 - b), (r2 - b, h / 2)] if b else [(r, -h / 2), (r2, h / 2)]
    return lathe(p, m, at, axis, n, rot)


def pipe(y0, y1, r, m, z=0, x=0, hole=.55, n=18):
    """A barrel along Y with a real bore at the end."""
    i = r * hole; b = min(.0015, r * .2)
    return lathe([(r - b, y0), (r, y0 + b), (r, y1 - b), (r - b, y1), (i, y1), (i, y1 - r * 3)], m, (x, 0, z), "Y", n), rod((x, y1 - r * 2.2, z), i * 1.02, .002, "hole", bev=0, n=n)


def wire(pts, r, m, smooth=True, closed=False, res=3, steps=5):
    c = bpy.data.curves.new("w", "CURVE"); c.dimensions = "3D"; c.bevel_depth = r; c.bevel_resolution = res; c.use_fill_caps = True; c.resolution_u = steps
    s = c.splines.new("NURBS" if smooth else "POLY"); s.points.add(len(pts) - 1)
    for q, p in zip(s.points, pts): q.co = (*p, 1)
    s.use_cyclic_u = closed
    if smooth: s.use_endpoint_u = not closed; s.order_u = 4 if len(pts) > 3 else 3
    o = bpy.data.objects.new("w", c); bpy.context.collection.objects.link(o); c.materials.append(mat(m))
    return o


def coil(a, b, r, turns, thick, m, per=10):
    """Wound wire along Y from a to b, around (x, z) = a's."""
    k = int(turns * per); b = b[1]
    return wire([(a[0] + math.cos(i / per * math.tau) * r, a[1] + (b - a[1]) * i / k, a[2] + math.sin(i / per * math.tau) * r) for i in range(k + 1)], thick, m, True, res=1, steps=2)


def screw(at, axis="X", r=.0035, m="steel"):
    s = 1 if sum(at) >= 0 else -1
    rod(at, r, .0022, m, axis, 10, .0006)
    d = {"X": (at[0] + math.copysign(.0011, at[0]), at[1], at[2]), "Y": (at[0], at[1] - .0011, at[2]), "Z": (at[0], at[1], at[2] + .0011)}[axis]
    q = {"X": (.0005, r * 1.5, r * .35), "Y": (r * 1.5, .0005, r * .35), "Z": (r * 1.5, r * .35, .0005)}[axis]
    box(d, q, "hole", 0, (35 if axis == "X" else 0, 35 if axis == "Y" else 0, 35 if axis == "Z" else 0))


def screws(x, pts, r=.0035, m="steel"):
    for y, z in pts:
        for s in (-1, 1): screw((s * x, y, z), "X", r, m)


def label(t, at, size, m, side=1, axis="X", rot=0, deep=.0003):
    """Words on a side: axis X on the flanks (side 1 right, -1 left), Y on the front, Z on the top."""
    c = bpy.data.curves.new("t", "FONT"); c.body = t; c.size = size; c.extrude = deep; c.align_x = "CENTER"; c.align_y = "CENTER"; c.resolution_u = 2
    f = os.path.join(os.path.dirname(__file__), "../../assets/fonts/Lato-Bold.ttf"); c.font = bpy.data.fonts.load(f, check_existing=True)
    o = bpy.data.objects.new("t", c); bpy.context.collection.objects.link(o); c.materials.append(mat(m))
    b = {"X": Matrix(((0, 0, side), (side, 0, 0), (0, 1, 0))), "Y": Matrix(((side, 0, 0), (0, 0, -side), (0, 1, 0))), "Z": Matrix.Identity(3)}[axis]
    o.matrix_world = Matrix.Translation(at) @ (b @ Matrix.Rotation(R(rot), 3, "Z")).to_4x4()
    return o


def leaf(at, s, side=1, axis="X", m="brand"):
    """The two leaves of Overmore."""
    b = {"X": Matrix(((0, 0, side), (side, 0, 0), (0, 1, 0))), "Y": Matrix(((side, 0, 0), (0, 0, -side), (0, 1, 0))), "Z": Matrix.Identity(3)}[axis]
    for k in (-1, 1):
        p = [(0, 0), (k * .15, .55), (k * .55, .85), (k * 1.0, .95), (k * .95, .45), (k * .6, .1)]
        if k > 0: p.reverse()
        o = plate([(x * s, y * s) for x, y in p], .0006, m, .0001, s * .2, axis="Z"); o.matrix_world = Matrix.Translation(at) @ b.to_4x4()


def tag(at, side=1, axis="X", s=1.0):
    """Company property: an inventory sticker with its bar code."""
    x, y, z = at
    def put(u, v, w, h, m, d):
        if axis == "X": box((x + side * d, y + side * u, z + v), (.0005, w, h), m, 0)
        elif axis == "Y": box((x + side * u, y - side * d, z + v), (w, .0005, h), m, 0)
        else: box((x + u, y + v, z + d), (w, h, .0005), m, 0)
    put(0, 0, .040 * s, .020 * s, "paper", 0); put(0, .0072 * s, .040 * s, .0056 * s, "brand", .0002)
    for i, w in enumerate((1, 2, 1, 1, 3, 1, 2, 1, 1, 2, 1, 3)): put((-.0145 + i * .00265) * s, -.0028 * s, w * .0006 * s, .009 * s, "ink", .0002)


def rail(y0, y1, z, m="gun", wide=.021):
    box((0, (y0 + y1) / 2, z + .002), (wide * .75, y1 - y0, .004), m, .0005)
    n = int((y1 - y0) / .010)
    for i in range(n): box((0, y0 + .005 + i * (y1 - y0 - .01) / max(1, n - 1), z + .0055), (wide, .0055, .005), m, .0008)


def handle(m="poly", wide=.030, back=.030, high=.115, ribs=True):
    """Pistol grip in the fist, leaning back."""
    plate([(.027, .024), (.021, -.004), (.024, -.018), (.013, -.034), (.015, -.050), (.004, -.064), (.002, .020 - high), (-back - .016, .014 - high), (-back - .008, -.045), (-.026, -.006), (-.031, .024)], wide, m, .0085, .016, res=3)
    if ribs:
        for i in range(4):
            for s in (-1, 1): box((s * (wide / 2 + .0002), -.005 - i * .0052 * back / .030, -.026 - i * .013), (.0012, .020, .0032), "rubber", .0004, (-14, 0, 0))


def trigger(y=.030, z=.022, long=.056, deep=.036, m="gun"):
    out = [(y - .006, z), (y - .004, z - deep + .010), (y + .010, z - deep), (y + long - .012, z - deep), (y + long, z - deep + .012), (y + long + .002, z)]
    inn = [(y + long - .004, z - .001), (y + long - .006, z - deep + .013), (y + long - .015, z - deep + .005), (y + .010, z - deep + .005), (y + .001, z - deep + .012), (y, z - .001)]
    plate(out, .009, m, .0018, .014, [inn])
    plate([(y + .020, z + .002), (y + .024, z - .010), (y + .020, z - .024), (y + .016, z - .023), (y + .017, z - .010), (y + .011, z + .002)], .006, "steel", .0012, .003)


def shell(at, axis="Y", r=.0095, h=.058, m="red"):
    """Shotgun shell: plastic and brass."""
    rod(at, r, h, m, axis, 12); d = Vector({"Y": (0, -h * .4, 0), "X": (-h * .4, 0, 0), "Z": (0, 0, -h * .4)}[axis])
    rod(Vector(at) + d, r * 1.05, h * .24, "brass", axis, 12)


def blob(r, m, high=.010, seed=1, n=72, rough=.22, at=(0, 0, 0), sx=1.0, sy=1.0):
    """A spill: one uneven outline, a rounded rim that catches the light, a flat middle."""
    g = random.Random(seed); w = [(k, g.uniform(.4, 1) / k ** .75, g.uniform(0, math.tau)) for k in range(2, 8)]
    s = sum(a for _, a, _ in w)
    edge = lambda a: 1 + rough * sum(q * math.sin(k * a + f) for k, q, f in w) / s * 1.8
    vs, fs = [], []
    for q, z in ((1.0, 0), (.995, .45), (.975, .8), (.94, 1), (.5, 1.0)):
        for i in range(n):
            a = i * math.tau / n; e = edge(a) * r - (1 - q) * r; vs.append((at[0] + math.cos(a) * e * sx, at[1] + math.sin(a) * e * sy, at[2] + .002 + high * z))
    for j in range(4):
        for i in range(n): k = (i + 1) % n; fs.append((j * n + i, j * n + k, (j + 1) * n + k, (j + 1) * n + i))
    vs.append((at[0], at[1], at[2] + .002 + high)); c = len(vs) - 1
    for i in range(n): fs.append((4 * n + i, 4 * n + (i + 1) % n, c))
    return _mesh(vs, fs, m)


def stripes(c, s, m1="yellow", m2="ink", n=8, axis="X", deep=.0006):
    """Hazard tape along x or y, lying flat."""
    box(c, s, m1, .0004); w = s[0] if axis == "X" else s[1]; h = s[1] if axis == "X" else s[0]
    for i in range(n):
        u = -w / 2 + (i + .25) * w / n; q = w / n * .5; k = min(h * .5, w / n * .5)
        p = [(u, -h / 2), (u + q, -h / 2), (min(u + q + k, w / 2), h / 2), (min(u + k, w / 2), h / 2)]
        if axis == "Y": p = [(b, a) for a, b in reversed(p)]
        plate([(c[0] + a, c[1] + b) for a, b in p], deep, m2, .0001, 0, at=(0, 0, c[2] + s[2] / 2 + deep / 2), axis="Z")


# ---------- one object, one texture ----------
def finish(name, out, size=1024, samples=24):
    sc = bpy.context.scene; obs = list(sc.objects)
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.convert(target="MESH")
    bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.join()
    o = bpy.context.object; o.name = name; o.data.name = name
    sc.cursor.location = (0, 0, 0); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    while o.data.uv_layers: o.data.uv_layers.remove(o.data.uv_layers[0])
    o.data.uv_layers.new(name="UVMap")
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=.00002); bpy.ops.mesh.dissolve_degenerate(threshold=.00001); bpy.ops.mesh.dissolve_limited(angle_limit=R(.4), delimit={"MATERIAL"}); bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.uv.smart_project(angle_limit=R(60), island_margin=.0015, area_weight=.3, scale_to_bounds=False)
    bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(rotate=True, margin=.0025, shape_method="AABB")
    bpy.ops.object.mode_set(mode="OBJECT"); bpy.ops.object.shade_smooth_by_angle(angle=R(50))
    wn = o.modifiers.new("wn", "WEIGHTED_NORMAL"); wn.keep_sharp = True; wn.weight = 100
    sc.render.engine = "CYCLES"; sc.cycles.samples = samples; sc.cycles.use_denoising = False; sc.render.bake.margin = 6; sc.render.bake.use_clear = True
    pics = {}
    for kind in ("COL", "ORM"):
        im = bpy.data.images.new("%s_%s" % (name, "albedo" if kind == "COL" else "orm"), *(2 * [size if kind == "COL" else size // 2]), alpha=False)
        if kind == "ORM": im.colorspace_settings.name = "Non-Color"
        for s in o.material_slots:
            t = s.material.node_tree; q = t.nodes["BAKE"]; q.image = im; t.nodes.active = q
            if not s.material["keep"]: t.links.new(t.nodes[kind].outputs[0], t.nodes["EM"].inputs[0])
        bpy.ops.object.bake(type="EMIT")
        pics[kind] = im
    fin = bpy.data.materials.new(name); fin.use_nodes = True; t = fin.node_tree; b = t.nodes["Principled BSDF"]
    a = t.nodes.new("ShaderNodeTexImage"); a.image = pics["COL"]; t.links.new(a.outputs[0], b.inputs["Base Color"])
    c = t.nodes.new("ShaderNodeTexImage"); c.image = pics["ORM"]; sp = t.nodes.new("ShaderNodeSeparateColor"); t.links.new(c.outputs[0], sp.inputs[0])
    t.links.new(sp.outputs[1], b.inputs["Roughness"]); t.links.new(sp.outputs[2], b.inputs["Metallic"])
    keep = [s.material for s in o.material_slots if s.material["keep"]]; old = [s.material for s in o.material_slots]
    idx = [0 if not old[p.material_index]["keep"] else 1 + keep.index(old[p.material_index]) for p in o.data.polygons]
    o.data.materials.clear(); o.data.materials.append(fin)
    for k in keep: o.data.materials.append(k)
    o.data.polygons.foreach_set("material_index", idx); o.data.update()
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), export_format="GLB", use_selection=True, export_apply=True, export_image_format="JPEG", export_image_quality=88)
    print("OK", name, sum(len(p.vertices) - 2 for p in o.data.polygons), [round(x, 2) for x in o.dimensions], flush=True)


def fresh():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    for im in list(bpy.data.images): bpy.data.images.remove(im)


def use_gpu():
    p = bpy.context.preferences.addons["cycles"].preferences
    for kind in ("OPTIX", "CUDA"):
        try:
            p.compute_device_type = kind; p.get_devices()
            if any(d.type == kind for d in p.devices):
                for d in p.devices: d.use = d.type == kind
                bpy.context.scene.cycles.device = "GPU"; return kind
        except Exception: pass
    return "CPU"
