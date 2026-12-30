"""Modular furniture (weapons and traps: make_gear.py). Usage: $BLENDER -b --factory-startup -P make_props.py -- <output_folder> [name ...]
Furniture: origin at the centre of the base, front -Y (+Z in Godot), footprint a multiple of 0.5 m."""
import bpy, sys, os, math, random
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
OUT, ONLY = args[0], set(args[1:])
MATS = {}

PAL = {  # colour, roughness, metal, emission
    "oak": ((.46, .27, .13), .55, 0, 0), "black": ((.018, .019, .022), .45, .3, 0), "white": ((.62, .63, .62), .5, 0, 0),
    "steel": ((.30, .33, .36), .38, .8, 0), "grey": ((.17, .19, .21), .6, .2, 0), "fabric": ((.035, .075, .13), .95, 0, 0),
    "red": ((.42, .03, .025), .5, 0, 0), "green": ((.045, .15, .035), .8, 0, 0), "soil": ((.05, .03, .02), 1, 0, 0),
    "screen": ((.02, .06, .09), .2, 0, .9), "paper": ((.72, .70, .62), .9, 0, 0), "yellow": ((.75, .43, .03), .5, 0, 0),
    "glow": ((.1, .65, 1.0), .4, 0, 4.0), "redglow": ((1.0, .06, .03), .4, 0, 4.0), "wood2": ((.20, .10, .05), .6, 0, 0),
    "partition": ((.20, .25, .27), .95, 0, 0), "gun": ((.035, .037, .04), .38, .75, 0), "greenglow": ((.1, 1, .25), .4, 0, 3.0),
    "puddle": ((.03, .09, .13), .03, .1, 0), "oilslick": ((.006, .005, .008), .06, .2, 0),
    "blue": ((.04, .13, .32), .7, 0, 0),
}

def mat(n):
    if n not in MATS:
        c, r, m, e = PAL[n]
        k = bpy.data.materials.new(n); k.use_nodes = True
        b = k.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = r
        b.inputs["Metallic"].default_value = m
        if e:
            b.inputs["Emission Color"].default_value = (*c, 1); b.inputs["Emission Strength"].default_value = e
        MATS[n] = k
    return MATS[n]

def fin(o, m, bev):
    o.data.materials.append(mat(m))
    if bev:
        b = o.modifiers.new("b", "BEVEL"); b.width = bev; b.segments = 2; b.limit_method = "ANGLE"
    return o

def box(c, s, m, bev=.008, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=c, rotation=[math.radians(a) for a in rot])
    o = bpy.context.object; o.scale = s
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return fin(o, m, min(bev, min(s) * .3))

def cyl(c, r, h, m, axis="Z", n=16, r2=None, bev=.004, rot=None):
    rr = rot or {"Z": (0, 0, 0), "Y": (90, 0, 0), "X": (0, 90, 0)}[axis]
    bpy.ops.mesh.primitive_cone_add(vertices=n, radius1=r, radius2=r if r2 is None else r2, depth=h, location=c,
                                    rotation=[math.radians(a) for a in rr])
    return fin(bpy.context.object, m, bev)

# ---------- furniture ----------
def desk():      # 3x2 cells, h 0.75
    box((0, 0, .735), (1.46, .92, .04), "oak", .01)
    for x in (-.68, .68):
        for y in (-.4, .4): box((x, y, .36), (.05, .05, .71), "black")
        box((x, 0, .69), (.05, .8, .04), "black")
    box((0, .4, .5), (1.32, .02, .34), "white")
    box((.46, .02, .36), (.38, .7, .56), "white")
    for i in range(3):
        box((.46, -.335, .18 + i * .18), (.35, .02, .165), "white", .005); box((.46, -.35, .22 + i * .18), (.12, .02, .015), "steel")
    box((-.1, .2, .77), (.24, .18, .02), "black"); box((-.1, .25, .87), (.04, .03, .2), "black")
    box((-.1, .22, 1.05), (.56, .035, .33), "black"); box((-.1, .2, 1.05), (.53, .01, .30), "screen", 0)
    box((-.1, -.12, .765), (.42, .14, .02), "black"); box((.2, -.12, .765), (.06, .1, .025), "grey")
    box((-.52, -.1, .775), (.21, .29, .035), "paper", .002, (0, 0, 8)); cyl((.52, .25, .80), .04, .1, "red")

def chair():     # 1x1
    for i in range(5):
        a = i * math.tau / 5
        box((math.cos(a) * .12, math.sin(a) * .12, .08), (.24, .04, .03), "black", .005, (0, 0, math.degrees(a)))
        cyl((math.cos(a) * .22, math.sin(a) * .22, .035), .032, .03, "black", "X", 10)
    cyl((0, 0, .25), .03, .32, "steel"); box((0, -.01, .45), (.44, .44, .09), "fabric", .03)
    box((0, .2, .82), (.42, .07, .52), "fabric", .03, (-8, 0, 0)); box((0, .2, .52), (.07, .03, .2), "black")
    for x in (-.23, .23):
        box((x, 0, .66), (.04, .26, .03), "black"); box((x, .05, .56), (.03, .04, .2), "black")

