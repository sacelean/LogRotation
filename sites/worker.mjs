import {createHandler} from '../server/handler.mjs'
import {clientTokens} from '../server/oauth.mjs'
import {createReader} from '../web/reader.mjs'

// El Worker solo recibe los tres recursos públicos incluidos durante la compilación.
export function createWorker(assets) {
  const handle=createHandler(file=>Object.hasOwn(assets,file)?assets[file]:null)
  const tokens=new WeakMap()
  return {
    async fetch(request,env) {
      const url=new URL(request.url)
      // Los tokens resueltos se pueden reutilizar por entorno. Cada petición
      // debe mantener sus propias promesas de red dentro de su contexto.
      if (!tokens.has(env)) tokens.set(env,{})
      const getToken=clientTokens(env.WCL_CLIENT_ID,env.WCL_CLIENT_SECRET,fetch,tokens.get(env))
      return handle({
        method:request.method,path:url.pathname,origin:request.headers.get('Origin'),
        allowedOrigins:[url.origin],contentType:request.headers.get('Content-Type'),
        body:request.body,reader:createReader('client',getToken)
      })
    }
  }
}
