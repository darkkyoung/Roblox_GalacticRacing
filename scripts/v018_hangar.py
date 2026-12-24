"""Only the deck lettering changes in v0.18. Retain the validated hemisphere."""
from pathlib import Path
import sys
base=Path("v016/editor/Hangar.model.json").read_text()
old="H Y B R I D     /     1 6"
assert base.count(old)==2
result=base.replace(old,"D Y N A M I C    /    1 8")
p=Path("v018/editor/Hangar.model.json")
if "--check" not in sys.argv:
    p.parent.mkdir(exist_ok=True)
    p.write_text(result)
assert p.read_text()==result
print("PASS v0.18 deck signs and v0.16 hemisphere retained")
