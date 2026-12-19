import json, collections, math
from pathlib import Path
D=json.loads(Path('data/otradnaya_center.osm.json').read_text(encoding='utf-8'))
nodes={e['id']:(e['lat'],e['lon']) for e in D['elements'] if e['type']=='node'}
ways={e['id']:e for e in D['elements'] if e['type']=='way'}
rels={e['id']:e for e in D['elements'] if e['type']=='relation'}
print('nodes',len(nodes),'ways',len(ways),'rels',len(rels))
c=collections.Counter()
for w in ways.values():
    t=w.get('tags',{})
    for k in ('building','highway','waterway','natural','landuse','leisure','barrier','amenity','shop','tourism','historic','man_made'):
        if k in t: c[k+':'+t[k]]+=1
print('\nTOP TAGS')
for k,v in c.most_common(80): print(v,k)
print('\nNAMED HIGHWAYS')
hw=collections.defaultdict(list)
for w in ways.values():
    t=w.get('tags',{})
    if 'highway' in t and 'name' in t:
        hw[t['name']].append((w['id'],t['highway'],len(w.get('nodes',[])),t.get('surface'),t.get('lanes'),t.get('bridge')))
for n,v in sorted(hw.items()): print(n, len(v), v[:3])
print('\nBUILDINGS NAMED')
for w in ways.values():
    t=w.get('tags',{})
    if 'building' in t and any(k in t for k in ('name','amenity','shop','tourism','religion','office','healthcare','landuse')):
        pts=[nodes[i] for i in w.get('nodes',[]) if i in nodes]
        if pts:
            la=sum(p[0] for p in pts)/len(pts); lo=sum(p[1] for p in pts)/len(pts)
            print(w['id'], round(la,5), round(lo,5), {k:v for k,v in t.items() if k in ('name','building','amenity','shop','tourism','religion','office','healthcare','levels','building:levels','height','roof:shape','addr:street','addr:housenumber')})
print('\nWATER / BRIDGES')
for w in ways.values():
    t=w.get('tags',{})
    if 'waterway' in t or 'natural' in t and t.get('natural') in ('water','wood','scrub','wetland') or t.get('bridge'):
        pts=[nodes[i] for i in w.get('nodes',[]) if i in nodes]
        if pts:
            la=sum(p[0] for p in pts)/len(pts); lo=sum(p[1] for p in pts)/len(pts)
            print(w['id'], round(la,5), round(lo,5), {k:v for k,v in t.items() if k in ('name','waterway','natural','water','bridge','highway','surface','lanes','layer','intermittent')},len(pts))
print('\nLEISURE/LANDUSE')
for w in ways.values():
    t=w.get('tags',{})
    if 'leisure' in t or 'landuse' in t:
        pts=[nodes[i] for i in w.get('nodes',[]) if i in nodes]
        if pts:
            la=sum(p[0] for p in pts)/len(pts); lo=sum(p[1] for p in pts)/len(pts)
            print(w['id'], round(la,5), round(lo,5), {k:v for k,v in t.items() if k in ('name','leisure','landuse','natural')},len(pts))
