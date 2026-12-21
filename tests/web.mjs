// Node 22, Chrome. 별도 임시 프로필과 루프백 주소만 사용한다.
import {createServer} from 'node:http'
import {spawn} from 'node:child_process'
import {readFile,writeFile,mkdtemp} from 'node:fs/promises'
import {tmpdir} from 'node:os'
import {basename,extname,join} from 'node:path'
import {setTimeout as sleep} from 'node:timers/promises'

const server=createServer(async (req,res)=>{
  const file=basename(new URL(req.url,'http://localhost').pathname)||'index.html'
  try {
    const data=await readFile(join('build/web',file))
    const type={'.js':'text/javascript','.wasm':'application/wasm','.html':'text/html','.png':'image/png'}[extname(file)]
    res.writeHead(200,{'Content-Type':type||'application/octet-stream'})
    res.end(data)
  } catch { res.writeHead(404); res.end() }
})
await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve))
const profile=await mkdtemp(join(tmpdir(),'chim-web-'))
const browser=spawn(process.env.CHROME||'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
 ['--headless=new','--no-first-run','--no-default-browser-check','--disable-background-networking','--disable-sync','--disable-extensions','--remote-debugging-pipe','--user-data-dir='+profile,'about:blank'],
 {stdio:['ignore','ignore','ignore','pipe','pipe']})
const pending=new Map()
let buffer='',id=0,sessionId
const errors=[]
browser.stdio[4].setEncoding('utf8')
browser.stdio[4].on('data',chunk=>{
  buffer+=chunk
  const parts=buffer.split('\0')
  buffer=parts.pop()
  for(const part of parts){
    const msg=JSON.parse(part)
    if(pending.has(msg.id)){pending.get(msg.id)(msg);pending.delete(msg.id)}
    if(msg.method==='Runtime.exceptionThrown')errors.push(msg.params.exceptionDetails.text)
    if(msg.method==='Runtime.consoleAPICalled'){
      const text=msg.params.args.map(arg=>arg.value).join(' ')
      if(msg.params.type==='error'||/SCRIPT ERROR|ERROR:/.test(text))errors.push(text)
      if(text.includes('Godot Engine')||text.includes('WebGL'))console.log(text.slice(0,200))
    }
  }
})
async function call(method,params={}){
  const request={method,params,id:++id,sessionId}
  const response=new Promise(resolve=>pending.set(id,resolve))
  browser.stdio[3].write(JSON.stringify(request)+'\0')
  const message=await response
  if(message.error) throw Error(message.error.message)
  return message.result
}
async function capture(name) {
  const {data}=await call('Page.captureScreenshot',{format:'png'})
  await writeFile('build/checks/web-'+name+'.png',Buffer.from(data,'base64'))
}
async function tap(x,y){
  await call('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x,y,id:0}]})
  await sleep(100)
  await call('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]})
  await sleep(600)
}
const timeout=setTimeout(()=>{browser.kill();server.close();process.exit(1)},50000)
try{
  const {targetId}=await call('Target.createTarget',{url:'about:blank'})
  sessionId=(await call('Target.attachToTarget',{targetId,flatten:true})).sessionId
  await call('Runtime.enable')
  await call('Page.enable')
  await call('Emulation.setDeviceMetricsOverride',{width:1280,height:720,deviceScaleFactor:1,mobile:false})
  await call('Emulation.setTouchEmulationEnabled',{enabled:true,maxTouchPoints:5})
  await call('Page.navigate',{url:'http://127.0.0.1:'+server.address().port+'/'})
  for(let i=0;i<48;i++){
    await sleep(500)
    const {result}=await call('Runtime.evaluate',{expression:'document.getElementById("status")?.style.visibility==="hidden" || !document.getElementById("status")'})
    if(result.value)break
  }
  await sleep(1200)
  await capture('hub')
  await tap(760,449)
  await capture('bag')
  await tap(400,628)
  await tap(880,510)
  await sleep(550)
  await call('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:192,y:588,id:1},{x:1184,y:620,id:2}]})
  await sleep(180)
  await call('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]})
  await sleep(250)
  await capture('combat')
  if(errors.length) throw Error(errors.join('\n').slice(0,1200))
  console.log('Web 실행 및 터치 입력 캡처 완료')
} finally {
  clearTimeout(timeout)
  browser.kill()
  server.close()
}
