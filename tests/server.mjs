import assert from 'node:assert/strict'
import {once} from 'node:events'
import {test} from 'node:test'
import {createServer} from '../server/index.mjs'
import {example} from '../web/demo.mjs'

const code = 'AbCdEf1234567890'
const selection = {fight:2, source:11, spec:257, from:0, to:30000, prepull:3000}
const credentials = {clientId:'client-de-prueba', clientSecret:'secreto-de-prueba'}
const token = 'token-privado-de-prueba'
const providerDetail = 'detalle-privado-del-proveedor'
const basic = Buffer.from(credentials.clientId + ':' + credentials.clientSecret).toString('base64')
const tokenUrl = 'https://www.warcraftlogs.com/oauth/token'
const graphqlUrl = 'https://www.warcraftlogs.com/api/v2/client'

async function localServer(t, options) {
  const server = createServer(options).listen(0, '127.0.0.1')
  await once(server, 'listening')
  t.after(() => new Promise((resolve, reject) => {
    server.close(error => error ? reject(error) : resolve())
  }))
  const base = 'http://127.0.0.1:' + server.address().port
  const get = path => fetch(base + path)
  const post = (path, body) => fetch(base + path, {
    method:'POST',
    headers:{'Content-Type':'application/json'},
    body:JSON.stringify(body)
  })
  return {base, get, post}
}

function tokenResponse() {
  return Response.json({access_token:token, token_type:'Bearer', expires_in:3600})
}

async function privateError(response) {
  assert.ok(response.status >= 400 && response.status < 600, String(response.status))
  const body = await response.text()
  assert.equal(typeof JSON.parse(body).error, 'string')
  for (const value of [...Object.values(credentials), basic, token, providerDetail]) {
    assert.ok(!body.includes(value), 'La respuesta expuso datos privados')
  }
}

test('El servidor consulta un informe y sus lanzamientos con el mismo token OAuth', async t => {
  const calls = []
  const {post} = await localServer(t, {...credentials, send:async (url, options) => {
    calls.push({url:String(url), options})
    if (String(url) === tokenUrl) return tokenResponse()
    const {query, variables} = JSON.parse(options.body)
    return Response.json({data:{reportData:{report:await example(query, variables)}}})
  }})

  const reportResponse = await post('/api/report', {code})
  assert.equal(reportResponse.status, 200)
  const report = await reportResponse.json()
  assert.equal(report.title, 'Ejemplo · Fortaleza del Alba')
  assert.deepEqual(report.fights.map(fight => fight.id), [1, 2, 3])
  assert.deepEqual(report.fights[1].players[0], {id:11, name:'Alba', className:'Priest', spec:'Holy'})

  const castResponse = await post('/api/casts', {code, selection})
  assert.equal(castResponse.status, 200)
  const {steps, skipped, start, end} = await castResponse.json()
  assert.deepEqual({skipped, start, end}, {skipped:0, start:-3000, end:30000})
  assert.deepEqual(steps.slice(0, 2).map(({time, id, duration, target}) => [time, id, duration, target]),
    [[-2100, 33076, 0, 'F'], [0, 585, 1350, 'B']])

  const oauth = calls.filter(call => call.url === tokenUrl)
  assert.equal(oauth.length, 1)
  assert.equal(oauth[0].options.method, 'POST')
  assert.equal(oauth[0].options.redirect, 'error')
  assert.equal(new Headers(oauth[0].options.headers).get('authorization'), 'Basic ' + basic)
  assert.equal(new URLSearchParams(oauth[0].options.body).get('grant_type'), 'client_credentials')
  const queries = calls.filter(call => call !== oauth[0])
  assert.ok(queries.length >= 2)
  for (const {url, options} of queries) {
    assert.equal(url, graphqlUrl)
    assert.equal(options.method, 'POST')
    assert.equal(options.redirect, 'error')
    assert.equal(new Headers(options.headers).get('authorization'), 'Bearer ' + token)
  }
  assert.deepEqual(JSON.parse(queries[0].options.body).variables, {code})
  assert.deepEqual(JSON.parse(queries.at(-1).options.body).variables,
    {code, source:11, from:297000, to:390000})
})

test('Renueva una vez el token rechazado y repite la misma consulta', async t => {
  let exchanges = 0
  const queries = []
  const {post} = await localServer(t, {...credentials, send:async (url, options) => {
    if (String(url) === tokenUrl) {
      exchanges++
      return Response.json({access_token:token + exchanges, expires_in:3600})
    }
    const authorization = new Headers(options.headers).get('authorization')
    queries.push({authorization, body:options.body})
    if (authorization === 'Bearer ' + token + '1') return new Response(providerDetail, {status:401})
    const {query, variables} = JSON.parse(options.body)
    return Response.json({data:{reportData:{report:await example(query, variables)}}})
  }})
  const response = await post('/api/report', {code})
  assert.equal(response.status, 200)
  assert.equal((await response.json()).title, 'Ejemplo · Fortaleza del Alba')
  assert.equal(exchanges, 2)
  assert.deepEqual(queries.map(query => query.authorization), ['Bearer ' + token + '1', 'Bearer ' + token + '2'])
  assert.equal(queries[0].body, queries[1].body)
})

