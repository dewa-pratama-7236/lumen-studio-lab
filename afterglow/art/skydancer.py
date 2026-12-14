"""Skydancer, an articulated festival kite for Port Azure."""
from math import sin, cos, pi, tau

import bpy

from shapes import (V, group, sail, rod, ball, NAVY, INK, DEEP, BLUE, SEA, POOL,
                    SURF, FOAM, ORANGE, YOLK, PINK, CORAL, BRASS, GLOW, LIGHT)


def wing(root, side):
    # A straight root seam makes the wing a rigid, animatable spar. The swept
    # leading edge and the scallop behind it are deliberately different curves.
    g = group('Port' if side < 0 else 'Starboard', root, (side * 1.16, 0, 0))
    def pt(x, y, z):
        return V((side * (x - 1.16), y, z))
    front = [pt(1.16, 1.62, .12), pt(2.46, 1.22, .13), pt(3.88, .59, .32),
             pt(5.14, -.22, .64)]
    back = [pt(1.16, -1.84, -.09), pt(2.46, -1.31, -.22),
            pt(3.88, -1.10, -.04), pt(5.14, -1.22, .35)]
    tip = pt(6.28, -1.58, 1.05)
    columns = []
    for i, (a, b) in enumerate(zip(front, back)):
        columns.append([a, a.lerp(b, .12) + V((0, 0, .075)),
                        a.lerp(b, (.43, .56, .69, .64)[i]) + V((0, 0, .26)),
                        a.lerp(b, .84) + V((0, 0, .086)), b])
    colors = [[(FOAM, FOAM), (SEA, POOL), (BLUE, DEEP), (INK, NAVY)],
              [(YOLK, FOAM), (SURF, POOL), (SEA, BLUE), (INK, INK)],
              [(ORANGE, YOLK), (FOAM, SURF), (POOL, SEA), (DEEP, INK)]]
    panels = []
    for i in range(3):
        a, b = columns[i:i + 2]
        for j, (c, d) in enumerate(colors[i]):
            panels.extend([(c, a[j], a[j+1], b[j]), (d, b[j], a[j+1], b[j+1])])
    for j, col in enumerate((CORAL, YOLK, ORANGE, PINK)):
        panels.append((col, columns[-1][j], columns[-1][j+1], tip))
    sail(g, 'Tide silk', panels)
    for a, b in zip(front, front[1:] + [tip]):
        rod(g, 'Windward piping', a, b, .044, LIGHT, 288)
    for a, b in zip(back, back[1:] + [tip]):
        rod(g, 'Trailing edge', a, b, .032, SEA)
    for i in range(3):
        a, b = columns[i][2], columns[i+1][2]
        rod(g, 'Ray line', a, b, .029, GLOW, 288)
        for j in (0, 1, 2):
            k = (j + .4) / 3
            p = a.lerp(b, k).lerp(columns[i][3].lerp(columns[i+1][3], k), .46)
            p.z += .052
            r = .156 - .009 * (3*i+j)
            ball(g, 'Pearl', p, (r, r*1.28, .14), FOAM if j else YOLK, 288)
    ball(g, 'Wing tip', tip, .16, LIGHT, 288)
    return g


