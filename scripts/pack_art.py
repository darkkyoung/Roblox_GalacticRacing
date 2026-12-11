from pathlib import Path
import zipfile
src=Path('art')
with zipfile.ZipFile(src/'Foundry-exports.zip','w',compression=zipfile.ZIP_DEFLATED,compresslevel=9) as z:
 for f in sorted([*src.glob('*.glb'),src/'brushed-roughness.png',*src.glob('*.wav')]):
  info=zipfile.ZipInfo(f.name,(2026,12,10,0,0,0));z.writestr(info,f.read_bytes(),compress_type=zipfile.ZIP_DEFLATED,compresslevel=9)
