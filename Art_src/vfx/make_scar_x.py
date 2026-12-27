"""X자 흉터 (Pixel Composer): 64x64, 20장 30fps, 0~6 달아오름, 7번 장에서 터져 벌어짐, 검붉게 남았다 사라짐. 피는 Godot 파티클이 맡는다.
실행: 이 파일을 공백 없는 폴더에 복사해 pixel-composer-mcp 폴더에서 uv run python <경로>. 결과 scar_x_px.png (세로 시트) 를 2배로 키워 가로로 이은 것이 Art/vfx/scar_x.png."""
import math, sys
from pathlib import Path
from pixel_composer_mcp.app import Instance
from pixel_composer_mcp.graph import Graph, color, new_project
H=Path(__file__).parent; N,F,HIT=64,20,7
SC=[(32,35,25,52),(33,36,20,141)]   # 가운데 x,y, 반길이, 각도 (길이·각도를 달리해 별이 아니라 베인 자국으로)
RED,WHITE,DARK=(238,60,70),(255,236,224),(122,20,38)
inst=Instance(); path=new_project(H/"scar_x.pxc",N,N,F,30); g=Graph(inst,path)
sp={f"q{i}{k}":("Node_Shape",800+160*i,160*j) for i in range(2) for j,k in enumerate("drw")}
sp|={"base":("Node_Shape",600,0),"thr":("Node_Threshold",1300,160),"amask":("Node_Alpha_Grey",1300,320),"pal":("Node_Posterize",1460,160),
     "clean":("Node_De_Stray",1620,160),"line":("Node_Outline",1780,160),"sheet":("Node_Render_Sprite_Sheet",1940,160),
     "png":("Node_Export",2100,160),"gif":("Node_Export",2100,320)}
g.add(sp)
# 맨 밑: 화면 밖 사각형 하나 = 투명 바탕
g.set("base",1,0).set("base",2,"Quadrilateral").set("base",15,2)
for idx,p in zip((32,33,35,52),([0,200],[0,210],[6,210],[6,200])): g.set("base",idx,p,absolute=True)
prev="base"
def quad(k,x,y,L,deg,keys):
    """(장, 길이 배율, 반폭) 키. None = 화면 밖 (넓이 0 이면 화면을 채워서)"""
    global prev
    a=math.radians(deg); D=(math.cos(a),-math.sin(a)); P=(D[1],-D[0])   # 줄 방향, 옆 방향
    g.set(k,2,"Quadrilateral").set(k,15,2).set(k,6,False).set(k,1,2).link(prev,k,46)
    for n,idx in enumerate((32,33,35,52)):
        ks=[]
        for f,e,w in keys:
            if e is None: ks.append((f,[[0,200],[0,210],[6,210],[6,200]][n])); continue
            s,t=[(-1,0),(.1,1),(1,0),(-.1,-1)][n]
            ks.append((f,[round(x+D[0]*L*e*s+P[0]*(w*t+.6*(t!=0)),2),round(y+D[1]*L*e*s+P[1]*(w*t+.6*(t!=0)),2)]))
        g.anim(k,idx,ks,absolute=True)
    prev=k
K={"d":[(0,None,0),(8,None,0),(9,1.02,1.9),(12,1,1.5),(15,.95,1.1),(17,.7,1),(18,.4,1),(19,None,0)],
   "r":[(0,.2,1),(2,.55,1),(3,.85,1.1),(4,1,1.6),(5,1,1.1),(6,1,1.6),(7,1.18,3.8),(8,1.12,2.9),(10,1.02,1.4),(11,None,0)],
   "w":[(0,None,0),(3,None,0),(4,.75,.3),(5,.95,.7),(6,.95,.6),(7,1.18,2.4),(8,1.08,1.5),(9,.85,.6),(10,None,0)]}
for k,c in (("d",DARK),("r",RED),("w",WHITE)):   # 색 층마다 두 줄을 같이 그려 X 가 겹치는 곳이 끊기지 않게
    for i,(x,y,L,deg) in enumerate(SC):
        quad(f"q{i}{k}",x,y,L,deg,K[k]); g.set(f"q{i}{k}",10,color(*c))
g.link(prev,"thr",0).set("thr",7,True).set("thr",8,.5).link("thr","amask",0)
g.link("thr","pal",0).link("amask","pal",12).set("pal",2,True).set("pal",1,[color(*c) for c in (DARK,(190,34,50),RED,(255,150,130),WHITE)])
g.link("pal","clean",0).link("clean","line",0).set("line",1,[1,1]).set("line",2,color(62,10,26)).set("line",5,1).set("line",6,False).set("line",7,0)
g.link("line","sheet",0).set("sheet",3,1)
g.link("sheet","png",0).set("png",1,str(H/"scar_x_px.png").replace("\\","/"))
g.link("line","gif",0).set("gif",1,str(H/"scar_x_px.gif").replace("\\","/")).set("gif",3,2).set("gif",8,30)
g.apply(); print(g.export(timeout=100)); inst.save()
