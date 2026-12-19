"""Конвертация сырого ответа Overpass в GeoJSON и упрощённые структуры для игры."""
from __future__ import annotations
import json, math
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
D=json.loads((ROOT/'data/otradnaya_center.osm.json').read_text(encoding='utf-8'))
meta=json.loads((ROOT/'data/otradnaya_center.meta.json').read_text(encoding='utf-8'))
S,W,N,E=meta['bbox']
LAT0=(S+N)/2; LON0=(W+E)/2
M_LAT=111132.92-559.82*math.cos(2*math.radians(LAT0))+1.175*math.cos(4*math.radians(LAT0))
M_LON=111412.84*math.cos(math.radians(LAT0))-93.5*math.cos(3*math.radians(LAT0))
print('meters per deg lat/lon', M_LAT, M_LON, 'bbox meters', (N-S)*M_LAT, (E-W)*M_LON)

def xy(lat,lon):
    return ((lon-LON0)*M_LON, -(lat-LAT0)*M_LAT)  # x east, y north (for preview); Godot z = -y

nodes={e['id']:(e['lat'],e['lon']) for e in D['elements'] if e['type']=='node'}
features=[]
for e in D['elements']:
    t=e.get('type'); tags=e.get('tags',{})
    if not tags: continue
    if t=='node':
        lat,lon=e['lat'],e['lon']; geom={'type':'Point','coordinates':[lon,lat]}
        x,y=xy(lat,lon)
        props={'osm_type':'node','osm_id':e['id'],'x':round(x,2),'z':round(-y,2),'lat':lat,'lon':lon,'tags':tags}
    elif t=='way':
        coords=[]
        for nid in e.get('nodes',[]):
            if nid in nodes:
                lat,lon=nodes[nid]; coords.append([round(lon,7),round(lat,7)])
        if len(coords)<2: continue
        closed = e.get('nodes',[None])[0]==e.get('nodes',[None])[-1]
        geom={'type':'Polygon' if closed and len(coords)>=4 else 'LineString','coordinates':[coords] if closed and len(coords)>=4 else coords}
        props={'osm_type':'way','osm_id':e['id'],'tags':tags,'closed':closed}
    else:
        continue
    features.append({'type':'Feature','geometry':geom,'properties':props})
fc={'type':'FeatureCollection','name':'otradnaya_center','license':'ODbL 1.0 © OpenStreetMap contributors','bbox':[W,S,E,N],'features':features}
(ROOT/'data/otradnaya_center.geojson').write_text(json.dumps(fc,ensure_ascii=False),encoding='utf-8')
meta.update({'center':{'lat':LAT0,'lon':LON0},'meters_per_deg_lat':M_LAT,'meters_per_deg_lon':M_LON,'size_m':[round((E-W)*M_LON,1),round((N-S)*M_LAT,1)]})
(ROOT/'data/otradnaya_center.meta.json').write_text(json.dumps(meta,ensure_ascii=False,indent=2),encoding='utf-8')
print('GeoJSON features',len(features))
