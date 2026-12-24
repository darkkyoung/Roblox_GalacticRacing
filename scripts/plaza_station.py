"""Rebuild just the east terrace on top of the immutable Zenith kit."""
from zenith_station import (parts, part, sign, disk, prompt, verify_access, light,
                            night, ice, shell, amber, steel, dark, mint, grey)
from pathlib import Path
import sys, json

# Gate indices are scoped to the original authoring order. Remove that entire kiosk.
first = next(i for i,v in enumerate(parts) if v["Name"] == "RoomsApron")
last = next(i for i,v in enumerate(parts) if v["Name"].startswith("Cradle_"))
del parts[first:last]
for obj in parts:
    if obj['Name'].startswith('DirectionRoom'):
        for surface in obj['Children']:
            label = surface['Children'][0]['Properties']
            label['Text'] = label['Text'].replace('전망대  /  대기방','응원 광장  /  중계')
# Sight lines and a free central floor for the social group. Back face faces +Z.
part("PlazaScreen",103,22,-60,39,17,1,night,solid=True)
sign("Tribune",103,32.7,-60,39,3.2,"03    /    응원 광장      •      ZENITH TV",mint,two=True)
for side in [-1,1]:
    x=103+20.6*side
    part("Stand_",x,20,-60,2.2,24,3.5,steel,solid=True)
    part("Tube_",x,21,-58.1,0.48,20,0.32,ice,"Neon")
    for z in [-33,-12]:
        x=103+side*21
        disk("Table_",x,9.3,z,1.2,2.6,steel,solid=True)
        disk("TableTop_",x,10.62,z,3.4,0.16,ice,"Neon")
        disk("TablePad_",x,10.76,z,3.25,0.15,dark)
        for offset in [-4.1,4.1]:
            disk("Perch_",x,8.95,z+offset,1.35,1.9,grey,solid=True)
            disk("PerchTop_",x,9.96,z+offset,1.34,0.15,shell)
for y in [12.9,30.9]:
    part("ScreenEdge_",103,y,-60,40,0.6,1.4,mint,"Neon")
for r,y,c in [(12,8.05,ice),(11.72,8.105,dark),(9,8.16,steel),(8.72,8.215,night)]:
    disk("Forum_",103,y,-36,r,0.08,c)
part("FanDesk",103,9.26,-46,6,2.52,2.6,dark,solid=True,children=[prompt("Plaza","중계 보기 · 응원")])
part("FanLight",103,10.59,-46,6.3,0.19,2.9,amber,"Neon",children=[light(amber)])
sign("Watch",103,11.5,-46,7,1.6,"응원하기",amber)
entries = {o['Name']:o['Properties'] for o in parts}
assert len(entries)==len(parts)
prompts = {c['Name']:o['Properties']['CFrame'][:3] for o in parts for c in o.get('Children',[]) if c['ClassName']=='ProximityPrompt'}
assert set(prompts)=={'Garage','Play','Plaza','Course_Loop','Course_Metro','Course_Fjord'}
verify_access(entries,{**prompts,'Rooms':prompts['Plaza']})
body = '{"ClassName":"Model","Children":[\n'+',\n'.join(json.dumps(v,separators=(',',':'),ensure_ascii=False) for v in parts)+'\n]}\n'
assert '대기방' not in body
out=Path('plaza/editor/FlightDeck.model.json')
if '--check' in sys.argv:
    assert body==out.read_text()
else:
    out.write_text(body)
