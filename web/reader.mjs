// Lector de solo lectura. El proveedor OAuth entrega un token válido para cada
// petición, también si caduca durante la paginación. Nunca se usa la URL pegada
// como destino de red ni se permite enviar consultas arbitrarias desde la UI.
import {graphql} from './api.mjs'
import {fetchReport,loadSteps} from './logs.mjs'

export function createReader(api, getToken, send=fetch) {
  if (api!=='client' && api!=='user') throw new Error('Selecciona el tipo de acceso a Warcraft Logs.')
  const endpoint='https://www.warcraftlogs.com/api/v2/'+api
  async function query(document,variables) {
    const token=await getToken()
    if (typeof token!=='string' || !token.trim()) throw new Error('Falta la autorización de Warcraft Logs.')
    return graphql(endpoint,token,document,variables,send)
  }
  return {
    openReport:code=>fetchReport(query,code),
    readCasts:(report,selection)=>loadSteps(query,report,selection)
  }
}
