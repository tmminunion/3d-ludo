#!/usr/bin/env python3
"""Headless Blender 4.2 script: build Master Template Dadu 3D, apply image/material,
render HD thumbnail PNG, and export Godot-ready 3D Ludo DLC JSON.
"""

import argparse
import json
import math
import os
import re
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

DICE_SIZE = 1.5
BEVEL_WIDTH = 0.24
PIP_RADIUS = 0.135
PIP_DEPTH = 0.045

_PIP_LAYOUT = {
    1: [(0.0, 0.0)],
    2: [(-0.46, -0.46), (0.46, 0.46)],
    3: [(-0.48, -0.48), (0.0, 0.0), (0.48, 0.48)],
    4: [(-0.46, -0.46), (0.46, -0.46), (-0.46, 0.46), (0.46, 0.46)],
    5: [(-0.48, -0.48), (0.48, -0.48), (0.0, 0.0), (-0.48, 0.48), (0.48, 0.48)],
    6: [
        (-0.46, -0.50), (0.46, -0.50),
        (-0.46, 0.0), (0.46, 0.0),
        (-0.46, 0.50), (0.46, 0.50),
    ],
}

_FACE_BASIS = [
    (1, (0, 0, 1), (1, 0, 0), (0, 1, 0)),
    (6, (0, 0, -1), (1, 0, 0), (0, -1, 0)),
    (2, (1, 0, 0), (0, 1, 0), (0, 0, 1)),
    (5, (-1, 0, 0), (0, -1, 0), (0, 0, 1)),
    (3, (0, 1, 0), (-1, 0, 0), (0, 0, 1)),
    (4, (0, -1, 0), (1, 0, 0), (0, 0, 1)),
]


def sanitize_id(raw: str) -> str:
    s = re.sub(r"[^a-z0-9_]+", "_", str(raw or "").strip().lower()).strip("_")
    return s or "custom_dice"


