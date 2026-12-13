"""Prove GLB triangles and sockets match the models used by the client."""
from collections import Counter,defaultdict
from pathlib import Path
from math import dist
import struct,json,subprocess,zipfile
from itertools import product

ships={}
for line in subprocess.check_output(['.tools/luau','scripts/airframes_export.luau'],text=True).splitlines():
    tag,*d=line.split('\t')
    if tag=='SHIP':
        ships[d[0]]=vertices,materials,faces,sockets=[],{},[],list(map(float,d[1:]))
    elif tag=='MAT':
        materials[d[0]]=list(map(int,d[1:]))
    elif tag=='V':
        vertices.append(tuple(map(float,d)))
    elif tag=='F':
        faces.append((d[4],d[3],tuple(vertices[int(k)-1] for k in d[:3])))
def read_data(idx):
    a=g['accessors'][idx]
    v=g['bufferViews'][a['bufferView']]
    n={'SCALAR':1,'VEC3':3}[a['type']]
    fmt='<'+n*{5121:'B',5123:'H',5125:'I',5126:'f'}[a['componentType']]
    stride=v.get('byteStride',struct.calcsize(fmt))
    pos=v.get('byteOffset',0)+a.get('byteOffset',0)
    return [struct.unpack_from(fmt,bin_data,pos+i*stride) for i in range(a['count'])]
def face_key(t):
    return min(t,t[1:]+t[:1],t[2:]+t[:2])
with zipfile.ZipFile('airframes/art/Airframes-GLB.zip') as z:
    assert not z.testzip() and set(z.namelist())=={s+'.glb' for s in ships}
    for name,(vertices,materials,faces,sockets) in ships.items():
        data=z.read(name+'.glb')
        magic,version,size,n,tag=struct.unpack_from('<5I',data)
        assert magic==0x46546c67 and version==2 and size==len(data) and tag==0x4e4f534a
        g=json.loads(data[20:20+n])
        bin_data=data[28+n:]
        assert not any('uri' in b for b in g['buffers'])
        assert not g.get('images')
        nodes={o['name']:o for o in g['nodes']}
        for s,side in [(-1,'L'),(1,'R')]:
            socket=nodes[name+'.Jet.'+side]['translation']
            assert dist(socket,(s*sockets[0],-.12,sockets[1]))<.00001
        expected=Counter((part,k,face_key(f)) for part,k,f in faces)
        actual=Counter()
        table=defaultdict(set)
        for v in vertices: table[tuple(round(x*10000) for x in v)].add(v)
        def resolve(p):
            key=tuple(round(x*10000) for x in p)
            found=table.get(key,())
            if not found:
                found=[v for offset in product((-1,0,1),repeat=3) for v in table.get(tuple(a+b for a,b in zip(key,offset)),())]
            v=min(found,key=lambda v:dist(p,v))
            assert dist(v,p)<1e-5
            return v
        for mesh in g['meshes']:
            part=mesh['name'].split(' | ')[1]
            for p in mesh['primitives']:
                k=g['materials'][p['material']]['name'].split(' | ')[1]
                positions=[resolve(v) for v in read_data(p['attributes']['POSITION'])]
                ids=[i[0] for i in read_data(p['indices'])]
                assert len(ids)%3==0
                for j in range(0,len(ids),3):
                    actual[(part,k,face_key(tuple(positions[i] for i in ids[j:j+3])))] += 1
        assert actual==expected,(name,len(actual),len(expected),list((expected-actual).items())[:1])
        print('GLB',name,len(vertices),'vertices',len(faces),'triangles, material groups and both sockets match Luau')
