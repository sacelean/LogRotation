import {ImportError} from '../web/errors.mjs'
import {validId,interval} from '../web/rotation.mjs'

const security={
  'Cache-Control':'no-store',
  'Referrer-Policy':'no-referrer',
  'X-Content-Type-Options':'nosniff',
  'Content-Security-Policy':"default-src 'self'; base-uri 'none'; frame-ancestors 'none'; form-action 'self'; object-src 'none'"
}
const types={html:'text/html',css:'text/css',mjs:'text/javascript'}

function json(status,body) {
  return Response.json(body,{status,headers:security})
}

async function parseBody(contentType,stream) {
  if (contentType?.split(';')[0].trim().toLowerCase()!=='application/json') {
    throw new ImportError('Se requiere JSON.',415)
  }
  const bytes=new Uint8Array(2048)
  let size=0
  if (stream) {
    for await (const chunk of stream) {
      if (size+chunk.byteLength>bytes.length) throw new ImportError('Solicitud demasiado grande.',413)
      bytes.set(chunk,size)
      size+=chunk.byteLength
    }
  }
  try { return JSON.parse(new TextDecoder().decode(bytes.subarray(0,size))) }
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

// Los adaptadores proporcionan archivos públicos y un lector. Las dos
// plataformas aplican los mismos límites antes de solicitar datos externos.
export function createHandler(readAsset) {
  let active=0
  return async function handle({method,path,origin,allowedOrigins,contentType,body,reader}) {
    try {
      if (method==='GET' || method==='HEAD') {
        const file=path==='/'?'index.html':path.slice(1)
        const content=await readAsset(file)
        if (content!=null) {
          const type=types[file.split('.').pop()]
          return new Response(method==='HEAD'?null:content,{
            headers:{...security,'Content-Type':type+'; charset=utf-8'}
          })
        }
      }
      const casts=path==='/api/casts'
      if (!casts && path!=='/api/report') throw new ImportError('Ruta desconocida.',404)
      if (method!=='POST') throw new ImportError('Se requiere POST.',405)
      if (origin && !allowedOrigins.includes(origin)) throw new ImportError('Origen no permitido.',403)
      const input=await parseBody(contentType,body)
      validate(input,casts)
      if (active>=6) throw new ImportError('El importador está ocupado. Vuelve a intentarlo en unos segundos.',429)
      active++
      try {
        const report=await reader.openReport(input.code)
        if (!casts) return json(200,{title:report.title,fights:report.fights})
        return json(200,await reader.readCasts(report,input.selection))
      } finally { active-- }
    } catch (error) {
      if (error instanceof ImportError) return json(error.status,{error:error.message})
      return json(502,{error:'No se pudo completar la consulta a Warcraft Logs. Inténtalo más tarde.'})
    }
  }
}
