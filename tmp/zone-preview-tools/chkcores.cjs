const {chromium}=require("playwright-core"),{pathToFileURL}=require("url"),path=require("path")
;(async()=>{let b=await chromium.launch({channel:"chrome",headless:true})
try{
const p=await b.newPage({viewport:{width:736,height:800}})
p.on('pageerror',e=>console.log(e.message))
await p.goto(pathToFileURL(path.resolve("cores.html")).href,{waitUntil:'domcontentloaded'})
const loc=p.frameLocator("iframe").locator('#neural-gallery')
await loc.waitFor({timeout:6000})
let cnt=0
for (const [w,k,m,big] of [[736,2,0,0],[736,1,0,0],[736,0,0,0],[320,0,3,1],[375,1,4,1],[465,2,2,1]]){
await p.setViewportSize({width:w,height:800})
await loc.locator('[data-pet="'+k+'"]').click()
await loc.locator('[data-skin="'+m+'"]').click()
if(big&&!(await loc.locator('input').isChecked()))await loc.locator('.huge').click()
await p.waitForTimeout(490)
console.log(await loc.evaluate(t=>[t.clientWidth,t.scrollWidth,t.querySelector('.caption').innerText]))
await loc.screenshot({path:'core'+cnt+++'.png'})
}
}finally{await b.close()}
})()

