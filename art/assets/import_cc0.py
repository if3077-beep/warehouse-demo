"""Import the two original CC0 ZIPs into the game's categorized asset library."""

import argparse
import hashlib
import io
import json
import struct
from pathlib import Path
from zipfile import ZipFile

from PIL import Image, ImageEnhance


ROOT = Path(__file__).parent

PSX = {
    "environment/doors": "steel_door",
    "environment/pipes": "vent_duct",
    "props/storage": "wooden_crate military_ammo_box metal_locker filing_cabinet dumpster metal_shelf wooden_pallet",
    "props/industrial": "oil_barrel_red oil_barrel_rust concrete_bollard jersey_barrier road_barricade chainlink_fence propane_tank",
    "props/electronics": "crt_monitor desk_radio security_camera fuse_box fluorescent_light pc_tower server_rack street_lamp",
    "props/furniture": "metal_desk folding_chair",
    "props/decoration": "hazard_sign traffic_cone",
    "items/tools": "flashlight toolbox_red",
    "items/supplies": "gas_can medkit",
}

# Model names and transforms come from the downloaded Standard edition.
QUATERNIUS = {
    "environment/walls": "Walls/WallBand_Straight Walls/WallAstra_Straight_Flat Walls/WallAstra_Straight_Flat_Window Walls/WallBand_Corner_Square_Inner Walls/ShortWall_MetalPlates_Straight",
    "environment/floors": "Platforms/Platform_DarkPlates Platforms/Platform_Squares Platforms/Platform_Metal",
    "environment/ceilings": "Walls/TopSimple_Straight Walls/TopCables_Straight Walls/TopCables_Corner_Square_Inner",
    "environment/doors": "Platforms/Door_Frame_Square Platforms/Door_Frame_A",
    "environment/pipes": "Props/Prop_Vent_Wide Props/Prop_PipeHolder Props/Prop_Cable_1 Props/Prop_Fan_Small",
    "environment/structures": "Columns/Column_Simple Columns/Column_Pipes Columns/Column_MetalSupport Props/Prop_Rail_2",
    "props/industrial": "Props/Prop_Barrel_Large Props/Prop_Clamp",
    "props/electronics": "Props/Prop_AccessPoint Props/Prop_Light_Wide Props/Prop_Computer",
    "props/storage": "Props/Prop_Crate3 Props/Prop_Chest",
}

TYPES = {
    "psx_wooden_crate": "container", "psx_military_ammo_box": "container",
    "psx_metal_locker": "container", "psx_filing_cabinet": "container",
    "psx_toolbox_red": "container", "q_prop_chest": "container",
    "psx_oil_barrel_rust": "pushable", "psx_oil_barrel_red": "pushable",
    "psx_wooden_pallet": "pushable", "psx_folding_chair": "pushable",
    "psx_flashlight": "pickup", "psx_gas_can": "pickup", "psx_medkit": "pickup",
    "psx_crt_monitor": "equipment", "psx_pc_tower": "equipment",
    "psx_fuse_box": "equipment", "psx_security_camera": "equipment",
    "q_prop_accesspoint": "equipment", "q_prop_computer": "equipment",
}


