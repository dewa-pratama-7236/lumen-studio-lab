"""Export an evaluated Blender kit as Roblox primitives, without mesh asset IDs.

Coordinates in the Blender file are studs, Z up, nose along +Y. A triangle
is two thin right wedges split at the altitude to its longest edge. The
Roblox wedge has its high end at local +Z. Nothing here voxelizes a mesh.
"""
import json
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

AXES = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))
Y = Vector((0, 1, 0))
X = Vector((1, 0, 0))
Z = Vector((0, 0, 1))


def columns(x, y, z):
    return Matrix((x, y, z)).transposed()


def emit(parts, name, kind, color, material, position, axes, size, label=''):
    rotation = AXES @ axes
    assert abs(rotation.determinant() - 1) < 1e-4, (name, rotation)
    assert min(size) >= .001 and max(size) < 100, (name, size)
    parts.append(dict(name=name, kind=kind, color=color, material=material,
                      position=list(AXES @ position), size=list(size),
                      rotation=[v for row in rotation for v in row], label=label))


def triangle(parts, name, color, material, vertices, thickness):
    a, b, c = vertices
    a, b, c = max(((a, b, c), (b, c, a), (c, a, b)),
                  key=lambda t: (t[2] - t[1]).length_squared)
    back = (c - b).normalized()
    normal = (c - a).cross(b - a).normalized()
    up = back.cross(normal).normalized()
    height = (a - b).dot(up)
    assert height > .001, (name, vertices)
    for end, sign in ((b, 1), (c, -1)):
        length = (a - end).dot(back) * sign
        if length < .001:
            continue  # Already a right triangle.
        frame = columns(normal * sign, up, back * sign)
        emit(parts, name, 'Wedge', color, material, (a + end) * .5,
             frame, (thickness, height, length))


def export(roots, output):
    bpy.context.scene.frame_set(1)
    bpy.context.view_layer.update()
    graph = bpy.context.evaluated_depsgraph_get()
    models = []
    for group in roots:
        matrix = group.matrix_world
        pivot = AXES @ matrix.translation
        rotation = AXES @ matrix.to_3x3() @ AXES.transposed()
        parts = []
        for obj in group.children_recursive:
            if 'kind' not in obj:
                continue
            evaluated = obj.evaluated_get(graph)
            m = evaluated.matrix_world
            rot = m.to_3x3().normalized()
            kind = obj['kind']
            name = obj.get('title', obj.name)
            if kind == 'Sail':
                mesh = evaluated.to_mesh()
                mesh.calc_loop_triangles()
                for face in mesh.loop_triangles:
                    mat = mesh.materials[face.material_index]
                    triangle(parts, name, mat['hex'], mat['surface'],
                             [m @ mesh.vertices[i].co for i in face.vertices],
                             obj.get('foil', .042))
                evaluated.to_mesh_clear()
            else:
                mat = obj.data.materials[0]
                # A Blender cylinder stands on Z. A Roblox cylinder lies on X.
                x, y, z = m.to_scale()
                if kind == 'Cylinder':
                    axes, size = rot @ columns(Z, X, Y), (z, x, y)
                else:
                    axes, size = rot @ AXES.transposed(), (x, z, y)
                emit(parts, name, kind, mat['hex'], mat['surface'], m.translation,
                     axes, size, obj.get('lettering', ''))
        models.append(dict(name=group.name, position=list(pivot),
                           rotation=[v for row in rotation for v in row], parts=parts))
        print(f'{group.name}: {len(parts)} native pieces')
    Path(output).write_text(json.dumps(models, ensure_ascii=False, separators=(',', ':')))
