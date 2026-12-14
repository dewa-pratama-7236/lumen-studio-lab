"""Small Blender modeling vocabulary shared by the kite and the launch stand."""
from functools import lru_cache
from math import pi

import bmesh
import bpy
from mathutils import Vector

V = Vector
NAVY = '11233f'
INK = '142e54'
DEEP = '154972'
BLUE = '056d92'
SEA = '009dba'
POOL = '28c6ca'
SURF = '65eada'
FOAM = 'fff3cf'
ORANGE = 'ff7c39'
YOLK = 'ffb93f'
PINK = 'f64359'
CORAL = 'ff5946'
BRASS = 'd89247'
GLOW = '68ffea'
LIGHT = 'ffe7a2'


def linear(h):
    def channel(i):
        v = int(h[i:i + 2], 16) / 255
        return v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4
    return tuple(channel(i) for i in (0, 2, 4)) + (1.,)


@lru_cache(None)
def material(h, surface=272):
    mat = bpy.data.materials.new(f'{h} · {surface}')
    mat['hex'], mat['surface'] = h, surface
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    color = linear(h)
    mat.diffuse_color = color
    bsdf.inputs['Base Color'].default_value = color
    bsdf.inputs['Roughness'].default_value = .33 if surface == 1088 else .46
    bsdf.inputs['Metallic'].default_value = .52 if surface == 1088 else .055
    bsdf.inputs['Emission Color'].default_value = color
    bsdf.inputs['Emission Strength'].default_value = 1.95 if surface == 288 else .12
    return mat


def group(name, parent=None, at=(0, 0, 0)):
    col = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(col)
    obj = bpy.data.objects.new(name, None)
    obj.empty_display_type = 'CIRCLE'
    obj.empty_display_size = .28
    obj.parent = parent
    obj.location = at
    col.objects.link(obj)
    return obj


@lru_cache(None)
def basic(kind, color, surface):
    mesh = bpy.data.meshes.new(f'{kind} · {color}')
    bm = bmesh.new()
    if kind == 'Block':
        bmesh.ops.create_cube(bm, size=1)
    elif kind == 'Ball':
        bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=12, radius=.5)
        for face in bm.faces:
            face.smooth = True
    elif kind == 'Cylinder':
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=32,
                             radius1=.5, radius2=.5, depth=1)
        for face in bm.faces:
            face.smooth = len(face.verts) == 4
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(material(color, surface))
    return mesh


def add(root, name, data, kind, at):
    obj = bpy.data.objects.new(name, data)
    root.users_collection[0].objects.link(obj)
    obj.parent = root
    obj.location = at
    obj['kind'], obj['title'] = kind, name
    return obj


def block(g, label, at, size, color, surface=272, angle=(0, 0, 0)):
    obj = add(g, label, basic('Block', color, surface), 'Block', at)
    obj.scale = size
    obj.rotation_euler = angle
    return obj


def ball(g, name, at, size, color, surface=272):
    obj = add(g, name, basic('Ball', color, surface), 'Ball', at)
    obj.scale = size if isinstance(size, tuple) else (size,) * 3
    return obj


def rod(g, name, a, b, radius, color, surface=272):
    a, b = V(a), V(b)
    obj = add(g, name, basic('Cylinder', color, surface), 'Cylinder', (a + b) * .5)
    obj.scale = (2 * radius, 2 * radius, (b - a).length)
    obj.rotation_mode = 'QUATERNION'
    obj.rotation_quaternion = (b - a).to_track_quat('Z', 'Y')
    return obj


def sail(g, name, panels, foil=.044):
    """Stitch a colored low-poly skin with shared editable vertices."""
    verts, indices, faces, slots, palette = [], {}, [], [], []
    for panel in panels:
        color, *points = panel
        mat = material(*color) if isinstance(color, tuple) else material(color)
        if mat not in palette:
            palette.append(mat)
        slots.append(palette.index(mat))
        face = []
        for p in points:
            p = tuple(p)
            if p not in indices:
                indices[p] = len(verts)
                verts.append(p)
            face.append(indices[p])
        faces.append(face)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    for mat in palette:
        mesh.materials.append(mat)
    for polygon, idx in zip(mesh.polygons, slots):
        polygon.material_index = idx
    mesh.update()
    obj = add(g, name, mesh, 'Sail', (0, 0, 0))
    obj['foil'] = foil
    # See the same thin, two-sided fabric in Blender as the exported wedges.
    solid = obj.modifiers.new('Fabric edge · render only', 'SOLIDIFY')
    solid.thickness = foil
    solid.offset = 0
    solid.show_viewport = False
    return obj


def lettering(g, obj, text, width, height, color=FOAM):
    obj['lettering'] = text
    font = bpy.data.curves.new(text, type='FONT')
    font.body, font.align_x, font.align_y = text, 'CENTER', 'CENTER'
    font.materials.append(material(color, 288))
    title = bpy.data.objects.new(text, font)
    g.users_collection[0].objects.link(title)
    title.parent = g
    title.location = obj.location + V((0, -.5 * obj.scale.y - .01, 0))
    title.rotation_euler = (pi / 2, 0, 0)
    bpy.context.view_layer.update()
    title.scale = (min(width / title.dimensions.x, height / title.dimensions.y),) * 3