def hull(parent):
    g = group('Keel', parent)
    panels = []
    for side in (-1, 1):
        def point(x, y, z):
            return V((x * side, y, z))
        # Bridge the ridge and cream belly to the two wing roots.
        high = [point(0, 1.96, .06), point(0, 1.53, .47), point(0, .04, .69),
                point(0, -1.52, .38), point(0, -2.4, -.13)]
        cheek = [point(.64, 1.94, .07), point(.85, 1.43, .39), point(.84, .08, .49),
                 point(.68, -1.55, .21), point(0, -2.4, -.13)]
        edge = [point(1.16, 1.62, .12), point(1.16, 1.21, .17), point(1.16, .13, .29),
                point(1.16, -1.28, .025), point(1.16, -1.84, -.09)]
        belly = [point(0, 1.96, .06), point(0, 1.35, -.29), point(0, .11, -.54),
                 point(0, -1.46, -.34), point(0, -2.4, -.13)]
        for j in range(4):
            panels.append(((POOL, INK, DEEP, NAVY)[j], high[j], high[j+1], cheek[j]))
            if j < 3:
                panels.append(((SEA, DEEP, INK)[j], cheek[j], high[j+1], cheek[j+1]))
            panels.extend([((POOL, SEA, BLUE, DEEP)[j], cheek[j], cheek[j+1], edge[j]),
                           ((SURF, POOL, SEA, INK)[j], edge[j], cheek[j+1], edge[j+1]),
                           ((FOAM, FOAM, SURF, BLUE)[j], belly[j], edge[j], belly[j+1]),
                           ((FOAM, SURF, POOL, BLUE)[j], edge[j], edge[j+1], belly[j+1])])
        for a, b in zip(edge, edge[1:]):
            rod(g, 'Flexible seam', a, b, .078, SEA)
        # Curled cephalic fins and a pair of bright, inset eyes.
        a, b = point(.59, 1.74, .08), point(1.32, 1.49, .10)
        c, d = point(.85, 2.54, -.18), point(1.38, 2.27, -.1)
        e = point(.97, 3.14, .41)
        panels.extend([(POOL, a, b, c), (DEEP, b, d, c), (CORAL, c, d, e)])
        rod(g, 'Coral curl', c, e, .048, YOLK, 288)
        rod(g, 'Cream rim', a, c, .046, FOAM)
        ball(g, 'Eye surround', point(1.09, 1.38, .24), (.54, .60, .40), YOLK, 1088)
        ball(g, 'Onyx eye', point(1.12, 1.43, .32), (.446, .47, .41), '061733')
        ball(g, 'Glint', point(1.18, 1.548, .478), .123, FOAM, 288)
        rod(g, 'Bridle', point(.77, 1.19, .47), point(.79, .03, .56), .034, YOLK, 1088)
        rod(g, 'Bridle', point(.79, .03, .56), point(.56, -1.51, .31), .034, BRASS, 1088)
        for j in range(3):
            rod(g, 'Gills', point(.37, .89-j*.27, -.37-j*.032),
                point(.70, .76-j*.27, -.224-j*.024), .038, BLUE)
    sail(g, 'Midnight mantle', panels)
    # A sunrise roundel on the back stays readable in the chase camera.
    for radius, low, high, color, surface in [(.735, .49, .70, NAVY, 272), (.67, .70, .735, YOLK, 1088),
                                              (.605, .735, .765, PINK, 272), (.485, .765, .81, ORANGE, 272),
                                              (.33, .81, .845, LIGHT, 288)]:
        rod(g, 'Sun medal', (0, .04, low), (0, .04, high), radius, color, surface)
    for i in range(3):
        w = .52 - i*.083
        rod(g, 'Surf lines', (-w, -.08-i*.137, .866), (w, -.08-i*.137, .866), .037, INK)
    sail(g, 'Dorsal pennant', [(CORAL, (0, -.67, .45), (0, -1.83, 1.12), (0, -1.48, .22)),
                                (YOLK, (0, -1.48, .22), (0, -1.83, 1.12), (0, -1.96, .05))], .085)
    return g


def train(parent):
    g = group('Streamer', parent, (0, -2.26, -.09))
    path = [(0, .09, 0), (.065, -.72, -.085), (.24, -1.48, .03),
            (.27, -2.28, .25), (.05, -3.01, .32), (-.27, -3.67, .22), (-.38, -4.2, .1)]
    for j, (a, b) in enumerate(zip(path, path[1:])):
        rod(g, 'Silk tail', a, b, .092-j*.009, (INK, SEA, POOL, SURF, YOLK, CORAL)[j])
        ball(g, 'Knot', a, .20-j*.014, YOLK if j % 2 else GLOW, 288)
    a, b, c, d, e = (-.27, -3.64, .25), (-.80, -4.14, .13), (-.34, -4.21, .41), (.05, -4.15, .18), (-.59, -4.94, .12)
    sail(g, 'Sun pendant', [(YOLK, a, b, c), (ORANGE, a, c, d), (CORAL, b, e, c), (PINK, c, e, d)])
    ball(g, 'Last light', e, .147, LIGHT, 288)
    return g


def rig():
    root = group('Flight axis', at=(0, 0, 10.6))
    hull_group = hull(root)
    left, right = wing(root, -1), wing(root, 1)
    tail = train(root)
    # Two seconds of editable, looping display animation. The place uses
    # these same pivots for a wider stroke and bank while flying.
    for frame in range(1, 62, 5):
        t = (frame-1) * tau / 60
        root.location.z = 10.6 + .16 * sin(t)
        root.rotation_euler = (.78 + .035 * sin(t), .025*sin(t), -.085)
        root.keyframe_insert(data_path='location', frame=frame)
        root.keyframe_insert(data_path='rotation_euler', frame=frame)
        for pivot, direction in ((left, 1), (right, -1)):
            pivot.rotation_euler.y = direction * .15*sin(t)
            pivot.keyframe_insert(data_path='rotation_euler', frame=frame)
        tail.rotation_euler.z = .124*sin(t)
        tail.keyframe_insert(data_path='rotation_euler', frame=frame)
    scene = bpy.context.scene
    scene.frame_start, scene.frame_end = 1, 60
    scene.render.fps = 30
    scene.frame_set(1)
    return hull_group, left, right, tail
