"""Saffron Rift, original concept geometry only. Python + numpy/scipy/matplotlib."""
from pathlib import Path
import json
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.spatial import cKDTree
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib import font_manager, patheffects
from matplotlib.colors import LinearSegmentedColormap
from matplotlib.collections import LineCollection
from mpl_toolkits.mplot3d.art3d import Poly3DCollection

out=Path(__file__).parent
font_manager.fontManager.addfont('/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc')
plt.rcParams.update({'font.family':'Noto Sans CJK JP','axes.unicode_minus':False,'font.size':10})
points=[[-350,-1050],[400,-1050],[950,-920],[1230,-570],[1260,-120],[1150,200],[800,260],[580,520],[720,850],[430,1150],[0,1180],[-420,1030],[-570,680],[-920,610],[-1300,500],[-1420,60],[-1340,-300],[-1000,-460],[-770,-280],[-500,-410],[-560,-700],[-590,-870],[-510,-1010],[-350,-1050]]
pts=np.array(points,float)
u=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]
sp=CubicSpline(u,pts,bc_type='periodic')
t=np.linspace(0,u[-1],24001); xy=sp(t); d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(xy,axis=0),axis=1))]
scale=8400/d[-1]; xy*=scale; d*=scale
der=sp(t,1)*scale; der2=sp(t,2)*scale
rad=np.linalg.norm(der,axis=1)**3/(np.abs(der[:,0]*der2[:,1]-der[:,1]*der2[:,0])+1e-10)
profile=[[0,40],[700,41],[1250,50],[1850,63],[2350,79],[2850,102],[3300,125],[3850,136],[4450,134],[4700,127],[5150,93],[5500,76],[5850,56],[6300,33],[6680,29],[7100,35],[7600,52],[7990,44],[8400,40]]
hkeys=np.array(profile); hs=CubicSpline(*hkeys.T,bc_type='periodic')
wkeys=np.array([[0,100],[700,110],[1050,98],[1500,140],[1900,118],[2200,66],[2400,52],[2900,48],[3300,60],[3750,92],[4250,82],[4510,54],[4850,40],[5250,34],[5550,58],[5800,106],[6300,120],[6600,88],[6810,50],[7070,38],[7500,36],[7900,58],[8150,82],[8400,100]])
ws=PchipInterpolator(*wkeys.T)
bounds=[0,1050,2200,3300,4510,5550,6810,7900,8400]
names=['출발 정비 도시','염분 사막','붉은 암벽 사면','고원 질주','침식 협곡','건조 호수','쌍곡 협곡','도시 귀환']
colors=['#f2d7a0','#dfb76b','#d78c62','#e9c980','#b97659','#eed69d','#c07d62','#d7e1d7']
short=[('A','암석 틈새',2200,2940,.34,24,150,175,'#29d7b5'),('B','폐수로 터널',4510,5550,.28,22,135,170,'#56bafa'),('C','부스터 도약',6810,7900,.40,20,135,190,'#ffbb3f')]
def p(s):
 s=np.asarray(s)
 return np.stack([np.interp(s,d,xy[:,i])for i in range(2)],axis=-1)
def tan(s):
 s=np.asarray(s)
 a=p(np.mod(s-0.5,8400));b=p(np.mod(s+0.5,8400)); v=b-a;return v/np.linalg.norm(v,axis=-1,keepdims=True)
