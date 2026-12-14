"""Synthesize a reproducible, unitless elevation grid for the offline map tools."""
from pathlib import Path
import cv2 as cv
import numpy as np

root = Path(__file__).resolve().parents[1]
rng = np.random.default_rng(8047)
w,h = 2048,1280
def noise(scale):
    a = rng.standard_normal((round(h/scale)+3,round(w/scale)+3),dtype=np.float32)
    return cv.resize(a,(w,h),interpolation=cv.INTER_CUBIC)
def warp():
    return sum(noise(scale)*amp for scale,amp in [(255,46),(114,24),(55,12),(24,6),(11,3.6),(5,1.8),(2,0.8)])
y,x=np.indices((h,w),dtype=np.float32)
X,Y=x+warp(),y+warp()

def field(paths):
    raster=np.ones((h,w),np.uint8)
    for path in paths:
        cv.polylines(raster,[np.array(path,np.int32)],False,0,1)
    return cv.distanceTransform(raster,cv.DIST_L2,5)

# Outline in unwarped coordinates, with a central gulf and an offshore island arc.
land=np.zeros((h,w),np.uint8)
for outline in [
 [(110,482),(225,350),(371,324),(296,202),(510,158),(675,220),(820,137),(1072,128),(1302,235),(1380,323),(1225,343),(1171,407),(994,364),(863,395),(812,531),(943,629),(1120,602),(1270,685),(1201,774),(1075,777),(932,906),(925,1089),(805,1151),(681,1030),(650,852),(551,700),(478,727),(410,909),(288,927),(323,802),(254,670),(302,571),(194,600)],
 [(1475,331),(1574,220),(1740,178),(1900,314),(1803,426),(1885,610),(1770,783),(1738,939),(1560,1055),(1433,1030),(1257,1104),(1114,997),(1243,914),(1396,904),(1469,780),(1619,693),(1563,548),(1370,553),(1290,470)],
 [(933,502),(1030,459),(1130,493),(1068,538),(966,555)],
 [(1294,625),(1400,609),(1439,679),(1351,763)],
 [(102,706),(195,674),(202,742),(111,801)],
 [(486,1042),(567,926),(626,1066),(542,1139)],
 [(1816,908),(1920,771),(1934,880),(1874,1011)],
 [(1597,1110),(1760,1026),(1741,1109),(1630,1162)]]:
    cv.fillPoly(land,[np.array(outline,np.int32)],1)
coast = cv.distanceTransform(land,cv.DIST_L2,5)-cv.distanceTransform(1-land,cv.DIST_L2,5)
def sample(a):
    return cv.remap(a,X,Y,cv.INTER_LINEAR,borderMode=cv.BORDER_REPLICATE)
d=sample(coast)+noise(90)*20+noise(43)*11+noise(17)*5+noise(7)*2
d=np.minimum(d,np.minimum(np.minimum(x,w-x),np.minimum(y,h-y))-30)
# Major divides, secondary spurs and broken chains.
main=field([[(286,418),(446,379),(613,300),(809,294),(955,222),(1138,249)],
 [(421,402),(491,495),(636,574),(745,760),(777,954),(839,1073)],
 [(1716,282),(1669,491),(1728,625),(1652,794),(1515,938),(1336,977)]])
spurs=field([[(354,852),(398,674),(477,538)],[(687,346),(756,483),(863,603),(1091,720)],
 [(918,227),(1076,317),(1244,301)],[(1544,325),(1633,480),(1459,500)],
 [(1623,828),(1696,941)],[(539,1081),(562,1000)],[(1290,693),(1457,627)],[(1849,954),(1891,874)]])
belts=sample(np.maximum(np.exp(-main/91),0.57*np.exp(-spurs/57)))
# Multiscale ridges: concentrate finer relief on the flanks of high ground.
ridges=0
weight=1
for scale,amplitude in [(95,.44),(49,.26),(24,.15),(12,.085),(6,.045),(3,.02)]:
    ridge=np.maximum(0,1-np.abs(sample(noise(scale)))*.73)**1.8
    ridges+=amplitude*weight*ridge
    weight=np.minimum(1,ridge*1.7+.31)
base=22+noise(203)*7+noise(85)*4+noise(33)*1.6
uplift=(base+belts*(57+176*ridges)+15*ridges)*np.clip(d/85,0,1)**.56
z=np.where(d>0,39+uplift,38+d*.35)
out=root/'heightmaps_input'/'Twin_Tides.png'
out.parent.mkdir(exist_ok=True)
out.write_bytes(cv.imencode('.png',np.clip(np.rint(z),0,255).astype('uint8'))[1].tobytes())
