"""Keep Plaza architecture and distant service traffic. Replace just three static display ships."""
import json,sys
from pathlib import Path
source=json.loads(Path('plaza/editor/FlightDeck.model.json').read_text())
parts=source['Children']
names=[p['Name'] for p in parts]
remove=set()
for i in (1,2,3):
    start=names.index('Keel_'+str(i))
    end=names.index('Lamp_'+str(2*i))+1
    assert end-start==36 and all(not p['Properties']['CanCollide'] for p in parts[start:end])
    remove.update(names[start:end])
remove.update('VesselVolume_'+str(i) for i in range(1,7))
source['Children']=[o for o in parts if o['Name'] not in remove]
assert len(parts)-len(source['Children'])==114
out=Path('airframes/editor/FlightDeck.model.json')
body='{"ClassName":"Model","Children":[\n'+',\n'.join(json.dumps(v,separators=(',',':'),ensure_ascii=False) for v in source['Children'])+'\n]}\n'
if '--check' in sys.argv: assert body==out.read_text()
else:
    out.parent.mkdir(exist_ok=True)
    out.write_text(body)
