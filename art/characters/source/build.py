"""Run in Blender background. Dimensions in mm, origins on Godot attachment pivots."""
from pathlib import Path
from math import sin, cos, tau
import bpy

src = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
atlas = bpy.data.images.load(str(src.parent / "bio_recovery_atlas.png"))
atlas.pack()
tiles = dict(suit=(0,0,128,.45), pants=(128,0,128,.51), belt=(128,192,64,.81),
             rubber=(0,128,64,.45), boot=(64,128,64,.67), metal=(0,192,64,.48))
materials = {}
for key, (x,y,w,r) in tiles.items():
    mat = bpy.data.materials.new(key)
    mat.use_nodes = True
    bs = mat.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Roughness"].default_value = r
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.location.x = -400
    tex.image = atlas
    tex.interpolation = 'Closest'
    mat.node_tree.links.new(tex.outputs[0], bs.inputs[0])
    materials[key] = mat


def xyz(p):
    x,y,z = p
    return x*.001,-z*.001,y*.001


def loft(name, tile, pivot, rows, n=12, power=1):
    verts, faces, uvs = [], [], []
    x,y,w,_ = tiles[tile]
    def uv(u,v):
        return ((x+2+(w-4)*u)/256, 1-(y+2+(w-4)*(1-v))/256)
    def shape(a):
        return abs(a)**power * (-1 if a<0 else 1)
    for j,row in enumerate(rows):
        h,rx,rz,cx,cz,fold = (list(row)+[0]*3)[:6]
        # Fit the padded coverall around the existing joint heights.
        if name in ("PaddedJacket","StormCape"):
            fullness = min(1, max(0, (h+190)/290)) * min(1, max(0, (300-h)/70))
            rx *= 1.09 + .045*fullness
            rz *= 1.08 + .045*fullness
        elif name in ("ToolBelt","HipTrousers"):
            rx *= 1.10
            rz *= 1.08
        elif name.startswith(("Sleeve","Baggy")):
            taper = 1
            if name.startswith("SleeveFold"):
                taper = min(1, max(0,(h+245)/120))
            if name.startswith("BaggyShin"):
                taper = min(1, max(0,(h+339)/140))
            rx *= 1+.16*taper
            rz *= 1+.13*taper
        for i in range(n):
            a = i*tau/n
            verts.append(xyz((cx+rx*shape(sin(a)), h+fold*sin(a+.6*j), cz+rz*shape(cos(a)))))
            if not j:
                continue
            k = (j-1)*n
            b,c = k+i,k+(i+1)%n
            faces.append((b,c,c+n,b+n))
            uvs.extend(uv((i+du)/n,(j-1+dv)/(len(rows)-1)) for du,dv in [(0,0),(1,0),(1,1),(0,1)])
    faces.extend([tuple(reversed(range(n))),tuple(range(len(verts)-n,len(verts)))])
    for face in faces[-2:]:
        uvs.extend(uv(.5+.42*sin(i*tau/n),.5+.42*cos(i*tau/n)) for i in face)
    m = bpy.data.meshes.new(name)
    m.from_pydata(verts,[],faces)
    m.update()
    layer = m.uv_layers.new()
    for loop,coord in zip(layer.data,uvs):
        loop.uv = coord
    for poly in list(m.polygons)[:-2]:
        poly.use_smooth = True
    ob = bpy.data.objects.new(name,m)
    bpy.context.collection.objects.link(ob)
    ob.location = xyz(pivot)
    m.materials.append(materials[tile])


chest = (0,1180,0)
hip = (0,930,0)
loft("PaddedJacket","suit",chest,[
    (-230,142,104),(-189,148,109),(-164,159,117,0,1,6),(-142,151,110,0,2,7),
    (-72,149,111),(30,161,119,0,-3),(116,176,128,0,-3),(165,184,122),
    (207,186,109),(240,162,91),(270,97,76)],16)
loft("StormCape","suit",chest,[(207,190,112),(220,186,111),(251,158,96),(279,108,87),(300,91,80)],16)
loft("SealedCollar","rubber",chest,[(273,104,90),(290,106,93),(314,97,88),(355,86,81)],14)
loft("ToolBelt","belt",hip,[(-8,162,117),(3,166,121),(49,162,119),(58,157,115)],16)
loft("HipTrousers","pants",hip,[(-124,65,66),(-92,134,97,0,7),(-51,161,111,0,4),(17,156,110)],16)
loft("HoodCloth","rubber",(0,1510,0),[
    (-26,80,81),(0,95,94),(38,106,109),(86,112,117),(145,112,116),
    (186,101,105),(215,78,80),(234,47,51),(243,14,16)],18)
for side,s in [('L',-1),('R',1)]:
    loft("Sleeve"+side,"suit",(214*s,1401,0),[
        (-307,40,43),(-276,57,61),(-242,63,64,0,2,7),(-218,56,60,0,0,6),
        (-153,61,65),(-69,66,74,-2*s),(-12,69,81,-6*s),(14,61,72,-9*s),
        (33,41,55,-19*s),(41,19,32,-28*s)])
    loft("SleeveFold"+side,"suit",(214*s,1121,0),[
        (-245,42,45),(-207,47,49),(-176,54,56,0,0,5),(-151,50,52,0,0,4),
        (-86,59,62),(-38,60,62),(0,55,57),(29,39,41)])
    loft("BaggyThigh"+side,"pants",(94*s,910,0),[
        (-434,48,52),(-401,64,69,0,-6),(-361,68,71,0,-4,6),(-326,63,68,0,0,7),
        (-227,73,80),(-118,80,93,0,4),(-53,83,99,-3*s,5),(24,70,87,-5*s)])
    loft("BaggyShin"+side,"pants",(94*s,510,0),[
        (-339,51,52),(-302,64,65,0,0,6),(-279,56,58,0,0,5),(-186,62,66,0,7),
        (-118,69,71,0,9),(-65,63,67),(-37,66,70,0,-3,6),(7,62,64),(32,46,47)])
    foot = (94*s,145,0)
    loft("RubberSole"+side,"rubber",foot,[(-145,73,138,0,-43),(-114,76,140,0,-43)],12,.55)
    loft("BootBody"+side,"boot",foot,[(-115,74,138,0,-43),(-83,73,137,0,-43),
         (-68,68,130,0,-40),(-37,63,90,0,-16),(4,59,62),(53,58,60)],12,.68)

bpy.ops.export_scene.gltf(filepath=str(src.parent/"reclaimer.glb"),export_format='GLB',
                          export_animations=False,export_materials='NONE',export_texcoords=True)
bpy.ops.wm.save_as_mainfile(filepath=str(src/"Reclaimer.blend"))
