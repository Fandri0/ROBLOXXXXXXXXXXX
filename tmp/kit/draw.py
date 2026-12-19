from prompts import *
from reportlab.pdfgen import canvas
from reportlab.pdfbase import pdfmetrics as fm
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.pagesizes import A4
from reportlab.lib.colors import HexColor as C
from PIL import Image
for face,name in zip('rbsxm',['segoeui','segoeuib','seguisb','seguibl','consola']):fm.registerFont(TTFont(face,'C:/Windows/Fonts/'+name+'.ttf'))
W,H=A4;X=35;R=W-X;L=R-X
N='#101C42';I='#1B2C50';B2='#425876';T='#07736B';V='#5143D5';BLUE='#2456C5';MINT='#4CF8D3';LIGHT='#EFF3FA';MILD='#EDF9F6';WHT='#FFFFFF';LAV='#EFEEFF';LINE='#D9E4F3'
pdfdir=O/'pdf';pdfdir.mkdir(exist_ok=True)
def length(t,f='r',s=11):return fm.stringWidth(str(t),f,s)
def wrap(t,w,f='r',s=11):
 lines=[]
 for par in str(t).splitlines():
  ln=''
  for a in par.split():
   nx=(ln+' '+a).strip()
   if length(nx,f,s)>w and ln:lines.append(ln);ln=a
   else:ln=nx
  lines.append(ln)
 return lines
class Doc:
 def __init__(self,f,title,label='БРОСЬ ВИДЕОКАРТУ!    /    ПЛАН РАЗРАБОТКИ'):
  self.file=pdfdir/f;self.c=canvas.Canvas(str(self.file),pagesize=A4,pageCompression=1)
  self.c.setAuthor('Брось видеокарту!'); self.c.setTitle(title);self.n=0;self.label=label
 def box(self,x,y,w,h,color,r=0):
  c=self.c;c.setFillColor(C(color))
  if r:c.roundRect(x,H-y-h,w,h,r,stroke=0,fill=1)
  else:c.rect(x,H-y-h,w,h,stroke=0,fill=1)
 def text(self,x,y,t,f='r',s=11,c=I,align='left',width=None):
  t=str(t)
  if width and length(t,f,s)>width:s=min(s,width/length(t,f,1))
  if s<7.4:print('small',self.n,round(s,2),t[:48])
  w=length(t,f,s)
  if align=='right':x-=w
  if align=='center':x-=w/2
  if x<0 or x+w>W+0.2 or y>H-1:print('overflow',self.n,t[:28])
  self.c.setFillColor(C(c));self.c.setFont(f,s);self.c.drawString(x,H-y-s*.82,t)
 def para(self,y,t,x=X,w=L,s=11,lead=None,c=I,f='r'):
  lead=lead or s*1.4
  for ln in wrap(t,w,f,s):
   if length(ln,f,s)>w+.1:print('wordclip',self.n,ln[:60])
   self.text(x,y,ln,f,s,c);y+=lead
  return y
 def h(self,y,t,x=X,w=L,s=16):self.text(x,y,t,'b',s,N,width=w);return y+s+10
 def link(self,x,y,t,url,w=L,s=10,c=BLUE):
  self.text(x,y,t,'s',s,c,width=w)
  self.c.linkURL(url,(x,H-y-s-4,x+min(length(t,'s',s)+6,w),H-y+3),relative=0,thickness=0)
 def pic(self,y,file,w=L,x=X,h=None):
  p=file if isinstance(file,Path) else A/(file+'.png')
  with Image.open(p) as im:iw,ih=im.size
  if not h:h=w*ih/iw
  self.c.drawImage(str(p),x,H-y-h,w,h,mask='auto',preserveAspectRatio=True,anchor='c')
  return y+h
 def note(self,y,title,body,w=L,x=X,bg=MILD,accent=T,s=10.6):
  h=len(wrap(body,w-28,'r',s))*s*1.4+44
  self.box(x,y,w,h,bg,8);self.text(x+14,y+11,title,'b',11.5,accent,width=w-28)
  self.para(y+31,body,x+14,w-28,s)
  return y+h
 def table(self,y,cols,rows,ws,align='',rh=22,s=10,x=X,w=L,first=(),hl=(),hd=24):
  ws=[v*w/sum(ws) for v in ws];align=align.ljust(len(ws))
  for i,row in enumerate([cols]+rows):
   h=hd if not i else rh
   self.box(x,y,w,h,N if not i else (MILD if i-1 in hl else ('#F1F5FB' if i%2 else WHT)))
   xx=x
   for j,(a,ww) in enumerate(zip(row,ws,strict=True)):
    right=align[j]=='r';sz=s if i else min(9.5,s)
    face='b' if not i else ('s' if j in first else 'r')
    self.text(xx+ww-6 if right else xx+6,y+(h-sz)/2-0.4,a,face,sz,(WHT if not i else T if i-1 in hl else N if j in first else I),'right' if right else 'left',ww-12)
    xx+=ww
   y+=h
  self.box(x,y,w,.7,LINE)
  return y
 def start(self,title,section='Прототип',sub='',size=26):
  if self.n:self.c.showPage()
  self.n+=1;self.c.bookmarkPage('p'+str(self.n));self.c.addOutlineEntry(f'{self.n:02d}   {title}','p'+str(self.n))
  self.box(X,25,9,9,V,2);self.box(X+11,25,9,9,'#16C3AA',2)
  self.text(X+28,25,self.label,'b',8.2,B2)
  self.text(R,24,section.upper(),'b',8.6,V,'right')
  self.box(X,44,L,.8,LINE)
  self.text(X,62,title,'x',size,N,width=L)
  y=101
  if sub:y=self.para(y,sub,s=11.1,c=B2)+12
  self.box(X,H-45,L,.8,LINE);self.text(X,H-32,'ROBLOX  /  ДИЗАЙН И РАЗРАБОТКА                                       ВЕРСИЯ  0.1     •     ДЕКАБРЬ  2026','s',8.1,B2)
  self.text(R,H-35,f'{self.n:02d}','b',12,V,'right')
  return y
 def check(self,y):
  if y>790:print('BOTTOM',self.n,round(y))
  elif y<615:print('sparse',self.n,round(y))
 def finish(self):self.c.save();print(self.n,self.file.name)
