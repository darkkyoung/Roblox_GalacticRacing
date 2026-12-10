"""Borrow service adapters (never execute baseline test code on import)."""
import ast,subprocess,tempfile
from pathlib import Path
def literal(path,key):
 for n in ast.parse(Path(path).read_text()).body:
  if isinstance(n,ast.Assign) and getattr(n.targets[0],'id',None)==key:return ast.literal_eval(n.value)
 raise KeyError(key)
def run(src):
 with tempfile.NamedTemporaryFile('w',suffix='.luau',dir='scripts') as f:
  f.write(src);f.flush();subprocess.run(['.tools/luau',f.name],check=True)
