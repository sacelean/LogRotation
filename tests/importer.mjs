import {test} from 'node:test'
import assert from 'node:assert/strict'
import {spawnSync} from 'node:child_process'
import {parseLink,interval,collectPages,encode,makeSteps} from '../web/rotation.mjs'
import {specs} from '../web/specs.mjs'
import {example} from '../web/demo.mjs'
import {fetchReport,loadSteps} from '../web/logs.mjs'

const code='AbCdEf1234567890'
const header={code,fight:2,source:11,spec:257}
const event=(timestamp,id=101,extra={})=>({timestamp,abilityGameID:id,sourceID:11,type:'cast',targetID:20,...extra})
const step={time:0,id:101,duration:0,target:'B',group:'R'}

test('Enlaces de idioma, consulta, fragmento, último intento y dominios rechazados',()=>{
  const base='https://es.warcraftlogs.com/reports/'+code
  assert.deepEqual(parseLink(base+'?fight=2#source=11&start=20000&end=90000'),{code,fight:2,source:11,start:20000,end:90000})
  assert.equal(parseLink(base+'#fight=last').fight,'last')
  for(const s of ['javascript:alert(1)',base.replace('.com','.com.fake'),base.replace('es.','user@'),base+'a',base+'?fight=-1',base+'?start=no']) assert.throws(()=>parseLink(s))
})

test('Paginación con frontera solapada, dos simultáneos idénticos y página vacía',async()=>{
  const pages=new Map([[0,{data:[event(9),event(10)],nextPageTimestamp:10}],
    [10,{data:[event(10),event(10),event(10,102)],nextPageTimestamp:20}],
    [20,{data:[],nextPageTimestamp:30}],[30,{data:[event(30)],nextPageTimestamp:null}]])
  const calls=[]
  const list=await collectPages(async cursor=>{calls.push(cursor);return pages.get(cursor)},0,30)
  assert.deepEqual(calls,[0,10,20,30])
  assert.deepEqual(list.map(e=>e.abilityGameID),[101,101,101,102,101])
  await assert.rejects(collectPages(async()=>({data:[],nextPageTimestamp:1}),1,3),/paginación/)
  await assert.rejects(collectPages(async()=>null,1,3),/eventos/)
})

test('Recortes, prepull, inicio + éxito, ajenos, duplicados, señal automática y orden',()=>{
  const fight={startTime:6000,endTime:11000}
  const range=interval(fight,0,5000,3000)
  assert.throws(()=>interval(fight,1,2000,3000))
  assert.throws(()=>interval(fight,0,5000,61000))
  assert.throws(()=>interval(fight,0,0,0))
  const events=[event(2500,22,{type:'begincast'}),event(3000,22),event(4000,23,{sourceID:44}),
    event(6000),event(6000),event(6000,102,{triggeredByAbilityGameID:1}),event(6000,0),event(7000),event(11000)]
  const {steps,skipped}=makeSteps(events,11,range)
  assert.deepEqual(steps.map(s=>s.time),[-3000,0,0,0,1000,5000])
  assert.equal(skipped,1)
  assert.equal(steps[0].duration,500)
  assert.ok(steps[1].simultaneous && steps[2].duplicate && steps[3].automatic)
  assert.deepEqual(makeSteps(events,11,interval(fight,1000,2500,0)).steps.map(s=>s.time),[1000])
  assert.equal(makeSteps(events,11,interval(fight,0,1000,0)).steps.at(-1).time,0)
})

test('Informe, participantes, objetivos y tiempos de la demostración',async()=>{
  const report=await fetchReport(example,code)
  const opts={fight:2,source:11,from:0,to:30000,prepull:3000}
  const {steps}=await loadSteps(example,report,opts)
  assert.equal(steps[0].time,-2100)
  assert.equal(steps[1].duration,1350)
  assert.deepEqual(new Set(steps.map(s=>s.target)),new Set(['F','B','A','S']))
  assert.equal(specs(report.fights[1].players[0]).selected,257)
  assert.equal(specs({className:'Paladin',spec:'Holy'}).selected,65)
  assert.equal(specs({spec:'Holy'}).selected,undefined)
  await assert.rejects(loadSteps(example,report,{...opts,source:99}),/jugador/)
  await assert.rejects(loadSteps(example,report,{...opts,from:1,to:10,prepull:0}),/lanzamientos/)
  await assert.rejects(fetchReport(async()=>null,code),/acceder/)
})

test('Límites exactos del lector LR1',()=>{
  assert.throws(()=>encode(header,[]))
  assert.throws(()=>encode(header,[step,{...step,time:-1}]))
  for(const bad of [{id:0},{id:2147483648},{duration:60001},{time:-60001},{target:'Z'},{group:'X'}])
    assert.throws(()=>encode(header,[{...step,...bad}]))
  assert.ok(encode(header,Array(3000).fill(step)))
  assert.throws(()=>encode(header,Array(3001).fill(step)),/3000/)
  assert.throws(()=>encode(header,Array(3000).fill({...step,time:86400000,duration:60000,id:2147483647})),/65 536/)
})

test('El lector Lua real importa, filtra y anonimiza el resultado de la web',()=>{
  const report=encode(header,[{...step,time:-2000,duration:1234},{...step,group:'U',target:'A'},{...step,group:'I',target:'X'},step])
  assert.match(report,/^LR1:257:LogRotationShare:1:1:4:/)
  assert.ok(!report.includes(code))
  const lua=spawnSync(process.env.LUA || 'texlua',['tests/import_web.lua','--stdin'],{input:report,encoding:'utf8'})
  assert.equal(lua.status,0,lua.stdout+lua.stderr)
})

