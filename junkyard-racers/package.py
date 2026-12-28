from __future__ import annotations

import argparse
import json
import math
import random
import re
from dataclasses import dataclass
from pathlib import Path
from xml.etree import ElementTree as ET

HERE = Path(__file__).resolve().parent
TRACKS = json.loads((HERE / "tracks.json").read_text())
SAMPLES_PER_CURVE = 15
Vec = tuple[float, float, float]

PALETTE = {
    "navy": (32, 42, 60), "dark": (45, 55, 72), "cream": (248, 235, 204),
    "orange": (248, 152, 73), "mint": (88, 223, 191), "blue": (105, 181, 249),
    "gray": (139, 151, 162), "red": (226, 101, 94), "white": (249, 250, 241),
}
MATERIAL = {"Plastic": 272, "Neon": 288, "Wood": 512, "Slate": 800, "Concrete": 816,
            "Rock": 896, "Metal": 1088, "Grass": 1280, "Sand": 1296, "Asphalt": 1376, "Ground": 1360, "Glass": 1568, "CorrodedMetal":1040, "DiamondPlate":1056, "Pavement":836,
            "Brick":848, "Pebble":864, "Sandstone":912, "Fabric":1312, "WoodPlanks":528, "Rubber":2311, "Cardboard":2304}
X = (1.0, 0.0, 0.0)
Y = (0.0, 1.0, 0.0)
Z = (0.0, 0.0, 1.0)

def add(a, b): return tuple(x + y for x, y in zip(a, b))
def sub(a, b): return tuple(x - y for x, y in zip(a, b))
def mul(a, n): return tuple(x*n for x in a)
def lerp(a, b, t): return add(a, mul(sub(b, a), t))
def length(a): return math.sqrt(sum(x*x for x in a))
def unit(a): return mul(a, 1/length(a))
def cross(a, b): return (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])
def point(x,y,z): return (float(x),float(y),float(z))

def facing(origin, forward):
    back = mul(unit(forward), -1)
    right = unit(cross(Y, back))
    return origin, right, cross(back, right), back

def yaw_frame(origin, angle=0.0):
    return facing(origin, (-math.sin(angle),0.0,-math.cos(angle)))

def cylinder_frame(origin):
    return origin, Y, (-1.0,0.0,0.0), Z

def property(parent, tag, name, value):
    element = ET.SubElement(parent, tag, {"name": name})
    element.text = ("true" if value else "false") if isinstance(value,bool) else str(value)
    return element

def group_prop(parent, tag, name, keys, vals):
    element = ET.SubElement(parent, tag, {"name": name})
    for key,value in zip(keys,vals):
        ET.SubElement(element,key).text = f"{value:.7g}" if isinstance(value,float) else str(value)
    return element

METAL_FINISHES={
    "Freight container":"CorrodedMetal", "Corrugation":"CorrodedMetal",
    "Reclaimed steel floor":"DiamondPlate", "Floor grate":"DiamondPlate",
    "Threshold":"DiamondPlate", "Lift run-on rail":"DiamondPlate",
    "Crane leg":"CorrodedMetal", "A-frame leg":"CorrodedMetal",
    "Wreck chassis":"CorrodedMetal", "Dented hood":"CorrodedMetal", "Rusty trunk":"CorrodedMetal",
    "Sunken roof":"CorrodedMetal", "Door skin":"CorrodedMetal", "Window pillar":"CorrodedMetal",
    "Bent bumper":"CorrodedMetal", "Twisted sheet metal":"CorrodedMetal", "Stacked crushed scrap":"CorrodedMetal",
    "Crushed scrap bale":"CorrodedMetal", "Rusted hopper":"CorrodedMetal",
    "Rusty running rail":"CorrodedMetal", "Salvage barge hull":"CorrodedMetal", "Barge gunwale":"CorrodedMetal",
    "Workshop roll-up door":"CorrodedMetal", "Container wall":"CorrodedMetal",
}


def surface_material(name,material):
    if material=="Wood": return "WoodPlanks"
    if material=="Metal": return METAL_FINISHES.get(name,material)
    if name in {"Stacked tire","Oversized junk tire","Half-buried tire"}: return "Rubber"
    if name in {"Tied trash sack","Sack knot"}: return "Fabric"
    if name in {"Compacted junk foundation","Packed scrap mound"}: return "Rock"
    if name=="Layered canyon rock": return "Sandstone"
    return material


class Builder:
    def __init__(self):
        self.doc = ET.Element("roblox", {"version":"4"})
        ET.SubElement(self.doc,"External").text = "null"
        ET.SubElement(self.doc,"External").text = "nil"
        self.counter=0

    def obj(self, parent, class_name, name):
        self.counter+=1
        item=ET.SubElement(parent,"Item",{"class":class_name,"referent":f"RBX{self.counter:06d}"})
        prop=ET.SubElement(item,"Properties")
        property(prop,"string","Name",name)
        return item

    def prop(self, item): return item.find("Properties")
    def folder(self, parent, name): return self.obj(parent,"Folder",name)

    def part(self, parent, name, size, at, color, material="Plastic", solid=False, shape=1,
             alpha=0.0, frame=None, class_name="Part"):
        if frame is None: frame=yaw_frame(at)
        p=self.obj(parent,class_name,name)
        q=self.prop(p)
        origin,right,up,back=frame
        group_prop(q,"CoordinateFrame","CFrame",
                   ("X","Y","Z","R00","R01","R02","R10","R11","R12","R20","R21","R22"),
                   (*origin,right[0],up[0],back[0],right[1],up[1],back[1],right[2],up[2],back[2]))
        group_prop(q,"Vector3","size",("X","Y","Z"),size)
        property(q,"Color3uint8","Color3uint8",0xff000000|(color[0]<<16)|(color[1]<<8)|color[2])
        surf=surface_material(name,material)
        property(q,"token","Material",MATERIAL[surf])
        if class_name in {"Part","SpawnLocation"}: property(q,"token","shape",shape)
        for name,value in (("Anchored",True),("CanCollide",solid),("CanTouch",False),("CanQuery",solid)):
            property(q,"bool",name,value)
        for name in ("TopSurface","BottomSurface"): property(q,"token",name,0)
        property(q,"float","Transparency",alpha)
        return p

    def block(self, parent, name, size, at, color, material="Plastic", solid=False, yaw=0, alpha=0,
              class_name="Part"):
        return self.part(parent,name,size,at,color,material,solid,alpha=alpha,frame=yaw_frame(at,yaw),class_name=class_name)

    def cylinder(self,parent,name,diameter,height,at,color,material="Plastic",solid=False):
        return self.part(parent,name,(height,diameter,diameter),at,color,material,solid,shape=2,frame=cylinder_frame(at))

    def beam(self,parent,name,a,b,thickness,color,material="Metal",solid=False):
        direct=sub(b,a)
        if abs(unit(direct)[1])>.999:
            return self.block(parent,name,(thickness,length(direct),thickness),lerp(a,b,.5),color,material,solid)
        at=lerp(a,b,.5)
        return self.part(parent,name,(thickness,thickness,length(direct)),at,color,material,solid,frame=facing(at,direct))

    def sign(self,parent,name,at,width,height,title,subtitle="",yaw=0,accent=None,distance=160):
        body=self.block(parent,name,(width,height,.38),at,PALETTE["navy"],yaw=yaw)
        surf=self.obj(body,"SurfaceGui","Face")
        sp=self.prop(surf)
        property(sp,"token","Face",5)
        property(sp,"float","LightInfluence",0)
        property(sp,"float","MaxDistance",distance)
        group_prop(sp,"Vector2","CanvasSize",("X","Y"),(850,230))
        for label,msg,y,h,color in (
            ("Title",title,.14,.47 if subtitle else .73,accent or PALETTE["white"]),
            ("Subtitle",subtitle,.65,.20,(184,212,225)),
        ):
            if not msg: continue
            box=self.obj(surf,"TextLabel",label)
            qp=self.prop(box)
            property(qp,"string","Text",msg)
            property(qp,"token","Font",19 if label=="Subtitle" else 2)
            property(qp,"bool","TextScaled",True)
            property(qp,"float","BackgroundTransparency",1)
            group_prop(qp,"Color3","TextColor3",("R","G","B"),[x/255 for x in color])
            group_prop(qp,"UDim2","Position",("XS","XO","YS","YO"),(.05,0,y,0))
            group_prop(qp,"UDim2","Size",("XS","XO","YS","YO"),(.90,0,h,0))
        # Two-tone enamel borders printed on the existing sign face.
        for i,y in enumerate((.024,.944)):
            trim=self.obj(surf,"Frame","Enamel border")
            q=self.prop(trim)
            property(q,"int","BorderSizePixel",0)
            group_prop(q,"Color3","BackgroundColor3",("R","G","B"),tuple(v/255 for v in (accent or PALETTE["cream"])))
            group_prop(q,"UDim2","Position",("XS","XO","YS","YO"),(.018,0,y,0))
            group_prop(q,"UDim2","Size",("XS","XO","YS","YO"),(.964,0,.022,0))
        return body

def curve(a,b,c,d,t):
    return tuple(.5*((2*y)+(-x+z)*t+(2*x-5*y+4*z-w)*t*t+(-x+3*y-3*z+w)*t*t*t)
                 for x,y,z,w in zip(a,b,c,d))

def fair_route(points,width):
    """Relax corners and limit grades by the inside wheel path, not just the centre."""
    n=len(points)
    def smooth(v,passes):
        for _ in range(passes):
            v=[(v[i-1]+2*x+v[(i+1)%n])*.25 for i,x in enumerate(v)]
        return v
    xs,ys,zs=zip(*points)
    xs,zs=smooth(xs,10),smooth(zs,10)
    heights=smooth(ys,28)
    sections=dirt_sections(list(zip(xs,[0]*n,zs)),width+7,True)
    limits=[]
    for (p,u),(q,v) in zip(sections,sections[1:]+sections[:1]):
        limits.append(.155*min(length(sub(add(p,mul(u,k)),add(q,mul(v,k)))) for k in (-1,1)))
    # Alternating projections preserve mean elevation and work across the lap seam.
    for _ in range(140):
        for i,limit in enumerate(limits):
            j=(i+1)%n
            d=heights[j]-heights[i]
            excess=(d-max(-limit,min(limit,d)))*.5
            heights[i]+=excess
            heights[j]-=excess
    return list(zip(xs,smooth(heights,7),zs))

@dataclass
class Layout:
    data: dict
    samples: list
    distances: list
    total: float

    @classmethod
    def from_data(cls,data):
        origins=data["origin"]
        controls=[add(p,origins) for p in data["points"]]
        n=len(controls)
        samples=[curve(controls[(i-1)%n],controls[i],controls[(i+1)%n],controls[(i+2)%n],j/SAMPLES_PER_CURVE)
                 for i in range(n) for j in range(SAMPLES_PER_CURVE)]
        samples=fair_route(samples,data["width"])
        distances=[0.]
        for at,after in zip(samples,samples[1:]+samples[:1]):
            distances.append(distances[-1]+math.hypot(after[0]-at[0],after[2]-at[2]))
        return cls(data,samples,distances,distances[-1])

    def at(self,fraction,lateral=0.0):
        from bisect import bisect_right
        distance=(fraction%1)*self.total
        i=bisect_right(self.distances,distance)-1
        a,b=self.samples[i],self.samples[(i+1)%len(self.samples)]
        t=(distance-self.distances[i])/(self.distances[i+1]-self.distances[i])
        line=lerp(a,b,t)
        forward=unit(sub(b,a))
        right=unit(cross(forward,Y))
        return add(line,mul(right,lateral)),forward,right


    def shortcut(self):
        first,last=[i*SAMPLES_PER_CURVE for i in self.data["cut"]]
        a,d=self.samples[first],self.samples[last]
        pull=min(54,length(sub(d,a))*.40)
        b=add(a,mul(unit(sub(self.samples[first+1],a)),pull))
        c=sub(d,mul(unit(sub(d,self.samples[last-1])),pull))
        samples=[]
        for i in range(25):
            t=i/24
            u=1-t
            samples.append(add(add(mul(a,u**3),mul(b,3*u*u*t)),add(mul(c,3*u*t*t),mul(d,t**3))))
        # Blend the access road's dirt into the adjoining grade at merges.
        # Keep the two exact shared endpoints.
        adjusted=[samples[0]]
        for x,y,z in samples[1:-1]:
            nearest,road_y=math.inf,y
            for p,q in zip(self.samples[first:last],self.samples[first+1:last+1]):
                ax,ay,az=p
                dx,dy,dz=sub(q,p)
                frac=max(0,min(1,((x-ax)*dx+(z-az)*dz)/(dx*dx+dz*dz)))
                gap=math.hypot(x-ax-dx*frac,z-az-dz*frac)
                if gap<nearest: nearest,road_y=gap,ay+dy*frac
            blend=max(0,min(1,(34-nearest)/18))
            adjusted.append((x,y+(road_y-y)*blend,z))
        adjusted.append(samples[-1])
        for _ in range(10):
            adjusted=[adjusted[0]]+[(p[0],(adjusted[i-1][1]+2*p[1]+adjusted[i+1][1])/4,p[2])
                                    for i,p in enumerate(adjusted[1:-1],1)]+[adjusted[-1]]
        samples=adjusted
        return self.distances[first]/self.total,self.distances[last]/self.total,samples

    def jumps(self):
        return [self.distances[i*SAMPLES_PER_CURVE]/self.total for i in self.data["jump_nodes"]]

def container(b,parent,at,length_z,width,height,color,yaw):
    base=yaw_frame(at,yaw)
    origin,right,up,back=base
    def p(x,y,z): return add(origin,add(mul(right,x),add(mul(Y,y),mul(back,z))))
    b.block(parent,"Freight container",(width,height,length_z),p(0,height/2,0),color,"Metal",True,yaw)
    dark=tuple(max(0,k-31) for k in color)
    for side in (-1,1):
        for step in range(7):
            z=(step/6-.5)*(length_z-1.4)
            b.block(parent,"Corrugation",(.14,height-.48,.14),p(side*(width/2+.04),height/2,z),dark,"Metal",yaw=yaw)
        b.block(parent,"Door latch",(.24,height*.56,.16),p(side*width*.22,height/2,length_z/2+.09),PALETTE["gray"],"Metal",yaw=yaw)
    for x,z in [(-width/2,-length_z/2),(width/2,-length_z/2),(-width/2,length_z/2),(width/2,length_z/2)]:
        b.block(parent,"Corner casting",(.26,height+.1,.27),p(x,height/2,z),dark,"Metal",yaw=yaw)

