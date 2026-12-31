import test from 'node:test'
import assert from 'node:assert/strict'
import {createReader} from '../web/reader.mjs'
import {clientTokens} from '../server/oauth.mjs'
import {example} from '../web/demo.mjs'
import {parseLink} from '../web/rotation.mjs'

const code='AbCdEf1234567890'
const selection={fight:2,source:11,from:0,to:30000,prepull:3000}

test('El lector v2 usa solo la URL oficial, renueva la autorización por petición y no guarda el token en el informe',async()=>{
  for (const api of ['client','user']) {
    const requests=[]
    const reader=createReader(api,async()=>'simulado-'+requests.length,async(url,options)=>{
      requests.push({url,...options})
      const {query,variables}=JSON.parse(options.body)
      const report=await example(query,variables)
      return Response.json({data:{reportData:{report}}})
    })
    await assert.rejects(reader.openReport('https://example.invalid'),/Código/)
    assert.equal(requests.length,0)
    const report=await reader.openReport(code)
    const result=await reader.readCasts(report,selection)
    assert.equal(result.steps.length,18)
    assert.equal(result.steps[0].time,-2100)
    assert.equal(requests.length,2)
    for (const [i,r] of requests.entries()) {
      assert.equal(r.url,'https://www.warcraftlogs.com/api/v2/'+api)
      assert.equal(r.headers.Authorization,'Bearer simulado-'+i)
      assert.equal(r.redirect,'error')
      assert.equal(r.credentials,'omit')
      assert.equal(r.cache,'no-store')
      assert.equal(r.referrerPolicy,'no-referrer')
      assert.ok(!r.body.includes('simulado-'))
    }
    assert.ok(!JSON.stringify({result,report}).includes('simulado-'))
  }
})

test('Sin autorización o con una API desconocida no se envía la consulta',async()=>{
  assert.throws(()=>createReader('client/otro',()=>''),/tipo de acceso/)
  let calls=0
  const reader=createReader('client',()=>'',()=>calls++)
  await assert.rejects(reader.openReport(code),/autorización/)
  assert.equal(calls,0)
})

// Solo por petición explícita. Evitar imprimir el enlace, el token o los jugadores.
test('Integración opcional con un informe real de Warcraft Logs',{skip:process.env.WCL_LIVE!=='1'},async()=>{
  const link=parseLink(process.env.WCL_REPORT_URL || '')
  const reader=process.env.WCL_ACCESS_TOKEN
    ? createReader(process.env.WCL_API,()=>process.env.WCL_ACCESS_TOKEN)
    : createReader('client',clientTokens(process.env.WCL_CLIENT_ID,process.env.WCL_CLIENT_SECRET))
  const report=await reader.openReport(link.code)
  const pull=link.fight==='last'?report.fights.at(-1):report.fights.find(f=>f.id===link.fight)
  assert.ok(pull && link.source,'El enlace debe incluir fight y source válidos.')
  const result=await reader.readCasts(report,{fight:pull.id,source:link.source,
    from:0,to:pull.endTime-pull.startTime,prepull:0})
  assert.ok(result.steps.length>0)
  assert.ok(result.steps.every((s,i)=>!i || s.time>=result.steps[i-1].time))
})
