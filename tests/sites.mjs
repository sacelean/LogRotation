import assert from 'node:assert/strict'
import {mkdtemp,readFile,rm,mkdir,writeFile,cp} from 'node:fs/promises'
import {execFileSync} from 'node:child_process'
import {tmpdir} from 'node:os'
import {join} from 'node:path'
import {test} from 'node:test'
import {buildSites} from '../scripts/build-sites.mjs'
import {example} from '../web/demo.mjs'

const origin = 'https://logrotation.example'
const code = 'AbCdEf1234567890'
const selection = {fight:2, source:11, spec:257, from:0, to:30000, prepull:3000}
const env = {WCL_CLIENT_ID:'cliente-de-prueba', WCL_CLIENT_SECRET:'secreto-de-prueba'}
const token = 'token-de-prueba'
const tokenUrl = 'https://www.warcraftlogs.com/oauth/token'
const graphqlUrl = 'https://www.warcraftlogs.com/api/v2/client'

test('El paquete para Sites funciona como Worker autocontenido', async t => {
  const outDir = await mkdtemp(join(tmpdir(), 'logrotation-sites-'))
  t.after(() => rm(outDir, {recursive:true, force:true}))
  await buildSites(outDir)
  const bundle = await readFile(join(outDir, 'server', 'index.js'))

  const upstream = t.mock.method(globalThis, 'fetch', async (url, options) => {
    const authorization = new Headers(options.headers).get('authorization')
    if (String(url) === tokenUrl) {
      const basic = Buffer.from(env.WCL_CLIENT_ID + ':' + env.WCL_CLIENT_SECRET).toString('base64')
      assert.equal(authorization, 'Basic ' + basic)
      return Response.json({access_token:token, expires_in:3600})
    }
    assert.equal(String(url), graphqlUrl)
    assert.equal(authorization, 'Bearer ' + token)
    const {query, variables} = JSON.parse(options.body)
    assert.equal(variables.code, code)
    return Response.json({data:{reportData:{report:await example(query, variables)}}})
  })
  const {default:worker} = await import('data:text/javascript;base64,' + bundle.toString('base64'))

  const get = path => worker.fetch(new Request(origin + path), {})
  const post = (path, body, bindings, requestOrigin = origin) => worker.fetch(new Request(origin + path, {
    method:'POST', headers:{Origin:requestOrigin, 'Content-Type':'application/json'},
    body:JSON.stringify(body)
  }), bindings)

  await t.test('Sirve la interfaz y mantiene privados los archivos internos', async () => {
    for (const [path, type] of [['/', 'text/html'], ['/style.css', 'text/css'], ['/app.mjs', 'javascript']]) {
      const response = await get(path)
      assert.equal(response.status, 200, path)
      assert.ok(response.headers.get('content-type')?.includes(type), path)
      const content=await response.text()
      assert.ok(content.length,path)
      assert.doesNotMatch(content,/WCL_CLIENT_SECRET|WCL_CLIENT_ID|oauth\/token|Bearer |^import /m)
      if (path==='/app.mjs') assert.match(content,/LogRotationShare/)
    }
    for (const path of ['/.env.wcl', '/server/index.mjs', '/server/index.js']) {
      assert.equal((await get(path)).status, 404, path)
    }
  })

  await t.test('Muestra el ejemplo si falta alguna clave y recupera el formulario con las dos', async () => {
    for (const bindings of [{}, {WCL_CLIENT_ID:env.WCL_CLIENT_ID}, {WCL_CLIENT_SECRET:env.WCL_CLIENT_SECRET}, env, {}]) {
      const html=await (await worker.fetch(new Request(origin+'/'),bindings)).text()
      assert.equal(html.includes('data-demo-only'),bindings!==env)
      assert.ok(!html.includes(env.WCL_CLIENT_ID) && !html.includes(env.WCL_CLIENT_SECRET))
    }
    assert.equal(upstream.mock.callCount(),0)
  })

  await t.test('Rechaza las consultas sin credenciales o desde un origen ajeno', async () => {
    for (const [path, body] of [['/api/report', {code}], ['/api/casts', {code, selection}]]) {
      const unconfigured = await post(path, body, {})
      assert.equal(unconfigured.status, 503, path)
      assert.equal(typeof (await unconfigured.json()).error, 'string', path)
      const forbidden = await post(path, body, env, 'https://otro.example')
      assert.equal(forbidden.status, 403, path)
      assert.equal(typeof (await forbidden.json()).error, 'string', path)
    }
    assert.equal(upstream.mock.callCount(), 0)
  })

  await t.test('Lee el informe y los lanzamientos de una solicitud del mismo origen', async () => {
    const report = await post('/api/report', {code}, env)
    assert.equal(report.status, 200)
    assert.equal((await report.json()).title, 'Ejemplo · Fortaleza del Alba')

    const casts = await post('/api/casts', {code, selection}, env)
    assert.equal(casts.status, 200)
    const {start, end, steps} = await casts.json()
    assert.equal(upstream.mock.calls.filter(call=>call.arguments[0]===tokenUrl).length,1)
    assert.equal((await post('/api/report',{code},{})).status,503)
    assert.deepEqual({start, end}, {start:-3000, end:30000})
    assert.deepEqual(steps.slice(0, 2).map(({time, id}) => [time, id]), [[-2100, 33076], [0, 585]])
  })
})

test('La compilación de alojamiento exige el manifiesto y solo incluye el Worker y la identidad de Sites',async t=>{
  const root=await mkdtemp(join(tmpdir(),'lr-host-'))
  t.after(()=>rm(root,{recursive:true,force:true}))
  for (const dir of ['server','sites','web']) await cp(dir,join(root,dir),{recursive:true})
  await mkdir(join(root,'scripts'))
  await cp('scripts/build-sites.mjs',join(root,'scripts/build-sites.mjs'))
  const compile=()=>execFileSync(process.execPath,['scripts/build-sites.mjs','--hosting'],{cwd:root,stdio:'pipe'})
  assert.throws(compile,/hosting.json/)
  await mkdir(join(root,'.openai'))
  const file=join(root,'.openai/hosting.json')
  const manifest={project_id:'test-only',d1:null,r2:null}
  await writeFile(file,JSON.stringify({...manifest,static:{directory:'dist'}}))
  assert.throws(compile,/Worker/)
  await writeFile(file,JSON.stringify(manifest))
  await writeFile(join(root,'.env.wcl'),'WCL_CLIENT_SECRET=never-bundle-this')
  compile()
  const output=join(root,'dist')
  assert.deepEqual(JSON.parse(await readFile(join(output,'.openai/hosting.json'),'utf8')),manifest)
  const worker=await readFile(join(output,'server/index.js'),'utf8')
  assert.doesNotMatch(worker,/never-bundle-this|node:fs|node:http|process\.env|Buffer\.from/)
  await writeFile(join(output,'unexpected.txt'),'extra')
  assert.throws(compile,/inesperado/)
})
