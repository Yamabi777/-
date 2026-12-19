import json, math, collections
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
D=json.loads(Path('data/world_data.json').read_text(encoding='utf-8'))
b=D['bounds']; w=b['max_x']-b['min_x']; h=b['max_z']-b['min_z']
def px(x,z): return ((x-b['min_x'])/w, (z-b['min_z'])/h)
# summary specials near center
print('bounds',b)
print('=== Public/named/retail/hospital/apartments')
for x in D['buildings']:
    if x['kind']!='house' or x['name'] or x['shop'] or x['amenity']:
        print(x['id'],x['kind'],x['name'],x['amenity'],x['shop'], 'pos',x['cx'],x['cz'],'obb',x['w'],x['d'],'fill',x['fill'],'front',x['front'],'h',x['wall_h'],'levels',x['levels'])
print('=== Big houses near center (within 450m) for interiors')
hs=[x for x in D['buildings'] if x['kind']=='house' and not x['name'] and x['area']>=70 and abs(x['cx'])<450 and abs(x['cz'])<450 and x['fill']>0.85 and x['w']<18 and x['d']<15 and x['levels']==1]
hs=sorted(hs,key=lambda x:-x['area'])
for x in hs[:25]:
    print(x['id'],x['addr'],'pos',x['cx'],x['cz'],'w,d',x['w'],x['d'],'area',x['area'],'fill',x['fill'],'front',x['front'])
print('=== bridges')
for br in D['bridges']: print(br)
print('=== rivers')
for r in D['rivers']: print(r)
print('=== water polys size')
for wp in D['water_polygons']:
    print(wp['id'],wp['name'],'n',len(wp['pts']), 'cx', round(sum(p[0] for p in wp['pts'])/len(wp['pts']),1),'cz',round(sum(p[1] for p in wp['pts'])/len(wp['pts']),1))
# render local map
W,H=1600,1600
img=Image.new('RGB',(W,H),(42,52,45)); dr=ImageDraw.Draw(img,'RGBA')
def P(x,z): return (int((x-b['min_x'])/w*W), int((z-b['min_z'])/h*H))
for f in D['forests']:
    pts=[P(*p) for p in f['pts']];
    if len(pts)>2: dr.polygon(pts,fill=(30,75,42,200))
for g in D['grass']:
    pts=[P(*p) for p in g['pts']];
    if len(pts)>2: dr.polygon(pts,fill=(78,112,58,180))
for p in D['parks']:
    pts=[P(*q) for q in p['pts']];
    if len(pts)>2: dr.polygon(pts,fill=(50,125,66,220),outline=(120,230,130,255))
for wp in D['water_polygons']:
    pts=[P(*q) for q in wp['pts']];
    if len(pts)>2: dr.polygon(pts,fill=(45,110,190,230),outline=(120,190,255,255))
for r in D['rivers']:
    pts=[P(*q) for q in r['pts']]
    if len(pts)>1: dr.line(pts,fill=(80,150,230,220),width=max(2,int(r['width']/w*W)))
# roads casings
for r in D['roads']:
    hw=r['type']; pts=[P(*q) for q in r['pts']]
    if len(pts)<2: continue
    if hw in ('footway','path','steps'):
        dr.line(pts,fill=(190,170,130,255),width=max(1,int(r['width']/w*W)))
    else:
        wd=max(2,int(r['width']/w*W)); dr.line(pts,fill=(220,205,170,255),width=wd+3); dr.line(pts,fill=(55,58,62,255),width=wd)
for bd in D['buildings']:
    pts=[P(*q) for q in bd['pts']]
    if len(pts)<3: continue
    col=(150,120,105,235) if bd['kind']=='house' else (230,150,70,245)
    dr.polygon(pts,fill=col,outline=(240,225,200,255))
# bridge highlight
for br in D['bridges']:
    pts=[P(*q) for q in br['pts']]
    if len(pts)>=2 and br['type'] in ('tertiary','residential','unclassified'):
        dr.line(pts,fill=(255,0,0,255),width=5)
try: fs=ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf',15)
except: fs=ImageFont.load_default()
# named POIs
for p in D['pois']:
    nm=p['name']; t=p['tags']; show=bool(nm) and (t.get('amenity') or t.get('shop') or t.get('tourism') or t.get('historic') or t.get('office') or t.get('bridge'))
    if not show: continue
    x,y=P(p['x'],p['z'])
    if not(0<=x<W and 0<=y<H): continue
    dr.ellipse((x-4,y-4,x+4,y+4),fill=(255,60,60,255))
    if t.get('historic') or t.get('amenity') in ('place_of_worship','fountain','marketplace','townhall') or len(nm)>7:
        dr.text((x+5,y-8),nm[:26],font=fs,fill=(255,255,255,255),stroke_width=2,stroke_fill=(0,0,0,255))
dr.rectangle([0,0,W-1,H-1],outline=(255,255,255,255),width=2)
img.resize((1200,1200),Image.LANCZOS).save('docs/world_map_preview.png')
print('preview saved')
