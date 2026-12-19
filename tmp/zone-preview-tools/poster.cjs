const {chromium}=require("playwright-core"),fs=require("fs")
;(async()=>{
 const browser=await chromium.launch({headless:true,channel:'chrome',args:['--disable-gpu']})
 try{
 const p=await browser.newPage()
 const input=fs.readFileSync('C:/Users/Пользователь/.codex/visualizations/2026/12/19/01a28bce-63da-7013-8e81-4f5a0b5210c0/neural-index.html','utf8')
 const js=input.split('<script>')[1].split('</script>')[0].replace('function paint(){','window.design={render,tiers,colors,rows};function paint(){')
 await p.setContent(input.split('<script>')[0])
 await p.addScriptTag({content:js})
 const images=await p.evaluate(()=>{
 const {render,tiers,colors,rows}=window.design
 const c=document.createElement('canvas'),g=c.getContext('2d'),W=c.width=2640,H=c.height=21*159+12*18+268
 const box=(x,y,w,h,r,col)=>{g.fillStyle=col;g.beginPath();g.roundRect(x,y,w,h,r);g.fill()}
 const label=(text,x,y,size,color='#eff3ff',align='left',weight=700,w=2400)=>{
 g.fillStyle=color;g.font=weight+' '+size+'px Segoe UI';g.textAlign=align;g.fillText(text,x,y,w)}
 box(0,0,W,H,0,'#0b1029')
 label('БРОСЬ ВИДЕОКАРТУ!',48,54,26,'#66edff','left',900)
 label('Индекс нейросетей',42,151,87,'#f2f7ff','left',900)
 label('198 моделей   /   12 редкостей',W-50,84,47,'#fff','right',900)
 let stop=1145
 for (let [name,col] of [['107 за бросок','#88daff'],['18 из наборов','#ffd96a'],['34 Разгон','#ff8a68'],['19 Звездопад','#d695ff'],['20 Криосеть','#67fbda']]){
 box(stop,131,16,16,4,col);label(name,stop+26,148,25,col);stop+=g.measureText(name).width+69}
 let top=196
 for(let r=0;r<12;r++){
  const ids=rows.map((row,i)=>i).filter(i=>rows[i][1]===r)
  const cnt=ids.length,N=cnt>13?2:1,bh=N*159
  const color=colors[r]
  box(32,top,W-64,bh,20,'#141e40')
  box(32,top,325,bh,20,color+'14')
  box(32,top+20,7,bh-40,3,color)
  label(String(r+1).padStart(2,'0'),62,top+bh/2-31,20,color)
  label(tiers[r],60,top+bh/2+11,35,'#ffffff','left',800,275)
  label(cnt+(cnt===13?' моделей':' моделей'),62,top+bh/2+49,24,color)
  for(let j=0;j<N;j++){
   const line=ids.slice(j*Math.ceil(cnt/N),(j+1)*Math.ceil(cnt/N)),width=(W-423)/line.length
   line.forEach((id,a)=>{
     const [name,rank,src,k,h]=rows[id]
     const x=387+width*(a+.5),y=top+j*159
     const gr=g.createRadialGradient(x,y+64,2,x,y+64,72)
     gr.addColorStop(0,'hsla('+h+',95%,54%,.18)');gr.addColorStop(1,'hsla('+h+',95%,54%,0)')
     box(x-70,y,140,129,0,gr)
     render(g,id,0,.81,x,y+64,56,true)
     const ink=['#88daff','#ffd96a','#ffd96a','#ffd96a','#ff8a68','#d695ff','#67fbda'][src]
     label(name,x,y+142,22,ink,'center',700,width-5)
   })
  }
  top+=bh+18
 }
 label('Коллекция базовых форм   /   Мутации и гигантский размер считаются отдельно',48,top+34,25,'#adc4f8')
 const small=document.createElement('canvas');small.width=960;small.height=Math.ceil(H*960/W)
 const ctx=small.getContext('2d');ctx.imageSmoothingQuality='high';ctx.drawImage(c,0,0,960,small.height)
 return [c.toDataURL(),small.toDataURL()]
 })
 for (let i=0;i<2;i++)fs.writeFileSync(i?'preview-index.png':'../../output/collection/Neural-Index.png',Buffer.from(images[i].split(',')[1],'base64'))
 }finally{await browser.close()}
})()

