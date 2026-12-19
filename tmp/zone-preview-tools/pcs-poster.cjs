const {chromium}=require("playwright-core"),fs=require("fs")
;(async()=>{
 const browser=await chromium.launch({headless:true,channel:'chrome',args:['--disable-gpu']})
 try{
 const p=await browser.newPage()
 const input=fs.readFileSync('C:/Users/Пользователь/.codex/visualizations/2026/12/19/01a28bce-63da-7013-8e81-4f5a0b5210c0/mining-pcs.html','utf8')
 const js=input.split('<script>')[1].split('</script>')[0].replace("const canvas=find(","window.art={models,H,drawPC,compact};const canvas=find(")
 await p.setContent(input.split('<script>')[0])
 await p.addScriptTag({content:js})
 const imgs=await p.evaluate(()=>{
 const {models,H,drawPC,compact}=window.art
 const c=document.createElement('canvas'),g=c.getContext('2d')
 c.width=2520;c.height=2540
 function block(x,y,w,h,r,col){g.fillStyle=col;g.beginPath();g.roundRect(x,y,w,h,r);g.fill()}
 function label(txt,x,y,sz,col,align='left',width=2400){g.font='900 '+sz+'px Segoe UI';g.fillStyle=col;g.textAlign=align;g.fillText(txt,x,y,width)}
 block(0,0,2520,2540,0,'#0b1227')
 label('БРОСЬ ВИДЕОКАРТУ!',50,61,29,'#50ddff')
 label('Компьютеры для майнинга',46,147,80,'#f4f7ff')
 label('22 установки   /   5 серий',2470,136,44,'#eff4ff','right')
 let index=0
 for(let group=0;group<5;group++){
   const n=[5,5,5,4,3][group],w=2440/n
   const row=195+group*452
   for(let j=0;j<n;j++){
     const i=index++,v=models[i],cx=40+w*(j+.5)
     let bg=g.createRadialGradient(cx,row+167,0,cx,row+167,340)
     bg.addColorStop(0,H(v.hue,32,66));bg.addColorStop(1,'#152341')
     block(50+j*w,row,w-20,431,22,bg)
     label(v.series.toUpperCase(),75+j*w,row+42,25,H(v.hue,77))
     label('#'+String(v.id).padStart(2,'0'),5+(j+1)*w,row+42,26,'#c3cff3','right')
     drawPC(g,i,.65,cx+5,row+(i<5?204:i<10?215:230),i>17?180:191)
     label(v.name,cx,row+352,42,'#f8fcff','center',w-60)
     label('+'+compact(v.xpPerSecond)+' опыта/с',cx,row+401,30,'#93fac2','center')
   }
 }
 label('Опыт разгона увеличивает дальность броска. Скорость майнинга указана для прототипа.',51,2500,28,'#c2d4ff')
 const s=document.createElement('canvas');s.width=882;s.height=889;s.getContext('2d').drawImage(c,0,0,882,889)
 return [c.toDataURL(),s.toDataURL()]
 })
 for(let j=0;j<2;j++)fs.writeFileSync(j?'pc-look.png':'../../output/collection/PC-lineup.png',Buffer.from(imgs[j].split(',')[1],'base64'))
 }finally{await browser.close()}
})()
