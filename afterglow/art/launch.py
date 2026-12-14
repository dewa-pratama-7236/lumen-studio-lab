"""Street-side flight console. Dimensions leave the garage entrance open."""
from math import cos, sin, tau

from shapes import (group, block, rod, ball, lettering, NAVY, INK, DEEP,
                    SEA, POOL, SURF, FOAM, ORANGE, YOLK, CORAL, BRASS, GLOW, LIGHT)


def cabinet():
    g = group('Launch')
    g.rotation_euler.z = -.085
    # A narrow footprint, a fan-shaped grille, a pilot stick and a light box.
    for z, width, depth, h, tone in [( .13, 3.62, 2.34, .26, NAVY),
                                       ( .31, 3.43, 2.19, .105, BRASS),
                                       ( .45, 3.24, 2.02, .18, INK),
                                       (1.57, 2.88, 1.65, 2.10, SEA),
                                       (2.68, 3.31, 2.08, .24, NAVY),
                                       (2.84, 3.22, 2, .09, ORANGE),
                                       (2.952, 3.27, 2.04, .135, DEEP)]:
        block(g, 'Sea enamel', (0, 0, z), (width, depth, h), tone)
    block(g, 'Recess', (0, -.839, 1.53), (2.4, .08, 1.79), INK)
    for j in range(5):
        block(g, 'Speaker', (0, -.893, .916 + j*.13), (1.68 - abs(j-2)*.11, .047, .052), NAVY)
    for i, tone in enumerate((CORAL, ORANGE, YOLK, LIGHT)):
        block(g, 'Rising sun', (0, -.902, 1.64 + .145*i),
              (1.22 - .076*i*i, .06, .107), tone, 288 if i == 3 else 272)
    for side in (-1, 1):
        x = 1.38 * side
        rod(g, 'Chrome side', (x, -.744, .48), (x, -.744, 2.65), .13, BRASS, 1088)
        rod(g, 'Edge light', (x, -.875, .76), (x, -.875, 2.4), .04, GLOW, 288)
        rod(g, 'Pylon', (1.36*side, .62, 3), (1.36*side, .62, 5.2), .16, CORAL)
        rod(g, 'Socket', (1.36*side, .62, 5.2), (1.36*side, .62, 5.38), .178, BRASS, 1088)
        ball(g, 'Bulb', (1.36*side, .62, 5.44), .30, LIGHT, 288)
        for j in range(3):
            block(g, 'Winglet', (1.477*side, .08, 1.18 + .24*j), (.111, 1.36, .126),
                  (CORAL, ORANGE, YOLK)[j], angle=(.41, 0, 0))
    block(g, 'Marquee', (0, .632, 4.20), (3.17, .54, 1.96), NAVY)
    block(g, 'Gilt border', (0, .34, 4.35), (3.43, .114, 1.19), YOLK, 1088)
    logo = block(g, 'Light box', (0, .27, 4.35), (3.32, .066, 1.05), INK)
    lettering(g, logo, 'MANTA RUN', 2.94, .635)
    for side in (-1, 1):
        for i in range(3):
            block(g, 'Feather', (side*(1.692-i*.1), .545, 4.81-.20*i),
                  (.86 - .115*i, .20, .116), (LIGHT, ORANGE, CORAL)[i], 288 if i == 0 else 272)
    block(g, 'Strip', (0, .27, 3.57), (2.14, .09, .071), GLOW, 288)
    rod(g, 'Stick collar', (-.67, -.32, 3), (-.67, -.32, 3.14), .32, INK)
    rod(g, 'Stick', (-.67, -.32, 3.14), (-.72, -.43, 3.49), .064, BRASS, 1088)
    ball(g, 'Joystick', (-.72, -.43, 3.55), .42, CORAL)
    for i in range(3):
        x = .24+.414*i
        rod(g, 'Button collar', (x, -.44, 3), (x, -.44, 3.076), .193, NAVY)
        rod(g, 'Button', (x, -.44, 3.075), (x, -.44, 3.18), .15, (CORAL, YOLK, GLOW)[i], 288)
    for i in range(16):
        a = (i + .5)*tau/16
        p, q = 2.32*cos(a), 1.88*sin(a)
        block(g, 'Compass', (p, q, .032), (.081, .35 if i%4 == 0 else .17, .031),
              YOLK if i%4 == 0 else GLOW, 288, angle=(0, 0, a-tau/4))
    return g
