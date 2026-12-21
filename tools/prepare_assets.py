"""Download only the pinned, CC0 source files. Generated game assets are offline."""
import hashlib, json, pathlib, subprocess, sys, concurrent.futures, tempfile
ROOT=pathlib.Path(__file__).resolve().parents[1]
DEST=ROOT/'assets'/'generated'
CACHE=ROOT/'.asset-cache'
DEST.mkdir(parents=True,exist_ok=True)
CACHE.mkdir(exist_ok=True)
(CACHE/'.gdignore').touch()
MAN=json.loads((ROOT/'tools'/'asset_manifest.json').read_text())
def get(entry):
    path=CACHE/entry['path'];path.parent.mkdir(parents=True,exist_ok=True)
    def correct(p):
        return p.exists() and hashlib.sha256(p.read_bytes()).hexdigest()==entry['sha256'] if 'sha256' in entry else p.exists() and hashlib.md5(p.read_bytes()).hexdigest()==entry['md5']
    if correct(path): return
    temp=path.with_suffix(path.suffix+'.part')
    subprocess.run(['curl','-fL','--retry','3','--max-time','120',entry['url'],'-o',str(temp)],check=True)
    if not correct(temp): raise RuntimeError('Source integrity check failed: '+str(path))
    temp.replace(path)
with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool: list(pool.map(get,MAN))
import shutil
for old in ["human.glb","human_lod.glb","rock.glb","fern.glb","pine.glb","pine_lod.glb","grass.glb"]:
    (DEST/old).unlink(missing_ok=True)
for file in (CACHE/'ground').glob('*.jpg'):
    shutil.copy2(file,DEST/('ground_'+file.name))
for src,dst in [('tree_small_02_leaves_diff_1k.jpg','leaf_atlas.jpg'),('tree_small_02_diff_1k.jpg','bark_atlas.jpg')]:
    shutil.copy2(CACHE/'tree_small_02'/'textures'/src,DEST/dst)
subprocess.run(['blender','-b','-t','2','--python-exit-code','1','--python',str(ROOT/'tools'/'build_human.py'),'--',str(DEST),str(CACHE)],check=True)
for f in ['human.glb','human_lod.glb','rock.glb','fern.glb','pine.glb','pine_lod.glb','grass.glb']:
    if not (DEST/f).is_file(): raise RuntimeError('Missing generated model: '+f)
