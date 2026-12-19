from pathlib import Path
for f in ['mainpdf','middle','end']:
 exec(compile(Path('tmp/kit/'+f+'.py').read_text(encoding='utf-8'),f,'exec'))
