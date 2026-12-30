bl_info = {
    "name": "NOVA FRGT Scene Bridge",
    "author": "NOVA",
    "version": (0, 1, 0),
    "blender": (3, 6, 0),
    "location": "View3D > Sidebar > NOVA FRGT",
    "description": "Export scene and PBR material metadata with a NOVA FRGT look profile",
    "category": "Import-Export",
}

import bpy
import json
from bpy_extras.io_utils import ExportHelper
from bpy.props import BoolProperty, FloatProperty, EnumProperty, StringProperty
from bpy.types import Operator, Panel, PropertyGroup


class NOVAFRGTSettings(PropertyGroup):
    profile: EnumProperty(
        name="Profile",
        items=[
            ("PERFORMANCE", "Performance", "Lightweight look profile"),
            ("CINEMATIC", "Cinematic", "Balanced cinematic look profile"),
            ("ULTRA", "Ultra", "High quality look profile"),
        ],
        default="CINEMATIC",
    )
    pbr: BoolProperty(name="PBR Materials", default=True)
    planar_reflections: BoolProperty(name="Planar Reflection Intent", default=True)
    emissive_bloom: BoolProperty(name="Emissive Bloom Intent", default=True)
    volumetric_fog: BoolProperty(name="Volumetric Fog Intent", default=True)
    ray_tracing: BoolProperty(name="Ray Tracing Intent", default=False)
    color_grading: BoolProperty(name="Color Grading", default=True)
    fog_density: FloatProperty(name="Fog Density", default=0.38, min=0.0, max=1.0)
    roughness: FloatProperty(name="Default Roughness", default=0.22, min=0.0, max=1.0)
    bloom_strength: FloatProperty(name="Bloom Strength", default=0.62, min=0.0, max=2.0)
    exposure: FloatProperty(name="Exposure", default=0.1, min=-5.0, max=5.0)


class NOVA_FRGT_OT_export_scene(Operator, ExportHelper):
    bl_idname = "nova_frgt.export_scene"
    bl_label = "Export NOVA FRGT Scene Profile"
    bl_description = "Export scene and material metadata as a JSON profile"
    filename_ext = ".json"
    filter_glob: StringProperty(default="*.json", options={"HIDDEN"})

    def execute(self, context):
        settings = context.scene.nova_frgt
        materials = []
        for material in bpy.data.materials:
            if not material.use_nodes:
                continue
            principled = next(
                (node for node in material.node_tree.nodes
                 if node.type == "BSDF_PRINCIPLED"),
                None,
            )
            if principled is None:
                continue
            def socket_value(name, fallback):
                socket = principled.inputs.get(name)
                return socket.default_value if socket is not None else fallback
            materials.append({
                "name": material.name,
                "base_color": list(socket_value("Base Color", (0.8, 0.8, 0.8, 1.0))),
                "metallic": float(socket_value("Metallic", 0.0)),
                "roughness": float(socket_value("Roughness", 0.5)),
                "alpha": float(socket_value("Alpha", 1.0)),
                "emission_color": list(socket_value("Emission Color", (0.0, 0.0, 0.0, 1.0))),
            })

        scene = context.scene
        payload = {
            "schema": "nova.frgt.scene-profile",
            "schema_version": 1,
            "profile": settings.profile,
            "scene": {
                "name": scene.name,
                "frame_start": scene.frame_start,
                "frame_end": scene.frame_end,
                "fps": scene.render.fps / scene.render.fps_base,
                "resolution": [scene.render.resolution_x, scene.render.resolution_y],
                "render_engine": scene.render.engine,
                "objects": len(scene.objects),
                "cameras": sum(obj.type == "CAMERA" for obj in scene.objects),
                "lights": sum(obj.type == "LIGHT" for obj in scene.objects),
            },
            "frgt": {
                "pbr": settings.pbr,
                "planar_reflections": settings.planar_reflections,
                "emissive_bloom": settings.emissive_bloom,
                "volumetric_fog": settings.volumetric_fog,
                "ray_tracing_requested": settings.ray_tracing,
                "color_grading": settings.color_grading,
                "fog_density": settings.fog_density,
                "default_roughness": settings.roughness,
                "bloom_strength": settings.bloom_strength,
                "exposure": settings.exposure,
            },
            "materials": materials,
            "limitations": [
                "This file exports scene metadata and effect intent only.",
                "It does not install a renderer, compile shaders, or enable hardware ray tracing.",
                "A NOVA FRGT renderer/importer is required to consume this profile.",
            ],
        }
        with open(self.filepath, "w", encoding="utf-8") as handle:
            json.dump(payload, handle, indent=2, ensure_ascii=False)
        self.report({"INFO"}, "NOVA FRGT scene profile exported")
        return {"FINISHED"}


class NOVA_FRGT_PT_panel(Panel):
    bl_label = "NOVA FRGT"
    bl_idname = "NOVA_FRGT_PT_panel"
    bl_space_type = "VIEW_3D"
    bl_region_type = "UI"
    bl_category = "NOVA FRGT"

    def draw(self, context):
        layout = self.layout
        settings = context.scene.nova_frgt
        layout.label(text="Scene Look Profile")
        layout.prop(settings, "profile")
        layout.separator()
        layout.label(text="Rendering Intent")
        for prop in ("pbr", "planar_reflections", "emissive_bloom",
                     "volumetric_fog", "ray_tracing", "color_grading"):
            layout.prop(settings, prop)
        layout.prop(settings, "roughness")
        layout.prop(settings, "fog_density")
        layout.prop(settings, "bloom_strength")
        layout.prop(settings, "exposure")
        layout.separator()
        layout.operator("nova_frgt.export_scene", icon="EXPORT")
        layout.label(text="Exports JSON metadata; not a renderer.", icon="INFO")


classes = (NOVAFRGTSettings, NOVA_FRGT_OT_export_scene, NOVA_FRGT_PT_panel)


def register():
    for cls in classes:
        bpy.utils.register_class(cls)
    bpy.types.Scene.nova_frgt = bpy.props.PointerProperty(type=NOVAFRGTSettings)


def unregister():
    if hasattr(bpy.types.Scene, "nova_frgt"):
        del bpy.types.Scene.nova_frgt
    for cls in reversed(classes):
        bpy.utils.unregister_class(cls)


if __name__ == "__main__":
    register()
