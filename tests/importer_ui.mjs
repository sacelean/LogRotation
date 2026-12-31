import {readFileSync} from "node:fs"
import assert from "node:assert/strict"
import {pathToFileURL} from "node:url"
const root=process.cwd()+'/web'
class Node {
 constructor(tag,value=''){this.tag=tag;this.children=[];this.value=value;this.hidden=false;this.classList={toggle(){}}}
 get valueAsNumber(){return Number(this.value)}
 get selectedOptions(){return this.children.filter(n=>String(n.value)===String(this.value))}
 setAttribute(){}
 removeAttribute(){}
 scrollIntoView(){}
 append(...nodes){this.children.push(...nodes)}
 replaceChildren(...nodes){this.children=nodes;this.value=nodes[0]?.value??''}
 querySelectorAll(tag){return this.children.flatMap(n=>n.tag===tag?[n]:n.querySelectorAll(tag))}
 querySelector(tag){return this.querySelectorAll(tag)[0]}
}
globalThis.Option=class extends Node{constructor(text,id){super('option',String(id));this.text=text}}
const nodes={}
const html=readFileSync(root+'/index.html','utf8')
for (const [,tag,id] of html.matchAll(/<(\w+)[^>]*? id="(\w+)"/g)) nodes[id]=new Node(tag)
const nav=[new Node(),new Node(),new Node()]
globalThis.document={getElementById:id=>nodes[id],createElement:tag=>new Node(tag),
 querySelectorAll:q=>q==='nav li'?nav:[], querySelector:q=>nodes.intro}
globalThis.window={scrollTo(){}}
await import(pathToFileURL(root+'/app.mjs'))
const n=nodes
n.link.value='https://www.warcraftlogs.com/reports/DemoLogRotation1?fight=last#source=12&start=545000&end=550000'
n.open.onsubmit({preventDefault(){}})
await new Promise(resolve=>setImmediate(resolve))
assert.equal(n.pull.value,'3')
assert.equal(n.player.value,'12')
assert.equal(n.spec.value,'256')
assert.equal(n.from.value,'5')
assert.equal(n.to.value,'10')
assert.equal(n.pre.disabled,true)
await n.sample.onclick()
assert.equal(n.status.textContent,'')
assert.equal(n.spec.value,'257')
n.length.value='30'
await n.select.onsubmit({preventDefault(){}})
await new Promise(resolve=>setImmediate(resolve))
assert.equal(n.status.textContent,'')
assert.match(n.lr.value,/^LR1:257:LogRotationShare:1:1:.*:-2100,/)
const code=n.lr.value
const first=n.rows.querySelector('input')
first.checked=false;first.onchange()
assert.notEqual(n.lr.value,code)
n.all.onclick()
assert.equal(n.lr.value,code)
const g=n.skills.querySelector('select')
g.value='U';g.onchange()
assert.match(n.lr.value,/,U;/)
n.filter.value='1';n.filter.onchange()
assert.equal(n.rows.querySelector('input').checked,true)
n.edit.onclick()
n.length.value='-1';n.from.value='5';n.to.value='7'
await n.select.onsubmit({preventDefault(){}})
await new Promise(resolve=>setImmediate(resolve))
assert.match(n.lr.value,/:6300,/)
console.log('OK: ejemplo, selección, filtros y recorte en DOM simulado')

