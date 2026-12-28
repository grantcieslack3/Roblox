import {LuauState} from 'luau-web'
import fs from 'node:fs'
const state=await LuauState.createAsync()
for(const path of process.argv.slice(2)){
 const run=state.loadstring(fs.readFileSync(path,'utf8'),path,true)
 if(path.includes('spec'))console.log(await run())
}
console.log('Compiled',process.argv.length-2)
