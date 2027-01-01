"""ViceGlide Windows installer. No game archive is opened for writing."""
from pathlib import Path as P
import hashlib, os, shutil, subprocess as sp, sys, tempfile, urllib.request, zipfile, time, ctypes
ROOT=P(__file__).resolve().parent
URL='https://github.com/Two-Play/openRAGE/releases/download/v0.9.0/openrage-v0.9.0-windows-x86_64.zip'
ZIP='c140543135d9628201ab36e72415bdf2a4dd5b03e81d565f5cfa8270848d344e'
EXE='d01c0a3bac6cf2bdaf377d58e3aa18ce4283aa35189d72be40a02802872562b1'
CAT=P('mods/stream/am_electronics.ztyp')
def require(ok,msg):
 if not ok: raise RuntimeError(msg)
def sha(f):return hashlib.sha256(f.read_bytes()).hexdigest()
def choose(title):
 ps='Add-Type -AssemblyName System.Windows.Forms; $d=New-Object Windows.Forms.FolderBrowserDialog; $d.Description="'+title+'"; $d.ShowNewFolderButton=$false; if($d.ShowDialog() -eq "OK"){[Console]::OutputEncoding=[Text.Encoding]::UTF8; Write-Output $d.SelectedPath}'
 a=sp.check_output(['powershell.exe','-NoProfile','-STA','-Command',ps],encoding='utf8').strip().lstrip('\ufeff');require(a,'Cancelled');return P(a).resolve()
def tool(tmp):
 f=ROOT/'openrage.exe'
 if not f.exists():
  print('Downloading openRAGE 0.9.0 from Two-Play on GitHub (47 MB)...',flush=True)
  z=tmp/'tool.zip'
  with urllib.request.urlopen(URL,timeout=60) as h,z.open('wb') as out:shutil.copyfileobj(h,out)
  require(sha(z)==ZIP,'Unexpected openRAGE download')
  with zipfile.ZipFile(z) as a:
   name,=[n for n in a.namelist() if P(n).name.lower()=='openrage.exe'];f=tmp/'openrage.exe';f.write_bytes(a.read(name))
 require(sha(f)==EXE,'Expected official openRAGE 0.9.0 x64');return f
def build(game,tmp):
 require((game/'levels.rpf').is_file(),'Select the game folder containing levels.rpf')
 d=tmp/'inputs';d.mkdir();base=tmp/'base';fleet=tmp/'fleet';src='levels.rpf/levels/americas/props/electronics/'
 sp.run([tool(tmp),'--game',game,'extract',src+'am_electronics.rpf/Prop_Am_Camera_Action_01a.#dr',src+'am_electronics_metadata.rpf/am_electronics.#typ','-o',d],check=True,cwd=tmp)
 print('Building 12 wheels locally...',flush=True)
 for script,args in [('build_prop',[ROOT/'sdk080',d,base]),('build_garage',[ROOT/'sdk120',d,base/CAT.name,ROOT/'model/garage',fleet])]:
  sp.run([sys.executable,'-I',ROOT/'tools'/(script+'.py'),*args],check=True,cwd=tmp)
 files={p.relative_to(ROOT):p for sub in ('scripts','mods') for p in (ROOT/sub).rglob('*') if p.suffix in ('.luau','.wav','.zcd')}
 for folder in (base,fleet):
  for p in folder.rglob('*'):
   if p.suffix in ('.zdr','.ztyp'):files[CAT.parent/p.relative_to(folder)]=p
 models=sorted(k for k in files if k.suffix=='.zdr');require(len(models)==12 and len(files)==90,'Incomplete package')
 require(hashlib.sha256(b''.join(files[k].read_bytes() for k in models+[CAT])).hexdigest()=='78105bac8b39c736245fc29e84bda6a4557f6a6b0f4a3ff22324ea090cf3d044','Generated models differ from reference; nothing installed')
 return files
def closed():
 tasks=sp.check_output(['tasklist.exe','/FO','CSV','/NH']).lower()
 require(not any(n in tasks for n in (b'game_scarlett_master.exe',b'suspect-native.exe',b'suspect-classic.exe',b'vodka.exe')),'Close GTA VI and its runner first')
def install(dest,files):
 changed=[];backup=dest/'ViceGlide-backups'/time.strftime('%Y%m%d-%H%M%S')
 for k,f in files.items():
  p=dest/k;require(p.resolve()==p and not p.is_symlink(),'Redirected path: '+str(p))
  if p.exists():
   if sha(p)==sha(f):continue
   require(k!=CAT,'Another mod already uses am_electronics.ztyp. Installation cancelled without changes.')
  changed.append(k)
 if not changed:print('Already installed. All 90 files verified.');return
 require(backup.resolve()==backup,'Redirected backup path');backup.mkdir(parents=True,exist_ok=False);done=[]
 try:
  for k in changed:
   p=dest/k;b=backup/k;p.parent.mkdir(exist_ok=True,parents=True)
   if p.exists():b.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(p,b);require(sha(b)==sha(p),'Backup failed')
   with tempfile.NamedTemporaryFile(dir=p.parent,delete=False) as t:q=P(t.name)
   try:shutil.copyfile(files[k],q);os.replace(q,p);done.append(k)
   finally:q.unlink(missing_ok=True)
  require(all(sha(dest/k)==sha(f) for k,f in files.items()),'Verification failed')
 except BaseException:
  for k in reversed(done):
   if (backup/k).exists():shutil.copy2(backup/k,dest/k)
   else:(dest/k).unlink(missing_ok=True)
  raise
 print('ViceGlide 1.0.1 installed. 90 files verified. Backup:',backup)
def main():
 test=len(sys.argv)==3 and sys.argv[1]=='--self-test'
 if test:game=P(sys.argv[2]).resolve()
 else:
  closed();game=choose('1/2 - GTA VI: select the folder containing levels.rpf');dest=choose('2/2 - VISE: select the runner containing vise_core.dll')
  require(all((dest/n).is_file() for n in ('vise_core.dll','plugins/vise-luau.asi','plugins/vise-vfs.asi','scripts/lib/body_prop.luau')),'Select a VISE 1.2.1 runner with Luau, VFS and BodyProp')
  if ctypes.windll.user32.MessageBoxW(None,'Install ViceGlide 1.0.1 here?\n'+str(dest)+'\nUses openRAGE 0.9.0 (downloaded from GitHub if missing).','ViceGlide',36)!=6:return
 with tempfile.TemporaryDirectory(prefix='ViceGlide-') as name:
  tmp=P(name);files=build(game,tmp)
  if test:
   dest=tmp/'sandbox';install(dest,files);install(dest,files);(dest/CAT).write_bytes(b'conflict')
   try:install(dest,files)
   except RuntimeError as err:require('Another mod' in str(err) and (dest/CAT).read_bytes()==b'conflict','Conflict not preserved');print('PASS: clean install, repeat, conflict protection')
   else:raise RuntimeError('Conflict not detected')
  else:closed();install(dest,files)
if __name__=='__main__':main()
