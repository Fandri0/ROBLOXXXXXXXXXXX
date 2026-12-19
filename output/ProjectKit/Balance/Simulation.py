# Python 3.10+, standard library. Simulate the baseline from the neighboring JSON files.
from pathlib import Path
import json
def read(name):
 return json.loads(Path(__file__).with_name(name+'.json').read_text(encoding='utf-8'))
models,pcs,gpus,zdata,slots=map(read,['Models','Computers','GPU','Zones','Plots'])
gates=[z['xp'] for z in zdata]+[zdata[-1]['nextXP']]
marks=[z['start'] for z in zdata]+[zdata[-1]['stop']]
mut=[9400,480,95,22,3]

import random,statistics as stats
def probs(z,boost):
 row=[models[i-1] for i in z['pool']]
 ws=[m['weight']*(boost*z["luck"])**(j/(len(row)-1)) for j,m in enumerate(row)]
 return [v/sum(ws) for v in ws]
def simulate(seed):
 r=random.Random(seed)
 items=[20]; inc=20; bal=xp=pc=gpu=plot=throws=0; visited=1; ret=[]
 # Timed runs start immediately after the first placement. One minute = 30s PC + 6 throws of 5 seconds.
 for minute in range(1,121):
  xp=min(gates[-1],xp+pcs[pc]['xpPerSecond']*30)
  bal+=inc*30
  idx=min(14,sum(g<=xp for g in gates)-1)
  reach=min(2635,(marks[idx] if idx else 50)+(marks[idx+1]-(marks[idx] if idx else 50))*(xp-gates[idx])/(gates[idx+1]-gates[idx]))
  for _ in range(6):
   throws+=1
   bal+=inc*5
   d=int(reach*(0.6+0.4*min(1,r.random()*.45+.65)))
   z=zdata[sum(s<=d for s in marks)-1];visited=max(visited,z['id'])
   k=r.choices(z['pool'],probs(z,gpus[gpu]['luck']))[0]
   items.append(r.choices(models[k-1]['rates10'],mut)[0]);items.sort(reverse=True)
   inc=sum(items[:slots[plot]['size']])
  # Spend once per minute on the cheapest next step, including repeated upgrades.
  while True:
   opts=[]
   for i,(ix,arr) in enumerate([(pc,pcs),(gpu,gpus[:14]),(plot,slots)]):
    if ix+1<len(arr):opts.append((arr[ix+1]['price']*10,i))
   if not opts or min(opts)[0]>bal:break
   cost,t=min(opts);bal-=cost
   if t==0:pc+=1
   if t==1:gpu+=1
   if t==2:plot+=1
  inc=sum(items[:slots[plot]['size']])
  if minute in (1,5,10,20,30,60,90,120):
   ret.append([minute,visited,pc+1,gpu+1,slots[plot]['size'],inc/10])
 return ret
if __name__=='__main__':
 runs=[simulate(i) for i in range(200)]
 lines=[]
 for row in zip(*runs):
  cols=list(zip(*row));values=[round(stats.median(q)) for q in cols]+[int(sorted(cols[-1])[j]) for j in [19,179]]
  lines.append(values)
 print(lines)
