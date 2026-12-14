"""Twin-reel film sign. The lens and the chasing arrows point toward the door."""
from math import cos, sin, tau

import bpy

from shapes import (NAVY, INK, DEEP, SEA, FOAM, SURF, BRASS, ORANGE, YOLK,
                    CORAL, GLOW, LIGHT, group, block, ball, rod, lettering)


def spool(parent, name, x, z, radius, direction):
    g = group(name, parent, (x, .01, z))
    def face(tag, r, a, b, color, surface=272):
        rod(g, tag, (0,a,0), (0,b,0), r*radius, color, surface)
    face('Reel edge',1,.40,-.34,NAVY)
    face('Brass rim',.98,-.34,-.43,BRASS,1088)
    face('Pinstripe',.92,-.43,-.48,LIGHT,288)
    face('Spindle plate',.868,-.48,-.537,SEA)
    for i in range(5):
        a = i*tau/5 + .19*direction
        dx, dz = radius*.55*sin(a), radius*.55*cos(a)
        rod(g,'Aperture',(dx,-.53,dz),(dx,-.568,dz),radius*.225,NAVY)
        rod(g,'Index mark',(dx*.95,-.569,dz*.95),(dx*.95,-.577,dz*.95),radius*.086,DEEP)
    face('Hub',.244,-.536,-.65,FOAM)
    face('Axle',.146,-.65,-.72,CORAL)
    face('Bolt',.073,-.72,-.76,BRASS,1088)
    for f in range(1,122,30):
        g.rotation_euler.y = direction*tau*(f-1)/120
        g.keyframe_insert(data_path='rotation_euler',frame=f)


def beacon():
    g = group('Film beacon')
    # Studio plinth and a perforated strip of 35 mm film.
    for z, w, depth, height, color in [(.14,3.42,2,.28,NAVY),(.314,3.19,1.8,.08,BRASS),
                                        (.46,2.95,1.66,.22,DEEP),(.645,2.66,1.34,.15,SEA)]:
        block(g,'Foot',(0,0,z),(w,depth,height),color)
    block(g,'Leader',(0,0,2.98),(1.85,.69,4.68),INK)
    block(g,'Frame',(0,-.36,1.82),(1.12,.06,1.7),DEEP)
    for k in range(4):
        block(g,'Horizon',(0,-.417,1.37+.223*k),(.94-.115*k,.06,.103),
              (CORAL,ORANGE,YOLK,FOAM)[k])
    for side in (-1,1):
        x = side*.747
        rod(g,'Rail',(side*.959,0,.65),(side*.959,0,5.18),.098,BRASS,1088)
        for i in range(6):
            block(g,'Sprocket',(x,-.366,.98+i*.32),(.146,.048,.19),FOAM)
        block(g,'Stripe',(side*.82,-.365,4.79),(.085,.04,.64),GLOW,288)
    # The three glass chevrons are also the local player's active-stop lamps.
    block(g,'Arrow rim',(0,-.025,3.65),(4.63,1.06,1.78),BRASS,1088)
    block(g,'Enamel',(0,-.104,3.65),(4.48,1.09,1.60),NAVY)
    for i in range(3):
        for side in (-1,1):
            block(g,'Chase '+str(i+1),(-1.27+i*1.24,-.70,3.65+side*.265),
                  (.94,.137,.235),GLOW,288,angle=(0,side*.68,0))
    for side in (-1,1):
        for z in (3.1,4.2):
            ball(g,'Fastener',(side*2.01,-.67,z),.11,BRASS,1088)
    # Large camera silhouette with a ribbed barrel, ruby indicator and viewfinder.
    block(g,'Housing',(-.42,.02,6.32),(4.04,1.59,2.69),CORAL)
    block(g,'Trim',(-.42,-.055,6.32),(4.15,1.54,2.38),ORANGE)
    block(g,'Front plate',(-.42,-.815,6.32),(3.78,.17,1.85),BRASS,1088)
    panel = block(g,'Slate',(-.42,-.913,6.32),(3.65,.094,1.64),NAVY)
    lettering(g,panel,'STOP 02',3.19,.9)
    for k in range(3):
        block(g,'Vent',(-2.49,.005,5.79+.28*k),(.132,1.18,.129),INK)
    block(g,'Finder',(-2.65,.05,6.94),(.56,.82,.44),INK)
    block(g,'Eyecup',(-2.93,.05,6.94),(.14,1.08,.65),NAVY)
    for a,b,r,c,surf in [(1.50,1.88,.70,NAVY,272),(1.8,2.26,.60,DEEP,272),
                          (1.91,2.04,.63,BRASS,1088),(2.15,2.36,.78,NAVY,272),
                          (2.36,2.6,.89,BRASS,1088),(2.60,2.73,1.0,INK,272),
                          (2.73,2.82,.889,GLOW,288),(2.82,2.91,.751,DEEP,272)]:
        rod(g,'Optics',(a,0,6.31),(b,0,6.31),r,c,surf)
    ball(g,'Glass',(2.88,0,6.31),(.35,1.22,1.22),SEA)
    rod(g,'Record light',(1.13,-.83,7.369),(1.13,-.928,7.369),.117,LIGHT,288)
    block(g,'Reel bridge',(-.41,.045,7.68),(3.37,.73,.28),NAVY)
    spool(g,'Supply',-1.46,8.48,1.105,1)
    spool(g,'Take-up',.746,8.58,1.025,-1)
    scene = bpy.context.scene
    scene.frame_start, scene.frame_end, scene.render.fps = 1, 120, 30
    scene.frame_set(1)
    return g
