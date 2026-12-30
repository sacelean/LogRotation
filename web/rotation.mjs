// Funciones compartidas por el importador y las pruebas. Todos los tiempos son ms.
export function validId(n, max = 2147483647) {
  return Number.isInteger(n) && n > 0 && n <= max
}

export function parseLink(value) {
  const invalid = new Error('Pega un enlace HTTPS de Warcraft Logs con /reports/ y el código del informe.')
  let url
  try { url = new URL(value.trim()) } catch { throw invalid }
  const match = url.pathname.match(/^\/reports\/([A-Za-z0-9]{16})\/?$/)
  if (url.protocol !== 'https:' || !/^(?:www\.|[a-z]{2}\.)?warcraftlogs\.com$/.test(url.hostname)
      || url.username || url.password || url.port || !match) throw invalid
  const hash = new URLSearchParams(url.hash.slice(1).replace(/^\?/, ''))
  const get = k => hash.get(k) ?? url.searchParams.get(k)
  function number(k) {
    const v = get(k)
    if (v == null || v === '') return null
    if (!/^\d+$/.test(v) || !Number.isSafeInteger(+v)) throw new Error('Parámetro de enlace incorrecto · ' + k)
    return +v
  }
  return { code: match[1], fight: get('fight') === 'last' ? 'last' : number('fight'),
    source: number('source'), start: number('start'), end: number('end') }
}

// WCL usa tiempos de informe. El usuario elige un intervalo relativo al pull.
export function interval(fight, from, to, prepull) {
  const duration = fight.endTime - fight.startTime
  if (![from,to,prepull].every(Number.isSafeInteger) || from < 0 || from >= to || to > duration ||
      prepull < 0 || prepull > 60000 || to > 86400000 || (from > 0 && prepull)) {
    throw new Error('Revisa el intervalo. El prepull de hasta 60 s solo se aplica al empezar en el segundo 0.')
  }
  const start = Math.max(0, fight.startTime + from - prepull)
  const end = fight.startTime + to
  // Incluir el último milisegundo del encuentro completo. Un recorte excluye su extremo final.
  return { start, end, throughEnd: to === duration, zero: fight.startTime }
}

function identity(e) {
  return [e.timestamp,e.type,e.sourceID,e.abilityGameID,e.targetID,e.targetInstance,e.packetID,
    e.castID,e.triggeredByAbilityGameID].join('/')
}

// El cursor puede coincidir con la última marca de la página. Restar solo
// las ocurrencias ya entregadas en esa frontera, sin fusionar simultáneos.
export async function collectPages(read, start, end) {
  let cursor = start
  let previous = new Map()
  const events = []
  for (let page = 0; page < 150; page++) {
    const response = await read(cursor, end)
    if (!Array.isArray(response?.data)) throw new Error('Warcraft Logs no devolvió los eventos esperados.')
    const next = response.nextPageTimestamp
    const boundary = new Map()
    for (const e of response.data) {
      if (!Number.isSafeInteger(e?.timestamp)) throw new Error('Hay eventos sin tiempo válido.')
      if (e.timestamp < cursor || e.timestamp > end) continue
      if (e.timestamp === cursor && previous.size) {
        const key = identity(e)
        if (previous.get(key)) { previous.set(key, previous.get(key)-1); continue }
      }
      if (e.timestamp === next) {
        const key = identity(e)
        boundary.set(key, (boundary.get(key) || 0)+1)
      }
      events.push(e)
      if (events.length > 100000) throw new Error('Demasiados eventos. Recorta el intervalo.')
    }
    if (next == null || next > end) return events
    if (!Number.isSafeInteger(next) || next <= cursor) throw new Error('La paginación se ha detenido. Recorta el intervalo y vuelve a intentarlo.')
    previous = boundary
    cursor = next
  }
  throw new Error('Demasiadas páginas. Prueba con un intervalo más corto.')
}

export function makeSteps(events, source, range) {
  const ordered = events.filter(e => e.sourceID === source).sort((a,b) => a.timestamp-b.timestamp)
  const begins = new Map()
  const steps = []
  let skipped = 0
  for (const e of ordered) {
    const id = e.abilityGameID
    if (e.type === 'begincast') {
      if (validId(id)) begins.set(id,e)
      continue
    }
    if (e.type !== 'cast' || e.timestamp > range.end || (!range.throughEnd && e.timestamp === range.end)) continue
    const begin = begins.get(id)
    begins.delete(id)
    if (e.timestamp < range.start) continue
    if (!validId(id)) { skipped++; continue }
    const elapsed = begin && e.timestamp-begin.timestamp
    const duration = elapsed > 0 && elapsed <= 60000 && (!begin.castID || !e.castID || begin.castID === e.castID)
      && (!begin.targetID || !e.targetID || begin.targetID === e.targetID) ? elapsed : 0
    steps.push({ time:e.timestamp-range.zero, id, duration, targetID:e.targetID,
      automatic:!!(e.triggeredByAbilityGameID || e.triggeredBy || e.isTriggered || e.isProc) })
  }
  const seen = new Set()
  for (const [i,s] of steps.entries()) {
    const key = [s.time,s.id,s.targetID].join('/')
    s.duplicate = seen.has(key)
    s.simultaneous = steps[i-1]?.time === s.time || steps[i+1]?.time === s.time
    seen.add(key)
  }
  return { steps, skipped }
}

export function encode({spec,code,fight,source}, steps) {
  if (!validId(spec,9999)) throw new Error('Elige la especialización del jugador.')
  if (!/^[a-zA-Z0-9]{16}$/.test(code) || !validId(fight) || !validId(source)) throw new Error('Identificadores de informe no válidos.')
  if (!steps.length) throw new Error('No quedan lanzamientos. Revisa los filtros o el intervalo.')
  if (steps.length > 3000) throw new Error('El máximo es de 3000 pasos. Recorta el intervalo o filtra habilidades.')
  let last = -60000
  const entries = steps.map(({time,id,duration,target,group}) => {
    if (!Number.isInteger(time) || time < last || time > 86400000 || !validId(id) ||
        !Number.isInteger(duration) || duration < 0 || duration > 60000 ||
        !/^[BAXFS]$/.test(target) || !/^[RUI]$/.test(group)) throw new Error('Hay un paso incompatible con LR1.')
    last = time
    return [time,id,duration,target,group].join(',')
  })
  const lr = ['LR1',spec,code,fight,source,entries.length,entries.join(';')].join(':')
  if (lr.length > 65536) throw new Error('El código supera 65 536 caracteres. Reduce el número de pasos.')
  return lr
}
