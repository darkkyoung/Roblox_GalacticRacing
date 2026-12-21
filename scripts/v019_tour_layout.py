"""Compose the route overview labels and two contact sheets with ImageMagick."""
from pathlib import Path
import csv, subprocess
root=Path("v019/art/tour")
font="/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"
data=list(csv.DictReader(open("docs/track-proposals/saffron-rift/saffron-rift-centerline.csv")))
args=["convert",str(root/"00-Overhead-v0.19.jpg"),"-font",font,"-pointsize","29"]
for i,d in enumerate([520,1650,2700,3880,5040,6150,7370,8170],1):
    p=data[d//10]
    x=round(680+float(p["x_stud"])*1360/3450)
    y=round(500+float(p["z_stud"])*1360/3450)
    args += ["-fill","#202D3A","-stroke","#FFFFFF","-strokewidth","2.5","-draw",f"circle {x},{y} {x+23},{y}","-fill","white","-stroke","none","-draw",f"text {x-8},{y+10} '{i}'"]
subprocess.run(args+["-quality","94",str(root/"00-RouteMap-v0.19.jpg")],check=True)
names=["출발 정비 도시","염분 사막","붉은 암벽 사면","고원 질주","침식 협곡","건조 호수","쌍곡 협곡","도시 귀환"]
for start in (1,5):
    args=["montage","-font",font,"-pointsize","25","-fill","#F8E4CF","-background","#17212C","-tile","2x2","-geometry","720x405+5+7"]
    for i in range(start,start+4):
        args += ["-label",f"{i:02d}  {names[i-1]}",str(next(root.glob(f"{i:02d}-*-v0.19.jpg")))]
    subprocess.run(args+["-quality","92",str(root/f"Sectors-{start:02d}-{start+3:02d}-v0.19.jpg")],check=True)
