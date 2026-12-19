const {chromium}=require("playwright-core"),{pathToFileURL}=require("url"),path=require("path")
;(async()=>{let b=await chromium.launch({channel:"chrome", args:["--disable-gpu"],headless:true})
try{
const p=await b.newPage({viewport:{width:800,height:1350}})
p.on('pageerror',e=>console.log('error',e.message))
await p.setContent(require("fs").readFileSync("C:/Users/Пользователь/.codex/visualizations/2026/12/19/01a28bce-63da-7013-8e81-4f5a0b5210c0/neural-index.html","utf8"))
const loc=p.locator('#ai-index')
await loc.waitFor({timeout:6000})
let cnt=0
for(const w of []){
await p.setViewportSize({width:w,height:1350})
await p.waitForTimeout(280)
if(w===960)await loc.locator('[data-rank="11"]').click()
await loc.screenshot({path:'idx'+cnt+++'.png'})
}
for(const w of [320,736]){
await p.setViewportSize({width:w,height:1400})
await p.waitForTimeout(200)
console.log(w,await loc.evaluate(t=>{
const sets=[]
const err=new Set()
for(let f of t.querySelectorAll('.modes button')){
 f.click()
 const ids=new Set()
 for(let r of t.querySelectorAll('[data-rank]')){
 if(r.disabled) continue
 r.click()
 for(let b of t.querySelectorAll('[data-item]')){
 b.click()
 ids.add(b.dataset.item)
 if(!t.querySelector('.nickname').textContent.includes(b.textContent))throw new Error('bad item')
 for (const e of [b,r,t.querySelector('.nickname'),t,t.querySelector('.spot')])if(e.scrollWidth>e.clientWidth+2)err.add(e.className+':'+e.textContent.slice(0,30))
 }
 }
 sets.push(ids.size)
}
return [sets,Array.from(err)]
}))
}
}finally{await b.close()}
})()