def bollard(b,parent,at,color):
    b.cylinder(parent,"Bollard foot",1.2,.22,add(at,(0,.11,0)),PALETTE["dark"],"Metal",True)
    b.cylinder(parent,"Bollard",.52,2.1,add(at,(0,1.05,0)),color,"Metal",True)
    b.cylinder(parent,"Reflector",.58,.19,add(at,(0,1.86,0)),PALETTE["cream"])

def tire_stack(b,parent,at,paint=(44,51,63),count=3):
    for n in range(count):
        p=add(at,(0,.36+n*.62,0))
        b.cylinder(parent,"Stacked tire",2.8,.51,p,(39,42,51),"Plastic",True)
        b.cylinder(parent,"Stack insert",1.21,.53,p,paint)

def hazard(b, parent, at, width, yaw=0):
    _,right,_,_=yaw_frame(at,yaw)
    for i in range(int(width//1.25)):
        offset=(i-(int(width//1.25)-1)/2)*1.25
        b.block(parent,"Hazard stripe",(1.23,.065,1.5),add(at,mul(right,offset)),
                (246,177,52) if i%2==0 else (38,34,32),"Metal",yaw=yaw)


def discard(b,parent,at,scale,yaw,kind):
    """Stage salvaged appliances and refuse with the display face on local +Z."""
    _,right,_,front=yaw_frame(at,yaw)
    def local(x,y,z):
        return add(at,mul(add(mul(right,x),add((0,y,0),mul(front,z))),scale))
    def slab(name,pos,size,color,mat="Metal",roll=0):
        p=local(*pos)
        axis=add(mul(right,math.cos(roll)),mul(Y,math.sin(roll)))
        b.part(parent,name,mul(size,scale),p,color,mat,frame=(p,axis,cross(front,axis),front))
    def disc(name,x,y,z,d,w,color,mat="Metal"):
        p=local(x,y,z)
        b.part(parent,name,mul((w,d,d),scale),p,color,mat,shape=2,frame=(p,front,Y,mul(right,-1)))
    iron,gray,ivory,ochre=(43,45,42),(110,122,119),(211,199,169),(236,159,45)
    if kind==0:
        slab("Discarded washer",(0,1.46,0),(2.42,2.92,2.21),(177,173,148),"CorrodedMetal")
        slab("Washer controls",(0,2.55,1.12),(2.38,.6,.14),gray)
        slab("Soap tray",(-.67,2.55,1.21),(.81,.32,.07),ivory)
        for x in (.35,.82):
            disc("Wash dial",x,2.56,1.24,.29,.15,iron)
            slab("Dial index",(x,2.61,1.32),(.04,.13,.04),ochre)
        for i,(d,c) in enumerate(((1.84,iron),(1.67,ivory),(1.31,gray),(1.17,(50,69,73)))):
            disc("Spin drum",0,1.31,1.13+i*.065,d,.08,c,"Glass" if i==3 else "Metal")
        slab("Door latch",(.81,1.29,1.32),(.19,.59,.21),iron)
        slab("Rust line",(0,.15,1.11),(2.4,.29,.09),(116,70,48),"CorrodedMetal")
    elif kind==1:
        # Rotated overlapping folds give sacks angular, slumped silhouettes.
        for dx,s in [(-.66,1),(.76,.76)]:
            for h,w,angle in [(.66,1.56,.18),(.8,1.37,-.31),(1.31,1.04,.71)]:
                slab("Tied trash sack",(dx,h*s,0),(w*s,1.13*s,1.43*s),(39,46,47),"Fabric",angle)
            slab("Sack knot",(dx,2.02*s,0),(.51*s,.55*s,.5*s),iron,"Fabric",-.62)
            slab("Twist tie",(dx,1.87*s,0),(.48*s,.12*s,.61*s),ochre)
            slab("Gathered fold",(dx-.23*s,1.16*s,.71*s),(.13*s,1.28*s,.11*s),(56,63,61),"Fabric",-.36)
        for i,c in enumerate([(164,49,37),(48,128,134)]):
            p=local(.76*i-.36,0,1.13)
            for h,d,col in [(0,.49,c),(.26,.51,ivory),(-.26,.51,gray)]:
                b.cylinder(parent,"Empty can",scale*d,scale*(.5 if h==0 else .07),add(p,(0,(.26+h)*scale,0)),col,"Metal")
    elif kind==2:
        slab("Walnut television",(0,1.1,0),(3.07,2.2,1.86),(109,68,43),"Wood")
        slab("Tube surround",(-.28,1.12,.96),(2.27,1.94,.17),iron)
        slab("Picture tube",(-.28,1.12,1.09),(2.01,1.69,.16),(102,133,129),"Glass")
        for i in range(4):
            slab("Speaker grille",(1.17,.33+.14*i,.96),(.45,.07,.07),iron)
        for side in (-1,1):
            b.beam(parent,"Bent aerial",local(0,2.14,0),local(.97*side,3.71+.38*side,0),.074*scale,gray)
            disc("Channel dial",1.17,1.49+side*.27,1.04,.38,.24,ivory)
            slab("Tuning line",(1.17,1.49+side*.27,1.17),(.25,.055,.05),iron,roll=side*.73)
    else:
        slab("Truck nose",(0,1,0),(5.82,2,1.52),(71,124,117),"CorrodedMetal")
        slab("Grille recess",(0,1,.81),(3.13,1.37,.13),iron)
        for y in (.58,.86,1.14,1.42):
            slab("Grille slat",(0,y,.91),(3.24,.105,.13),gray)
        slab("Bent bumper",(0,.24,1.02),(6.26,.44,.41),gray,"CorrodedMetal",.043)
        for side in (-1,1):
            disc("Headlight bezel",side*2.19,1.23,.85,1.13,.26,iron)
            disc("Cloudy lamp",side*2.19,1.23,1,.89,.12,ivory if side==1 else gray,"Glass")
            slab("Indicator",(side*2.21,.58,.83),(.82,.21,.14),ochre,"Glass")


def scrap_pile(b, parent, at, seed, count=8):
    rng=random.Random(seed)
    for i in range(count):
        size=(rng.uniform(1.8,4.5),rng.uniform(.27,.67),rng.uniform(2.1,4.0))
        p=add(at,(rng.uniform(-3.7,3.7),.23+i*.26,rng.uniform(-2.8,2.8)))
        color=rng.choice(((146,76,49),(177,108,64),(102,112,99),(64,111,106),(74,77,77)))
        frame=facing(p,(rng.uniform(-1,1),rng.uniform(-.4,.4),1))
        b.part(parent,"Bent salvage panel",size,p,color,"Metal",frame=frame)
        if i%3==0:
            b.cylinder(parent,"Rusty brake drum",1.72,.45,add(p,(0,.52,0)),(110,75,58),"Metal")
    discard(b,parent,add(at,(1.4,0,3.15)),1.14,math.atan2(-at[0],-at[2]),seed%4)
    tire_stack(b,parent,add(at,(-3.7,0,2.25)),(110,91,66),3)


def salvage_bale(b,parent,at,size,yaw,color):
    width,height,depth=size
    underside=tuple(max(0,c-32) for c in color)
    metal=(117,111,88)
    _,right,_,back=yaw_frame(at,yaw)
    for i in range(3):
        stagger=(.15 if i==1 else -.13)*width
        layer=add(at,add(mul(right,stagger),(0,(i-1)*height*.285,0)))
        b.block(parent,"Folded steel in bale",(width*(.9-i*.042),height*.41,depth*(.91+i*.035)),
                layer,color if i%2 else underside,"CorrodedMetal",yaw=yaw+(.13 if i==1 else -.08))
    for side in (-1,1):
        offset=mul(right,side*width*.24)
        b.block(parent,"Tensioned bale strap",(width*.067,.083,depth*1.045),add(at,add(offset,(0,height*.49,0))),
                metal,"Metal",yaw=yaw)
        for end in (-1,1):
            lip=add(at,add(offset,mul(back,end*depth*.50)))
            b.block(parent,"Vertical bale strap",(width*.065,height*.91,.078),lip,metal,"CorrodedMetal",yaw=yaw)


def winch_rig(b,parent,at,yaw,scale=1):
    root=b.folder(parent,"Retired cable winch")
    _,right,_,back=yaw_frame(at,yaw)
    iron=(104,69,47)
    ochre=(179,119,45)
    def p(x,y,z):
        return add(at,add(mul(right,x*scale),add(mul(Y,y*scale),mul(back,z*scale))))
    def block(label,size,x,y,z,color,material="CorrodedMetal"):
        return b.block(root,label,mul(size,scale),p(x,y,z),color,material,yaw=yaw)
    block("Winch skid rails",(5.8,.43,2.65),0,.25,0,iron)
    for side in (-1,1):
        block("Bearing upright",(.68,1.87,1.58),side*1.88,1.13,0,ochre)
        for z in (-.76,.76):
            bolt=p(side*2.34,.52,z)
            b.cylinder(root,"Anchor bolt",.24*scale,.18*scale,bolt,(116,112,96),"Metal")
    for x,diameter,depth,material,color in [(0,1.58,3.08,"CorrodedMetal",(76,66,58)),
                                           (-1.63,2.41,.29,"Metal",iron),(1.63,2.41,.29,"Metal",iron)]:
        center=p(x,1.49,0)
        b.part(root,"Cable spool",(depth*scale,diameter*scale,diameter*scale),center,color,material,
               shape=2,frame=(center,right,Y,back))
    for i in range(-5,6):
        center=p(i*.248,1.49,0)
        b.part(root,"Coiled winch cable",(.13*scale,1.68*scale,1.68*scale),center,(108,102,88),"Metal",
               shape=2,frame=(center,right,Y,back))
    b.beam(root,"Loose cable tail",p(.1,1.4,1.0),p(1.08,.37,2.87),.08*scale,(91,88,73),"Metal")


def prize_chest(b,parent,at,accent,premium=False):
    base=(71,67,52) if not premium else (112,75,45)
    band=(108,126,110) if not premium else (190,142,69)
    x,y,z=at
    chassis=b.folder(parent,"Gold reward chest" if premium else "Salvage reward chest")
    b.block(chassis,"Chest body",(4.28,1.44,2.72),(x,y+.92,z),base,"CorrodedMetal",True)
    b.block(chassis,"Beveled lid",(4.35,.41,2.79),(x,y+1.78,z),band,"DiamondPlate")
    for side in (-1,1):
        b.block(chassis,"Lid reinforcement",(.31,.16,2.82),(x+side*1.53,y+1.98,z),accent,"Metal")
        for end in (-1,1):
            b.block(chassis,"Staked corner armor",(.44,1.65,.15),(x+side*1.92,y+.98,z+end*1.39),band,"Metal")
        b.block(chassis,"Chest skid",(.49,.31,2.58),(x+side*1.55,y+.22,z),(63,57,47),"Metal")
    b.block(chassis,"Key latch",(.53,.58,.19),(x,y+1.41,z+1.45),accent,"Metal")
    b.block(chassis,"Keyhole",(.085,.19,.039),(x,y+1.40,z+1.56),(38,34,29),"Metal")

def wreck(b,parent,at,yaw,paint,scale=1):
    _,side,_,back=yaw_frame(at,yaw)
    def piece(name,size,x,y,z,color,material="Metal",angle=0):
        offset=add(add(mul(side,x*scale),mul(back,z*scale)),(0,y*scale,0))
        return b.block(parent,name,mul(size,scale),add(at,offset),color,material,yaw=yaw+angle)
    piece("Wreck chassis",(5.1,.66,8.6),0,.43,0,(53,48,42))
    piece("Dented hood",(4.8,1.03,2.6),0,1.08,-2.86,paint,angle=-.09)
    piece("Rusty trunk",(4.73,.83,2.25),.1,1.17,3.17,paint,angle=.07)
    piece("Sunken roof",(3.65,.42,2.93),.17,2.92,.43,paint,angle=.12)
    for sign in (-1,1):
        piece("Door skin",(.40,1.23,3.2),2.24*sign,1.38,.16,paint,angle=.12*sign)
        piece("Window opening",(.28,1.01,2.64),1.85*sign,2.31,.42,(39,45,41))
        piece("Window pillar",(.25,1.23,.33),1.83*sign,2.38,-.76,(100,79,58))
        piece("Rusty side mirror",(.42,.35,.60),2.46*sign,2.12,-1.21,(71,62,52))
        piece("Cracked lamp",(.75,.40,.30),1.42*sign,1.14,-4.04,(174,156,111),"Glass")
    piece("Broken windscreen",(3.4,.88,.28),.08,2.25,-1.13,(70,86,77),"Glass")
    piece("Bent bumper",(4.85,.32,.34),0,.66,-4.17,(135,124,101),angle=.12)
    piece("Bare radiator grille",(2.13,.52,.18),0,1.11,-4.17,(62,63,49),"DiamondPlate")
    piece("Missing paint",(2.33,.038,.51),.65,1.628,-2.96,(112,79,49),"CorrodedMetal",-.16)
    piece("Hood crease",(2.67,.04,.104),.24,1.658,-2.5,(139,105,70),"CorrodedMetal",.12)
    piece("Roof oxidation patch",(1.43,.043,.52),.75,3.155,.20,(134,85,51),"CorrodedMetal",.21)
    piece("Rear lamp remnant",(.77,.25,.16),1.43,1.31,4.314,(129,53,36),"Glass")
    for sign in (-1,1):
        for dz in (-1.4,1.0):
            piece("Exposed steel seam",(.03,.08,.78),sign*2.45,1.4,dz,(121,98,67),"CorrodedMetal")
        piece("Worn door handle",(.054,.15,.42),sign*2.48,1.71,.34,(154,137,103),"Metal")



def junk_heap(b,parent,at,scale,seed):
    rng=random.Random(seed)
    heap=b.folder(parent,"Junk mountain")
    b.block(heap,"Pile core",mul((12,3.8,11),scale),add(at,(0,1.85*scale,0)),(90,66,48),"Slate",True,alpha=1)
    rust=[(125,66,43),(181,109,61),(88,94,76),(93,117,103),(141,140,117),(73,66,60)]
    def pos(dx,y,dz):
        return add(at,(dx*scale,y*scale,dz*scale))
    for i in range(14):
        angle=i*math.tau/14
        rad=rng.uniform(4.5,8.7)
        size=(rng.uniform(5,10),rng.uniform(2.4,5.2),rng.uniform(5,9))
        color=rng.choice(((84,69,53),(103,78,55),(119,89,58)))
        p=pos(math.cos(angle)*rad,1.1,math.sin(angle)*rad)
        b.part(heap,"Packed scrap mound",mul(size,scale),p,color,"Slate",shape=1,frame=yaw_frame(p,angle))
    for layer,radius in enumerate((9.1,7.1,5.1,3.2,1.4)):
        count=9-layer
        for item in range(count):
            angle=(item/count)*math.tau+layer*.67
            rad=rng.uniform(radius*.47,radius)
            p=pos(rad*math.cos(angle),1.32+layer*1.16+rng.uniform(-.45,.52),rad*math.sin(angle))
            size=(rng.uniform(1.2,3.7),rng.uniform(.18,.58),rng.uniform(1.4,3.9))
            face=facing(p,(math.cos(angle),rng.uniform(-.65,.65),math.sin(angle)))
            b.part(heap,"Twisted sheet metal",mul(size,scale),p,rng.choice(rust),"Metal",frame=face)
            if item%3==1:
                salvage_bale(b,heap,p,mul((2.55,1.58,2.32),scale),angle,rng.choice(rust))
    for i,(dx,y,dz,yaw) in enumerate([(-5.9,2.0,3.8,.23),(3.1,4.2,1.5,1.1),(0,6.0,-1.1,-.39)]):
        wreck(b,heap,pos(dx,y,dz),yaw,rng.choice(rust),scale*.64)
    for i in range(8):
        angle=(i/8)*math.tau+.2
        x,z=math.cos(angle)*9.1,math.sin(angle)*9.1
        p=pos(x,.5,z)
        if i%3==0:
            for stack in range(3):
                k=add(p,(0,stack*.65*scale,0))
                b.cylinder(heap,"Oversized junk tire",2.89*scale,.59*scale,k,(44,41,36),"Plastic")
                b.cylinder(heap,"Old wheel hub",1.38*scale,.61*scale,k,(116,109,86),"Metal")
        elif i%3==1:
            b.cylinder(heap,"Rusty oil drum",1.63*scale,2.05*scale,add(p,(0,.6*scale,0)),rust[i%len(rust)],"Metal")
            for ring in (-.64,.59):
                b.cylinder(heap,"Crushed drum rim",1.75*scale,.13*scale,add(p,((ring+.2)*.10,ring*scale,0)),(88,69,55),"Metal")
            discard(b,heap,pos(x*1.29,0,z*1.29),scale,math.pi/2-angle,1)
        else:
            discard(b,heap,pos(x*1.3,0,z*1.3),scale*1.15,math.pi/2-angle,(seed+i)%4)
    for j in range(2):
        angle=j*math.pi+.58
        discard(b,heap,pos(12*math.cos(angle),0,12*math.sin(angle)),
                scale*1.08,math.pi/2-angle,2+j)

    for dx,dz in ((-10,-2),(9,5),(8,-6)):
        p=pos(dx,1.3,dz)
        for j in range(4):
            top=add(p,mul((-.52+j*.35,.15+j*.49,.66-j*.40),scale))
            b.block(heap,"Broken pallet slat",mul((2.3,.21,.31),scale),top,(117,82,48),"Wood",yaw=(j-2)*.17)


# A continuous buried core, stepped rusted debris, silhouettes readable at speed.
# The nearer piles use the same construction at about a third of the scale.
STEEL=((85,78,69),(102,72,54),(76,85,82),(69,68,61),(113,97,76),(128,71,43))
ENAMEL=((155,64,37),(168,126,55),(66,117,112),(134,143,125),(94,108,120),(151,85,54))
def scrap_bank(b,parent,at,yaw,span,height,depth,rng,near=False,style=None):
    _,tangent,_,out=yaw_frame(at,yaw)
    def loc(x,h,z):
        return add(at,add(mul(tangent,x),add((0,h,0),mul(out,z))))
    def slab(name,x,y,z,w,h,d,color,tilt,turn,material="CorrodedMetal"):
        pt=loc(x,y,z)
        angle=yaw+turn
        _,axis,_,back=yaw_frame(pt,angle)
        right=add(mul(axis,math.cos(tilt)),mul(Y,math.sin(tilt)))
        up=cross(back,right)
        b.part(parent,name,(w,h,d),pt,color,material,frame=(pt,right,up,back))
    w,h,d=span,height,depth
    # Overlap the backs even at the widest point of each bend.
    slab("Buried compactor tailings",0,h*.33,0,w*1.38,h*.76,d*.74,rng.choice(STEEL),0,0)
    for layer in range(3):
        for k in (-1,1):
            slab("Folded wreckage",k*w*.21,h*(.22+.235*layer),d*(-.24+.085*layer),
                 w*rng.uniform(.67,.92),h*rng.uniform(.29,.43),d*(.79-.13*layer),
                 rng.choice(STEEL),rng.uniform(-.44,.44),rng.uniform(-.32,.32))
    for i in range(9 if near else 18):
        v=rng.random()
        slab("Crushed door skins",w*rng.uniform(-.53,.53),h*(.13+v*.76),d*(-.61+.35*v),
             w*rng.uniform(.21,.62),h*rng.uniform(.05,.18),d*.36,
             rng.choice(ENAMEL if i%3==0 else STEEL),rng.uniform(-.75,.75),rng.uniform(-.49,.49),
             "DiamondPlate" if i%4==0 else "CorrodedMetal")
    for i in range(3):
        slab("Spilled girder",rng.uniform(-.22,.22)*w,h*rng.uniform(.82,.96),0,w*rng.uniform(.6,1.15),
             1 if near else 2,2 if near else 4,rng.choice(STEEL),rng.uniform(-.8,.8),rng.uniform(-.4,.4),"Metal")
    # Low part-count wreck shells have a hood, window band, roof and two exposed tires.
    scale=min(1.35,w/15)
    for j in range(1 if near else 3):
        cx,cy,cz=(0,h*.91,-d*.07) if not j else ((j-1.5)*w*.74,h*(.27+.23*j),-d*(.64-.08*j))
        a=rng.uniform(-.5,.5)
        paint=rng.choice(ENAMEL)
        def shell(name,x,y,z,s,c,mat="CorrodedMetal"):
            slab(name,cx+scale*(x*math.cos(a)-y*math.sin(a)),cy+scale*(x*math.sin(a)+y*math.cos(a)),
                 cz+z*scale,*mul(s,scale),c,a,0,mat)
        shell("Junker",0,0,0,(12,2.3,5.4),paint)
        shell("Stripped cabin",.4,1.9,0,(6,1.9,4.8),(37,44,44),"Metal")
        shell("Buckled roof",.4,2.96,0,(6.6,.4,5),paint)
        for k in (-1,1):
            p=loc(cx+scale*(3.8*k*math.cos(a)+.8*math.sin(a)),cy+scale*(3.8*k*math.sin(a)-.8*math.cos(a)),cz-2.6*scale)
            b.part(parent,"Blown tire",mul((1.1,2.8,2.8),scale),p,(39,36,33),"Rubber",shape=2,frame=(p,out,Y,mul(tangent,-1)))
    if near:
        # Industrial parts sit proud of the front of each heap. Keep the
        # radius within the same envelope used by the placement checks.
        if style=="water":
            for i in range(3):
                pt=loc((i-1)*4.7,h*.41,-d*.59)
                for radius,offset,color in [(4.6,0,(132,71,41)),(3.6,-3.51,(41,43,40))]:
                    q=add(pt,mul(out,offset))
                    b.part(parent,"Drain pipe" if offset==0 else "Pipe bore",(7 if offset==0 else .1,radius,radius),
                           q,color,"CorrodedMetal",shape=2,frame=(q,out,Y,mul(tangent,-1)))
        elif style=="rail":
            for i in (-1,1):
                at_wheel=loc(i*4,h*.47,-d*.58)
                for width,radius,offset,color in [(1.8,6.6,0,(100,78,62)),(.6,4.9,-1,(50,50,47)),(1,1.8,-1.4,(135,78,48))]:
                    q=add(at_wheel,mul(out,offset))
                    b.part(parent,"Freight wheel",(width,radius,radius),q,color,"Metal",shape=2,frame=(q,out,Y,mul(tangent,-1)))
        elif style=="desert":
            slab("Broken bucket",0,h*.52,-d*.58,12,4,5,(169,111,47),0,0)
            for i in range(-2,3):
                slab("Bucket tooth",i*2.4,h*.44,-d*.70,1.2,4,1.4,(117,99,78),0,0,"DiamondPlate")
        else:
            for i in range(3):
                slab("Pressed bale",i-1,h*.46+3*i,-d*.62,9,2.9,4,ENAMEL[i],0,0)
                for side in (-1,1):
                    slab("Binding",i-1+side*3,h*.46+3*i,-d*.72,.33,2.95,.55,(57,56,54),0,0,"Metal")
        # Seat a larger appliance or bumper in the road-facing bank.
        # Use a coordinate key so dressing does not change the seeded route.
        key=round(at[0]*7+at[2]*13)
        if key%3==0:
            discard(b,parent,loc(-w*.28,h*.39,-d*.625),1.55,yaw+math.pi,(key//3)%4)
    if not near and rng.random()<.28:
        # Steel lattice towers project above the ridgeline.
        for k in (-1,1):
            b.beam(parent,"Derrick",loc(k*6,h*.66,0),loc(k*3,h+27,0),1.4,(77,64,52))
            for i in range(3):
                b.beam(parent,"Cross brace",loc(k*4,h-3+10*i,0),loc(-k*4,h+7+10*i,0),.7,(97,63,46))
        b.beam(parent,"Lift jib",loc(-9,h+25,0),loc(24,h+32,0),1.8,(167,107,49))
        b.beam(parent,"Lift cable",loc(22,h+31,0),loc(22,h+12,0),.33,(42,43,41))
        b.cylinder(parent,"Lift magnet",7,1.6,loc(22,h+12,0),(182,92,46),"CorrodedMetal")

def skyline(b,parent,x,z,radius,seed,low=62,high=118):
    rng=random.Random(seed)
    n=math.ceil(math.tau*radius/46)
    step=math.tau/n
    for i in range(n):
        yaw=i*step
        distance=radius+5*math.sin(5*yaw)
        h=rng.uniform(low,high)+9*math.sin(3*yaw+seed)
        scrap_bank(b,parent,(x+distance*math.sin(yaw),-11,z+distance*math.cos(yaw)),yaw,radius*step,h,52,rng)

def site_lamp(b,parent,at,color,range_=19,brightness=1.15):
    bulb=b.block(parent,"Workshop lamp",(.77,.2,.48),at,color,"Glass")
    light=b.obj(bulb,"PointLight","Warm work light")
    prop=b.prop(light)
    property(prop,"float","Range",range_)
    property(prop,"float","Brightness",brightness)
    property(prop,"bool","Shadows",False)
    group_prop(prop,"Color3","Color",("R","G","B"),tuple(v/255 for v in color))


def grease_marks(b,parent,at,width,length_,seed,yaw=0):
    rng=random.Random(seed)
    _,right,_,back=yaw_frame(at,yaw)
    for i in range(8):
        center=add(at,add(mul(right,rng.uniform(-.42,.42)*width),mul(back,rng.uniform(-.42,.42)*length_)))
        size=(rng.uniform(.28,.86)*width,.023,rng.uniform(.17,.57)*length_)
        b.block(parent,"Old oil stain",size,add(center,(0,i*.002,0)),rng.choice([(43,39,35),(49,44,38),(67,53,40)]),"Ground",
                yaw=yaw+rng.uniform(-.28,.28),alpha=rng.uniform(.20,.38))


def service_gantry(b,parent,at,forward,right,width,kind):
    tint=((166,122,71) if kind=="rail" else (179,101,57) if kind=="desert" else (103,136,122))
    span=width*.5+6.2
    yaw=math.atan2(-forward[0],-forward[2])+math.pi
    assembly=b.folder(parent,"Salvage works gantry")
    top=11.5 if kind!="water" else 12.4
    for side in (-1,1):
        base=add(at,mul(right,side*span))
        b.block(assembly,"Stained concrete footing",(3.75,3.5,5.2),add(base,(0,-.95,0)),(108,104,85),"Concrete",yaw=yaw)
        b.beam(assembly,"Corroded crane upright",add(base,(0,-1,0)),add(base,(0,top,0)),1.45,tint,"CorrodedMetal")
        b.beam(assembly,"Diagonal crane brace",add(base,(0,3,0)),add(base,add(mul(right,-side*3.4),(0,top-1.1,0))),.48,tint,"CorrodedMetal")
        for offset in (-1,1):
            ball=add(base,add(mul(forward,offset*1.02),(0,1.5,0)))
            b.block(assembly,"Abraded hazard paint",(1.5,.46,.18),ball,(213,168,69),"Metal",yaw=yaw)
    for dz in (-1.25,1.25):
        edge=add(at,add(mul(forward,dz),(0,top,0)))
        b.beam(assembly,"Gantry crossmember",add(edge,mul(right,-span)),add(edge,mul(right,span)),.94,tint,"CorrodedMetal")
        for k in range(-7,8):
            a=add(edge,mul(right,k*span/7.6))
            c=add(a,add(mul(right,span/10),(0,1.18,0)))
            b.beam(assembly,"Truss web",a,c,.19,(90,75,58),"CorrodedMetal")
    for side in (-1,1):
        site_lamp(b,assembly,add(at,add(mul(right,side*(span-3.4)),(0,top-.75,0))),(247,197,120))
    if kind=="desert":
        title,subtitle="CAN CRUSHER","KEEP BELT CLEAR"
        for side in (-1,1):
            at_roll=add(at,add(mul(right,side*7),(0,top+1.52,0)))
            b.cylinder(assembly,"Conveyor motor",2.6,.8,at_roll,(127,81,54),"CorrodedMetal")
    elif kind=="rail":
        title,subtitle="FREIGHT GANTRY","LIFT ZONE"
        b.beam(assembly,"Crane hook cable",add(at,(0,top,0)),add(at,(0,top-2.8,0)),.12,(80,67,53),"Metal")
        b.cylinder(assembly,"Worn crane magnet",2.35,.38,add(at,(0,top-3.01,0)),(159,100,61),"CorrodedMetal")
    else:
        title,subtitle="PUMP STATION","HIGH WATER LINE"
        for dz in (-2.2,2.2):
            mid=add(at,add(mul(forward,dz),(0,top+1.07,0)))
            b.beam(assembly,"Water feed pipe",add(mid,mul(right,-span)),add(mid,mul(right,span)),.65,(91,122,107),"CorrodedMetal")
    b.sign(assembly,"Industrial stencil",add(at,add(mul(forward,-1.86),(0,top-.6,0))),14.5,3.25,title,subtitle,yaw,(245,212,151),148)


def scrapyard_shed(b,parent):
    shed=b.folder(parent,"Foundry and reclaim shed")
    rust=(129,77,48)
    black=(64,62,51)
    z=-91
    for side in (-1,1):
        x=side*52
        b.block(shed,"Foundry wall",(30,11,12),(x,5.3,z),rust,"CorrodedMetal",True)
        b.block(shed,"Roof gutter",(32,.61,13.9),(x,11.02,z),black,"CorrodedMetal")
        for dx in range(-14,15):
            b.block(shed,"Weathered corrugation",(.16,10.1,.27),(x+dx,5.31,z+6.05),black,"CorrodedMetal")
        b.block(shed,"Rust-stained masonry base",(30,2.6,.38),(x,1.2,z+6.21),(135,117,87),"Brick")
        b.block(shed,"Workshop roll-up door",(9,8.2,.38),(x,4.15,z+6.46),(83,106,95),"CorrodedMetal")
        for h in range(1,11):
            b.block(shed,"Roller-door seam",(8.91,.04,.045),(x,.3+h*.73,z+6.68),(54,74,66),"Metal")
        for dx in (-7,7):
            site_lamp(b,shed,(x+dx,7.87,z+7.4),(251,198,119),21)
        for dx in (-2.7,2.7):
            top=(x+dx,16.9+abs(dx)*.48,z-2)
            b.beam(shed,"Foundry exhaust stack",(x+dx,10.9,z-2),top,.91,black,"CorrodedMetal")
            b.cylinder(shed,"Rain cap",1.68,.21,top,(95,85,71),"CorrodedMetal")
        b.sign(shed,"Foundry stencil",(x,9.95,z+6.63),18,2.44,"BOLT BAY FOUNDRY","METAL RECLAIM",math.pi,(222,192,142),135)

def ground_patch(b,parent,label,x,z,wide,deep,y,color,material="Ground",yaw=0,alpha=0):
    at=(x,y,z)
    return b.part(parent,label,(.026,wide,deep),at,color,material,shape=2,alpha=alpha,
                  frame=(at,Y,(math.cos(yaw),0,math.sin(yaw)),(math.sin(yaw),0,-math.cos(yaw))))


def worn_hardstand(b,parent,x,z,seed):
    rng=random.Random(seed)
    p=b.folder(parent,"Broken concrete hardstand")
    b.block(p,"Worn concrete slab",(31.8,.24,24.3),(x,.29,z),(116,106,87),"Concrete",True)
    # Patch seams are shallow stains. The slabs stay solid underfoot.
    for i in range(5):
        px=x-12+i*5.4
        start=(px,.422,z-rng.uniform(6,11))
        middle=(px+rng.uniform(-1.1,1.2),.421,z+rng.uniform(-2,2))
        end=(px+rng.uniform(-1.2,1.3),.422,z+rng.uniform(6,11))
        b.beam(p,"Concrete fracture",start,middle,.031,(76,65,51),"Ground")
        b.beam(p,"Concrete fracture",middle,end,.034,(79,66,51),"Ground")
    for i in range(16):
        direction=-1 if i%2 else 1
        px=x+rng.uniform(-15.4,15.4)
        pz=z+direction*rng.uniform(9.4,12.5)
        s=rng.uniform(.32,1.23)
        b.part(p,"Spalled concrete",(s,.16,s*.85),(px,.432,pz),rng.choice(((124,117,95),(101,94,78),(142,128,103))),
               "Concrete",shape=0,frame=yaw_frame((px,.432,pz),rng.uniform(0,math.tau)))
    for i in range(5):
        px=x+rng.uniform(-13.5,13.5)
        pz=z+rng.choice((-1,1))*rng.uniform(8.5,12.8)
        ground_patch(b,p,"Dust over concrete",px,pz,rng.uniform(1.4,4.6),rng.uniform(1.1,3.7),.426,(115,86,53),"Ground",rng.random()*math.pi,.25)


def rugged_yard_floor(b,parent):
    root=b.folder(parent,"Rutted yard surfaces")
    rng=random.Random(73191)
    for i in range(94):
        cx=rng.uniform(-79,79)
        cz=rng.uniform(-76,66)
        if abs(cx)<12.2: continue
        colors=((116,91,60),(117,85,51),(109,82,54),(128,99,61),(97,74,52))
        ground_patch(b,root,"Packed dirt patch",cx,cz,rng.uniform(2.6,8.3),rng.uniform(1.8,7.4),.272+(i%6)*.003,
                     rng.choice(colors),"Ground",rng.uniform(0,math.tau),rng.uniform(.09,.30))
    for side in (-1,1):
        for z in range(-69,51,6):
            for lane in (-1,1):
                x=side*5.35+lane*.41*math.sin(z*.12+side)
                center=(x,.374,z)
                b.block(root,"Pressed-in truck rut",(rng.uniform(.44,.64),.021,rng.uniform(4.6,6.9)),center,
                        (89+((z//6)%3)*4,65,43),"Ground",yaw=rng.uniform(-.055,.055),alpha=.22)
            if z%3==0:
                ground_patch(b,root,"Fine gravel shoulder",side*rng.uniform(9.85,12.2),z,rng.uniform(1.2,3.35),
                             rng.uniform(2.7,5.9),.367,(122,108,82),"Pebble",rng.uniform(-.4,.4),.27)
    for center_x,center_z in [(-17,22),(18,23),(-15,48),(15,48),(-65,52),(68,55),(-53,-12),(53,-18),(-54,-69),(54,-69)]:
        for _ in range(10):
            x=center_x+rng.uniform(-2.65,2.65)
            z=center_z+rng.uniform(-4.5,4.5)
            size=rng.uniform(.14,.48)
            at=(x,.282,z)
            b.part(root,"Shoulder stone",(size,.12+size*.12,size*.74),at,rng.choice(((127,111,84),(143,124,96),(97,91,72))),
                   "Rock",shape=0,frame=yaw_frame(at,rng.random()*math.tau))

def pit_signs(b,bay,zone,x,z,side,index,course):
    tint=tuple(course["color"])
    dark=(47,38,29)
    frame=(113,83,55)
    cream=(255,239,204)
    sign_x=x-side*17.85
    yaw=side*math.pi/2
    sign_y=10.17
    board=b.block(zone,"Status",(15.5,3.22,.37),(sign_x,sign_y,z),dark,"Metal",yaw=yaw)
    frontage=b.folder(bay,"Pit board mounts")
    _,along,_,back=yaw_frame((sign_x,sign_y,z),yaw)
    front=mul(back,-1)

    def panel(name,offset,size,color,material="CorrodedMetal"):
        u,v,d=offset
        pos=add((sign_x,sign_y,z),add(add(mul(along,u),mul(Y,v)),mul(front,d)))
        b.block(frontage,name,size,pos,color,material,yaw=yaw)

    for u in (-7.79,7.79):
        panel("Oxidized side trim",(u,0,.03),(.23,3.32,.52),frame)
        panel("Steel roof mounting angle",(u,-2.11,-.48),(.31,2.16,1.32),frame)
        for y in (-1.36,1.36):
            panel("Pit board rivet",(u,y,.32),(.10,.10,.08),(166,144,103),"Metal")
    for v in (-1.66,1.66):
        panel("Oxidized horizontal trim",(0,v,.04),(15.71,.18,.45),frame)
    panel("Amber identifier strip",(-3.54,0,.211),(.095,2.74,.044),tint,"Metal")

    def face(part,key,normal,width,height,distance):
        surf=b.obj(part,"SurfaceGui",key)
        prop=b.prop(surf)
        property(prop,"token","Face",normal)
        property(prop,"float","LightInfluence",0)
        property(prop,"float","MaxDistance",distance)
        group_prop(prop,"Vector2","CanvasSize",("X","Y"),(width,height))
        return surf

    def label(parent,key,content,rect,color,font=2):
        xp,yp,w,h=rect
        obj=b.obj(parent,"TextLabel",key)
        prop=b.prop(obj)
        property(prop,"string","Text",content)
        property(prop,"token","Font",font)
        property(prop,"bool","TextScaled",True)
        property(prop,"float","BackgroundTransparency",1)
        group_prop(prop,"Color3","TextColor3",("R","G","B"),tuple(v/255 for v in color))
        group_prop(prop,"UDim2","Position",("XS","XO","YS","YO"),(xp,0,yp,0))
        group_prop(prop,"UDim2","Size",("XS","XO","YS","YO"),(w,0,h,0))

    display=face(board,"Face",5,930,194,205)
    label(display,"BayLabel","BAY",(.023,.07,.221,.21),tint,19)
    label(display,"Number",str(index),(.017,.27,.235,.67),cream)
    label(display,"Circuit",course["name"].upper(),(.286,.11,.687,.39),cream)
    label(display,"Title","STEP INSIDE",(.301,.58,.657,.26),(255,214,129),19)

    blade_x=x-side*21.3
    blade_y=13.60
    blade=b.block(frontage,"Double-sided bay marker",(4.8,2.45,.32),(blade_x,blade_y,z),dark,"Metal")
    mast_x=sign_x+side*.78
    b.beam(frontage,"Marker roof mast",(mast_x,8.34,z),(mast_x,blade_y+1.29,z),.25,frame,"CorrodedMetal")
    b.beam(frontage,"Reclaimed blade bracket",(mast_x,blade_y+1.28,z),(blade_x,blade_y+1.28,z),.17,frame,"CorrodedMetal")
    for v in (-1.22,1.22):
        b.block(frontage,"Blade edging",(4.91,.15,.44),(blade_x,blade_y+v,z),frame,"CorrodedMetal")
    for name,normal in (("Lane front",5),("Lane back",2)):
        marker=face(blade,name,normal,480,245,210)
        label(marker,"BayLabel","BAY",(.03,.055,.94,.25),tint,19)
        label(marker,"Number",str(index),(.03,.30,.94,.64),cream)

def lobby(b,world,ws):
    root=b.folder(world,"Lobby")
    stations=b.folder(root,"Stations")
    displays=b.folder(root,"Displays")
    bays=b.folder(root,"RaceBays")
    color_steel=(76,70,63)
    rusty=(143,77,50)
    old_gold=(224,157,58)
    b.block(root,"Salvage landfill",(226,7,208),(0,-3.5,-12),(131,96,63),"Ground",True)
    b.block(root,"Compacted yard dirt",(162,.34,154),(0,.08,-4),(124,91,59),"Ground",True)
    b.block(root,"Truck-worn dirt lane",(24,.14,134),(0,.28,-11),(112,81,51),"Ground",True)
    rugged_yard_floor(b,root)
    for z in range(-72,49,9):
        for side in (-1,1):
            b.block(root,"Scuffed lane paint",(.26,.021,1.71),(side*.023,.368,z+side*1.34),
                    (174,135,74),"Ground",yaw=side*.048,alpha=.27)
    for side in (-1,1):
        b.block(root,"Lane edge",(.6,.06,134),(side*11.9,.36,-11),old_gold)
        b.block(root,"Perimeter",(1.55,8,148),(side*85,4,-8),color_steel,"Metal",True)
        for z in range(-76,66,10):
            b.block(root,"Fence rib",(1.8,8.4,.31),(side*84.18,4.2,z),rusty,"Metal")
    for z in (-82,72):
        b.block(root,"Retaining wall",(171,7.5,1.7),(0,3.7,z),color_steel,"Metal",True)
    for side in (-1,1):
        for dz in (31,53):
            x=side*18
            for i in range(-4,5):
                b.block(root,"Painted caution slash",(.56,.025,1.45),(x+i*1.16,.399,dz),old_gold if i%2 else color_steel,"Ground",yaw=.46)
        for dx in (-5,5):
            at=(side*18+dx,.39,49)
            bollard(b,root,at,old_gold)
            site_lamp(b,root,add(at,(0,2.25,0)),(255,202,120),12,.86)
    spawn=b.part(ws,"SpawnLocation",(12,.26,9),(0,.4,39),PALETTE["cream"],solid=False,class_name="SpawnLocation",alpha=1)
    property(b.prop(spawn),"bool","Neutral",True)
    property(b.prop(spawn),"float","Duration",0)

    for x in (-13,13):
        b.beam(root,"Gate gantry post",(x,.36,22),(x,13,22),1.05,rusty,solid=True)
        b.beam(root,"Gate gantry brace",(x,4,19),(x,12,22),.53,old_gold)
        tire_stack(b,root,(x,.37,24),old_gold,2)
    b.beam(root,"Gate gantry",( -14,12.2,22),(14,12.2,22),.97,color_steel)
    b.sign(root,"Yard entrance",(0,11.45,22.62),24,5.1,"JUNKYARD RACERS","RACE BAYS",math.pi,(255,214,134),185)
    for side in (-1,1):
        for z in (13,-15,-37,-59):
            b.block(root,"Lane chevron",(3.9,.045,.39),(side*8,.386,z),old_gold,yaw=side*.59)
            b.block(root,"Lane chevron",(3.9,.045,.39),(side*8,.386,z+.11),old_gold,yaw=-side*.59)

    for index in range(1,9):
        side=-1 if index%2 else 1
        x,z=side*32,4-21*((index-1)//2)
        courses=[track for track in TRACKS if track["id"]!="Hunt"]
        course=courses[(index-1)%len(courses)]
        tint=tuple(course["color"])
        zone=b.block(bays,str(index),(28,.1,15.5),(x+side*.9,.42,z),tint,alpha=1)
        gate_x=x-side*16.1
        b.block(zone,"Barrier",(.42,8,16.7),(gate_x,4.4,z),tint,"Metal",True,alpha=1)
        gate=b.folder(zone,"Gate")
        pane=tuple(int(.20*v+.80*c) for v,c in zip(tint,(118,158,149)))
        b.block(gate,"Translucent entrance panel",(.34,7.77,16.57),(gate_x,4.31,z),pane,"Glass",alpha=.59)
        b.block(gate,"Entrance sill",(.41,.13,16.55),(gate_x,.57,z),color_steel,"CorrodedMetal")
        bay=b.folder(root,f"Pit bay {index}")
        b.block(bay,"Reclaimed steel floor",(34,.28,17),(x,.28,z),(86,80,67),"Metal",True)
        b.block(bay,"Queue area",(29,.035,14),(x,.438,z),tuple(int(.34*c+.66*88) for c in tint),"Slate")
        b.block(bay,"Threshold",(.65,.12,16),(x-side*16.2,.48,z),tint,"Neon")
        hazard(b,bay,(x-side*16.8,.49,z),15,math.pi/2)
        b.block(bay,"Rear kickplate",(.68,.94,16.8),(x+side*16.1,.86,z),color_steel,"CorrodedMetal",True)
        b.block(bay,"Translucent rear panel",(.53,7.08,16.8),(x+side*16.1,4.68,z),pane,"Glass",True,alpha=.63)
        for dz in (-8.45,8.45):
            b.block(bay,"Low bay divider",(32.65,.9,.65),(x,.83,z+dz),color_steel,"CorrodedMetal",True)
            b.block(bay,"Translucent side panel",(32.65,7.04,.37),(x,4.66,z+dz),pane,"Glass",True,alpha=.63)
            for dx in (-14,12):
                b.beam(bay,"Roof post",(x+side*dx,.42,z+dz),(x+side*dx,8.1,z+dz),.7,rusty,solid=True)
                b.block(bay,"Reflective bolt",(.28,.26,1.05),(x+side*dx,1.42,z+dz),old_gold,"Neon")
        b.block(bay,"Roof overhang",(34.6,.42,18.7),(x,8.15,z),color_steel,"Metal",True)
        for dx in range(-12,14,3):
            b.block(bay,"Roof rib",(.18,.26,18.6),(x+side*dx,8.42,z),rusty,"Metal")
        pit_signs(b,bay,zone,x,z,side,index,course)
        b.block(bay,"Strip light",(10,.13,.26),(x-side*11,7.91,z),tint,"Neon")
        for dz in (-4,4):
            tire_stack(b,bay,(x+side*13.2,.42,z+dz),old_gold,2)

    # Four landmarks built around equipment players can identify from the road.
    for i,(x,z) in enumerate([(-38,40),(39,40),(-65,21),(66,21)]):
        worn_hardstand(b,root,x,z,124+i)
        hazard(b,root,(x,.44,z+11.5),26)
    lift=b.folder(root,"Hydraulic lift")
    x,z=-38,43
    for dx in (-8,8):
        b.block(lift,"Hydraulic column",(1.2,9.7,2.1),(x+dx,5.11,z),old_gold,"Metal",True)
        b.block(lift,"Column piston",(.54,6,.38),(x+dx,4.3,z+1.26),PALETTE["gray"],"Metal")
        b.block(lift,"Lift run-on rail",(2.11,.44,13),(x+dx*.52,.59,z),old_gold,"Metal",True)
    b.beam(lift,"Lift header",(x-9,9.8,z),(x+9,9.8,z),1.05,color_steel)
    b.sign(lift,"Lift sign",(x,10.68,z+1),14.8,3.75,"BUILD A KART","YELLOW LIFT",math.pi,(255,218,119))
    b.block(stations,"Build",(1,1,1),(x,2.2,z+5.4),old_gold,alpha=1)
    b.block(displays,"LaunchDisplay",(1,1,1),(x,1,z),old_gold,alpha=1)
    for dx in (-12,12):
        bollard(b,lift,(x+dx,.39,z+8),old_gold)

    x,z=39,42
    parts=b.folder(root,"Parts shelves")
    b.block(parts,"Pegboard",(23,7.5,.65),(x,4.53,z-4.5),color_steel,"Metal",True)
    for y in (1.3,3.7,6):
        b.block(parts,"Reclaimed shelf",(24,.34,4.5),(x,y,z-2.95),rusty,"Metal",True)
    for dx in (-8,-4,0,4,8):
        b.cylinder(parts,"Hanging gear",2.03,.27,(x+dx,4.54,z-2.9),(140,133,107),"Metal")
        tire_stack(b,parts,(x+dx,.41,z-.6),old_gold,2)
    b.sign(parts,"Shelf sign",(x,8.7,z-3.8),14.2,3.54,"BOLT BAY CUSTOMS","UPGRADES",math.pi,(164,237,204))
    # Personal display kart is client-side so every driver sees their own build.
    b.cylinder(parts,"Turntable base",10,.60,(x,.74,z+5.7),color_steel,"Metal",True)
    b.cylinder(parts,"Brass trim",9.75,.08,(x,1.065,z+5.7),old_gold,"Metal")
    b.cylinder(parts,"Service deck",9.28,.15,(x,1.16,z+5.7),(69,69,63),"DiamondPlate",True)
    for side in (-1,1):
        xx=x+side*9
        b.block(parts,"Tool chest",(4,3,2.6),(xx,1.91,z+4),(146,58,37),"Metal",True)
        for j in range(4):
            b.block(parts,"Drawer pull",(3,.14,.17),(xx,1+j*.62,z+5.36),color_steel,"Metal")
        b.block(parts,"Service post",(.65,9,.65),(xx,4.9,z+2),old_gold,"Metal",True)
        b.beam(parts,"Lamp boom",(xx,9,z+2),(x+side*4,9,z+5),.42,color_steel)
        site_lamp(b,parts,(x+side*4,8.65,z+5),(255,220,169),14,1.45)
    b.block(stations,"Garage",(1,1,1),(x,2.5,z+9),old_gold,alpha=1)

    x,z=-65,20
    salvage=b.folder(root,"Crate container")
    rust_blue=(70,123,119)
    for dx in (-6,6):
        b.block(salvage,"Container wall",(.73,6.44,11.6),(x+dx,3.62,z),rust_blue,"Metal",True)
        for dz in range(-5,6):
            b.block(salvage,"Container rib",(.9,6.42,.26),(x+dx,3.61,z+dz),color_steel,"Metal")
    b.block(salvage,"Container roof",(12.75,.68,12.1),(x,7.11,z),rust_blue,"Metal")
    b.block(salvage,"Container back",(12,.59,6.6),(x,3.49,z-5.9),rust_blue,"Metal",yaw=0)
    for i,(dx,dz,yaw) in enumerate([(-2.5,0,.16),(3.2,-2.5,-.26),(2.5,1.7,-.05)]):
        b.block(salvage,"Salvage crate",(3.36,2.82,3.03),(x+dx,1.65,z+dz),(131,92,52),"Wood",True,yaw)
        b.block(salvage,"Lid",(3.52,.17,3.16),(x+dx,3.11,z+dz),old_gold,"Metal",yaw=yaw)
        for end in (-1,1):
            b.block(salvage,"Crate strap",(.25,2.75,3.07),(x+dx+end*1.14,1.63,z+dz),color_steel,"Metal",yaw=yaw)
    prize_chest(b,salvage,(x-3.7,.43,z+8.75),(126,189,165))
    prize_chest(b,salvage,(x+3.7,.43,z+8.75),(246,180,84),True)
    b.sign(salvage,"Crate stencil",(x,7.85,z+5.91),11.8,3.13,"SALVAGE EXCHANGE","KEYS   /   TICKETS",math.pi,(143,240,198))
    b.block(stations,"Crates",(1,1,1),(x,2.2,z+6.8),old_gold,alpha=1)

    x,z=66,20
    paint=b.folder(root,"Spray booth")
    for dx in (-6.5,6.5):
        b.block(paint,"Spray booth wall",(.65,6.4,12),(x+dx,3.6,z),(105,71,66),"Metal",True)
        for dy in (1.4,2.4,3.4,4.4,5.4):
            b.block(paint,"Spray filter",(.3,.25,7.8),(x+dx*.94,dy,z),(182,135,114),"Metal")
    b.block(paint,"Spray canopy",(14,.46,12.8),(x,7,z),(104,72,67),"Metal")
    b.block(paint,"Floor grate",(12,.2,12),(x,.45,z),color_steel,"Metal",True)
    b.block(paint,"Inspection strip",(7,.14,.34),(x,6.66,z+4.5),(250,200,181),"Neon")
    b.sign(paint,"Paint stencil",(x,7.72,z+6.64),12.5,3.2,"PAINT SHOP","SPECIAL FINISHES",math.pi,(255,177,163))
    b.block(stations,"Shop",(1,1,1),(x,2.2,z+6),old_gold,alpha=1)
    b.block(displays,"VoltDisplay",(1,1,1),(x,.63,z),old_gold,alpha=1)

    for i,(x,z) in enumerate([(-65,-53),(-66,-16),(65,-29),(67,-62),(-68,52),(-14,-71),(16,-70),(76,42),(-77,2),(73,-4),(-67,-35)]):
        scrap_pile(b,root,(x,.35,z),100+i,10)
        if i%2==0:
            container_offset=6 if 0<x<20 else -6
            container(b,root,(x+container_offset,.36,z-5),10,5.8,5.5,(126+i*3,76,50),i*.38)
    for i,(x,z,scale) in enumerate([(-68,-68,1.65),(65,-67,1.62),(-66,-26,1.43),(67,-33,1.49),
                                      (-66,59,1.28),(62,60,1.34),(0,-73,1.22),(-27,-94,2.10),(35,-96,1.94)]):
        junk_heap(b,root,(x,.50,z),scale,924+i)
    hunt=b.folder(root,"Scrap Hunt shop")
    x,z=0,59
    b.block(hunt,"Rusted hopper", (22,6.3,7.8),(x,3.15,z+6),(135,87,52),"Metal",True)
    b.block(hunt,"Hopper lip",(23,.48,8.45),(x,6.51,z+6),old_gold,"Metal")
    for side in (-1,1):
        b.beam(hunt,"Hunt gate post",(x+side*10,.34,z),(x+side*10,9,z),1.0,rusty,solid=True)
        tire_stack(b,hunt,(x+side*7,.39,z+3),old_gold,3)
    hazard(b,hunt,(x,.44,z-3.1),17)
    b.sign(hunt,"Scrap Hunt sign",(x,8.72,z+.2),18,4.3,"SCRAP SPRINT","60s   •   FIND PARTS",0,(255,209,129))
    b.block(stations,"Hunt",(1,1,1),(x,2.23,z-1.8),old_gold,alpha=1)
    crane=b.folder(root,"Magnet crane")
    for x in (-13,13):
        b.beam(crane,"A-frame leg",(x,.4,-73),(x,23,-72),1.75,old_gold,solid=True)
        b.beam(crane,"A-frame brace",(x,.4,-80),(x,21,-72),.8,rusty)
    b.beam(crane,"Overhead crane",(-15,23,-72),(15,23,-72),1.37,old_gold)
    b.beam(crane,"Hoist jib",(0,23,-76),(0,24,-56),.92,rusty)
    b.beam(crane,"Magnet cable",(0,24,-59),(0,12.25,-59),.16,color_steel)
    b.cylinder(crane,"Salvage magnet",5.6,.62,(0,11.9,-59),old_gold,"Metal")
    wreck(b,crane,(0,9.47,-59),.36,(147,76,51),.83)
    b.sign(crane,"Yard sign",(0,17.2,-71.4),16,4.2,"BOLT BAY","SCRAP & SALVAGE",math.pi,(249,210,142))
    scrapyard_shed(b,root)
    winch_rig(b,root,(-25,.42,34),.44,.88)
    winch_rig(b,root,(19,.36,-68),-.3,1.17)
    for i,(x,z,wide,deep,height) in enumerate([(-37,47,15,9,.434),(37,43,16,8,.434),(-22,20,8,8,.283),
                                                 (13,39,8,7,.283),(2,-59,11,9,.374),(-72,37,9,12,.284),(72,32,8,8,.284)]):
        grease_marks(b,root,(x,height,z),wide,deep,1534+i,i*.28)
    for side in (-1,1):
        for z in (-51,-8,17,47):
            at=(side*14,.42,z)
            b.beam(root,"Yard work light pole",at,add(at,(0,7,0)),.29,color_steel,"CorrodedMetal",True)
            b.beam(root,"Lamp bracket",add(at,(0,6.9,0)),add(at,(-side*2,7.2,0)),.15,color_steel,"CorrodedMetal")
            site_lamp(b,root,add(at,(-side*2,7.04,0)),(250,204,132),18)

    return root


def dirt_sections(points,width,closed):
    sections=[]
    for i,at in enumerate(points):
        prev=points[(i-1)%len(points)] if closed or i>0 else points[i]
        nxt=points[(i+1)%len(points)] if closed or i<len(points)-1 else points[i]
        incoming=unit((at[0]-prev[0],0,at[2]-prev[2])) if prev!=at else unit((nxt[0]-at[0],0,nxt[2]-at[2]))
        outgoing=unit((nxt[0]-at[0],0,nxt[2]-at[2])) if nxt!=at else incoming
        tangent=unit(add(incoming,outgoing))
        normal=unit(cross(tangent,Y))
        correction=min(1.3,1/max(.78,normal[0]*(-outgoing[2])+normal[2]*outgoing[0]))
        sections.append((at,mul(normal,width*.5*correction)))
    return sections


def dirt_triangle(b,parent,label,a,p,c,color,solid):
    # Both wedges share the input triangle's plane. The next triangle reuses
    # the very same edge vertices, including at a course's closing seam.
    ab,ac,bc=sub(p,a),sub(c,a),sub(c,p)
    if length(ab)>max(length(ac),length(bc)):
        c,a=a,c
    elif length(ac)>max(length(ab),length(bc)):
        a,p=p,a
    ab,ac,bc=sub(p,a),sub(c,a),sub(c,p)
    normal=cross(ac,ab)
    if length(normal)<.001: return
    right=unit(normal)
    back=unit(bc)
    up=cross(back,right)
    height=abs(sum(u*v for u,v in zip(ab,up)))
    depth=abs(sum(u*v for u,v in zip(ab,back)))
    other_depth=abs(sum(u*v for u,v in zip(ac,back)))
    for start,end,n,heading,span in ((a,p,right,back,depth),(a,c,mul(right,-1),mul(back,-1),other_depth)):
        if span<.015: continue
        center=lerp(start,end,.5)
        b.part(parent,label,(.20,height,span),center,color,"Ground",solid=solid,
               frame=(center,n,up,heading),class_name="WedgePart")


def dirt_quad(b,parent,label,a,p,c,d,color,solid=True):
    dirt_triangle(b,parent,label,a,p,c,color,solid)
    dirt_triangle(b,parent,label,a,c,d,color,solid)


def dirt_ribbon(b,parent,points,width,color,closed=True,shoulders=True):
    sections=dirt_sections(points,width,closed)
    for i,(at,offset) in enumerate(sections if closed else sections[:-1]):
        nxt,leave=sections[(i+1)%len(sections)]
        left,right=add(at,offset),sub(at,offset)
        next_left,next_right=add(nxt,leave),sub(nxt,leave)
        varied=tuple(max(0,min(255,v+int(2.2*math.sin(i*.29)))) for v in color)
        dirt_quad(b,parent,"Packed dirt",left,right,next_right,next_left,varied)
        if not shoulders: continue
        shade=tuple(min(255,v+11) for v in color)
        for side in (-1,1):
            lip=add(at,mul(offset,side))
            next_lip=add(nxt,mul(leave,side))
            outside=add(lip,add(mul(unit(offset),5.5*side),(0,-1.35,0)))
            next_out=add(next_lip,add(mul(unit(leave),5.5*side),(0,-1.35,0)))
            dirt_quad(b,parent,"Dirt shoulder",lip,outside,next_out,next_lip,shade)


def rail_edges(layout):
    """Clip both fences at each fork. The kart solver uses the same segments."""
    paths=[(layout.samples,layout.data["width"],True)]
    if "cut" in layout.data:
        paths.append((layout.shortcut()[2],12,False))
    for pts,width,closed in paths:
        sections=dirt_sections(pts,width+10.4,closed)
        others=[]
        for other,w,loop in paths:
            if other is pts:continue
            for a,c in zip(other,other[1:]+other[:int(loop)]):
                dx,dz=c[0]-a[0],c[2]-a[2]
                others.append((a[0],a[2],dx,dz,1/(dx*dx+dz*dz),(w/2+5.17)**2))
        def exposed(pt):
            for x,z,dx,dz,inv,limit in others:
                u,v=pt[0]-x,pt[2]-z
                if abs(u)>42 or abs(v)>42:continue
                t=max(0,min(1,(u*dx+v*dz)*inv))
                if (u-t*dx)**2+(v-t*dz)**2<limit:return False
            return True
        for side in (-1,1):
            edge=[add(a,mul(off,side)) for a,off in sections]
            for i,(a,c) in enumerate(zip(edge,edge[1:]+edge[:int(closed)])):
                start,end=exposed(a),exposed(c)
                if not start and not end:continue
                if start!=end:
                    low,high=a,c
                    for _ in range(10):
                        mid=lerp(low,high,.5)
                        if exposed(mid)==start:low=mid
                        else:high=mid
                    if start:c=low
                    else:a=high
                if length(sub(a,c))>.08:yield a,c,i,side,closed

def barriers(b,path,layout):
    style=layout.data["style"]
    rail=b.folder(path,"Reclaimed crash rails")
    rust,post,band={
        "desert":((155,76,39),"Wood",(254,184,63)),
        "rail":((116,75,50),"Wood",(236,211,152)),
        "water":((128,80,59),"DiamondPlate",(103,215,194)),
        "hunt":((157,65,39),"Metal",(252,148,66)),
    }[style]
    ends=set()
    for a,c,i,side,main in rail_edges(layout):
        ends.symmetric_difference_update((a,c))
        f=unit(sub(c,a))
        origin=add(lerp(a,c,.5),(0,.29,0))
        b.part(rail,"Guard rail",(.38,1.08,length(sub(c,a))+.12),origin,
               rust if i%5 else (102,71,53),"CorrodedMetal",frame=facing(origin,f))
        if i%2==0 or not main:
            b.block(rail,"Sleeper post",(.56,3.34,.56),add(a,(0,-.58,0)),(79,63,49),post)
            b.block(rail,"Reflector",(.6,.23,.6),add(a,(0,1.02,0)),band,"Neon" if i%6==0 else "Metal")
        if style=="water" or i%4==0:
            b.beam(rail,"Salvaged top strip",add(a,(0,.88,0)),add(c,(0,.88,0)),.18,band,"Metal")

    # Tire bundles protect the ends where the two rail runs meet at a fork.
    while ends:
        a=min(ends)
        ends.remove(a)
        c=min(ends,key=lambda p:math.hypot(p[0]-a[0],p[2]-a[2]))
        ends.remove(c)
        assert math.hypot(a[0]-c[0],a[2]-c[2])<.6
        mid=lerp(a,c,.5)
        levels=math.ceil((abs(a[1]-c[1])+2.5)/.64)
        for j in range(levels):
            pt=(mid[0],min(a[1],c[1])-.8+.64*j,mid[2])
            b.cylinder(rail,"Fork cushion",2.35,.64,pt,band if j==levels-2 else (53,50,46),"Rubber")

def road(b,parent,layout):
    spec=layout.data
    path=b.folder(parent,"Road")
    width=spec["width"]
    dirt={"desert":(141,98,62),"rail":(127,99,70),"water":(126,107,78),"hunt":(147,106,67)}
    dirt_ribbon(b,path,layout.samples,width,dirt[spec["style"]])
    rng=random.Random(381+int(layout.total))
    for i in range(1,len(layout.samples)-2,3):
        at,forward,right=layout.at(layout.distances[i]/layout.total)
        for side in (-1,1):
            offset=rng.uniform(.4,2.1)
            on_edge=add(at,add(mul(right,side*(width*.5+offset)),(0,.07-offset*1.35/5.5,0)))
            scale=rng.uniform(.31,.77)
            b.part(path,"Exposed shoulder gravel",(scale,.20,scale*.81),on_edge,
                   rng.choice([(145,122,93),(174,143,101),(102,95,72)]),"Pebble",shape=0,frame=yaw_frame(on_edge,i*.53))

    for i in range(3,len(layout.samples)-2,7):
        fraction=layout.distances[i]/layout.total
        at,forward,right=layout.at(fraction)
        for side in (-1,1):
            if i%5==0:
                bank=add(at,mul(right,side*(width*.5+7.2)))
                for n in range(3):
                    p=add(bank,mul(forward,(n-1)*1.24))
                    ring=add(p,(0,-1.66,0))
                    b.cylinder(path,"Half-buried tire",1.4+rng.random()*.34,.42,ring,(58,53,43),"Plastic")
    barriers(b,path,layout)
    for i in range(5,len(layout.samples)-1,4):
        at,forward,right=layout.at(layout.distances[i]/layout.total)
        for side in (-1,1):
            p=add(at,add(mul(right,side*(2.63+.58*math.sin(i*.17))),(0,.128,0)))
            b.part(path,"Worn tire rut",(.48,.019,4.0),p,tuple(v-19 for v in dirt[spec["style"]]),
                   "Ground",frame=facing(p,forward))


def stunt_routes(b,parent,layout):
    spec=layout.data
    if "cut" in spec:
        _,_,path=layout.shortcut()
        detour=b.folder(parent,"Access road")
        dirt_ribbon(b,detour,path,12,(131,104,73),closed=False,shoulders=True)
        if spec["id"]=="Dustbowl":
            for i in (8,11,14,17):
                forward=unit(sub(path[i+1],path[i-1]))
                right=unit(cross(forward,Y))
                for side in (-1,1):
                    post=add(path[i],mul(right,11.6*side))
                    b.beam(detour,"Mine gantry",post,add(post,(0,7,0)),.72,(106,71,46),"Wood")
                b.beam(detour,"Mine cap",add(path[i],add(mul(right,12),(0,7,0))),
                       add(path[i],add(mul(right,-12),(0,7,0))),.9,(136,91,49),"Wood")
    for index,fraction in enumerate(layout.jumps(),1):
        ramp=b.folder(parent,"Ramp "+str(index))
        at,forward,right=layout.at(fraction)
        lead,lf,lr=layout.at(fraction-19/layout.total)
        yaw=math.atan2(-lf[0],-lf[2])+math.pi
        for side in (-1,1):
            sign=add(lead,add(mul(lr,(spec["width"]*.5+1.7)*side),(0,2.9,0)))
            b.sign(ramp,"Ramp warning",sign,6.3,3.1,"JUMP","KEEP SPEED",yaw,(255,201,90),140)
        for side in (-1,1):
            lip=add(at,add(mul(right,side*(spec["width"]*.5-1)),(0,.27,0)))
            b.part(ramp,"Launch reflector",(1.12,.13,2.3),lip,(239,191,99),"Wood",frame=facing(lip,forward))

def gate(b,parent,layout):
    data=layout.data
    center,forward,right=layout.at(0)
    tint=tuple(data["color"])
    side=data["width"]*.5+5.8
    posts=[add(center,mul(right,k*side)) for k in (-1,1)]
    for at in posts:
        b.block(parent,"Start tower",(2.3,9.4,2.2),add(at,(0,3.71,0)),PALETTE["navy"],"Metal",True)
        b.block(parent,"Start accent",(2.37,.51,2.27),add(at,(0,7.55,0)),tint,"Neon")
    b.beam(parent,"Start span",add(posts[0],(0,8.15,0)),add(posts[1],(0,8.15,0)),.85,PALETTE["navy"])
    yaw=math.atan2(-forward[0],-forward[2])+math.pi
    b.sign(parent,"Track title",add(center,(0,10.14,0)),20,4.30,data["name"].upper(),data["tag"],yaw,tint)
    for i in range(12):
        for row in range(2):
            at=add(center,add(mul(right,(i-5.5)*data["width"]/12),mul(forward,row*.82-.40)))
            at=add(at,(0,.19,0))
            b.part(parent,"Grid checker",(data["width"]/12,.045,.83),at,PALETTE["white"] if (row+i)%2==0 else PALETTE["navy"],frame=facing(at,forward))
    for i in range(3):
        at=add(center,add(mul(right,(i-1)*1.19),(0,7.63,0)))
        b.block(parent,"Signal light",(.79,.52,.37),at,(250,146+25*i,71),"Neon",yaw=yaw)

def decorations(b,parent,layout):
    spec=layout.data
    style=spec["style"]
    mark=b.folder(parent,"Course Props")
    origin=tuple(spec["origin"])
    def near_road(p,radius):
        return any(math.hypot(p[0]-q[0],p[2]-q[2])<radius+spec["width"]*.5 for q in layout.samples+(layout.shortcut()[2] if "cut" in spec else []))
    rng=random.Random({"desert":4137,"rail":340,"water":481,"hunt":122}[style])
    color=tuple(spec["color"])
    floor=-6
    if style=="hunt":
        for i,(dx,dz) in enumerate([(-72,-64),(31,-49),(-70,52),(95,-22)]):
            at=add(origin,(dx,0,dz))
            if near_road(at,24):continue
            winch_rig(b,mark,at,.7*i,1.35)
            for level in range(3):
                wreck(b,mark,add(at,(13,1+level*3.1,3)),.17*level,[(144,71,48),(71,117,107),(196,147,65)][level],1.25)
    if style=="water":
        for j in range(6):
            p=add(origin,(-46+j*15,1,12))
            b.block(mark,"Floodgate pier",(3.4,14,9),p,(141,162,161),"Concrete",True)
            b.block(mark,"Floodgate cap",(5,1.1,10),add(p,(0,7.08,0)),PALETTE["blue"],"Metal")
        for j in range(5):
            a=add(origin,(-38.5+j*15,-1,13))
            b.block(mark,"Overflow panel",(12.7,4.9,.62),a,(115,197,225),"Glass",alpha=.31)
        b.sign(mark,"Overflow sign",add(origin,(0,10,19)),18,4,"FLOOD CONTROL","KEEP CLEAR",math.pi,PALETTE["blue"])
    if style=="desert":
        for i in range(23):
            theta=(i/23)*math.tau
            r=rng.uniform(275,308)
            x,z=math.cos(theta)*r,math.sin(theta)*r
            base=add(origin,(x,floor-1,z))
            if near_road(base,17): continue
            spread=rng.uniform(6,13)
            for h in range(rng.randint(2,4)):
                w=max(3.8, spread-h*1.7)
                at=add(base,(rng.uniform(-1.9,1.9),h*4.1+2.5,rng.uniform(-1.9,1.9)))
                tone=(180+h*10+rng.randint(0,12),103+h*12,66+h*7)
                b.block(mark,"Layered canyon rock",(w*1.46,4.5,w*1.21),at,tone,"Slate",True,rng.uniform(-1,1))
        for x,z in [(-37,24),(42,-39),(-23,-25)]:
            o=add(origin,(x,floor,z))
            for dx in (-3,3):
                b.beam(mark,"Mining rig leg",add(o,(dx,0,0)),add(o,(dx*.74,17,-1)),.67,(105,78,76))
                b.beam(mark,"Mining rig brace",add(o,(dx,1,0)),add(o,(-dx*.65,14,-1)),.39,(144,97,74))
            b.beam(mark,"Mining rig boom",add(o,(-4,17,-1)),add(o,(10,19,-1)),.65,PALETTE["orange"])
            b.beam(mark,"Mining hoist",add(o,(7,18,-1)),add(o,(7,10,-1)),.13,PALETTE["navy"])
    if style=="rail":
        for dz in (-137,76,151):
            for side in (-1,1):
                center=add(origin,(0,floor+.12,dz+side*5.2))
                b.block(mark,"Retired freight siding",(342,.34,.53),center,(101,68,52),"Metal")
            for x in range(-166,167,7):
                b.block(mark,"Weathered rail tie",(1.4,.23,13.8),add(origin,(x,floor+.025,dz)),(108,77,47),"Wood")
        for i in range(18):
            x=-203+(i%5)*85
            z=-99+(i//5)*64
            yaw=0 if i%2 else math.pi/2
            at=add(origin,(x,floor,z))
            if near_road(at,18): continue
            _,right,_,back=yaw_frame(at,yaw)
            for side in (-1,1):
                rail=add(at,mul(right,side*4.4))
                b.block(mark,"Rusty running rail",(.59,.48,29),add(rail,(0,.32,0)),(105,67,51),"Metal",yaw=yaw)
            for sleeper in range(-12,13,3):
                b.block(mark,"Rail sleeper",(12,.26,.84),add(at,add(mul(back,sleeper),(0,.17,0))),(100,73,50),"Wood",yaw=yaw)
            for side in (-1,1):
                p=add(at,mul(back,side*9))
                tire_stack(b,mark,p,(101,89,66),2)
            container(b,mark,add(at,(0,2.6,0)),25,9.9,7.7,[(139,73,49),(104,125,94),(163,105,65)][i%3],yaw)
            b.block(mark,"Freight wagon underframe",(10.2,.71,26),add(at,(0,2.2,0)),(64,59,49),"Metal",yaw=yaw)
    if style=="water":
        for x,z,az in [(-75,-47,.2),(109,51,-.5),(10,-60,.5),(149,-48,.33)]:
            center=add(origin,(x,floor,z))
            if near_road(center,31): continue
            _,right,_,back=yaw_frame(center,az)
            b.block(mark,"Salvage barge hull",(25,3.9,54),add(center,(0,2.4,0)),(110,74,60),"Metal",yaw=az)
            for side in (-1,1):
                rail=add(center,add(mul(right,side*11),(0,5,0)))
                b.block(mark,"Barge gunwale",(1.4,1.75,51),rail,(146,102,62),"Metal",yaw=az)
            for j in range(3):
                wreck(b,mark,add(center,add(mul(back,(j-1)*12),(0,4.7,0))),az+j*.16,(115+j*13,91,64),1.1)
    if "cut" in spec:
        _,_,branch=layout.shortcut()
    else:
        branch=[]
    # Leave passing space around the branch as well as the main road.
    used=[]
    for i in range(52):
        for side in (-1,1):
            t=(i+.4)/52
            at,_,right=layout.at(t,side*(spec["width"]/2+rng.uniform(31,51)))
            if min(math.hypot(at[0]-p[0],at[2]-p[2]) for p in layout.samples+branch)<spec["width"]*.5+29: continue
            if any(math.hypot(at[0]-p[0],at[2]-p[2])<27 for p in used):continue
            used.append(at)
            height=at[1]+rng.uniform(13,36)+6*math.sin(i*.5)
            yaw=math.atan2(side*right[0],side*right[2])
            scrap_bank(b,mark,(at[0],-9,at[2]),yaw,rng.uniform(17,23),height+9,21,rng,True,style)
    if style!="hunt":
        portion={"desert":.31,"rail":.52,"water":.22}[style]
        at,heading,right=layout.at(portion)
        service_gantry(b,mark,at,heading,right,spec["width"],style)
        at,heading,_=layout.at(portion,(spec["width"]*.5+14.7)*(-1 if style=="water" else 1))
        winch_rig(b,mark,add(at,(0,-3,0)),math.atan2(-heading[0],-heading[2]),1.35)
    for i in range(1,25):
        fraction=(i*.0417+.022)%1
        off=(-1 if i%2 else 1)*(spec["width"]/2+7.6)
        at,forward,right=layout.at(fraction,off)
        lamp=add(at,(0,3.9,0))
        b.beam(mark,"Course pole",add(at,(0,-3.9,0)),lamp,.24,PALETTE["navy"],solid=True)
        b.block(mark,"Track lantern",(1.1,.36,.88),add(lamp,(0,.24,0)),(244,190,109),"Glass")
        if i%3==0:
            _,upcoming,_=layout.at(fraction+38/layout.total)
            bend=sum(a*v for a,v in zip(right,upcoming))
            if abs(bend)<.19:continue
            yaw=math.atan2(-forward[0],-forward[2])+math.pi
            b.sign(mark,"Corner marker",add(at,(0,2.45,0)),5.2,2.15,"> > >" if bend>0 else "< < <",yaw=yaw,accent=color,distance=110)

def pickups(b,parent,layout):
    data=layout.data
    accents=b.folder(parent,"Boosts")
    loot=b.folder(parent,"ScrapMarkers")
    for index,p in enumerate(data["boosts"],1):
        at,forward,right=layout.at(p)
        frame=facing(add(at,(0,.22,0)),forward)
        b.part(accents,f"Boost {index}",(12.0,.06,11.0),at,(47,132,126),"Plastic",frame=frame)
        for z in (-3.2,0,3.2):
            for side in (-1,1):
                a=add(at,add(mul(forward,z-1.00),mul(right,side*4.7)))
                c=add(at,add(mul(forward,z+.93),mul(right,side*.2)))
                a,c=add(a,(0,.31,0)),add(c,(0,.31,0))
                b.beam(accents,"Boost chevron",a,c,.18,(141,255,213),"Neon")
    for index,p in enumerate(data["scrap"],1):
        side=-1 if index%2 else 1
        at,forward,right=layout.at(p,side*3.8)
        yaw=math.atan2(-forward[0],-forward[2])
        pack=b.folder(loot,f"Scrap {index}")
        b.cylinder(pack,"Pickup halo",2.48,.07,add(at,(0,.23,0)),(245,185,88),"Neon")
        b.block(pack,"Scrap gear",(1.22,.22,1.19),add(at,(0,1.10,0)),(242,195,95),"Metal",yaw=yaw+.3)
        b.block(pack,"Scrap tooth",(1.65,.20,.49),add(at,(0,1.10,0)),(249,212,116),"Metal",yaw=yaw)
        b.block(pack,"Scrap center",(.39,.28,.39),add(at,(0,1.22,0)),PALETTE["dark"])

def lua_str(value): return json.dumps(value,ensure_ascii=False)

def write_layouts(layouts):
    target=HERE / "src/shared/TracksData.luau"
    lines=["-- Generated from tracks.json by package.py.","return {"]
    for layout in layouts:
        d=layout.data
        lines.append(f"    {d['id']} = {{")
        for field in ["id","name","tag","description","style"]:
            lines.append(f"        {field}={lua_str(d[field])},")
        for field in ["width","laps","splits"]: lines.append(f"        {field}={d[field]},")
        lines.append("        color=Color3.fromRGB("+",".join(map(str,d["color"]))+"),")
        for field in ["boosts","scrap"]: lines.append(f"        {field}={{"+",".join(map(str,d[field]))+"},")
        lines.append("        jumps={"+",".join(f"{x:.8f}" for x in layout.jumps())+"},")
        if "cut" in d:
            start,end,shortcut=layout.shortcut()
            lines.append(f"        shortcut={{enter={start:.8f},exit={end:.8f},samples={{")
            for at in shortcut:
                lines.append("            Vector3.new("+",".join(f"{t:.5f}" for t in at)+"),")
            lines.append("        }},")
        if "mods" in d:
            lines.append("        mods={")
            for fraction,lane,part,tier in d["mods"]:
                lines.append(f'            {{fraction={fraction},lane={lane},id="{part}",tier={tier}}},')
            lines.append("        },")
        lines.append("        rails={")
        for a,c,_,_,_ in rail_edges(layout):
            lines.append("            {"+",".join(f"{n:.4f}" for n in (a[0],a[2],c[0],c[2]))+"},")
        lines.append("        },")
        lines.append("        samples={")
        for at in layout.samples: lines.append("            Vector3.new("+",".join(f"{t:.5f}" for t in at)+"),")
        lines += ["        },","    },"]
    lines.append("}")
    target.write_text("\n".join(lines)+"\n")

HEIGHT_CHARS="0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
VOXEL=4


def ground_data(layout):
    style=layout.data["style"]
    main=layout.samples+[layout.samples[0]]
    paths=[(main,layout.data["width"]*.5)]
    if "cut" in layout.data:
        _,_,branch=layout.shortcut()
        paths.append((branch,6))
    min_x=math.floor((min(p[0] for p in main)-75)/VOXEL)*VOXEL
    max_x=math.ceil((max(p[0] for p in main)+75)/VOXEL)*VOXEL
    min_z=math.floor((min(p[2] for p in main)-75)/VOXEL)*VOXEL
    max_z=math.ceil((max(p[2] for p in main)+75)/VOXEL)*VOXEL
    buckets={}
    cell=36
    for points,width in paths:
        for a,c in zip(points,points[1:]):
            ax,ay,az=a
            dx,dy,dz=sub(c,a)
            reach=width+75
            segment=(ax,ay,az,dx,dy,dz,1/(dx*dx+dz*dz),width)
            low_x,high_x=math.floor((min(ax,c[0])-reach)/cell),math.floor((max(ax,c[0])+reach)/cell)
            low_z,high_z=math.floor((min(az,c[2])-reach)/cell),math.floor((max(az,c[2])+reach)/cell)
            for ix in range(low_x,high_x+1):
                for iz in range(low_z,high_z+1):
                    buckets.setdefault((ix,iz),[]).append(segment)
    ox,_,oz=layout.data["origin"]
    rows=[]
    fixed=set()
    for x in range(min_x,max_x,VOXEL):
        wx=x+VOXEL*.5
        row=[]
        for z in range(min_z,max_z,VOXEL):
            wz=z+VOXEL*.5
            nx,nz=wx-ox,wz-oz
            ripple=math.sin(nx*.057+nz*.038)*math.cos(nz*.062-nx*.017)
            swell=math.sin(nx*.017+nz*.023)+math.sin(nz*.019-nx*.015)
            rim=min(wx-min_x,max_x-wx,wz-min_z,max_z-wz)
            falloff=min(1,rim/27)
            basin=style=="water" and (nx/175)**2+(nz/131)**2<1
            floor=-8.5 if basin else -2.8
            bed=-10.7+(floor+10.7+swell*2.3+ripple*1.8)*falloff
            best=math.inf
            shelf=bed
            protected=math.inf
            for ax,ay,az,dx,dy,dz,inv,width in buckets.get((math.floor(wx/cell),math.floor(wz/cell)),()):
                t=max(0,min(1,((wx-ax)*dx+(wz-az)*dz)*inv))
                dist=math.hypot(wx-ax-dx*t,wz-az-dz*t)-width
                elevation=ay+dy*t
                if dist<=4.5:
                    protected=min(protected,elevation-2.23-(max(0,dist)*.08))
                if dist>=best: continue
                best=dist
                bank=elevation-1.67+min(9,max(0,dist-4))*.12*(1+ripple*.25)
                turn=max(0,min(1,(dist-12)/59))
                smooth=turn*turn*(3-2*turn)
                shelf=bank+(bed-bank)*smooth
            if best<=5.5: fixed.add((len(rows),len(row)))
            row.append(min(shelf,protected))
        rows.append(row)
    # Where neighboring switchbacks compete for the same ground, the closest
    # segment can change abruptly. Diffuse the slopes between fixed roadbeds.
    active=[(i,j) for i in range(1,len(rows)-1) for j in range(1,len(rows[0])-1)
            if (i,j) not in fixed]
    for _ in range(18):
        for i,j in active:
            row=rows[i]
            row[j]=(rows[i-1][j]+rows[i+1][j]+row[j-1]+row[j+1]+row[j]*2)/6
    rows=["".join(HEIGHT_CHARS[max(0,min(63,math.floor(y)+12))] for y in row) for row in rows]
    return min_x,min_z,rows


def write_ground(layouts):
    target=HERE/"src/server/GroundData.luau"
    lines=["-- Generated voxel heights. Edit the course layout and rerun package.py.","return {"]
    for layout in layouts:
        x,z,rows=ground_data(layout)
        spec=layout.data
        ox,_,oz=spec["origin"]
        lines.append(f'    {{x={x},z={z},ox={ox},oz={oz},style="{spec["style"]}",rows={{')
        lines.extend(f'        "{row}",' for row in rows)
        lines.append("    }},")
    lines.append("}")
    target.write_text("\n".join(lines)+"\n")


def landscape(b,world):
    scene=b.folder(world,"Breaker districts")
    b.block(scene,"Desert basin",(2048,7,2048),(0,-14.5,110),(153,110,72),"Sand",True)
    for x,z in [(-1698,110),(1698,110),(0,1814),(0,-1594),(-1698,-1594),(1698,-1594),(-1698,1814),(1698,1814)]:
        b.block(scene,"Outer dusty plain",(1360,7,1360),(x,-14.55,z),(156,115,78),"Sand",True)
    for name,x,z,radius,seed in [
        ("Bolt Bay breakers",0,0,195,41),("Canyon tailings",-920,30,407,42),
        ("Freight salvage",920,-10,407,43),("Scrap docks",0,940,393,44),
        ("Impound yard",0,-940,315,45),("Derby scrapyard",0,1740,162,46)]:
        skyline(b,b.folder(scene,name),x,z,radius,seed,59 if seed in (41,46) else 83,121)
    # The strip shares its northern skyline with the docks and eastern edge with the derby.
    rng=random.Random(386)
    g=b.folder(scene,"Dragway breakers")
    for i in range(15):
        z=1320+i*48
        scrap_bank(b,g,(-353,-11,z),-math.pi/2,49,rng.uniform(55,95),52,rng)
        if z<1580 or z>1900:
            scrap_bank(b,g,(-107,-11,z),math.pi/2,49,rng.uniform(55,95),52,rng)
    for i in range(6):
        scrap_bank(b,g,(-355+i*49,-11,2030),0,50,rng.uniform(60,98),53,rng)


def district(b,track,layout):
    """Silhouette and trackside detail, with the same clearance for shortcuts."""
    spec=layout.data
    style=spec["style"]
    points=layout.samples+(layout.shortcut()[2] if "cut" in spec else [])
    x=spec["origin"][0]
    z=min(p[2] for p in points)-84
    if style=="water":  # put the beacon on the far shore
        z=max(p[2] for p in points)+70
    title,tag,paint={
        "water":("TIDELOCK","PUMP STATION   /   03",(52,124,131)),
        "rail":("RUST LINE","FREIGHT & FOUNDRY",(124,148,114)),
        "desert":("RED MESA","ORE CRUSHING   /   01",(204,91,41)),
        "hunt":("PICK & PULL","END OF LIFE VEHICLES",(204,151,54)),
    }[style]
    g=b.folder(track,title)
    rust=(145,68,41); iron=(49,54,55); ivory=(255,224,151)
    def at(a,y,c):return (x+a,y,z+c)
    def panel(n,size,a,y,c,col,mat="Metal",yaw=0):
        return b.block(g,n,size,at(a,y,c),col,mat,yaw=yaw)
    def beam(a,d,t,col):
        b.beam(g,"Truss",at(*a),at(*d),t,col)
    panel("Concrete quay",(116,14,44),0,-5,0,(112,99,86),"Concrete")
    for k in (-1,1):
        panel("Corrugated works",(68,23,1),0,13,k*12,paint,"CorrodedMetal")
        panel("End wall",(1,23,25),k*34,13,0,iron,"DiamondPlate")
        for j in range(-32,33,4):
            panel("Standing seam",(.38,22,.42),j,13,k*12.56,iron)
            panel("Clerestory",(3.4,3,.24),j,19,k*12.6,ivory if j%12 else iron,"Neon" if j%12 else "Glass")
        for j in (-21,0,21):
            panel("Shutter",(13,12,.6),j,8,k*13,iron,"DiamondPlate")
            for h in range(4,15,2):
                panel("Galvanized slat",(13,.24,.3),j,h,k*13.4,(115,111,99))
            panel("Loading lamp",(6,.34,.6),j,15,k*13.6,ivory,"Neon")
        b.sign(g,"Maker mark",at(0,29,k*10),40,9,title,tag,math.pi if k==1 else 0,ivory,420)
        for j in (-17,17):panel("Marquee post",(.74,8,.72),j,28,k*9.5,iron)
    panel("Roof",(72,1.1,29),0,25,0,iron,"CorrodedMetal")
    if style=="water":
        for i in range(8):
            b.cylinder(g,"Beacon drum",16-i*.85,6,at(44,5+i*6,0),rust if i%2 else ivory,"Concrete")
        for h in (50,59): b.cylinder(g,"Lantern deck",15,1,at(44,h,0),iron,"DiamondPlate")
        b.cylinder(g,"Fresnel lens",9,8,at(44,54.5,0),ivory,"Neon")
        for j in range(8):
            a=j*math.pi/4
            panel("Lens mullion",(.52,9,.52),44+5*math.sin(a),54.5,5*math.cos(a),iron)
        b.cylinder(g,"Beacon cap",10,3,at(44,61,0),rust,"Metal")
        for j in (-22,0,22):
            b.cylinder(g,"Water tank",16,12,at(j,31,0),paint,"CorrodedMetal")
            for h in (27,35,37):b.cylinder(g,"Tank band",16.6,.6,at(j,h,0),iron,"Metal")
    elif style=="rail":
        for j in (-44,43):
            b.cylinder(g,"Kiln stack",9,54,at(j,29,0),rust,"Brick")
            for h in range(38,56,6):b.cylinder(g,"Stack band",9.3,2,at(j,h,0),ivory,"Concrete")
            b.cylinder(g,"Stack rim",10,1,at(j,56,0),iron,"Metal")
            b.cylinder(g,"Signal",1,.9,at(j,57,0),(255,75,37),"Neon")
        for i in range(4):
            j=-39+i*26
            panel("Boxcar",(24,8,7),j,8,18,[paint,rust,iron,paint][i],"CorrodedMetal")
            panel("Freight door",(9,7,.4),j,8,21.6,iron,"DiamondPlate")
            for k in (-1,1):panel("Truck",(5,2,6),j+k*8,3,18,iron)
        panel("Siding",(110,.3,6),0,2.1,18,iron)
    elif style=="desert":
        for j in (-47,46):
            for k in (-1,1):
                beam((j+k*7,2,0),(j+k*4,46,0),1.8,iron)
                for h in range(4,40,9):beam((j+k*5,h,0),(j-k*5,h+9,0),.82,rust)
            for i in range(5):panel("Ore hopper",(10+i*3,3,12+i*2),j,41+i*3,0,paint if i%2 else rust,"CorrodedMetal")
            beam((j,39,0),(0,26,0),3,iron)
            beam((j,42,0),(0,29,0),.7,ivory)
    else:
        for j in (-45,45):
            panel("Crane mast",(4,45,5),j,24,0,paint,"DiamondPlate")
            panel("Crane cabin",(10,8,7),j,42,4,paint)
            panel("Cab glass",(8,5,1),j,42,7.6,iron,"Glass")
        for h in (46,53):panel("Bridge rail",(104,2,5),0,h,0,paint)
        for j in range(-50,50,10):beam((j,46,0),(j+10,53,0),.9,iron)
        for j in (-23,23):
            beam((j,46,0),(j,38,0),.36,iron)
            b.cylinder(g,"Magnet",12,2,at(j,37,0),rust,"Metal")
            wreck(b,g,at(j,32,0),.36,paint,1.25)
    def clear(p):
        return min(math.hypot(p[0]-q[0],p[2]-q[2]) for q in points)
    assert clear((x,0,z))>65
    for i in range(12):
        side=(-1)**i
        p,f,right=layout.at((i+.5)/12,side*(spec["width"]/2+12))
        if clear(p)<spec["width"]/2+10:continue
        yaw=math.atan2(-f[0],-f[2])
        for k in (-1,1):
            b.block(g,"Salvaged guardrail post",(.58,7,.58),add(add(p,mul(f,k*4)),(0,-1,0)),iron,"CorrodedMetal",yaw=yaw)
        for h in (1,2):
            b.block(g,"District guardrail",(.48,.83,11),add(p,(0,h,0)),paint if h==2 else iron,"DiamondPlate",yaw=yaw)
        for k in (-4,0,4):
            b.block(g,"Reflector",(.55,.47,.7),add(add(p,mul(f,k)),(0,2,0)),ivory,"Neon",yaw=yaw)

def event_yards(b,scenery):
    ring=b.folder(scenery,"The Breaker • demolition derby")
    asphalt=(61,56,50)
    orange=(214,104,42)
    iron=(66,72,73)
    ivory=(246,208,144)
    b.block(ring,"Breaker apron",(140,2,140),(0,4,1740),asphalt,"Asphalt",True)
    for i in range(48):
        a=i*math.tau/48
        for radius in (17,48):
            b.block(ring,"Scuffed ring",(radius*.123,.04,.44),(math.sin(a)*radius,5.035,1740+math.cos(a)*radius),ivory,"Ground",yaw=a)
    for side in (-1,1):
        for j in range(-60,61,12):
            for x,z,yaw in ((side*66,j,0),(j,side*66,math.pi/2)):
                b.block(ring,"Impact block",(4,4,11.9),(x,7,1740+z),orange if j%24 else iron,"Concrete",True,yaw)
                b.block(ring,"Warning tape",(4.1,.55,11.95),(x,8.3,1740+z),ivory,"Metal",yaw=yaw)
            if j%24:
                tire_stack(b,ring,(side*69,5,1740+j),iron,4)
                wreck(b,ring,(j,6,1740+side*75),.34,orange,1.3)
        b.sign(ring,"Derby board",(0,15,1740+side*67),42,9,"THE BREAKER","LAST ENGINE RUNNING",math.pi if side<0 else 0,ivory)
        for k in (-1,1):
            x,z=side*65,1740+k*65
            b.block(ring,"Tower",(2,27,2),(x,18,z),iron,"DiamondPlate")
            for offset in (-3,0,3):
                b.block(ring,"Floodlight",(2.8,2,2),(x+offset,31,z),ivory,"Neon")
        # Banked salvage stands behind the impact blocks.
        for j in range(6):
            x=side*(77+j*3)
            b.block(ring,"Bleacher riser",(3,16+j*2,98),(x,j-1,1740),iron,"Concrete")
            b.block(ring,"Bench",(2.4,.5,98),(x,7.25+j*2,1740),orange if j%2 else ivory,"Wood")
        for j in range(-48,49,16):
            b.beam(ring,"Awning column",(side*95,2,1740+j),(side*95,29,1740+j),1,iron)
            b.beam(ring,"Bracket",(side*95,19,1740+j),(side*78,29,1740+j),.65,orange)
            b.block(ring,"Tin canopy",(23,.65,15.8),(side*85,29,1740+j),iron if j%32 else orange,"CorrodedMetal")
        for j in (-34,0,34):
            b.sign(ring,"Sponsor",(side*71,11,1740+j),22,5,("AXEL'S AUTO","THE BREAKER","BOLT BAY")[j//34+1],"SALVAGE   /   REBUILD",side*math.pi/2,ivory)
    drag=b.folder(scenery,"Rivet Run • drag strip")
    b.block(drag,"Launch straight",(40,2,700),(-230,4,1640),asphalt,"Asphalt",True)
    for i in range(66):
        z=1960-i*10
        b.block(drag,"Divider",(.45,.03,5),(-230,5.04,z),ivory)
        for side in (-1,1):
            x=-230+side*16
            b.block(drag,"Strip wall",(1,2,10),(x,6,z),iron if i%2 else orange,"Concrete",True)
            if i%5==0:
                b.block(drag,"Lamp post",(.45,14,.45),(x,12,z),iron,"Metal")
                b.block(drag,"Track light",(3,.5,1),(x,19,z),ivory,"Neon")
                container(b,drag,(x+side*13,5,z),23,8,9,iron if i%2 else orange,0)
    for i in range(1,6):
        for side in (-1,1):
            z=1940-i*100
            x=-230+side*19
            b.block(drag,"Distance post",(.7,8,.7),(x,9,z),iron,"Metal")
            b.sign(drag,"Distance marker",(x,12,z),8,3,str(600-100*i),"TO FINISH",math.pi,ivory)
    for side in (-1,1):
        for lane in (-1,1):
            for j in range(9):
                b.block(drag,"Scuffed racing line",(.84,.012,46),(-230+side*6+lane*2,5.014,1890-j*62),(47+j,44+j,40+j),"Rubber",yaw=.004*math.sin(j),alpha=.32)
        for z in (1885,1375):
            x=-230+side*43
            b.block(drag,"Control tower",(14,31,18),(x,5,z),iron,"Brick")
            b.block(drag,"Timing booth",(17,7,21),(x,24,z),orange,"CorrodedMetal")
            b.block(drag,"Timing glass",(17.3,3.5,21.3),(x,25,z),(53,86,97),"Glass")
            b.block(drag,"Roof",(19,.7,23),(x,28,z),iron,"DiamondPlate")
            b.block(drag,"Antenna",(.34,9,.34),(x,32,z),ivory,"Metal")
            b.block(drag,"Beacon",(.72,.8,.72),(x,36.6,z),(255,63,27),"Neon")
    for z,title,detail in ((1940,"RIVET RUN","600 STUDS   /   LAUNCH"),(1340,"FINISH","BOLT BAY TIMING CO.")):
        for k in (-1,1):
            b.block(drag,"Timing tower",(1.4,17,2),(-230+14*k,13,z),orange,"DiamondPlate")
            b.block(drag,"Burnout marks",(2,.026,24),(-230+k*6,5.02,z+2),(34,31,32),"Rubber")
        b.sign(drag,"Track sign",(-230,19,z),29,6,title,detail,math.pi,ivory)
        for i in range(28):
            for j in range(2):
                b.block(drag,"Checker",(1,.04,1),(-243.5+i,5.07,z+j),ivory if (i+j)%2 else iron)

def make_world(b,layouts):
    ws=b.obj(b.doc,"Workspace","Workspace")
    property(b.prop(ws),"bool","StreamingEnabled",False)
    scenery=b.folder(ws,"JunkyardWorld")
    landscape(b,scenery)
    lobby(b,scenery,ws)
    event_yards(b,scenery)
    track_root=b.folder(scenery,"Tracks")
    for layout in layouts:
        track=b.folder(track_root,layout.data["id"])
        road(b,track,layout)
        gate(b,track,layout)
        district(b,track,layout)
        decorations(b,track,layout)
        pickups(b,track,layout)
        stunt_routes(b,track,layout)
    return ws

def make_scripts(b):
    lighting=b.obj(b.doc,"Lighting","Lighting")
    lp=b.prop(lighting)
    property(lp,"float","ClockTime",16.1)
    property(lp,"float","Brightness",2.25)
    property(lp,"float","EnvironmentDiffuseScale",.62)
    property(lp,"float","EnvironmentSpecularScale",.42)
    property(lp,"bool","GlobalShadows",True)
    for name,col in (("Ambient",(.41,.37,.32)),("OutdoorAmbient",(.60,.57,.49))):
        group_prop(lp,"Color3",name,("R","G","B"),col)
    atm=b.obj(lighting,"Atmosphere","Soft sky")
    property(b.prop(atm),"float","Density",.225)
    property(b.prop(atm),"float","Haze",.94)
    group_prop(b.prop(atm),"Color3","Color",("R","G","B"),(.91,.87,.81))
    grade=b.obj(lighting,"ColorCorrectionEffect","Salvage daylight")
    property(b.prop(grade),"float","Contrast",.065)
    property(b.prop(grade),"float","Saturation",-.075)
    group_prop(b.prop(grade),"Color3","TintColor",("R","G","B"),(1,.978,.93))
    bloom=b.obj(lighting,"BloomEffect","Track lights")
    for name,value in (("Intensity",.12),("Threshold",1.28),("Size",18)):
        property(b.prop(bloom),"float",name,value)
    rep=b.obj(b.doc,"ReplicatedStorage","ReplicatedStorage")
    modules=b.folder(rep,"Junkyard")
    for name in ("Action","State","Drive","Cue","Poses"):
        b.obj(modules,"UnreliableRemoteEvent" if name in {"Drive","Poses"} else "RemoteEvent",name)
    b.obj(modules,"RemoteFunction","GetState")
    server=b.obj(b.doc,"ServerScriptService","ServerScriptService")
    starter=b.obj(b.doc,"StarterPlayer","StarterPlayer")
    clients=b.obj(starter,"StarterPlayerScripts","StarterPlayerScripts")
    for folder,parent in (("shared",modules),("server",server),("client",clients)):
        for f in sorted((HERE / "src" / folder).glob("*.luau")):
            name=f.stem
            class_name="Script" if name=="Main" else "LocalScript" if folder=="client" and name=="Client" else "ModuleScript"
            item=b.obj(parent,class_name,name)
            property(b.prop(item),"ProtectedString","Source",f.read_text())

def main():
    parser=argparse.ArgumentParser(description="Build the Junkyard Racers Roblox Studio place.")
    parser.add_argument("--output",type=Path,default=Path.cwd()/"outputs",help="Directory for the generated place file")
    parser.add_argument("--filename",default="Iron-Hollow.rbxlx",help="Name of the generated Roblox place")
    args=parser.parse_args()
    output_dir=args.output
    output_dir.mkdir(parents=True,exist_ok=True)
    layout=[Layout.from_data(d) for d in TRACKS]
    write_layouts(layout)
    write_ground(layout)
    b=Builder()
    make_world(b,layout)
    make_scripts(b)
    output=output_dir / args.filename
    ET.ElementTree(b.doc).write(output,encoding="utf-8",xml_declaration=True)
    for l in layout: print(f"{l.data['name']}: {l.total:.0f} studs, {len(l.samples)} road sections")
    print(f"{b.counter} instances; {output.stat().st_size:,} bytes")

if __name__=="__main__":
    main()

