export const access='Informes públicos de Warcraft Logs. No necesitas iniciar sesión.'
export const privacy='El código no incluye nombres ni identificadores del informe, combate o jugador.'

async function requestJSON(path,body) {
  let response,data
  try {
    response=await fetch(path,{
      method:'POST',credentials:'omit',cache:'no-store',redirect:'error',
      headers:{'Content-Type':'application/json'},body:JSON.stringify(body)
    })
    data=await response.json()
  } catch {
    throw new Error('No se pudo conectar con el servidor de LogRotation. Comprueba que esté en marcha o prueba el ejemplo.')
  }
  if (!response.ok) throw new Error(data?.error || 'No se pudo leer el informe público.')
  return data
}

export const openReport=code=>requestJSON('/api/report',{code})
export const readCasts=(code,selection)=>requestJSON('/api/casts',{code,selection})
