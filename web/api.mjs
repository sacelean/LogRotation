import {ImportError} from './errors.mjs'
// Adaptador de transporte. Nunca presentar cuerpos de respuesta, cabeceras ni tokens.
export async function graphql(endpoint, token, query, variables, send=fetch) {
  let response
  try {
    response=await send(endpoint, {
      method:'POST', redirect:'error', cache:'no-store', credentials:'omit', referrerPolicy:'no-referrer',
      signal:AbortSignal.timeout(25000),
      headers:{'Content-Type':'application/json',Authorization:'Bearer '+token},
      body:JSON.stringify({query,variables})
    })
  } catch {
    throw new ImportError('Warcraft Logs no responde. Comprueba tu conexión e inténtalo de nuevo.',502)
  }
  if ([401,403,404].includes(response.status)) {
    throw new ImportError('No se puede acceder al informe. Comprueba que sea público.',response.status)
  }
  if (response.status===429) throw new ImportError('Has alcanzado el límite de Warcraft Logs. Espera antes de volver a intentarlo.',429)
  if (!response.ok) throw new ImportError('Warcraft Logs no ha podido atender la solicitud.',502)
  let payload
  try { payload=await response.json() }
  catch { throw new ImportError('Warcraft Logs devolvió una respuesta ilegible.',502) }
  if (payload?.errors?.length) {
    // Algunos esquemas no ofrecen las especializaciones por combate.
    if (query.includes(' friendlySpecs ') && Array.isArray(payload.errors)
        && payload.errors.every(e=>/Cannot query field .friendlySpecs./i.test(e?.message))) {
      return graphql(endpoint,token,query.replace(' friendlySpecs ',' '),variables,send)
    }
    throw new ImportError('Warcraft Logs rechazó la consulta. Revisa el enlace y los permisos del informe.',502)
  }
  const report=payload?.data?.reportData?.report
  if (!report) throw new ImportError('Informe inexistente o sin acceso. Comprueba el enlace y sus permisos.',404)
  return report
}
