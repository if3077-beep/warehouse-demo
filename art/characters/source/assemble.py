"""Run with Blender --background Reclaimer.blend --python assemble.py after export_fittings.gd."""
import bpy
from mathutils import Vector
from pathlib import Path

src = Path(__file__).resolve().parent
bpy.context.preferences.filepaths.save_version = 0
for obj in list(bpy.data.objects):
    if obj.get("from_godot"):
        bpy.data.objects.remove(obj, do_unlink=True)
body = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=str(src.parents[2]/".godot"/"fittings.glb"))
equipment = set(bpy.data.objects)-body
for obj in equipment:
    obj["from_godot"] = True
assert len([o for o in equipment if o.type=='MESH']) == 78
assert abs(bpy.data.objects["DarkGreenGlass"].matrix_world.translation.z - 1.652)<.002
bpy.ops.file.pack_all()
bpy.ops.object.select_all(action='DESELECT')
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == 'VIEW_3D':
            view = area.spaces.active
            view.overlay.show_overlays = False
            view.shading.type = 'SOLID'
            view.shading.color_type = 'TEXTURE'
            view.region_3d.view_location = (0,0,.90)
            view.region_3d.view_distance = 2.95
            view.region_3d.view_rotation = Vector((.45,-1,-.13)).to_track_quat('-Z','Y')
bpy.ops.wm.save_as_mainfile(filepath=str(src/"Reclaimer.blend"))
