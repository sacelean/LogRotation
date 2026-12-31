import {ImportError} from '../web/errors.mjs'

const tokenURL='https://www.warcraftlogs.com/oauth/token'

// Un solo intercambio de credenciales para peticiones concurrentes, también al renovar.
export function clientTokens(clientId,clientSecret,send=fetch) {
  let token,expiresAt=0,pending
  async function exchange() {
    if (!clientId || !clientSecret) {
      throw new ImportError('Falta configurar Warcraft Logs en el servidor. Puedes probar el ejemplo sin conexión.',503)
    }
    const basic=Buffer.from(clientId+':'+clientSecret).toString('base64')
    const started=Date.now()
    const res=await send(tokenURL,{
      method:'POST',redirect:'error',cache:'no-store',signal:AbortSignal.timeout(15000),
      headers:{Authorization:'Basic '+basic,'Content-Type':'application/x-www-form-urlencoded'},
      body:'grant_type=client_credentials'
    })
    if (res.status===429) throw new ImportError('Warcraft Logs ha alcanzado el límite de consultas. Inténtalo más tarde.',429)
    if (!res.ok) throw new ImportError('Warcraft Logs no pudo autorizar la aplicación. Revisa la configuración del servidor.',502)
    const {access_token,expires_in}=await res.json()
    const ttl=Number(expires_in)*1000
    if (typeof access_token!=='string' || !access_token.trim() || !Number.isFinite(ttl) || ttl<=0) {
      throw new ImportError('Warcraft Logs devolvió una autorización incompleta.',502)
    }
    token=access_token
    expiresAt=started+ttl-Math.min(60000,ttl/10)
    return token
  }
  return async function getToken(rejected) {
    if (rejected && token===rejected) expiresAt=0
    if (Date.now()<expiresAt) return token
    if (!pending) pending=exchange().finally(()=>{pending=undefined})
    return pending
  }
}
