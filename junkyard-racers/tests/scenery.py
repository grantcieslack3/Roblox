import sys,math
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from package import Builder,Layout,TRACKS,district
for spec in TRACKS:
    layout=Layout.from_data(spec)
    points=layout.samples+(layout.shortcut()[2] if "cut" in spec else [])
    b=Builder()
    district(b,b.doc,layout)
    margin=999
    for obj in b.doc.iter("Item"):
        if obj.get("class")!="Part":continue
        prop=obj.find("Properties")
        cf=prop.find("CoordinateFrame")
        dims=prop.find("Vector3")
        x,z=[float(cf.find(k).text) for k in "XZ"]
        ext=[float(dims.find(k).text) for k in "XYZ"]
        rx,rz=[.5*sum(abs(float(cf.find(f"R{i}{j}").text))*ext[j] for j in range(3)) for i in (0,2)]
        clearance=min(math.hypot(max(0,abs(x-a)-rx),max(0,abs(z-c)-rz)) for a,_,c in points)-spec["width"]/2
        margin=min(margin,clearance)
        assert clearance>0,(obj.find("Properties/string").text,clearance)
    print(spec["name"],"minimum sampled margin",round(margin,2))

from package import road,rail_edges,dirt_sections,add,mul,landscape,decorations

def grades(path,width,closed):
    sections=dirt_sections(path,width,closed)
    for side in (-1,1):
        edge=[add(a,mul(b,side)) for a,b in sections]
        if closed:edge.append(edge[0])
        angles=[math.degrees(math.atan2(q[1]-a[1],math.hypot(q[0]-a[0],q[2]-a[2]))) for a,q in zip(edge,edge[1:])]
        if closed:angles.append(angles[0])
        yield max(map(abs,angles)),max(abs(a-q) for a,q in zip(angles,angles[1:]))

def parts(doc):
    for obj in doc.iter("Item"):
        if obj.get("class")!="Part":continue
        props=obj.find("Properties")
        name=props.find('string[@name="Name"]').text
        cf=props.find("CoordinateFrame")
        x,y,z=[float(cf.find(k).text) for k in "XYZ"]
        ext=[float(v.text) for v in props.find('Vector3')]
        rx,ry,rz=[.5*sum(abs(float(cf.find(f"R{i}{j}").text))*ext[j] for j in range(3)) for i in range(3)]
        yield name,x,y,z,rx,ry,rz

def clearance(bounds,path,width):
    margin=math.inf
    for name,x,y,z,rx,ry,rz in bounds:
        for a,h,c in path:
            if abs(x-a)>rx+width+10 or abs(z-c)>rz+width+10:continue
            if y+ry<h-1 or y-ry>h+7:continue
            gap=math.hypot(max(0,abs(x-a)-rx),max(0,abs(z-c)-rz))-width/2
            margin=min(margin,gap)
            assert gap>0,(name,round(gap,2),x,z)
    return margin

b=Builder()
landscape(b,b.doc)
banks=list(parts(b.doc))
print('Drag',clearance(banks,[(-230,5,z) for z in range(1320,1960,3)],32))
print('Derby',clearance(banks,[(x,5,z) for x in range(-63,64,7) for z in range(1677,1804,7)],10))
for spec in TRACKS:
    layout=Layout.from_data(spec)
    props=Builder()
    decorations(props,props.doc,layout)
    road(props,props.doc,layout)
    rails=list(rail_edges(layout))
    assert sum(p[0]=="Guard rail" for p in parts(props.doc))==len(rails)
    assert len(rails)>1.7*len(layout.samples)
    names={v[0] for v in banks}|{"Freight wheel","Drain pipe","Pipe bore","Broken bucket","Bucket tooth","Pressed bale","Binding","Guard rail","Sleeper post","Fork cushion"}
    routeProps=[p for p in parts(props.doc) if p[0] in names or p[0] in {"Truck nose","Bent bumper","Discarded washer","Tied trash sack","Walnut television","Bent aerial","Headlight bezel","Spin drum","Empty can","Channel dial","Picture tube","Cloudy lamp"}]
    for closed in ([True,False] if "cut" in spec else [True]):
        path=layout.samples if closed else layout.shortcut()[2]
        width=spec['width'] if closed else 12
        slope,change=map(max,zip(*grades(path,width,closed)))
        assert slope<12 and change<4,(spec["id"],slope,change)
        gap=clearance(routeProps+banks,path,width)
        print(spec['id'],'road' if closed else 'shortcut','peak grade, grade change, scrap margin',round(slope,2),round(change,2),round(gap,2) if gap<math.inf else "clear")

# Verify every direction intersects a tall, solid-looking section of scrap.
from package import ground_data,HEIGHT_CHARS
for folder in b.doc.iter("Item"):
    if folder.get("class")!="Folder":continue
    name=folder.find('Properties/string[@name="Name"]').text
    if name not in {"Bolt Bay breakers","Canyon tailings","Freight salvage","Scrap docks","Impound yard","Derby scrapyard"}:continue
    cores=[]
    for obj in folder.iter('Item'):
        if obj.find('Properties/string[@name="Name"]').text!="Buried compactor tailings":continue
        pr=obj.find('Properties')
        cf=pr.find('CoordinateFrame')
        x,y,z=[float(cf.find(k).text) for k in "XYZ"]
        rx,ry,rz=[float(v.text)/2 for v in pr.find("Vector3")]
        assert y+ry>23
        cores.append((x,z,float(cf.find('R00').text),float(cf.find('R20').text),rx,rz))
    cx,cz=[sum(p[k] for p in cores)/len(cores) for k in (0,1)]
    radius=sum(math.hypot(p[0]-cx,p[1]-cz) for p in cores)/len(cores)
    for degree in range(360):
        theta=math.radians(degree)
        a,c=cx+radius*math.cos(theta),cz+radius*math.sin(theta)
        assert any(abs((a-x)*u+(c-z)*v)<=w and abs((a-x)*v-(c-z)*u)<=d
                   for x,z,u,v,w,d in cores),(name,degree)
    print(name,"360 degrees covered")
for spec in TRACKS:
    _,_,rows=ground_data(Layout.from_data(spec))
    grid=[[HEIGHT_CHARS.index(ch) for ch in row] for row in rows]
    jump=max(abs(grid[i][j]-grid[i+di][j+dj]) for i in range(len(grid)) for j in range(len(grid[0]))
             for di,dj in ((-1,0),(0,-1)) if i+di>=0 and j+dj>=0)
    assert jump<=4,(spec["id"],jump)
    print(spec["id"],"peak terrain step",jump)