import {graphql} from '../web/api.mjs'
test('Transporte GraphQL, permisos, límites y errores sin filtrar credenciales',async()=>{
  const send=async (url,opts)=>{
    assert.equal(opts.headers.Authorization,'Bearer token-simulado-WCL')
    assert.deepEqual(JSON.parse(opts.body).variables,{code})
    return Response.json({data:{reportData:{report:{title:'Ejemplo'}}}})
  }
  const run=fn=>graphql('https://example.invalid','token-simulado-WCL','query',{code},fn)
  assert.equal((await run(send)).title,'Ejemplo')
  for(const status of [401,403,404,429,500]) {
    await assert.rejects(run(async()=>new Response('token-simulado-WCL',{status})),e=>!e.message.includes('token-simulado-WCL'))
  }
  await assert.rejects(run(async()=>Response.json({errors:[{message:'no revelar'}]})),/rechazó/)
  await assert.rejects(run(async()=>Response.json({data:{reportData:{report:null}}})),/inexistente/)
})

test('Atribución conservadora de objetivos y especialización ausente',async()=>{
  const mock=async (_,v)=>{
    if (v.source) return {events:{data:[event(201000,58,{targetID:22}),event(202000,57,{targetID:88})],nextPageTimestamp:null}}
    return {fights:[{id:2,encounterID:1,startTime:200000,endTime:210000,friendlyPlayers:[11],enemyNPCs:[{id:22}]}],
      masterData:{actors:[{id:22,type:'NPC'}]}}
  }
  const r=await fetchReport(mock,code)
  const {steps}=await loadSteps(mock,r,{fight:2,source:11,from:0,to:10000,prepull:0})
  assert.deepEqual(steps.map(s=>s.target),['X','X'])
  assert.equal(specs(r.fights[0].players[0]).selected,undefined)
})

test('El prepull se corta tras el último grupo de enemigos y conserva el índice de especialización',async()=>{
  const mock=async (_,v)=>{
    if (!v.source) return {masterData:{actors:[null,{id:11,subType:'Priest'}],abilities:[null]},
      fights:[null,{id:3,encounterID:5,startTime:20000,endTime:40000,
        friendlyPlayers:[null,11],friendlySpecs:[null,'Holy'],enemyNPCs:[null]},
        {id:2,encounterID:0,startTime:11000,endTime:18000},
        {id:1,encounterID:4,startTime:0,endTime:10000}]}
    assert.equal(v.from,18001)
    return {events:{data:[event(18000),event(19000),event(20000)],nextPageTimestamp:null}}
  }
  const r=await fetchReport(mock,code)
  assert.deepEqual(r.fights.map(f=>f.id),[1,3])
  assert.equal(r.fights[1].players[0].spec,'Holy')
  const result=await loadSteps(mock,r,{fight:3,source:11,from:0,to:10000,prepull:5000})
  assert.deepEqual(result.steps.map(s=>s.time),[-1000,0])
})

test('GraphQL conserva el jugador y el final al pasar por una página vacía y lanzamientos simultáneos',async()=>{
  const requests=[]
  const send=async (_,options)=>{
    const {query,variables}=JSON.parse(options.body)
    requests.push({query,variables})
    if (query.includes(' friendlySpecs ')) return Response.json({errors:[{message:'Cannot query field "friendlySpecs" on type "ReportFight".'}]})
    let report
    if (!variables.source) report={fights:[{id:2,encounterID:8,startTime:20000,endTime:40000,friendlyPlayers:[11]}],
      masterData:{actors:[{id:11,subType:'Priest'}]}}
    else if (!variables.from) report={events:{data:[],nextPageTimestamp:21000}}
    else report={events:{data:[event(21000),event(21000)],nextPageTimestamp:null}}
    return Response.json({data:{reportData:{report}}})
  }
  const query=(q,v)=>graphql('https://example.invalid','token-simulado-WCL',q,v,send)
  const report=await fetchReport(query,code)
  assert.equal(report.fights[0].players[0].spec,undefined)
  const {steps}=await loadSteps(query,report,{fight:2,source:11,from:0,to:20000,prepull:0})
  assert.deepEqual(requests.map(r=>r.variables),[{code},{code},{code,source:11,from:0,to:40000},{code,source:11,from:21000,to:40000}])
  assert.equal(requests[2].query,requests[3].query)
  assert.equal(steps.length,2)
  assert.ok(steps.every(s=>s.simultaneous && s.time===1000))
})

test('Dos combates contiguos conservan el instante cero sin arrastrar el combate anterior',async()=>{
  const mock=async (_,v)=>{
    if (!v.source) return {masterData:{actors:[]},fights:[
      {id:1,encounterID:0,startTime:0,endTime:1000},
      {id:2,encounterID:5,startTime:1000,endTime:3000,friendlyPlayers:[11]}]}
    assert.equal(v.from,1000)
    return {events:{data:[event(990),event(1000),event(1010)],nextPageTimestamp:null}}
  }
  const r=await fetchReport(mock,code)
  const {steps}=await loadSteps(mock,r,{fight:2,source:11,from:0,to:2000,prepull:100})
  assert.deepEqual(steps.map(s=>s.time),[0,10])
})
