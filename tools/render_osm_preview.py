from PIL import Image, ImageDraw, ImageFont
import json, math
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
D=json.loads((ROOT/'data/otradnaya_center.osm.json').read_text(encoding='utf-8'))
meta=json.loads((ROOT/'data/otradnaya_center.meta.json').read_text(encoding='utf-8'))
S,W,N,E=meta['bbox']; lat0=(S+N)/2; lon0=(W+E)/2
mlat=meta['meters_per_deg_lat']; mlon=meta['meters_per_deg_lon']; wm=meta['size_m'][0]; hm=meta['size_m'][1]
def px(lat,lon): return (int(((lon-W)/(E-W))*2000), int(((N-lat)/(N-S))*2000))
nodes={e['id']:(e['lat'],e['lon']) for e in D['elements'] if e['type']=='node'}
img=Image.new('RGB',(2000,2000),(24,28,31)); dr=ImageDraw.Draw(img,'RGBA')
# grid 100m
for m in range(-700,701,100):
    x=int((m+wm/2)/wm*2000); y=int((m+hm/2)/hm*2000)
    dr.line([(x,0),(x,2000)],fill=(255,255,255,20)); dr.line([(0,y),(2000,y)],fill=(255,255,255,20))
def drawway(w,color,width):
    pts=[px(*nodes[i]) for i in w.get('nodes',[]) if i in nodes]
    if len(pts)>1: dr.line(pts,fill=color,width=width)
# natural/landuse/leisure
for e in D['elements']:
    if e['type']!='way': continue
    t=e.get('tags',{}); pts=[px(*nodes[i]) for i in e.get('nodes',[]) if i in nodes]
    if len(pts)<3: continue
    if t.get('leisure')=='park': dr.polygon(pts,fill=(45,110,62,150),outline=(100,220,120,255))
    elif t.get('natural')=='wood': dr.polygon(pts,fill=(30,80,45,150))
    elif t.get('natural')=='water' or t.get('waterway'): dr.polygon(pts,fill=(40,95,160,200),outline=(90,170,255,255))
    elif t.get('leisure') in ('pitch','playground') or t.get('landuse')=='grass': dr.polygon(pts,fill=(70,120,60,160),outline=(140,210,110,255))
for e in D['elements']:
    if e['type']!='way': continue
    t=e.get('tags',{})
    if 'building' in t:
        pts=[px(*nodes[i]) for i in e.get('nodes',[]) if i in nodes]
        col=(170,110,90,230)
        if any(k in t for k in ('amenity','shop','tourism')) or 'name' in t: col=(235,150,70,240)
        if len(pts)>=3: dr.polygon(pts,fill=col,outline=(255,220,180,255))
for e in D['elements']:
    if e['type']!='way': continue
    t=e.get('tags',{})
    if 'highway' in t:
        hw=t['highway']; col=(110,110,115,255); wd=3
        if hw=='tertiary': col=(240,200,80,255); wd=10
        elif hw in ('residential','unclassified'): col=(180,180,180,255); wd=6
        elif hw=='pedestrian': col=(120,200,210,255); wd=5
        elif hw in ('footway','path'): col=(80,160,90,255); wd=2
        drawway(e,col,wd)
# POI labels
try: font=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',24); fs=ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf',16)
except: font=fs=ImageFont.load_default()
for e in D['elements']:
    t=e.get('tags',{})
    if not t: continue
    if e['type']=='node': lat,lon=e['lat'],e['lon']
    elif e['type']=='way': 
        pts=[nodes[i] for i in e.get('nodes',[]) if i in nodes]
        if not pts: continue
        lat=sum(p[0] for p in pts)/len(pts); lon=sum(p[1] for p in pts)/len(pts)
    else: continue
    name=t.get('name')
    show = name and (t.get('amenity') or t.get('shop') or t.get('tourism') or t.get('historic') or t.get('leisure') in ('park',) or t.get('place_of_worship') or (t.get('building') and t.get('amenity')) or t.get('bridge'))
    if not show: continue
    x,y=px(lat,lon); x=min(max(x,10),1800); y=min(max(y,10),1970)
    dr.ellipse([x-5,y-5,x+5,y+5],fill=(255,70,70,255))
    dr.text((x+7,y-12),name[:32],font=fs,fill=(255,255,255,255),stroke_width=2,stroke_fill=(0,0,0,255))
# key street names
for e in D['elements']:
    if e['type']=='way' and e.get('tags',{}).get('highway') in ('tertiary','residential') and e.get('tags',{}).get('name'):
        pts=[nodes[i] for i in e.get('nodes',[]) if i in nodes]
        if len(pts)<2: continue
        lat,lon=pts[len(pts)//2]; x,y=px(lat,lon)
        dr.text((x,y),e['tags']['name'],font=fs,fill=(120,220,255,255),stroke_width=2,stroke_fill=(0,0,0,255))
# bbox info
dr.rectangle([0,0,1999,1999],outline=(255,255,255,255),width=3)
dr.text((20,15),f'Отрадная OSM bbox {S},{W} .. {N},{E}  |  {wm:.0f} x {hm:.0f} м  |  север сверху',font=font,fill=(255,255,255,255),stroke_width=3,stroke_fill=(0,0,0,255))
img.resize((1400,1400),Image.LANCZOS).save(ROOT/'docs/osm_center_preview.png')
print('preview saved')
