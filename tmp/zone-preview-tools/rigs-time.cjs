const {chromium}=require("playwright-core"),{pathToFileURL}=require("url"),path=require("path")
;(async()=>{let b=await chromium.launch({channel:"chrome", args:["--disable-pc"],headless:true})
try{
const p=await b.newPage({viewport:{width:800,height:1680}})
p.on('pageerror',e=>console.log('error',e.message))
await p.goto(pathToFileURL(path.resolve("rigs.html")).href,{waitUntil:'domcontentloaded'})
const loc=p.frameLocator("iframe").locator('#miner-studio')
await loc.waitFor({timeout:6000})
for (const i of [0,1,10,21]){
 await loc.locator('.shelf button').nth(i).click({timeout:4000})
 let results=[]
 for(let value of ['10','60','300']){
  await loc.locator('select').selectOption(value,{timeout:4000})
  results.push(await loc.locator('.total').textContent())
 }
 console.log(i,results)
}
}finally{await b.close()}
})()
