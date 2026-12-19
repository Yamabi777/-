"""Загрузка CC0 PBR-текстур ambientCG (1K JPG). Ключи и аккаунты не нужны."""
from __future__ import annotations
import urllib.request, zipfile, io, json, sys, time
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/textures/cc0'; OUT.mkdir(parents=True, exist_ok=True)
ASSETS={
 'asphalt':'Asphalt026C','paving':'PavingStones138','brick':'Bricks105',
 'plaster':'PaintedPlaster017','rooftile':'RoofingTiles006','corrugated':'CorrugatedSteel007A',
 'wood':'Planks037A','grass':'Grass004','ground':'Ground037','bark':'Bark016',
 'wallpaper_a':'Wallpaper001A','wallpaper_b':'Wallpaper002A','concrete':'Concrete034',
 'roof_slate':'CorrugatedSteel005',
}
def main():
    sources=[]
    for alias, aid in ASSETS.items():
        d=OUT/alias
        if d.exists() and any(d.glob('*_Color.jpg')):
            print('skip',alias); continue
        d.mkdir(parents=True, exist_ok=True)
        url=f'https://ambientcg.com/get?file={aid}_1K-JPG.zip'
        print('download',aid,flush=True)
        last=None
        for attempt in range(3):
            try:
                req=urllib.request.Request(url,headers={'User-Agent':'MultiTool-Otradnaya-Game/1.0'})
                raw=urllib.request.urlopen(req,timeout=120).read()
                z=zipfile.ZipFile(io.BytesIO(raw))
                for n in z.namelist():
                    if n.lower().endswith(('.jpg','.png')):
                        data=z.read(n); (d/Path(n).name).write_bytes(data)
                print('  ok',len(raw),'bytes', [p.name for p in d.glob('*.jpg')][:8],flush=True)
                sources.append({'alias':alias,'asset':aid,'source':f'https://ambientcg.com/view?id={aid}','license':'CC0 1.0'})
                break
            except Exception as ex:
                last=ex; print('  fail',ex,flush=True); time.sleep(3)
        else:
            print('FAILED',aid,last)
    (OUT/'sources.json').write_text(json.dumps(sources,ensure_ascii=False,indent=2),encoding='utf-8')
if __name__=='__main__': main()
