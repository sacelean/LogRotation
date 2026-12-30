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
    throw new Error('Warcraft Logs no responde. Comprueba tu conexión e inténtalo de nuevo.')
  }
  if ([401,403,404].includes(response.status)) {
    const error=new Error('No tienes acceso al informe o la sesión ha caducado.')
    error.status=response.status
    throw error
  }
  if (response.status===429) throw new Error('Has alcanzado el límite de Warcraft Logs. Espera antes de volver a intentarlo.')
  if (!response.ok) throw new Error('Warcraft Logs no ha podido atender la solicitud.')
  let payload
  try { payload=await response.json() }
  catch { throw new Error('Warcraft Logs devolvió una respuesta ilegible.') }
  if (payload?.errors?.length) {
    // Algunos esquemas no ofrecen las especializaciones por combate.
    if (query.includes(' friendlySpecs ') && Array.isArray(payload.errors)
        && payload.errors.every(e=>/Cannot query field .friendlySpecs./i.test(e?.message))) {
      return graphql(endpoint,token,query.replace(' friendlySpecs ',' '),variables,send)
    }
    throw new Error('Warcraft Logs rechazó la consulta. Revisa el enlace y los permisos del informe.')
  }
  const report=payload?.data?.reportData?.report
  if (!report) throw new Error('Informe inexistente o sin acceso. Comprueba el enlace y sus permisos.')
  return report
}
