from pathlib import Path
import subprocess,sys,os
os.environ["PYTHONPATH"]=str(Path.cwd())
Path('retreat/add.py').write_text(Path('six/add.py').read_text().replace('six/updated','retreat/updated'))
src="six/updated.tae"
for kind,params in [(0,[122,0,-1,6]),(0,[73,0,-1,6]),(0,[23,0,-1,6]),(67,[5025,0,0,0])]:
 subprocess.run([sys.executable,'retreat/add.py',src,'3061',str(kind),'65','68',*map(str,params)],check=True)
 src="retreat/updated.tae"

