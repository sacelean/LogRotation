import {createServer as httpServer} from 'node:http'
import {readFile} from 'node:fs/promises'
import {pathToFileURL} from 'node:url'
import {clientTokens} from './oauth.mjs'
import {createReader} from '../web/reader.mjs'
import {ImportError} from '../web/errors.mjs'
import {validId,interval} from '../web/rotation.mjs'

// Nunca servir el directorio del repositorio ni los módulos del servidor.
const files=new Set(['index.html','style.css','app.mjs','connection.mjs','demo.mjs',
  'logs.mjs','rotation.mjs','specs.mjs','errors.mjs'])
const types={html:'text/html',css:'text/css',mjs:'text/javascript'}

function json(res,status,body) {
  res.writeHead(status,{'Content-Type':'application/json; charset=utf-8'})
  res.end(JSON.stringify(body))
}

async function parseBody(req) {
  if (req.headers['content-type']?.split(';')[0].trim().toLowerCase()!=='application/json') {
    throw new ImportError('Se requiere JSON.',415)
  }
  let size=0
  const chunks=[]
  for await (const chunk of req) {
    size+=chunk.length
    if (size>2048) throw new ImportError('Solicitud demasiado grande.',413)
    chunks.push(chunk)
  }
  try { return JSON.parse(Buffer.concat(chunks).toString()) }
  catch { throw new ImportError('Solicitud JSON incorrecta.') }
}

function validate(body,casts) {
  if (typeof body?.code!=='string' || !/^[a-zA-Z0-9]{16}$/.test(body.code)
      || Object.keys(body).some(k=>k!=='code' && !(casts && k==='selection'))) {
    throw new ImportError('Comprueba el código del informe.')
  }
  if (!casts) return
  const s=body.selection
  if (!validId(s?.fight) || !validId(s.source) || !validId(s.spec,9999)
      || Object.keys(s).some(k=>!['fight','source','spec','from','to','prepull'].includes(k))) {
    throw new ImportError('Selecciona el combate, el jugador y la especialización.')
  }
  // Antes de contactar con WCL, descartar valores inválidos. El lector aplica
  // después los límites del pull y comprueba la participación del jugador.
  interval({startTime:0,endTime:86400000},s.from,s.to,s.prepull)
}

export function createServer({clientId,clientSecret,send=fetch,publicOrigin}={}) {
  const reader=createReader('client',clientTokens(clientId,clientSecret,send),send)
  const origin=publicOrigin && new URL(publicOrigin).origin
  let active=0
  return httpServer({requestTimeout:15000},async (req,res)=>{
    res.setHeader('Cache-Control','no-store')
    res.setHeader('Referrer-Policy','no-referrer')
    res.setHeader('X-Content-Type-Options','nosniff')
    res.setHeader('Content-Security-Policy',"default-src 'self'; base-uri 'none'; frame-ancestors 'none'; form-action 'self'; object-src 'none'")
    try {
      const file=req.url==='/'?'index.html':req.url.slice(1)
      if (files.has(file) && (req.method==='GET' || req.method==='HEAD')) {
        const content=await readFile(new URL('../web/'+file,import.meta.url))
        res.writeHead(200,{'Content-Type':types[file.split('.').pop()]+'; charset=utf-8'})
        return res.end(content)
      }
      const casts=req.url==='/api/casts'
      if (!casts && req.url!=='/api/report') throw new ImportError('Ruta desconocida.',404)
      if (req.method!=='POST') throw new ImportError('Se requiere POST.',405)
      const allowed=origin || 'http://127.0.0.1:'+req.socket.localPort
      if (req.headers.origin && req.headers.origin!==allowed &&
          (origin || req.headers.origin!=='http://localhost:'+req.socket.localPort)) {
        throw new ImportError('Origen no permitido.',403)
      }
      const body=await parseBody(req)
      validate(body,casts)
      if (active>=6) throw new ImportError('El importador está ocupado. Vuelve a intentarlo en unos segundos.',429)
      active++
      try {
        // Verificar la selección contra el informe actual. No guardar datos de jugadores entre peticiones.
        const report=await reader.openReport(body.code)
        if (!casts) return json(res,200,{title:report.title,fights:report.fights})
        const result=await reader.readCasts(report,body.selection)
        return json(res,200,result)
      } finally { active-- }
    } catch (error) {
      if (error instanceof ImportError) return json(res,error.status,{error:error.message})
      json(res,502,{error:'No se pudo completar la consulta a Warcraft Logs. Inténtalo más tarde.'})
    }
  })
}

if (process.argv[1] && import.meta.url===pathToFileURL(process.argv[1]).href) {
  const {WCL_CLIENT_ID:clientId,WCL_CLIENT_SECRET:clientSecret,PUBLIC_ORIGIN:publicOrigin,PORT='8123'}=process.env
  if (!clientId || !clientSecret) console.warn('Faltan credenciales de Warcraft Logs. Solo está disponible el ejemplo.')
  const server=createServer({clientId,clientSecret,publicOrigin})
  server.listen(Number(PORT),'127.0.0.1',()=>console.log('LogRotation en http://127.0.0.1:'+server.address().port))
}
