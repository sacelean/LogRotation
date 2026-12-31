import {createServer as httpServer} from 'node:http'
import {readFile} from 'node:fs/promises'
import {pathToFileURL} from 'node:url'
import {clientTokens} from './oauth.mjs'
import {createReader} from '../web/reader.mjs'
import {createHandler} from './handler.mjs'

// Nunca servir el directorio del repositorio ni los módulos del servidor.
const files=new Set(['index.html','style.css','app.mjs','connection.mjs','demo.mjs',
  'logs.mjs','rotation.mjs','specs.mjs','errors.mjs'])

export function createServer({clientId,clientSecret,send=fetch,publicOrigin}={}) {
  const reader=createReader('client',clientTokens(clientId,clientSecret,send),send)
  const origin=publicOrigin && new URL(publicOrigin).origin
  const handle=createHandler(file=>files.has(file)?readFile(new URL('../web/'+file,import.meta.url)):null)
  return httpServer({requestTimeout:15000},async (req,res)=>{
    const port=req.socket.localPort
    const response=await handle({
      method:req.method,path:req.url.split('?')[0],origin:req.headers.origin,
      allowedOrigins:origin?[origin]:['http://127.0.0.1:'+port,'http://localhost:'+port],
      contentType:req.headers['content-type'],body:req,reader
    })
    res.writeHead(response.status,Object.fromEntries(response.headers))
    res.end(new Uint8Array(await response.arrayBuffer()))
  })
}

if (process.argv[1] && import.meta.url===pathToFileURL(process.argv[1]).href) {
  const {WCL_CLIENT_ID:clientId,WCL_CLIENT_SECRET:clientSecret,PUBLIC_ORIGIN:publicOrigin,PORT='8123'}=process.env
  if (!clientId || !clientSecret) console.warn('Faltan credenciales de Warcraft Logs. Solo está disponible el ejemplo.')
  const server=createServer({clientId,clientSecret,publicOrigin})
  server.listen(Number(PORT),'127.0.0.1',()=>console.log('LogRotation en http://127.0.0.1:'+server.address().port))
}