branches=[]
for code,name,a,b,r0,w,v0,v1,col in short:
 A,B=p(a),p(b); chord=np.linalg.norm(B-A);X,Y=A+chord*r0*tan(a),B-chord*r0*tan(b)
 tt=np.linspace(0,1,501)[:,None]; v=(1-tt)**3*A+3*(1-tt)**2*tt*X+3*(1-tt)*tt**2*Y+tt**3*B
 bd=np.r_[0,np.cumsum(np.linalg.norm(np.diff(v,axis=0),axis=1))]; length=bd[-1]
 bh=hs(a+(b-a)*bd/length)
 if code=='B': bh-=12*np.sin(np.pi*bd/length)**2
 # C is a geometry proposal; actual gap and flight not simulated.
 gap=None
 if code=='C': gap=[round(length*.41,2),round(length*.41+120,2)]
 d1=np.gradient(v,axis=0);d2=np.gradient(d1,axis=0);rr=np.linalg.norm(d1,axis=1)**3/(np.abs(d1[:,0]*d2[:,1]-d1[:,1]*d2[:,0])+1e-10)
 branches.append(dict(id=code,name=name,entry=a,rejoin=b,control=[A.tolist(),X.tolist(),Y.tolist(),B.tolist()],length=float(length),min_radius=float(rr[5:-5].min()),width=w,main_speed=v0,alt_speed=v1,eta_saved=(b-a)/v0-length/v1,gap=gap,xy=v,h=bh,d=bd,color=col))
spec={'version':'DESIGN-0.1','name':'Saffron Rift / 황금 균열','status':'concept only','unit':'stud','length':8400,'coordinate_convention':'x east, z north, y elevation in concept space','raw_periodic_xy_control_points':points,'coordinate_scale':scale,'spline_parameter':'unscaled polygon chord length; periodic cubic; rescale to 8400 stud horizontal arc length','height_keys':profile,'width_keys':wkeys.tolist(),'sectors':[dict(id=i+1,name=n,start=bounds[i],end=bounds[i+1])for i,n in enumerate(names)],'branches':[{k:v for k,v in a.items()if k not in ('xy','h','d','color')}for a in branches]}
metrics={'length':float(d[-1]),'bbox_x':float(np.ptp(xy[:,0])),'bbox_z':float(np.ptp(xy[:,1])),'min_radius':float(rad.min()),'height_min':float(hs(d).min()),'height_max':float(hs(d).max()),'ascent':float(np.maximum(0,np.diff(hs(d))).sum()),'max_grade_percent':float(np.abs(hs(d,1)).max()*100),'width_min':float(ws(d).min()),'width_max':float(ws(d).max()),'width_avg':float(np.trapezoid(ws(d),d)/8400),'min_radius_minus_halfwidth':float(np.min(rad-ws(d)/2))}
spec['metrics']=metrics
(out/'saffron-rift-design.json').write_text(json.dumps(spec,ensure_ascii=False,indent=2)+'\n')
ds=np.linspace(0,8400,841); pp=p(ds)
np.savetxt(out/'saffron-rift-centerline.csv',np.c_[ds,pp[:,0],hs(ds),pp[:,1],ws(ds)],delimiter=',',header='distance_stud,x_stud,y_stud,z_stud,full_width_stud',comments='',fmt='%.3f')
print(json.dumps(metrics,ensure_ascii=False));print([(b['id'],round(b['length'],1),round(b['eta_saved'],2),round(b['min_radius'],1),b['gap'])for b in branches])
# Cohesive plate theme
bg='#161d24'; panel='#202a32'; fg='#f0e6d5'; muted='#c0b3a0'; sand='#bc8f55'
fig=plt.figure(figsize=(13.5,8.6),facecolor=bg,dpi=150)
fig.text(.055,.953,'SAFFRON RIFT',color=fg,fontsize=27,fontweight='bold')
fig.text(.055,.918,'황금 균열  /  사막 행성 · 신규 순환형 코스',color=muted,fontsize=12)
fig.text(.95,.947,'CONCEPT  /  DESIGN 0.1',ha='right',color='#ffc269',fontsize=11,fontweight='bold')
ax=fig.add_axes([.06,.30,.65,.59],facecolor=panel);ax.set_aspect('equal')
# stylized contour context (not surveyed terrain)
gx=np.linspace(-1700,1550,150); gz=np.linspace(-1350,1450,140); X,Z=np.meshgrid(gx,gz)
terrain=40+100*np.exp(-((X+100)**2/950**2+(Z-850)**2/750**2))+30*np.sin(X/350)*np.cos(Z/360)
ax.contour(X,Z,terrain,levels=14,colors='#b89768',alpha=.15,linewidths=.6)
dd=np.linspace(0,8400,2401); line=p(dd); tangent=tan(dd); norm=np.c_[-tangent[:,1],tangent[:,0]]
left,right=line+norm*ws(dd)[:,None]/2,line-norm*ws(dd)[:,None]/2
ax.fill(np.r_[left[:,0],right[::-1,0]],np.r_[left[:,1],right[::-1,1]],color='#51565a',alpha=.97,zorder=2)
for i in range(8):
 idx=(dd>=bounds[i])&(dd<=bounds[i+1]);ax.plot(line[idx,0],line[idx,1],color=colors[i],lw=3.2,zorder=3)
 s=(bounds[i]+bounds[i+1])/2;v=p(s);ax.text(*v,str(i+1),color=bg,ha='center',va='center',weight='bold',fontsize=10,bbox=dict(boxstyle='circle,pad=.33',fc=colors[i],ec=bg,lw=1.1),zorder=6)
 # small direction arrow
 s=bounds[i]+(bounds[i+1]-bounds[i])*.25; v=p(s); step=tan(s)*45
 ax.annotate('',v+step,v-step,arrowprops=dict(arrowstyle='-|>',lw=1.8,color=fg),zorder=5)
