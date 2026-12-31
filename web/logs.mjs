import {ImportError} from './errors.mjs'
import {collectPages, interval, makeSteps, validId} from './rotation.mjs'

const metadata = `query RotationReport($code: String!) {
  reportData { report(code: $code) {
    title
    fights { id name encounterID startTime endTime kill difficulty friendlyPlayers friendlySpecs enemyNPCs { id } }
    masterData { actors { id name type subType } abilities { gameID name } }
  } }
}`
const casts = `query RotationCasts($code: String!, $source: Int!, $from: Float!, $to: Float!) {
  reportData { report(code: $code) {
    events(dataType: Casts, sourceID: $source, startTime: $from, endTime: $to, limit: 5000) {
      data nextPageTimestamp
    }
  } }
}`

export async function fetchReport(query, code) {
  if (!/^[a-zA-Z0-9]{16}$/.test(code)) throw new ImportError('Código de informe incorrecto.')
  const r = await query(metadata, {code})
  if (!Array.isArray(r?.masterData?.actors) || !Array.isArray(r.fights)) throw new ImportError('No se puede acceder a ese informe.')
  const actors = new Map(r.masterData.actors.filter(a=>validId(a?.id)).map(a => [a.id, a]))
  const abilities = new Map((r.masterData.abilities || []).filter(a=>validId(a?.gameID)).map(a => [a.gameID,a.name]))
  // Los combates sin jefe también delimitan el prepull, aunque no se puedan elegir.
  const encounters = r.fights.filter(f => validId(f?.id) && Number.isSafeInteger(f.startTime)
    && Number.isSafeInteger(f.endTime) && f.startTime >= 0 && f.startTime < f.endTime)
  const bosses = encounters.filter(f => f.encounterID > 0).sort((a,b)=>a.startTime-b.startTime)
  const fights = bosses
    .map(f => ({
      id:f.id, boss:f.encounterID, name:f.name, kill:f.kill, difficulty:f.difficulty,
      startTime:f.startTime, endTime:f.endTime,
      players:(f.friendlyPlayers || []).map((id,i) => {
        const a = actors.get(id)
        return {id, name:a?.name || 'Jugador '+id, className:a?.subType, spec:f.friendlySpecs?.[i]}
      }).filter(p => validId(p.id))
    }))
  if (!fights.length) throw new ImportError('El informe no contiene combates de jefe.')
  return {code, title:r.title || 'Informe de Warcraft Logs', fights, actors, abilities,
    ends:encounters.map(f=>f.endTime),
    enemies:new Map(bosses.map(f => [f.id,new Set(f.enemyNPCs?.map(a => a?.id))]))}
}

export function targetType(report, fight, source, id) {
  if (!validId(id)) return 'X'
  if (id === source) return 'S'
  if (fight.players.some(p => p.id === id)) return 'F'
  const actor = report.actors.get(id)
  if (actor?.subType === 'Boss') return 'B'
  if (actor?.subType === 'NPC' && report.enemies.get(fight.id)?.has(id)) return 'A'
  return 'X'
}

export async function loadSteps(query, report, {fight,source,from,to,prepull}) {
  const pull = report.fights.find(f => f.id === fight)
  if (!pull?.players.some(p => p.id === source)) throw new ImportError('Selecciona un jugador que participe en ese pull.')
  const range = interval(pull,from,to,prepull)
  // Buscar inicios anteriores al recorte para poder medir el casteo completo.
  // El éxito ha de estar dentro del intervalo, y nunca dentro de otro pull.
  // Si dos combates comparten instante, el cero pertenece al nuevo pull.
  const previous = report.ends.reduce((n,end) =>
    end <= pull.startTime ? Math.max(n,Math.min(end+1,pull.startTime)) : n, 0)
  range.start = Math.max(previous,range.start)
  const events = await collectPages(async (start,end) => {
    const data = await query(casts,{code:report.code,source,from:start,to:end})
    return data?.events
  },Math.max(previous,range.start-60000),range.end)
  const {steps, skipped} = makeSteps(events,source,range)
  if (!steps.length) throw new ImportError('No hay lanzamientos válidos en ese intervalo. Revisa el jugador y los tiempos.')
  for (const step of steps) {
    step.name = report.abilities.get(step.id) || 'Hechizo '+step.id
    step.target = targetType(report,pull,source,step.targetID)
    step.targetName = report.actors.get(step.targetID)?.name
  }
  return {steps, skipped, start:range.start-range.zero, end:range.end-range.zero}
}
