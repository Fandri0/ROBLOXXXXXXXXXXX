const {chromium}=require("playwright-core"),{pathToFileURL}=require("url"),path=require("path")
;(async()=>{let b=await chromium.launch({channel:"chrome", args:["--disable-pc"],headless:true})
try{
const p=await b.newPage({viewport:{width:800,height:1680}})
p.on('pageerror',e=>console.log('error',e.message))
await p.goto(pathToFileURL(path.resolve("rigs.html")).href,{waitUntil:'domcontentloaded'})
const loc=p.frameLocator("iframe").locator('#miner-studio')
await loc.waitFor({timeout:6000})
for (const w of [736,320]){
await p.setViewportSize({width:w,height:1680})
await p.waitForTimeout(250)
console.log(await loc.evaluate(t=>{
const all=[]
for(let b of t.querySelectorAll('.shelf button')){
b.click()
if(t.querySelector('h3').textContent!==b.querySelector('strong').textContent)throw Error(b.innerText)
if(b.scrollWidth>b.clientWidth+2)all.push(b.innerText)
}
return [all,t.clientWidth,t.scrollWidth]
}))
await loc.locator('.shelf button').nth(w===736?21:0).click({timeout:2500})
await p.waitForTimeout(250)
await loc.screenshot({path:'pc'+w+'.png'})
}
}finally{await b.close()}
})()

