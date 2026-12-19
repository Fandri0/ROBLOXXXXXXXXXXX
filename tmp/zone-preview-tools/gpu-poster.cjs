const {chromium}=require("playwright-core"),fs=require("fs")
;(async()=>{
 const browser=await chromium.launch({headless:true,channel:'chrome',args:['--disable-gpu']})
 try{
 const p=await browser.newPage()
 const input=fs.readFileSync('C:/Users/Пользователь/.codex/visualizations/2026/12/19/01a28bce-63da-7013-8e81-4f5a0b5210c0/card-shop.html','utf8')
 const js=input.split('<script>')[1].split('</script>')[0].replace("const canvas=find(","window.art={cards,H,draw,luck};const canvas=find(")
 await p.setContent(input.split('<script>')[0])
 await p.addScriptTag({content:js})
 const imgs=await p.evaluate(()=>{
 const {cards,H,draw,luck}=window.art
 const c=document.createElement('canvas'),g=c.getContext('2d')
 c.width=2400;c.height=1540
 const rect=(x,y,w,h,col,r=0)=>{g.fillStyle=col;g.beginPath();g.roundRect(x,y,w,h,r);g.fill()}
 const label=(s,x,y,size,col,align='left',maxW=2220)=>{
 g.font='900 '+size+'px Segoe UI';g.fillStyle=col;g.textAlign=align;g.fillText(s,x,y,maxW)}
 rect(0,0,2400,1540,'#0b1227')
 label('БРОСЬ ВИДЕОКАРТУ!',50,63,27,'#50ddff')
 label('Видеокарты',47,151,84,'#f2f7ff')
 label('14 основных   /   1 особая',2350,140,44,'#eff4ff','right')
 for (let i=0;i<15;i++){
  const [code,name,k,desc,h,b]=cards[i]
  const x=50+i%5*464,y=208+Math.floor(i/5)*416,w=444
  let bg=g.createRadialGradient(x+w/2,y+137,0,x+w/2,y+130,270)
  bg.addColorStop(0,H(h,29,69));bg.addColorStop(1,'#16223e')
  rect(x,y,w,396,bg,22)
  label(code.toUpperCase(),x+24,y+46,24,H(h,80))
  label(('#'+String(i+1).padStart(2,'0')),x+w-21,y+46,22,'#c0c7dd','right')
  draw(g,i,.43,x+222,y+171,i<4||i===14?1.15:1.085)
  label(name,x+w/2,y+313,37,'#f7faff','center',400)
  label('Удача '+luck(i),x+w/2,y+361,29,'#85ffb1','center')
 }
 label('ПЫХ ∞  /  Собери по одной нейросети каждой из 12 редкостей',51,1502,28,'#fff2ac')
 const s=document.createElement('canvas');s.width=960;s.height=616;s.getContext('2d').drawImage(c,0,0,960,616)
 return [c.toDataURL(),s.toDataURL()]
 })
 for(let j=0;j<2;j++)fs.writeFileSync(j?'gpu-look.png':'../../output/collection/GPU-lineup.png',Buffer.from(imgs[j].split(',')[1],'base64'))
 }finally{await browser.close()}
})()