// La interfaz envía solo el código y la selección al servidor local.
// La red externa termina en el proveedor simulado.
const {createServer}=await import('../server/index.mjs')
const {example}=await import('../web/demo.mjs')
const {once}=await import('node:events')
const server=createServer({clientId:'demo',clientSecret:'simulado',send:async(url,options)=>{
  if (url.endsWith('/oauth/token')) return Response.json({access_token:'token-de-test',expires_in:3600})
  const {query,variables}=JSON.parse(options.body)
  return Response.json({data:{reportData:{report:await example(query,variables)}}})
}}).listen(0,'127.0.0.1')
await once(server,'listening')
const origin='http://127.0.0.1:'+server.address().port
const originalFetch=globalThis.fetch
const requests=[]
try {
  globalThis.fetch=(path,options)=>{
    requests.push([path,JSON.parse(options.body)])
    return originalFetch(origin+path,{...options,headers:{...options.headers,Origin:origin}})
  }
  n.link.value='https://www.warcraftlogs.com/reports/AbCdEf1234567890?fight=2&source=11&extra=omitido'
  await n.open.onsubmit({preventDefault(){}})
  assert.equal(n.status.textContent,'')
  assert.equal(n.player.value,'11')
  assert.equal(n.spec.value,'257')
  n.pre.value='3'
  n.length.value='30'
  await n.select.onsubmit({preventDefault(){}})
  assert.equal(n.status.textContent,'')
  assert.deepEqual(requests,[
    ['/api/report',{code:'AbCdEf1234567890'}],
    ['/api/casts',{code:'AbCdEf1234567890',selection:{fight:2,source:11,spec:257,from:0,to:30000,prepull:3000}}]
  ])
  assert.equal(n.original.href,'https://www.warcraftlogs.com/reports/AbCdEf1234567890?fight=2&source=11')
  assert.equal(n.original.hidden,false)
  assert.equal(n.lr.value,code)
  assert.match(n.lr.value,/^LR1:257:LogRotationShare:1:1:18:-2100,/)
  await n.sample.onclick()
  await n.select.onsubmit({preventDefault(){}})
  assert.equal(n.original.hidden,true)
  assert.equal(requests.length,2)
  console.log('OK: interfaz simulada, servidor HTTP, OAuth simulado, revisión y LR1 anónimo')
} finally {
  globalThis.fetch=originalFetch
  server.close()
}

// Ejecutar el mismo ejemplo desde el JS que sirve el Worker compilado. Todas las
// peticiones de la interfaz atraviesan sus rutas reales hasta el límite de WCL.
const {buildSites}=await import('../scripts/build-sites.mjs')
const {mkdtemp,rm}=await import('node:fs/promises')
const {tmpdir}=await import('node:os')
const {join}=await import('node:path')
const out=await mkdtemp(join(tmpdir(),'lr-ui-'))
const moduleURL=data=>'data:text/javascript;base64,'+Buffer.from(data).toString('base64')
try {
  await buildSites(out)
  const {default:worker}=await import(moduleURL(readFileSync(join(out,'server/index.js'))))
  const site='https://logrotation.example'
  const bindings={WCL_CLIENT_ID:'cliente-ficticio',WCL_CLIENT_SECRET:'solo-pruebas'}
  const load=(path,options={})=>worker.fetch(new Request(site+path,options),bindings)
  globalThis.fetch=async (url,options)=>{
    if (url.startsWith('/api/')) return load(url,{...options,headers:{...options.headers,Origin:site}})
    if (url==='https://www.warcraftlogs.com/oauth/token') return Response.json({access_token:'solo-test',expires_in:300})
    assert.equal(url,'https://www.warcraftlogs.com/api/v2/client')
    const {query,variables}=JSON.parse(options.body)
    return Response.json({data:{reportData:{report:await example(query,variables)}}})
  }
  await import(moduleURL(await (await load('/app.mjs')).text()))
  n.lr.value=''
  n.link.value='https://www.warcraftlogs.com/reports/AbCdEf1234567890?fight=2&source=11'
  await n.open.onsubmit({preventDefault(){}})
  n.pre.value='3'
  n.length.value='30'
  await n.select.onsubmit({preventDefault(){}})
  assert.equal(n.status.textContent,'')
  assert.equal(n.lr.value,code)
  console.log('OK: Sites y Node generan el mismo LR1 anónimo con prepull')
} finally {
  globalThis.fetch=originalFetch
  await rm(out,{recursive:true,force:true})
}
