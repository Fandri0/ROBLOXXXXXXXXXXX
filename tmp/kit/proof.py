from pathlib import Path
from PIL import Image
import subprocess,sys
from pypdf import PdfReader
out=Path('tmp/pdfs');out.mkdir(parents=True,exist_ok=True)
key='dev' if len(sys.argv)==1 else 'pass'
f=Path('output/pdf/Throw-a-GPU-'+('Development' if key=='dev' else 'Gamepasses')+'.pdf')
r=PdfReader(f)
print(key,len(r.pages),f.stat().st_size,len(r.outline))
subprocess.run(['pdftoppm','-scale-to','550','-png',str(f),str(out/key)],check=True)
pics=sorted(out.glob(key+'-*.png'))
for start in range(0,len(pics),12):
 subset=pics[start:start+12]
 tile=Image.new('RGB',(400*min(4,len(subset)),560*((len(subset)+3)//4)),(174,189,211))
 for ix,p in enumerate(subset):tile.paste(Image.open(p),(400*(ix%4)+5,560*(ix//4)+5))
 tile.save(out/(key+'proof'+str(start//12)+'.png'))