test('Rechaza entradas y JSON inválidos antes de consultar al proveedor', async t => {
  let upstreamCalls = 0
  const {base, post} = await localServer(t, {...credentials, send:async () => { upstreamCalls++ }})
  for (const [path, body] of [
    ['/api/report', {code:'código inválido'}],
    ['/api/report', {code:['AbCdEf1234567890']}],
    ['/api/casts', {code, selection:null}],
    ['/api/casts', {code, selection:{...selection, source:'11'}}],
    ['/api/casts', {code, selection:{...selection, prepull:60001}}]
  ]) {
    const response = await post(path, body)
    assert.ok(response.status >= 400 && response.status < 500, String(response.status))
    await privateError(response)
  }
  const malformed = await fetch(base + '/api/report', {
    method:'POST',
    headers:{'Content-Type':'application/json'},
    body:'{'
  })
  assert.ok(malformed.status >= 400 && malformed.status < 500)
  await privateError(malformed)
  assert.equal(upstreamCalls, 0)
})

test('Sirve la interfaz sin credenciales y mantiene privados los archivos internos', async t => {
  let upstreamCalls = 0
  const {get, post} = await localServer(t, {send:async () => { upstreamCalls++ }})
  for (const [path, type] of [['/', 'text/html'], ['/style.css', 'text/css'], ['/app.mjs', 'javascript']]) {
    const response = await get(path)
    assert.equal(response.status, 200, path)
    assert.ok(response.headers.get('content-type')?.includes(type), path)
    assert.ok((await response.text()).length, path)
  }
  for (const path of ['/server/index.mjs', '/README.md', '/.env']) {
    const response = await get(path)
    assert.ok([403, 404].includes(response.status), path)
    await response.text()
  }
  for (const [path, body] of [['/api/report', {code}], ['/api/casts', {code, selection}]]) {
    await privateError(await post(path, body))
  }
  assert.equal(upstreamCalls, 0)
})

test('Oculta datos privados cuando fallan OAuth o las consultas de Warcraft Logs', async t => {
  const privateBody = [providerDetail, credentials.clientSecret, basic, token].join(' ')
  for (const [name, fail] of [
    ['OAuth rechaza las credenciales', url => String(url) === tokenUrl ? new Response(privateBody, {status:401}) : null],
    ['el informe no tiene acceso público', url => String(url) === graphqlUrl ? new Response(privateBody, {status:403}) : null],
    ['GraphQL rechaza la consulta', url => String(url) === graphqlUrl ? Response.json({errors:[{message:privateBody}]}) : null]
  ]) {
    await t.test(name, async subtest => {
      const {post} = await localServer(subtest, {...credentials, send:async url => fail(url) ?? tokenResponse()})
      await privateError(await post('/api/report', {code}))
    })
  }
})

test('El servidor solo acepta las rutas y el origen de la aplicación', async t => {
  let calls=0
  const {base,post,get}=await localServer(t,{...credentials,send:async()=>{calls++}})
  for (const path of ['/.env.wcl','/.env.wcl.example','/oauth.mjs','/api.mjs','/reader.mjs','/server/oauth.mjs']) {
    assert.equal((await get(path)).status,404)
  }
  for (const body of [{code,query:'otra consulta'},{code,api:'user'},{code,endpoint:'https://example.invalid'}]) {
    assert.equal((await post('/api/report',body)).status,400)
  }
  const response=await fetch(base+'/api/report',{method:'POST',
    headers:{Origin:'https://example.invalid','Content-Type':'application/json'},body:JSON.stringify({code})})
  assert.equal(response.status,403)
  assert.equal(response.headers.get('cache-control'),'no-store')
  assert.equal((await post('/api/report',{code:'a'.repeat(2200)})).status,413)
  assert.equal(calls,0)
})

test('Dos solicitudes simultáneas comparten el intercambio de credenciales y renuevan antes de caducar', async t => {
  const {clientTokens}=await import('../server/oauth.mjs')
  t.mock.timers.enable({apis:['Date'],now:100000})
  let exchanges=0
  const get=clientTokens('app','clave-ficticia',async()=>Response.json({access_token:'token-'+(++exchanges),expires_in:100}))
  assert.deepEqual(await Promise.all([get(),get()]),['token-1','token-1'])
  t.mock.timers.tick(89999)
  assert.equal(await get(),'token-1')
  t.mock.timers.tick(1)
  assert.equal(await get(),'token-2')
  assert.equal(await get('token-1'),'token-2')
  assert.equal(exchanges,2)
})
