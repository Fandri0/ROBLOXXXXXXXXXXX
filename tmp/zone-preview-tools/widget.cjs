const {chromium}=require("playwright-core"),{pathToFileURL}=require("url"),path=require("path")
;(async()=>{let b=await chromium.launch({channel:"chrome", args:["--disable-gpu"],headless:true})
try{
const p=await b.newPage({viewport:{width:800,height:1350}})
p.on('pageerror',e=>console.log('error',e.message))
await p.goto(pathToFileURL(path.resolve("gallery.html")).href,{waitUntil:'domcontentloaded'})
const loc=p.frameLocator("iframe").locator('#ai-index')
await loc.waitFor({timeout:6000})
for(const i of [0,3,4,5,11]){
await loc.locator('[data-rank="'+i+'"]').click({timeout:3000})
await loc.locator('select').selectOption({index:i%5},{timeout:3000})
await loc.locator('label').click({timeout:3000})
await p.waitForTimeout(130)
console.log(i,await loc.locator('.nickname').textContent(),await loc.locator('.items button').count())
}
}finally{await b.close()}
})()