def cabinet():   # double cabinet 2x1, h 1.8
    box((0, .01, .9), (.96, .44, 1.78), "grey", .012)
    for sx in (-.235, .235):
        for i in range(4):
            box((sx, -.215, .27 + i * .425), (.45, .03, .40), "steel", .008); box((sx, -.24, .36 + i * .425), (.14, .03, .02), "black")
            box((sx, -.234, .22 + i * .425), (.12, .008, .06), "paper", 0)
    box((-.2, 0, 1.87), (.36, .3, .16), "wood2")

def bookshelf(): # 3x1, h 1.9
    for x in (-.72, .72): box((x, 0, .95), (.04, .42, 1.9), "wood2")
    box((0, .2, .95), (1.44, .02, 1.9), "wood2")
    random.seed(4)
    for i in range(6): box((0, 0, .04 + i * .366), (1.42, .42, .035), "wood2")
    for i in range(5):
        x = -.66
        while x < .60:
            w = random.uniform(.035, .075); h = random.uniform(.2, .3)
            if random.random() < .86:
                box((x + w / 2, -.02, .06 + i * .366 + h / 2), (w * .92, .26, h), random.choice(["red", "blue", "black", "paper", "green", "yellow"]), .003)
            x += w

def copier():    # 2x2, h 1.15
    box((0, 0, .42), (.8, .74, .8), "white", .02); box((0, 0, .92), (.86, .78, .2), "grey", .02)
    box((0, .06, 1.07), (.84, .62, .1), "white", .02); box((-.2, -.33, 1.05), (.34, .16, .03), "black", .005, (25, 0, 0))
    box((-.2, -.335, 1.07), (.2, .1, .015), "screen", 0, (25, 0, 0)); box((.3, -.34, 1.045), (.07, .07, .02), "greenglow", .004, (25, 0, 0))
    for i in range(3): box((0, -.375, .18 + i * .2), (.72, .02, .18), "grey", .005); box((0, -.39, .22 + i * .2), (.2, .02, .02), "black")
    box((.47, 0, .62), (.05, .5, .02), "grey", .004, (0, 15, 0))

def sofa():      # 4x2
    box((0, 0, .2), (1.92, .9, .22), "fabric", .04); box((0, .34, .55), (1.92, .22, .55), "fabric", .06)
    for x in (-.87, .87): box((x, 0, .42), (.18, .9, .36), "fabric", .05)
    for x in (-.39, .39): box((x, -.08, .38), (.75, .66, .16), "blue", .05)
    for x in (-.85, .85):
        for y in (-.36, .36): cyl((x, y, .05), .03, .1, "black")

def plant():     # 1x1
    cyl((0, 0, .17), .13, .34, "white", r2=.18); cyl((0, 0, .335), .165, .02, "soil")
    random.seed(2)
    for i in range(22):
        a = i * 2.4; t = random.uniform(15, 60); l = random.uniform(.35, .7); r = math.radians(t)
        d = Vector((math.sin(r) * math.cos(a), math.sin(r) * math.sin(a), math.cos(r)))
        bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=.055, radius2=.004, depth=l, location=Vector((0, 0, .33)) + d * l / 2)
        o = bpy.context.object; o.rotation_mode = "QUATERNION"; o.rotation_quaternion = d.to_track_quat("Z", "Y"); o.scale = (1, .25, 1); fin(o, "green", 0)

def partition(): # 3x1, h 1.5
    box((0, 0, .8), (1.44, .07, 1.36), "partition", .015); box((0, 0, 1.49), (1.48, .09, .03), "steel")
    for x in (-.73, .73): box((x, 0, .76), (.035, .09, 1.5), "steel"); box((x, 0, .02), (.05, .44, .04), "steel")
    box((-.3, -.04, 1.1), (.21, .006, .29), "paper", 0, (0, 3, 0)); box((.1, -.04, 1.15), (.09, .006, .09), "yellow", 0); box((.25, -.04, 1.05), (.09, .006, .09), "yellow", 0, (0, 8, 0))

# ---------- entrances (1.5 m wide) ----------
def door():      # double door; the frame is separate
    for s in (-1, 1):
        x = s * .37                                  # a real opening for the glass, which the game adds (RoomView.PANE)
        box((x, 0, .53), (.72, .06, 1.04), "wood2", .004); box((x, 0, 1.97), (.72, .06, .24), "wood2", .004)
        for k in (-1, 1):
            box((x + k * .265, 0, 1.45), (.19, .06, .8), "wood2", .004); box((x + k * .18, 0, 1.45), (.02, .08, .84), "grey", .004)
            box((x, 0, 1.45 + k * .41), (.38, .08, .02), "grey", .004)
        cyl((s * .07, -.07, 1.0), .018, .3, "steel")

def door_frame():
    for s in (-1, 1): box((s * .8, 0, 1.1), (.1, .26, 2.2), "steel")
    box((0, 0, 2.2), (1.7, .26, .12), "steel"); box((0, -.14, 2.42), (.5, .04, .18), "redglow", .01)

