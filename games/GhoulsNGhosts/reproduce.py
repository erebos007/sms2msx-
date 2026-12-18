"""Reconstituer les sorties privées dans un dossier neuf, hors des sources suivies."""
import hashlib,sys,subprocess,shutil
from pathlib import Path
src=Path(__file__).resolve().parent
rom=Path(sys.argv[1]).resolve()
if hashlib.sha256(rom.read_bytes()).hexdigest()!='19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb':
    sys.exit('ROM v1.2 incorrecte')
out=Path(sys.argv[2]).resolve()
if out.is_relative_to(src):sys.exit('Choisir un nouveau répertoire extérieur au projet')
shutil.copytree(src,out,ignore=shutil.ignore_patterns('__pycache__','.git'))
def run(*args,stdout=None):
    subprocess.run([sys.executable,'-B',*args],cwd=out,check=True,stdout=stdout)
with (out/'coverage.txt').open('w') as f:run('analyse.py',rom,'src',stdout=f)
run('build.py',rom)
run('graphics.py','export',rom,'tiles')
run('levels.py',rom,'zones')
run('audio.py',rom,'sons')
run('indexer.py','index')
with (out/'VALIDATION.txt').open('w') as f:run('tests/validate.py',rom,stdout=f)
print((out/'VALIDATION.txt').read_text())
