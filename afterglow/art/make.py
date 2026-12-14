"""Build with Blender's Python module: python make.py OUT [--preview]."""
import sys
from math import cos, sin, pi
from pathlib import Path

import bpy
from mathutils import Vector

from beacon import beacon
from launch import cabinet
from native import export
from shapes import group, material
from skydancer import rig
from satchel import satchel


def lamp(g, name, point, color, watts, size, target):
    data = bpy.data.lights.new(name, 'AREA')
    data.energy, data.color, data.shape, data.size = watts, color, 'DISK', size
    obj = bpy.data.objects.new(name, data)
    g.users_collection[0].objects.link(obj)
    obj.location = point
    obj.rotation_euler = (Vector(target)-obj.location).to_track_quat('-Z', 'Y').to_euler()


def studio(scene):
    g = group('Studio · not exported')
    col = g.users_collection[0]
    profile = [(-40, -.02)] + [(3+6*sin(x*pi/32), 5.98-6*cos(x*pi/32)) for x in range(17)] + [(9, 50)]
    verts = [(x, y, z) for y, z in profile for x in (-50, 50)]
    mesh = bpy.data.meshes.new('Seamless')
    mesh.from_pydata(verts, [], [(j, j+1, j+3, j+2) for j in range(0, len(verts)-2, 2)])
    for face in mesh.polygons:
        face.use_smooth = True
    mesh.materials.append(material('0c2033'))
    col.objects.link(bpy.data.objects.new('Cyclorama', mesh))
    scene.world = bpy.data.worlds.new('Evening')
    scene.world.color = (.21, .27, .39)
    lamp(g, 'Sunset', (-6, -8, 16), (1, .79, .58), 1550, 8, (0, 0, 7))
    lamp(g, 'Skylight', (7, -6, 9), (.50, .91, 1), 1110, 9, (0, 0, 6))
    lamp(g, 'Rim', (2, 3, 14), (.18, .8, 1), 2180, 6, (0, 0, 7))
    lamp(g, 'Cabinet', (-3, -5, 4), (1, .60, .48), 420, 5, (0, 0, 2))
    lamp(g, 'Pool', (-1, 3, 7), (.16, .58, .95), 1180, 5, (0, 9, 7))
    cam = bpy.data.objects.new('Showcase', bpy.data.cameras.new('Showcase'))
    col.objects.link(cam)
    cam.location = (4.35, -22.7, 10.66)
    cam.rotation_euler = (Vector((0, 0, 6.75)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = 52
    scene.camera = cam
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 12
    scene.cycles.max_bounces = 3
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = 1260, 1260
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    scene.view_settings.view_transform = 'AgX'
    scene.view_settings.look = 'AgX - Medium High Contrast'
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'VIEW_3D':
                space = area.spaces.active
                space.overlay.show_overlays = False
                space.region_3d.view_perspective = 'CAMERA'
                space.shading.color_type = 'MATERIAL'
                space.shading.light = 'STUDIO'
                space.shading.show_cavity = True
                space.clip_end = 5000


def build(path, preview):
    path.mkdir(exist_ok=True, parents=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    scene = bpy.context.scene
    scene.name = 'Port Azure  /  Manta Run'
    models = [cabinet(), *rig()]
    export(models, path/'kit.json')
    studio(scene)
    film = bpy.data.scenes.new('Port Azure  /  Film trail')
    bpy.context.window.scene = film
    sign = beacon()
    export([sign], path/'beacon.json')
    studio(film)
    film.camera.location = (6.12, -15.48, 7.61)
    film.camera.rotation_euler = (Vector((0, 0, 4.87)) - film.camera.location).to_track_quat('-Z', 'Y').to_euler()
    film.camera.data.lens = 54
    bag = bpy.data.scenes.new('Port Azure  /  First delivery')
    bpy.context.window.scene = bag
    trim = satchel()
    export([trim], path/'satchel.json')
    studio(bag)
    bag.camera.location = (2.6, -6.15, 2.2)
    bag.camera.rotation_euler = (Vector((0, 0, .24)) - bag.camera.location).to_track_quat('-Z', 'Y').to_euler()
    bag.camera.data.lens = 63
    for obj in bag.objects:
        if obj.type == 'LIGHT':
            obj.location = obj.location*.28 - Vector((0, 0, 1.52))
            obj.data.size *= .28
            obj.data.energy *= .0784
        if obj.name.startswith('Cyclorama'):
            obj.location.z = -.65
    bpy.ops.wm.save_as_mainfile(filepath=str(path/'Afterglow-Art.blend'), compress=True)
    if preview:
        for stage, name in ((film, 'Film-Beacon'), (bag, 'Starter-satchel')):
            bpy.context.window.scene = stage
            stage.cycles.samples = 6
            stage.render.resolution_percentage = 80
            stage.render.filepath = str(path/(name+'.png'))
            bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    build(Path(sys.argv[1]).resolve(), '--preview' in sys.argv[2:])
