"""Blender 4.4. Shared 256px seamless roughness maps and editable material swatches."""
from pathlib import Path
import bpy
import numpy as np

src = Path(__file__).resolve().parent
out = src.parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
rng = np.random.default_rng(6204)
n = 256
v, u = (np.mgrid[:n,:n] + .5) / n

def field(nx, ny):
    a = rng.random((ny,nx))
    x,y = u*nx,v*ny
    i,j = x.astype(int),y.astype(int)
    dx,dy = x-i,y-j
    dx,dy = dx*dx*(3-2*dx),dy*dy*(3-2*dy)
    lo = a[j,i]*(1-dx)+a[j,(i+1)%nx]*dx
    hi = a[(j+1)%ny,i]*(1-dx)+a[(j+1)%ny,(i+1)%nx]*dx
    return lo*(1-dy)+hi*dy

def ramp(a):
    x = np.clip(a,0,1)
    return x*x*(3-2*x)

def swatch(name, base, rough, metal, index):
    image = bpy.data.images.new(name,n,n,alpha=False,is_data=True)
    rgba = np.ones((n,n,4),dtype=np.float32)
    rgba[:,:,:3] = np.clip(rough,.16,.98)[:,:,None]
    image.pixels.foreach_set(rgba.ravel())
    image.filepath_raw = str(out/(name+".png"))
    image.file_format = "PNG"
    image.save()
    image.pack()
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bs = nt.nodes.get('Principled BSDF')
    bs.inputs["Metallic"].default_value = metal
    for j,(tex,slot) in enumerate([(bpy.data.images.load(str(out/(base+".png")),check_existing=True),"Base Color"),
                                   (image,"Roughness"),
                                   (bpy.data.images.load(str(out/(base+"_normal.png")),check_existing=True),"Normal")]):
        if j: tex.colorspace_settings.name = "Non-Color"
        if not tex.packed_file: tex.pack()
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = tex
        node.location = (-660,300-j*300)
        node.interpolation = "Closest"
        link = node.outputs[0]
        if slot=="Normal":
            normal = nt.nodes.new("ShaderNodeNormalMap")
            normal.location=(-355,-285)
            normal.inputs[0].default_value=.25
            nt.links.new(link,normal.inputs['Color'])
            link = normal.outputs[0]
        nt.links.new(link,bs.inputs[slot])
    bpy.ops.mesh.primitive_cube_add(size=1,location=((index%3-1)*1.15,0,1.72-index//3*1.15))
    obj=bpy.context.object
    obj.name=name
    obj.scale.y=.12
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    for loop in obj.data.loops:
        x,y,z=obj.data.vertices[loop.vertex_index].co
        obj.data.uv_layers.active.data[loop.index].uv=(x+.5,z+.5) if abs(obj.data.polygons[loop.index//4].normal.y)>.9 else (x+.5,y+.5)
    obj.data.materials.append(m)
    mod=obj.modifiers.new('Edge','BEVEL')
    mod.width=.025
    mod.segments=2

# Buffed traffic lanes, isolated water films and dry recessed joints.
edge = np.minimum.reduce([u,1-u,v,1-v])
seam = 1-ramp((edge-.004)*76)
grain = field(86,99)-.5
water = .56*field(4,4)+.26*field(9,13)+.13*field(34,26)+.05*field(105,87)
film = ramp((water-.48)*10)
polish = ramp((field(6,3)+.13*grain-.35)*3)
dry = .68-.21*polish+.065*grain
swatch("slab_sealed","floor_worn",dry*(1-seam)+.88*seam,0,0)
swatch("slab_damp","floor_worn",((.56+.08*grain)*(1-film)+.235*film)*(1-seam)+.88*seam,0,1)
# Raised diamonds carry more polished steel than the grooves.
a,b = (u+v)*8,(u-v)*8
ridge = ramp((abs(np.sin(np.pi*a)*np.sin(np.pi*b))-.47)*6)
swatch("plate_wear","tread_plate",.52-.20*ridge+.09*grain-.09*film,.42,2)
runoff = ramp((.63*field(39,3)+.37*field(14,4)-.58)*6)*ramp((field(5,4)-.3)*4)
swatch("wall_seepage","concrete_weathered",.88-.46*runoff+.06*grain,0,3)
swatch("paint_seal","enamel_chipped",.39+.11*grain+.16*seam+.07*field(6,6),.16,4)
swatch("mill_finish","steel_brushed",.32+.12*(field(4,136)-.5)+.06*grain+.06*film,.53,5)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            space=area.spaces.active
            space.shading.color_type='TEXTURE'
            space.region_3d.view_location=(0,0,1.14)
            space.region_3d.view_distance=4
bpy.ops.wm.save_as_mainfile(filepath=str(src/"Warehouse_Finishes.blend"))
