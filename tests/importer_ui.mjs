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