def put(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(content)


def register(catalog, identifier, location, source, yaw=0):
    catalog[identifier] = {
        "path": "res://art/assets/" + location.as_posix(),
        "source": source,
        "kind": TYPES.get(identifier, "decoration"),
        "yaw": yaw,
    }


def import_psx(archive, catalog):
    with ZipFile(archive) as z:
        for category, names in PSX.items():
            for name in names.split():
                location = Path(category) / f"psx_{name}.gltf"
                # Preserve the source mesh, but externalize the eight shared texture atlases.
                # This prevents the editor from extracting 32 duplicate PNGs from the GLBs.
                glb = z.read(f"glb/{name}.glb")
                json_length = struct.unpack_from("<I", glb, 12)[0]
                data = json.loads(glb[20:20 + json_length])
                binary = glb[28 + json_length:]
                image_views = [image["bufferView"] for image in data["images"]]
                assert image_views == list(range(len(data["bufferViews"]) - len(image_views), len(data["bufferViews"])))
                texture_name = data["materials"][0]["name"] + ".png"
                data["images"] = [{"uri": "../../textures/psx/" + texture_name}]
                data["bufferViews"] = data["bufferViews"][:-len(image_views)]
                length = max(view.get("byteOffset", 0) + view["byteLength"] for view in data["bufferViews"])
                length = (length + 3) // 4 * 4
                bin_name = f"psx_{name}.bin"
                data["buffers"] = [{"uri": bin_name, "byteLength": length}]
                put(ROOT / location.parent / bin_name, binary[:length])
                put(ROOT / location, json.dumps(data, separators=(",", ":")).encode())
                register(catalog, f"psx_{name}", location, "psx")
        for name in z.namelist():
            if name.startswith("textures/") and name.endswith(".png"):
                filename = Path(name).name
                bitmap = Image.open(io.BytesIO(z.read(name))).convert("RGBA")
                alpha = bitmap.getchannel("A")
                rgb = bitmap.convert("RGB")
                if "dark_steel" in filename:
                    rgb = ImageEnhance.Brightness(rgb).enhance(1.30)
                elif "metal_rust" in filename:
                    rgb = ImageEnhance.Color(rgb).enhance(0.54)
                elif "hazard_red" in filename:
                    rgb = ImageEnhance.Color(rgb).enhance(0.65)
                elif "wood" in filename or "military" in filename:
                    rgb = ImageEnhance.Color(rgb).enhance(0.80)
                bitmap = rgb.convert("RGBA")
                bitmap.putalpha(alpha)
                buffer = io.BytesIO()
                bitmap.save(buffer, format="PNG", optimize=True)
                put(ROOT / "textures/psx" / filename, buffer.getvalue())
        put(ROOT / "licenses/psx_cc0.txt", z.read("LICENSE_CC0.txt"))
        put(ROOT / "licenses/psx_readme.txt", z.read("README.txt"))


def import_quaternius(archive, catalog):
    with ZipFile(archive) as z:
        prefix = "Modular SciFi MegaKit[Standard]/"
        textures = {}
        for category, names in QUATERNIUS.items():
            for name in names.split():
                source = prefix + "glTF/" + name
                data = json.loads(z.read(source + ".gltf"))
                folder, filename = name.split("/")
                identifier = "q_" + filename.lower()
                location = Path(category) / (identifier + ".gltf")
                for buffer in data["buffers"]:
                    uri = buffer["uri"]
                    put(ROOT / location.parent / (identifier + ".bin"), z.read(prefix + "glTF/" + folder + "/" + uri))
                    buffer["uri"] = identifier + ".bin"
                for image in data.get("images", []):
                    uri = image["uri"]
                    if uri not in textures:
                        raw = z.read(prefix + "Textures/" + uri)
                        bitmap = Image.open(io.BytesIO(raw)).convert("RGBA")
                        bitmap.thumbnail((512, 512), Image.Resampling.LANCZOS)
                        # Trim sheets keep their UV layout and alpha, with lower saturation.
                        if "BaseColor" in uri or "Cables" in uri:
                            alpha = bitmap.getchannel("A")
                            bitmap = ImageEnhance.Color(bitmap.convert("RGB")).enhance(0.22).convert("RGBA")
                            bitmap.putalpha(alpha)
                        buffer = io.BytesIO()
                        bitmap.save(buffer, format="PNG", optimize=True)
                        put(ROOT / "textures/quaternius" / uri, buffer.getvalue())
                        textures[uri] = True
                    image["uri"] = "../../textures/quaternius/" + uri
                put(ROOT / location, json.dumps(data, separators=(",", ":")).encode())
                # Wall planes face inward along +X in the source kit.
                yaw = -90 if folder == "Walls" and "Corner" not in filename else 0
                register(catalog, identifier, location, "quaternius", yaw)
        license_text = z.read(prefix + "License_Standard.txt").decode("utf-8").replace("\r\r\n", "\n").replace("\r\n", "\n")
        license_text = "\n".join(line.rstrip() for line in license_text.splitlines()) + "\n"
        put(ROOT / "licenses/quaternius_standard_cc0.txt", license_text.encode("utf-8"))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("psx_zip", type=Path)
    parser.add_argument("quaternius_zip", type=Path)
    args = parser.parse_args()
    catalog = {}
    import_psx(args.psx_zip, catalog)
    import_quaternius(args.quaternius_zip, catalog)
    data = {
        "sources": {
            "psx": {"url": "https://bigfatcaracal.itch.io/psx-industrial-props-vol-1", "version": "1.0.0", "license": "CC0-1.0", "sha256": hashlib.sha256(args.psx_zip.read_bytes()).hexdigest()},
            "quaternius": {"url": "https://quaternius.com/packs/modularscifimegakit", "version": "Standard", "license": "CC0-1.0", "sha256": hashlib.sha256(args.quaternius_zip.read_bytes()).hexdigest()},
        },
        "models": catalog,
    }
    (ROOT / "catalog.json").write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
    (ROOT / "catalog.gd").write_text("extends RefCounted\n\n# Generated by import_cc0.py.\nconst MODELS := " + json.dumps(catalog, indent="\t") + "\n", encoding="utf-8")
    print(f"Imported {len(catalog)} models ({sum(x['source'] == 'psx' for x in catalog.values())} PSX, {sum(x['source'] == 'quaternius' for x in catalog.values())} Quaternius).")


if __name__ == "__main__":
    main()
