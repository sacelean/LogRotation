// Datos ficticios con el mismo formato que los dos resultados GraphQL.
const spells = [[585,'Punición'],[2061,'Sanación relámpago'],[17,'Palabra de poder: escudo'],[14914,'Fuego sagrado'],[33076,'Rezo de alivio']]
const fights = [1,2,3].map(id => ({
  id, encounterID:id===3 ? 2 : 1, name:id===3 ? 'El vigía' : 'Centinela del ocaso',
  startTime:id*180000, endTime:id*180000+95000, kill:id!==1, difficulty:5, friendlyPlayers:[11,12],
  friendlySpecs:['Holy','Discipline'], enemyNPCs:[{id:20},{id:21}]
}))
const actors = [
  {id:11,name:'Alba',type:'Player',subType:'Priest'}, {id:12,name:'Nilo',type:'Player',subType:'Priest'},
  {id:20,name:'Centinela',type:'NPC',subType:'Boss'}, {id:21,name:'Esbirro',type:'NPC',subType:'NPC'}
]
export async function example(_, {source,from,to}) {
  if (!source) return {title:'Ejemplo · Fortaleza del Alba', fights,
    masterData:{actors, abilities:spells.map(([gameID,name]) => ({gameID,name}))}}
  const data = []
  for (const fight of fights) {
    for (let i=-1; i<45; i++) {
      const timestamp=fight.startTime+i*2100
      const abilityGameID=spells[(i+5)%5][0]
      const targetID=[20,source,source,21,source===11?12:11][(i+5)%5]
      const event={timestamp,abilityGameID,sourceID:source,targetID,type:'cast'}
      if (abilityGameID===585) data.push({...event,type:'begincast',timestamp:timestamp-1350})
      data.push(event)
      if (i===3) data.push({...event})
      if (i===5) data.push({...event,abilityGameID:17,targetID:source,triggeredByAbilityGameID:585})
    }
  }
  return {events:{data:data.filter(e=>e.timestamp>=from && e.timestamp<=to),nextPageTimestamp:null}}
}