art_prompts=[
('Площадь и стартовая плата','Горизонтальный кадр 16:9 с высоты плеча блочного аватара. Аватар слева держит маленькую бирюзовую видеокарту с изолентой. Под ногами сочная салатовая плата с крупными квадратными выступами. Золотые контакты по краям ведут взгляд к арке из двух мониторов. Справа виден синий сад. Солнечный день, простые формы, чистая центральная полоса, без надписей.'),
('Скульптуры для инвентаря','Три отдельные 3D-модели в одинаковом масштабе и ракурсе на тёмно-синем фоне. Слева толстая мятная лента образует узел из трёх петель, в центре оранжевое солнце из стеклянных клиньев, справа волна из сине-фиолетовых брусьев. Сохрани пустоты между деталями. Добавь блик по верхней грани и мягкую тень. Без лиц, глаз, букв, логотипов и текста.'),
('Сад после расширения','Игровой вид в три четверти сверху. Синяя печатная плата, ровно двенадцать разъёмов, две группы по шесть. Между ними свободная дорожка к одному большому монитору. На трёх местах световые скульптуры. Ажурное ограждение из золотых контактов ниже пояса аватара. Покажи два свободных зелёных плюса на переднем плане.'),
('Текстура дорожек','Квадратная бесшовная текстура 512 × 512 с альфа-каналом, вид строго сверху. Две плоские медные дорожки одной ширины входят слева на четверти и половине высоты. Поверни их под 45 градусов и верни к исходной высоте на правой кромке. Две контактные площадки в середине. Одинаковые края, без теней, перспективы и букв. Проверь сеткой 3 × 3 перед загрузкой.')]
save(P/'Art.md','# Промпты для визуальной разработки\n\n'+('\n\n'.join('## '+t+'\n\n'+b for t,b in art_prompts))+'\n\nИгровой рельеф уже есть в Studio/Textures/Studs.png. Промпты служат для разработки следующих вариантов. Проверь стыки и прозрачность любой новой текстуры.')
