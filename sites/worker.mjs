import {createHandler} from '../server/handler.mjs'
import {clientTokens} from '../server/oauth.mjs'
import {createReader} from '../web/reader.mjs'

// El Worker solo recibe los tres recursos públicos incluidos durante la compilación.
export function createWorker(assets) {
  const serve=files=>createHandler(file=>Object.hasOwn(files,file)?files[file]:null)
  const online=serve(assets)
  const demo=serve({...assets,'index.html':assets['index.html'].replace('<html lang="es">','<html lang="es" data-demo-only>')})
  const tokens=new WeakMap()
  return {
    async fetch(request,env) {
      const url=new URL(request.url)
      // Los tokens resueltos se pueden reutilizar por entorno. Cada petición
      // debe mantener sus propias promesas de red dentro de su contexto.
      if (!tokens.has(env)) tokens.set(env,{})
      const getToken=clientTokens(env.WCL_CLIENT_ID,env.WCL_CLIENT_SECRET,fetch,tokens.get(env))
      const handle=env.WCL_CLIENT_ID && env.WCL_CLIENT_SECRET ? online : demo
      return handle({
        method:request.method,path:url.pathname,origin:request.headers.get('Origin'),
        allowedOrigins:[url.origin],contentType:request.headers.get('Content-Type'),
        body:request.body,reader:createReader('client',getToken)
      })
    }
  }
}
