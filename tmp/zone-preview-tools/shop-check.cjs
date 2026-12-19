const {chromium}=require("playwright-core"),{pathToFileURL}=require("url"),path=require("path")
;(async()=>{let b=await chromium.launch({channel:"chrome", args:["--disable-gpu"],headless:true})
try{
const p=await b.newPage({viewport:{width:800,height:1350}})
p.on('pageerror',e=>console.log('error',e.message))
await p.goto(pathToFileURL(path.resolve("shop.html")).href,{waitUntil:'domcontentloaded'})
const loc=p.frameLocator("iframe").locator('#gpu-bench')
await loc.waitFor({timeout:6000})
for (const w of [736,320]){
await p.setViewportSize({width:w,height:1350})
await p.waitForTimeout(250)
console.log(await loc.evaluate(t=>{
const all=[]
for(let b of t.querySelectorAll('.shelf button')){
b.click()
if(t.querySelector('h2').textContent!==b.querySelector('span').textContent)throw Error(b.innerText)
if(b.scrollWidth>b.clientWidth+2)all.push(b.innerText)
}
return [all,t.clientWidth,t.scrollWidth]
}))
await loc.locator('.shelf button').nth(w===736?13:14).click({timeout:2500})
await p.waitForTimeout(250)
await loc.screenshot({path:'gpu'+w+'.png'})
}
}finally{await b.close()}
})()
