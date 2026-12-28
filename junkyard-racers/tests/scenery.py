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
