"""Give the existing dispatch bag a recognizable film reel and baggage tag.

The reference shell matches the original satchel in studs. Only the details
are exported, so the original carry pivot, fabric, and outfit colors survive.
"""
from math import cos, sin, tau

from shapes import (group, block, rod, ball, NAVY, INK, SEA, POOL, SURF, FOAM,
                    YOLK, ORANGE, CORAL, BRASS, LIGHT)


def reference():
    g = group('Original bag · reference only')
    block(g, 'Canvas', (0, 0, 0), (2.74, 1.14, 1.18), 'c47e2c')
    block(g, 'Piping', (0, -.22, .57), (2.61, .16, .11), '121820')
    for d in (-1, 1):
        rod(g, 'End', (1.075*d, 0, 0), (1.525*d, 0, 0), .62, '965529')
        block(g, 'Webbing', (.88*d, 0, 0), (.16, 1.29, 1.29), '121820')
        rod(g, 'Handle', (.92*d, 0, .51), (0, .26, 1.32), .068, '121820')


def satchel():
    reference()
    g = group('Courier trim')
    # Amber flap and indigo corners; a recognisable shape even at icon sizes.
    block(g, 'Flap rim', (0, -.63, -.035), (1.61, .094, 1.02), NAVY)
    block(g, 'Sunset flap', (0, -.689, -.035), (1.49, .082, .91), ORANGE)
    block(g, 'Zipper', (0, -.735, .321), (1.38, .032, .055), FOAM)
    block(g, 'Zip pull', (.572, -.764, .238), (.069, .045, .19), BRASS, 1088, (0,-.26,0))
    for d in (-1, 1):
        x = d*.881
        block(g, 'Turquoise tape', (x,-.665,0), (.201,.075,1.26), SEA)
        block(g, 'Tape edge', (x,.003,.663), (.201,1.31,.063), POOL)
        block(g, 'Buckle', (x,-.72,.228), (.29,.094,.27), YOLK,1088)
        block(g, 'Keeper', (x,-.775,.229), (.178,.032,.128), INK)
        for z in (-.35,-.22,-.09):
            block(g, 'Stitch', (x,-.709,z), (.108,.025,.036), SURF)
        block(g, 'Corner', (1.197*d,-.583,-.463), (.337,.083,.26), NAVY)
        ball(g, 'Stud', (1.205*d,-.647,-.46), .094, YOLK,1088)
        rod(g, 'End cap', (1.528*d,0,0), (1.56*d,0,0), .568, NAVY)
        rod(g, 'Coast ring', (1.561*d,0,0), (1.58*d,0,0), .452, SURF)
        rod(g, 'Inset', (1.58*d,0,0), (1.59*d,0,0), .375, INK)
        for j in range(3):
            block(g, 'Dusk stripe', (1.598*d,0,.113*(j-1)), (.02,.54-.057*j,.065), (CORAL,ORANGE,YOLK)[j])
        rod(g, 'Handle stitch', (d*.864,-.045,.66), (d*.142,.18,1.21), .054, SEA)
    rod(g, 'Hand grip', (-.24,.226,1.24), (.24,.226,1.24), .103, NAVY)
    for i in range(3):
        block(g, 'Wing left', (-.44,-.75,.056-.106*i), (.46-.063*i,.04,.061), FOAM)
        block(g, 'Wing right', (.44,-.75,.056-.106*i), (.46-.063*i,.04,.061), FOAM)
    def disk(label, y, radius, tone):
        rod(g, label, (0,y+.039,-.078), (0,y,-.078), radius,tone)
    disk('Enamel badge', -.787,.385,NAVY)
    disk('Badge rim', -.823,.343,LIGHT)
    disk('Film spool', -.855,.311,YOLK)
    for i in range(5):
        a = tau*i/5
        x,z = .178*sin(a), -.078+.178*cos(a)
        rod(g,'Reel eye',(x,-.853,z),(x,-.876,z),.071,NAVY)
    ball(g,'Hub',(0,-.882,-.078),.097,FOAM)
    rod(g,'Tag clip',(-1.176,-.57,.54),(-1.15,-.688,.29),.026,BRASS,1088)
    block(g,'Baggage tag',(-1.17,-.685,.14),(.255,.054,.45),FOAM,angle=(0,-.16,0))
    block(g,'Port mark',(-1.182,-.72,.208),(.213,.021,.084),CORAL,angle=(0,-.16,0))
    block(g,'Ticket number',(-1.154,-.72,.065),(.17,.021,.041),INK,angle=(0,-.16,0))
    return g
