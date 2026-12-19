from pathlib import Path
from pypdf import PdfReader
import csv,io,os,json,zipfile,shutil,re,xml.etree.ElementTree as xml
O=Path('output')
K=O/'ProjectKit';G=O/'Gamepasses';P=K/'Prompts'
shutil.copyfile(O/'pdf/Throw-a-GPU-Development.pdf',K/'Plan.pdf')
shutil.copyfile(O/'pdf/Throw-a-GPU-Gamepasses.pdf',G/'Guide.pdf')
docs=[]
for key,f,n in [('core',K/'Plan.pdf',31),('passes',G/'Guide.pdf',3)]:
 obj=PdfReader(f);assert len(obj.pages)==n
 pages=[p.extract_text() for p in obj.pages];docs.append(pages)
 assert all(len(t)>120 and '\ufffd' not in t and '\x00' not in t for t in pages)
 print(key,len(pages),'pages',sum(len(p.get('/Annots',[])) for p in obj.pages),'links')
master=(P/'00-Master.md').read_text(encoding='utf8')
models=json.loads((K/'Balance/Models.json').read_text(encoding='utf8'))
co=list(csv.reader((K/'Balance/Income.csv').read_text(encoding='utf-8-sig').splitlines(),delimiter=';'))
assert len(co)==199
for m,r in zip(models,co[1:],strict=True):
 id=m['id'];name=m['name']
 assert name==r[1] and str(id)==r[0]
 def val10(x):return round(float(x.replace(' ','').replace(',','.'))*10)
 assert list(map(val10,r[-5:]))==m['rates10']
 inline=next(line for line in master.splitlines() if line.startswith(f'| {id} | {name} |'))
 assert [val10(x) for x in inline.strip('|').split('|')[-5:]]==m['rates10']
 page=docs[0][22+(id-1)//25]
 assert name in page,(id,name)
 check=re.sub(r'\s+','',page)
 val=''.join(r[-5:]).replace(' ','')
 assert val in check,(id,val)
for f in P.glob('*.md'):
 assert not re.search(r'робукс|монетизац|gamepass|донат|robux|платн[аыо]|геймпасс|нейропасс|пропуск[аи] за',f.read_text(encoding='utf-8'),re.I),f
assert len(list(P.glob('[0-9]*.md')))==11
print('Verified 198 IDs and 990 data points across PDF/JSON/CSV/master prompt. Prompt isolation OK.')
for file,dir,n in [(K/'Studio/StudioKit.rbxmx',K/'Studio',4),(G/'Gamepasses.rbxmx',G/'src',6)]:
 scripts=xml.parse(file).findall('.//ProtectedString')
 assert len(scripts)==n
 src=[i.read_text(encoding='utf8') for i in dir.rglob('*.luau')]
 assert sorted(x.text for x in scripts)==sorted(src)
 print('model source match',file.name,n)
for folder,name in [(K,'Throw-a-GPU-ProjectKit.zip'),(G,'Throw-a-GPU-Gamepasses.zip')]:
 dest=O/name
 with zipfile.ZipFile(dest,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=5) as z:
  for file in sorted(folder.rglob('*')):
   if file.is_file() and '__pycache__' not in file.parts and not any(part.startswith('.') for part in file.parts) and file.suffix not in ('.exe','.pyd','.dll'):
    z.write(file,file.relative_to(O).as_posix())
 with zipfile.ZipFile(dest) as z:
  assert z.testzip() is None
  assert all(f.startswith(folder.name+'/') for f in z.namelist())
  print(name,len(z.namelist()),round(dest.stat().st_size/1024/1024,2),'MiB')