def hex_to_rgba(hx: str, fallback=(0.95, 0.96, 0.98, 1.0)):
    s = str(hx or "").strip().lstrip("#")
    if len(s) != 6:
        return fallback
    try:
        return (int(s[0:2], 16) / 255.0, int(s[2:4], 16) / 255.0, int(s[4:6], 16) / 255.0, 1.0)
    except ValueError:
        return fallback


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_body_material(base_hex, metallic, roughness, emission_energy, image_path=""):
    mat = bpy.data.materials.new("LudoDice_BodyMat")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    rgba = hex_to_rgba(base_hex)
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Metallic"].default_value = float(metallic)
    bsdf.inputs["Roughness"].default_value = float(roughness)
    if "Emission Color" in bsdf.inputs:
        bsdf.inputs["Emission Color"].default_value = rgba
    if "Emission Strength" in bsdf.inputs:
        bsdf.inputs["Emission Strength"].default_value = float(emission_energy)

    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.name = "LudoDice_ImageTex"
    if image_path and os.path.isfile(image_path):
        img = bpy.data.images.load(os.path.abspath(image_path), check_existing=True)
        tex.image = img
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def make_pip_material(pip_hex, pip_emission):
    mat = bpy.data.materials.new("LudoDice_PipMat")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    rgba = hex_to_rgba(pip_hex, fallback=(0.12, 0.14, 0.20, 1.0))
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Metallic"].default_value = 0.15
    bsdf.inputs["Roughness"].default_value = 0.25
    if "Emission Color" in bsdf.inputs:
        bsdf.inputs["Emission Color"].default_value = rgba
    if "Emission Strength" in bsdf.inputs:
        bsdf.inputs["Emission Strength"].default_value = float(pip_emission)

    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def build_dice_mesh(body_mat, pip_mat, show_pips=True):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=DICE_SIZE)
    bmesh.ops.bevel(
        bm,
        geom=list(bm.edges),
        offset=BEVEL_WIDTH,
        segments=4,
        profile=0.5,
        affect="EDGES",
        clamp_overlap=True,
    )
    for f in bm.faces:
        f.material_index = 0
        f.smooth = True

    if show_pips:
        half = DICE_SIZE * 0.5
        for face_val, n_t, u_t, v_t in _FACE_BASIS:
            normal, u_axis, v_axis = Vector(n_t), Vector(u_t), Vector(v_t)
            for pu, pv in _PIP_LAYOUT[face_val]:
                center = (
                    normal * (half - PIP_DEPTH * 0.35)
                    + u_axis * (pu * half * 0.86)
                    + v_axis * (pv * half * 0.86)
                )
                ret = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=PIP_RADIUS)
                scale_mat = Matrix.Scale(0.55, 4, normal)
                for vert in ret["verts"]:
                    vert.co = (scale_mat @ vert.co) + center
                    for f in vert.link_faces:
                        f.material_index = 1
                        f.smooth = True

    mesh = bpy.data.meshes.new("LudoDice_MasterMesh")
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new("LudoDice_Master", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(body_mat)
    obj.data.materials.append(pip_mat)
    obj.location = (0.0, 0.0, DICE_SIZE * 0.5)
    obj.rotation_euler = (math.radians(18), math.radians(-14), math.radians(32))

    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=DICE_SIZE)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def setup_studio(target_obj, engine="CYCLES", resolution=512):
    scene = bpy.context.scene

    world = bpy.data.worlds.new("LudoDice_StudioWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.04, 0.06, 0.11, 1.0)
        bg.inputs[1].default_value = 0.8

    lights = [
        ("LudoDice_KeyLight", (3.2, -3.2, 4.0), 220.0, (1.0, 0.98, 0.94)),
        ("LudoDice_FillLight", (-3.2, -1.8, 2.2), 90.0, (0.78, 0.90, 1.0)),
        ("LudoDice_RimLight", (0.0, 3.6, 3.0), 140.0, (1.0, 0.88, 0.72)),
    ]
    for name, loc, energy, color in lights:
        ldata = bpy.data.lights.new(name, type="AREA")
        ldata.energy = energy
        ldata.color = color
        ldata.size = 2.4
        lobj = bpy.data.objects.new(name, ldata)
        lobj.location = loc
        direction = target_obj.location - Vector(loc)
        lobj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(lobj)

    cdata = bpy.data.cameras.new("LudoDice_Cam")
    cdata.lens = 55.0
    cobj = bpy.data.objects.new("LudoDice_Cam", cdata)
    cobj.location = (2.8, -2.8, 2.35)
    cobj.rotation_euler = (target_obj.location - cobj.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(cobj)
    scene.camera = cobj

    scene.render.engine = engine
    scene.render.resolution_x = resolution
    scene.render.resolution_y = resolution
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.film_transparent = True

    if engine == "CYCLES":
        scene.cycles.device = "CPU"
        scene.cycles.samples = 48
        scene.cycles.use_denoising = True


def parse_args():
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1 :]
    else:
        argv = []

    p = argparse.ArgumentParser(description="Render 3D Ludo Dice Master Template headless")
    p.add_argument("--preset", default="", help="Optional JSON preset file")
    p.add_argument("--id", default="custom_dice")
    p.add_argument("--title", default="Custom Dice")
    p.add_argument("--base-color", default="#D4AF37")
    p.add_argument("--pip-color", default="#1A1410")
    p.add_argument("--metallic", type=float, default=0.75)
    p.add_argument("--roughness", type=float, default=0.22)
    p.add_argument("--emission-energy", type=float, default=0.0)
    p.add_argument("--pip-emission", type=float, default=0.35)
    p.add_argument("--show-pips", default="true")
    p.add_argument("--image", default="")
    p.add_argument("--engine", default="CYCLES", choices=["CYCLES", "BLENDER_EEVEE_NEXT"])
    p.add_argument("--resolution", type=int, default=512)
    p.add_argument("--out-dir", default="dist/dice")
    p.add_argument("--save-blend", default="")
    args = p.parse_args(argv)

    cfg = {
        "id": args.id,
        "title": args.title,
        "base_color": args.base_color,
        "pip_color": args.pip_color,
        "metallic": args.metallic,
        "roughness": args.roughness,
        "emission_energy": args.emission_energy,
        "pip_emission": args.pip_emission,
        "show_pips": str(args.show_pips).lower() not in ("false", "0", "no"),
        "image": args.image,
    }
    if args.preset and os.path.isfile(args.preset):
        with open(args.preset, "r", encoding="utf-8") as fh:
            preset_data = json.load(fh)
        cfg.update(preset_data)

    cfg["id"] = sanitize_id(cfg["id"])
    return cfg, args


def main():
    cfg, args = parse_args()
    os.makedirs(args.out_dir, exist_ok=True)

    clear_scene()
    body_mat = make_body_material(
        cfg["base_color"],
        cfg["metallic"],
        cfg["roughness"],
        cfg["emission_energy"],
        image_path=cfg.get("image", ""),
    )
    pip_mat = make_pip_material(cfg["pip_color"], cfg["pip_emission"])
    dice_obj = build_dice_mesh(body_mat, pip_mat, show_pips=bool(cfg["show_pips"]))
    setup_studio(dice_obj, engine=args.engine, resolution=args.resolution)

    thumb_path = os.path.abspath(os.path.join(args.out_dir, f"{cfg['id']}_thumb.png"))
    bpy.context.scene.render.filepath = thumb_path
    bpy.ops.render.render(write_still=True)

    dlc_payload = {
        "id": cfg["id"],
        "title": cfg["title"],
        "base_color": cfg["base_color"],
        "pip_color": cfg["pip_color"],
        "roughness": round(float(cfg["roughness"]), 3),
        "metallic": round(float(cfg["metallic"]), 3),
        "emission_energy": round(float(cfg["emission_energy"]), 3),
        "pip_emission": round(float(cfg["pip_emission"]), 3),
        "show_pips": bool(cfg["show_pips"]),
    }
    json_path = os.path.abspath(os.path.join(args.out_dir, f"{cfg['id']}.json"))
    with open(json_path, "w", encoding="utf-8") as fh:
        json.dump(dlc_payload, fh, indent=2)
        fh.write("\n")

    if args.save_blend:
        blend_path = os.path.abspath(args.save_blend)
        os.makedirs(os.path.dirname(blend_path), exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=blend_path)
        print(f"[OK] Saved master .blend: {blend_path}")

    print(f"[OK] Thumbnail: {thumb_path}")
    print(f"[OK] DLC JSON : {json_path}")


if __name__ == "__main__":
    main()
