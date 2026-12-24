"""Pack the six Blender lighting passes and four repeating in-game materials."""
from pathlib import Path
import base64
from subprocess import check_output as run

root = Path("v022")
names = "Sable Iris Tern Manta Vector Anvil".split()
for i, key in enumerate(names + "road stone sand alloy".split()):
    portrait = i < 6
    path = root / "art" / ((key if portrait else "tile" + str(i-6)) + ".png")
    if portrait:
        args = ["-resize","704x352!","+dither","-colors","248","-background","black","-alpha","background"]
    else:
        args = ["-resize","64x64!","+dither","-colors","100","(","+clone","-flop",")","+append","(","+clone","-flip",")","-append"]
    pixels = run(["magick",path,*args,"-alpha","on","-depth","8","rgba:-"])
    assert len(pixels) == 4 * (704*352 if portrait else 128*128)
    raw = run(["zstd","-q","-18","-c"],input=pixels)
    txt = base64.b64encode(raw).decode()
    print(key,len(raw),len(txt))
    assert len(txt)<190000
    (root/"client"/f"Media{key}.luau").write_text(f"return [[{txt}]]\n")