for b in branches:
 v=b['xy'];ax.plot(*v.T,c=b['color'],lw=2.4,ls='--',zorder=5)
 mid=v[len(v)//2];ax.text(*mid,b['id'],color=bg,fontsize=9,fontweight='bold',ha='center',va='center',bbox=dict(boxstyle='round,pad=.25',fc=b['color'],ec=bg),zorder=7)
a=p(0);n=np.array([-tan(0)[1],tan(0)[0]])*60;ax.plot([a[0]-n[0],a[0]+n[0]],[a[1]-n[1],a[1]+n[1]],color='white',lw=3,zorder=8);ax.text(a[0]+30,a[1]-115,'START / FINISH',color=fg,fontsize=8)
ax.set(xlim=(-1590,1475),ylim=(-1225,1370));ax.set_xticks([]);ax.set_yticks([])
for s in ax.spines.values():s.set_color('#46515a')
ax.plot([-1450,-950],[1220,1220],c=fg,lw=2);ax.text(-1200,1260,'500 stud',c=fg,fontsize=8,ha='center')
ax.text(1320,1200,'N ↑',color=fg,ha='center',fontsize=9)
# sidebar
legend=fig.add_axes([.73,.31,.23,.56]);legend.axis('off');legend.text(0,1,'SECTORS  /  8',color=fg,fontsize=14,fontweight='bold',va='top')
for i,n in enumerate(names):
 yy=.90-i*.077;legend.text(0,yy,f'{i+1:02d}',color=colors[i],fontweight='bold',fontsize=12,va='center');legend.text(.16,yy,n,color=fg,fontsize=11,va='center')
legend.text(0,.235,'SHORTCUTS  /  3',color=fg,fontsize=13,fontweight='bold')
for i,b in enumerate(branches):
 yy=.185-i*.066;legend.text(0,yy,b['id'],color=b['color'],fontweight='bold',fontsize=12);legend.text(.16,yy,b['name'],color=fg,fontsize=10)
# elevation + width panel
a=fig.add_axes([.09,.09,.83,.15],facecolor=panel); s=np.linspace(0,8400,1201);a.fill_between(s,hs(s),20,color='#b98b56',alpha=.35);a.plot(s,hs(s),color='#f4cc8c',lw=2)
for i in range(8):
 a.axvline(bounds[i],ls=':',lw=.9,c=muted,alpha=.6);a.text((bounds[i]+bounds[i+1])/2,143,str(i+1),color=colors[i],ha='center',fontsize=8)
a.set_xlim(0,8400);a.set_ylim(20,155);a.set_ylabel('고도 (stud)',color=muted);a.set_xlabel('주행 거리 (stud)',color=muted)
a.tick_params(colors=muted,labelsize=8);a.grid(axis='y',alpha=.12);a.spines[['top','right']].set_visible(False)
fig.text(.055,.027,'본선 8,400 stud  /  최대 고저차 108 stud  /  폭 34–140 stud  /  3개 선택 경로',color=muted,fontsize=10)
fig.savefig(out/'SaffronRift-Route-v0.1.png',facecolor=fig.get_facecolor(),dpi=150);plt.close(fig)
# 3D terrain schematic. Use sampled road altitude near course; broad mesas and basin off course.
fig=plt.figure(figsize=(12,7.5),facecolor=bg,dpi=150);fig.text(.06,.945,'SAFFRON RIFT  /  TERRAIN STUDY',color=fg,fontsize=23,fontweight='bold');fig.text(.06,.907,'고원 · 협곡 · 저지대 · 자연 지형의 흐름   |   고도 × 3',color=muted,fontsize=12)
ax=fig.add_axes([.015,.10,.97,.78],projection='3d',facecolor=bg); ax.set_proj_type('ortho')
# ground is diagram: blend actual centerline profile and synthetic regional terrain
g=np.linspace(-1700,1600,100);z=np.linspace(-1350,1480,88);XX,ZZ=np.meshgrid(g,z);Q=np.c_[XX.ravel(),ZZ.ravel()]
tree=cKDTree(line[::4]);dist,ind=tree.query(Q,k=1);road_h=hs(dd[::4][ind])
base=40+90*np.exp(-((Q[:,0]+120)**2/900**2+(Q[:,1]-840)**2/700**2))+20*np.sin(Q[:,0]/245)*np.cos(Q[:,1]/280)
blend=np.clip((dist-30)/185,0,1);ground=(road_h*(1-blend)+base*blend-5)
ground=ground.reshape(XX.shape);cmap=LinearSegmentedColormap.from_list('desert',['#775342','#ad7950','#cfaa74','#dec394'])
ax.plot_surface(XX,ZZ,ground*3,cmap=cmap,alpha=.74,linewidth=.0,antialiased=True,rstride=1,cstride=1,shade=True)
# centerline raised slightly on terrain for visual distinction
for i in range(8):
 idx=(dd>=bounds[i])&(dd<=bounds[i+1]);ax.plot(line[idx,0],line[idx,1],hs(dd[idx])*3+13,color=colors[i],lw=3.8,zorder=30)
 s=(bounds[i]+bounds[i+1])/2;v=p(s);ax.text(v[0],v[1],hs(s)*3+48,str(i+1),color='white',fontsize=11,fontweight='bold',ha='center',path_effects=[patheffects.withStroke(linewidth=3,foreground=bg)],zorder=40)
for b in branches:
 v=b['xy'];ax.plot(v[:,0],v[:,1],b['h']*3+22,c=b['color'],ls='--',lw=2.3,zorder=35)
 mid=len(v)//2;ax.text(*v[mid],b['h'][mid]*3+44,b['id'],color=b['color'],ha='center',fontweight='bold',fontsize=12,path_effects=[patheffects.withStroke(linewidth=3,foreground=bg)])
ax.view_init(elev=51,azim=-125);ax.set_box_aspect((3300,2830,1000),zoom=1.27);ax.set(xlim=(-1700,1600),ylim=(-1350,1480),zlim=(0,570));ax.set_axis_off(); ax.computed_zorder=False
fig.text(.06,.065,'1 출발 → 2 평원 → 3 등반 → 4 고원 → 5 협곡 하강 → 6 마른 호수 → 7 굴곡 → 8 복귀',color=fg,fontsize=11)
fig.text(.06,.028,'지표는 지형 컨셉용으로 생성한 예시. 노면 메시·충돌·점프 물리는 아직 미구현.',color=muted,fontsize=9)
fig.savefig(out/'SaffronRift-Terrain-v0.1.png',dpi=150,facecolor=bg);plt.close(fig)
