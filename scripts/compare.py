"""Run the same input on immutable P1 place sources, the candidate, and three one-change controls."""
import csv
import hashlib
import io
import subprocess
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

HEADER = ('build,wall,side,mode,angle_deg,first_tick,normal_x,normal_z,in_vx,in_vz,out_vx,out_vz,'
          'in_speed,out_speed,retained_pct,first_tangent_studs,tangent_1s_studs,contacts_1s,speed_1s,'
          'recover_60_s,clear_1stud_s,slip_before,slip_after,gauge_before,gauge_after,drift_before,'
          'drift_after,boost_before,boost_after')

def compare():
    xml = Path('build/GalacticRacing-P1.rbxlx').read_bytes()
    assert hashlib.sha256(xml).hexdigest() == '08a436a5991114af03d6e4c0a9d99737ceeb45a65b88dd3a677c4b9bc127eb1d'
    with tempfile.TemporaryDirectory(dir='tests') as directory:
        p = Path(directory)
        old = p / 'before'
        old.mkdir()
        for v in ET.fromstring(xml).iter('Item'):
            if v.get('class') == 'ModuleScript':
                pr = {a.get('name'): a.text for a in v.find('Properties')}
                (old / (pr['Name'] + '.luau')).write_text(pr['Source'])

        def run(label, source):
            bench = p / 'run.luau'
            bench.write_text(Path('tests/contact.luau').read_text().replace('../src/shared/', source))
            out = subprocess.check_output([str(Path('.tools/luau').resolve()), str(bench), '-a', label], text=True)
            rows = out.strip().splitlines()
            assert len(rows) == 36 and all(x.startswith(label+',') for x in rows)
            return rows

        base = run('P1','./before/')
        candidate = run('P1A','../../src/shared/')
        raw = HEADER+'\n'+'\n'.join(base+candidate)+'\n'
        Path('evidence/contact-ab.csv').write_text(raw)
        for row in csv.DictReader(io.StringIO(raw)):
            if row['build'] != 'P1A':
                continue
            angle = int(row['angle_deg']); value = float(row['retained_pct'])
            assert {10: (96,100.00001),45:(55,78),90:(5,24)}[angle][0] <= value <= {10:100.00001,45:78,90:24}[angle],row
            assert row['gauge_before'] == row['gauge_after'] and row['boost_before'] == row['boost_after']
            if angle == 10:
                assert float(row['tangent_1s_studs']) >= 70 and float(row['speed_1s']) >= 65,row
                if row['mode']=='drift': assert row['drift_after']=='true'
            if angle == 90 and row['mode']=='gas': assert 0 < float(row['recover_60_s']) <= 2.5
        print('PASS 36 paired wall trials: two rail fixtures, both sides, 3 angles x 3 drive states')

        # Diagnostic controls, NOT alternate production engines. Retain original response
        # except for the named operation. The residual experiment uses one extra safe sweep.
        driver = old/'Driving.luau'
        original = driver.read_text()
        residual = original.replace('s.x = x\n\ts.z = z','local ax,az=s.x,s.z\n\tlocal dx,dz=s.vx*dt,s.vz*dt\n\ts.x = x\n\ts.z = z')
        residual = residual.replace('s.window = 0\n\tend\n\tlocal surface', '''s.window = 0
        local vv=dx*dx+dz*dz
        local used=math.clamp(((x-ax-.002*wx)*dx+(z-az-.002*wz)*dz)/math.max(1e-12,vv),0,1)
        x,z=sweep(x,z,s.vx*dt*(1-used),s.vz*dt*(1-used),c.radius)
        s.x=x;s.z=z
    end
    local surface''')
        assert 'local used=' in residual
        controls=[('P1_no_global_drag',original.replace('* 0.90','* 1.0')),
                  ('P1_resume_once',residual),
                  ('P1_keep_drift',original.replace('s.drifting = false\n\t\ts.window = 0','-- contact does not cancel the drift/window'))]
        out=[]
        for label,src in controls:
            assert src!=original
            driver.write_text(src)
            out.extend(run(label,'./before/'))
        Path('evidence/contact-ablation.csv').write_text(HEADER+'\n'+'\n'.join(out)+'\n')
        print('PASS 108 diagnostic runs: original minus one contact behavior at a time')

if __name__=='__main__': compare()
