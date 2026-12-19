from pathlib import Path
import json,math,csv,re,shutil,collections,itertools
root=Path.cwd()
O=root/'output'; K=O/'ProjectKit'; A=K/'Art'; B=K/'Balance'; S=K/'Studio'; P=K/'Prompts'
def read(f): return json.loads((O/f'collection/{f}.json').read_text('utf-8-sig'))
def dump(f,data): (B/(f+'.json')).write_text(json.dumps(data,ensure_ascii=False,indent=2),encoding='utf-8')
def pretty(x):return f"{x:,}".replace(',',' ') if type(x)==int else str(x).replace('.',',')
models=read('models');pcs=read('computers');gpus=read('gpus')
rates=[1,1.5,3,5,10]
skins=['Базовый','Золотой','Алмазный','Изумрудный','Радужный']
rarities=[next(m['rarity'] for m in models if m['rarityId']==j) for j in range(1,13)]
mut=[9400,480,95,22,3]
pcprices=[0,40,220,850,3000,9500,25000,60000,160000,450000,1100000,2700000,6200000,14000000,32000000,70000000,150000000,320000000,720000000,1500000000,3400000000,8000000000]
gpuprices=[0,120,750,4500,24000,130000,600000,2700000,12500000,56000000,220000000,760000000,2600000000,9500000000,None]
for t,xs in [(pcs,pcprices),(gpus,gpuprices)]:
 for item,p in zip(t,xs,strict=True): item.update(price=p)
slots=[{'size':s,'price':p} for s,p in zip([3,6,9,12,15,18,21,24,27,30],[0,600,8000,65000,530000,3500000,22000000,170000000,1300000000,9400000000])]
zn=['Долина компьютеров','Водяное охлаждение','Системная ошибка','Лазерная шина','Медная кузница','Стеклянный кэш','Турбинный зал','Звуковая матрица','Плазменный реактор','Шторм данных','Звёздный архив','Орбитальная сеть','Петля времени','Горизонт событий','Сердце сети']
gates=[0,10,100,900,8000,75000,600000,5000000,40000000,250000000,1400000000,6500000000,28000000000,120000000000,500000000000,900000000000]
marks=[0,60,140,236,348,476,620,780,956,1148,1356,1580,1820,2076,2348,2636]
bases=[2,4,12,22,48,110,240,550,1300,3000,6800,15500,35000,82000,190000]
sets=[[1,11,21,30,39],[2,12,22,40,47],[13,23,31,41,100],
[3,6,14,16,24,27,32,42],[4,7,15,17,25,28,33,43],[5,8,18,20,26,29,34,44],[9,10,19,35,36,37,38,45],
[46,48,49,50,51,55,56,62],[52,53,54,57,58,63,64,68],[59,60,61,65,66,69,70,73],
[67,71,72,74,75,76,77,88],[78,79,80,81,82,83,89,101],[84,85,86,87,90,91,92,102],
[93,94,95,96,97,103,104],[98,99,105,106,107]]
assert sorted(sum(sets,[]))==list(range(1,108))
zdata=[]
for ix,ids in enumerate(sets):
 base=bases[ix]
 cost=[s for s in [1,1.3,1.7,2.2,3,4.3,6.2,9] if True]
 prices=[[2,4,10,40,80],[4,8,20,72,120],[12,26,64,128,48000]][ix] if ix<3 else [int(base*v) for v in cost[:len(ids)]]
 if ix==14:prices=[190000,290000,570000,950000,1750000]
 weights=[6500,2600,790,100,10] if ix<2 else [650000,260000,79000,10999,1] if ix==2 else ([5500,2400,1150,550,255,105,35,5] if len(ids)==8 else [5500,2400,1150,550,290,95,15] if len(ids)==7 else [7000,2600,340,55,5])
 for rank,(mid,v,w) in enumerate(zip(ids,prices,weights,strict=True)):
  models[mid-1].update(income=v,zone=ix+1,weight=w,rank=rank+1)
 zdata.append(dict(id=ix+1,name=zn[ix],start=marks[ix],stop=marks[ix+1],xp=gates[ix],nextXP=gates[ix+1],luck=[1,1.3,1.7,2.2,2.9,3.7,4.7,6,7.5,9,11,14,18,23,30][ix],pool=ids))
for x in models[107:]:
 ix=x['id']
 if ix<=125:
  j,u=divmod(ix-108,6)
  v=[[110,240,450,900,2000,4500],[4000,7300,13500,26500,50000,105000],[48000,88000,162000,300000,580000,1050000]][j][u]
  key=[10,35,75][j];needed=[3,8,16,30,50,75][u]
  x.update(minSpecies=key,perfectAfterUnlock=needed)
  action=f"{key} разных видов из бросков, затем {needed} точных бросков"
 else:
  j=0 if ix<=159 else 1 if ix<=178 else 2;u=ix-[126,160,179][j];c=[34,19,20][j];v=round([70,100,90][j]*(11000**(u/(c-1))))
  req=1+math.floor(14*u/(c-1))
  x.update(eventPoints=(u+1)*10,minZone=req)
  action=f"{(u+1)*10} очков события и зона {req}"
 x.update(income=v,zone=0,weight=0,rank=u+1,condition=action)
assert len(set(x['name'] for x in models))==198
for m in models:
 m['rates10']=[int(m['income']*v*10) for v in rates]
for f,v in [('Models',models),('Computers',pcs),('GPU',gpus),('Zones',zdata),('Plots',slots)]:dump(f,v)
with (B/'Income.csv').open('w',encoding='utf-8-sig',newline='') as f:
 w=csv.writer(f,delimiter=';');w.writerow(['ID','Имя','Редкость','Источник','Условие','Вес',*skins])
 for m in models:w.writerow([m['id'],m['name'],m['rarity'],m['source'],m.get('condition') or zn[m['zone']-1],m['weight'],*[str(v//10) if v%10==0 else pretty(v/10) for v in m['rates10']]])
def lua(v):
 if isinstance(v,list):return '{'+(',\n' if type(v[0])==dict else ',').join(map(lua,v))+'}'
 if type(v)==dict:return '{'+','.join('['+lua(k)+']='+lua(v[k]) for k in v if v[k]!=None)+'}'
 return json.dumps(v,ensure_ascii=False)
data=dict(models=models,zones=zdata,computers=pcs,gpus=gpus,slots=slots,skins=skins,skinWeights=mut,giantChance=.01)
(S/'Balance.luau').write_text('-- ModuleScript Balance / server only\nreturn '+lua(data)+'\n',encoding='utf8')
for f in ['collection/GPU-lineup.png','collection/PC-lineup.png','collection/Neural-Index.png','imagegen/neural-forms/cores.png','imagegen/neural-garden/01-start.png','imagegen/neural-garden/02-expanded.png','imagegen/gpu-zones-v2/01-living-computers.png','imagegen/gpu-zones-v2/02-coolant-falls.png','imagegen/gpu-zones-v2/03-desktop-glitch.png']:
 shutil.copyfile(O/f,A/Path(f).name)
if __name__=='__main__':
 for z in zdata:
  print(z['id'],[models[k-1]['name'] for k in z['pool']],sum(models[k-1]['weight'] for k in z['pool']))