def exit_frame():
    for s in (-1, 1): box((s * .8, 0, 1.1), (.1, .26, 2.2), "steel")
    box((0, 0, 2.2), (1.7, .26, .12), "steel"); box((0, -.14, 2.42), (.5, .04, .18), "greenglow", .01)

def window():    # planks nailed over a window
    box((0, .03, 1.45), (1.5, .02, 1.3), "screen", 0)
    for z, r in ((1.05, 6), (1.4, -5), (1.8, 4)): box((0, -.05, z), (1.62, .04, .2), "oak", .008, (0, r, 0))

def window_frame():
    for s in (-1, 1): box((s * .8, 0, 1.45), (.1, .26, 1.5), "white")
    box((0, 0, .78), (1.7, .3, .08), "white"); box((0, 0, 2.2), (1.7, .26, .1), "white"); box((0, 0, .37), (1.6, .2, .74), "white")

def doorway():   # frame of the inner gaps, 1.5 m wide, as thick as the wall
    for s in (-1, 1): box((s * .78, 0, 1.12), (.07, .56, 2.24), "wood2")
    box((0, 0, 2.24), (1.63, .56, .08), "wood2")

# ---------- furniture, second series ----------
def rack():       # 2x2, server cabinet
    box((0, 0, .95), (.86, .84, 1.88), "black", .02); box((0, -.43, .97), (.72, .02, 1.7), "gun", .004)
    random.seed(9)
    for i in range(11):
        z = .2 + i * .152; box((0, -.445, z), (.68, .02, .115), "steel" if i % 4 == 0 else "grey", .004)
        for k in range(5): box((-.28 + k * .055, -.458, z), (.022, .008, .022), random.choice(["glow", "glow", "redglow", "black"]), 0)
    for x in (-.39, .39): box((x, -.44, .97), (.03, .03, 1.74), "steel", .004)

def counter():    # 4x1, canteen counter
    box((0, .01, .43), (1.94, .44, .84), "white", .012); box((0, 0, .875), (1.98, .49, .05), "wood2", .01)
    for x in (-.72, -.24, .24, .72): box((x, -.22, .45), (.45, .02, .7), "grey", .008); box((x, -.236, .74), (.16, .015, .02), "steel", .003)
    box((-.55, 0, .9), (.5, .34, .012), "steel", .004); cyl((-.55, .17, 1.0), .014, .2, "steel"); cyl((-.55, .1, 1.09), .012, .15, "steel", "Y")
    box((.45, .02, 1.02), (.26, .3, .24), "black", .02); box((.45, -.135, 1.05), (.16, .01, .08), "redglow", 0); cyl((.72, -.05, .95), .04, .1, "red"); cyl((.82, .06, .95), .04, .1, "yellow")

def fridge():     # 2x2, topples over
    box((0, 0, .95), (.82, .76, 1.86), "white", .03); box((0, -.385, 1.36), (.78, .03, .98), "white", .015); box((0, -.385, .44), (.78, .03, .78), "white", .015)
    for z, h in ((1.2, .4), (.66, .24)): box((-.31, -.42, z), (.03, .035, h), "steel", .008)
    for x, z, c in ((.1, 1.55, "yellow"), (.2, 1.42, "red"), (-.02, 1.4, "paper")): box((x, -.403, z), (.09, .006, .09), c, 0, (0, x * 60, 0))

def table():      # 5x2, meeting table
    box((0, 0, .73), (2.42, .94, .055), "wood2", .02)
    for x in (-.8, .8): box((x, 0, .36), (.1, .56, .7), "steel", .012); box((x, 0, .025), (.18, .8, .05), "black", .01)
    cyl((0, 0, .775), .1, .035, "black"); cyl((0, 0, .8), .02, .02, "redglow")
    for x, y, r in ((-.75, -.25, 8), (.3, .26, -14), (.8, -.24, 4)): box((x, y, .762), (.21, .29, .008), "paper", 0, (0, 0, r))
    cyl((-.4, .22, .81), .036, .1, "white"); box((-.75, .22, .77), (.33, .23, .018), "black", .004); box((-.75, .345, .87), (.33, .02, .21), "black", .004, (-14, 0, 0))

ALL = [rack, counter, fridge, table, desk, chair, cabinet, bookshelf, copier, sofa, plant, partition, door, door_frame, exit_frame, window, window_frame, doorway]
os.makedirs(OUT, exist_ok=True)
for f in ALL:
    if ONLY and f.__name__ not in ONLY: continue
    bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete()
    f()
    obs = list(bpy.context.scene.objects)
    bpy.ops.object.select_all(action="SELECT"); bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.convert(target="MESH"); bpy.ops.object.join()
    o = bpy.context.object; o.name = f.__name__; o.data.name = f.__name__
    bpy.context.scene.cursor.location = (0, 0, 0); bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.shade_auto_smooth(angle=math.radians(35))
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f.__name__ + ".glb"), export_format="GLB", use_selection=True, export_apply=True)
    print("OK", f.__name__, sum(len(p.vertices) - 2 for p in o.data.polygons), [round(x, 2) for x in o.dimensions])
