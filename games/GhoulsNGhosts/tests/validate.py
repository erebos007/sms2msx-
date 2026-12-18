"""Repartir d'un dossier vide et comparer sources, binaire et ressources."""
from pathlib import Path
import tempfile,sys,subprocess,shutil,hashlib
project=Path(__file__).resolve().parents[1]
original=Path(sys.argv[1]).resolve()
ref=original.read_bytes()
if hashlib.sha256(ref).hexdigest()!='19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb':
    sys.exit('Référence v1.2 incorrecte')
def files(folder):
    return {f.relative_to(folder):f.read_bytes() for f in folder.rglob('*') if f.is_file()}
with tempfile.TemporaryDirectory() as folder:
    tmp=Path(folder)
    for name in ['build.py','analyse.py','annotations.py','trace.txt','graphics.py','engine.py','levels.py','audio.py','indexer.py']:
        shutil.copy(project/name,tmp)
    shutil.copytree(project/'mesures',tmp/'mesures')
    shutil.copytree(project/'tests',tmp/'tests')
    def call(*args,check=True):
        result=subprocess.run([sys.executable,'-B',*args],cwd=tmp,capture_output=True,text=True)
        if check and result.returncode:raise RuntimeError(result.stdout+result.stderr)
        if check:print(result.stdout.strip(),flush=True)
        return result
    result=call('analyse.py',original,'src')
    if result.stdout!=(project/'coverage.txt').read_text():raise ValueError('Couverture')
    if files(tmp/'src')!=files(project/'src'):raise ValueError('Sources')
    call('build.py')
    output=tmp/'GNG-v1.2.sms'
    if output.read_bytes()!=ref or (project/output.name).read_bytes()!=ref:raise ValueError('Comparaison binaire')
    call('tests/routines.py')
    call('tests/decoder.py',output)
    call('graphics.py','export',output,'tiles')
    call('graphics.py','import',output,'tiles','import.sms')
    if (tmp/'import.sms').read_bytes()!=ref:raise ValueError('Réinsertion')
    call('levels.py',output,'zones')
    call('tests/terrain.py',output,'zones')
    call('audio.py',output,'sons')
    call('indexer.py','index')
    for d in ('zones','tiles','sons','index'):
        if files(tmp/d)!=files(project/d):raise ValueError(d)
        print(d,'reproduit')
    output.unlink()
    src=tmp/'src/bank00.asm'
    src.write_text(src.read_text().replace('    DI ','    EI ',1))
    result=call('build.py',check=False)
    if not result.returncode or 'SHA-256 différent' not in result.stderr or output.exists():raise ValueError('Mutation non détectée')
    print('16 sources reproduites, ROM identique, mutation DI → EI rejetée')
