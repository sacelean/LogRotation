const classes = {
  DeathKnight:['Caballero de la Muerte',[250,'Blood','Sangre'],[251,'Frost','Escarcha'],[252,'Unholy','Profano']],
  DemonHunter:['Cazador de demonios',[577,'Havoc','Devastación'],[581,'Vengeance','Venganza'],[1480,'Devourer','Devorador']],
  Druid:['Druida',[102,'Balance','Equilibrio'],[103,'Feral','Feral'],[104,'Guardian','Guardián'],[105,'Restoration','Restauración']],
  Evoker:['Evocador',[1467,'Devastation','Devastación'],[1468,'Preservation','Preservación'],[1473,'Augmentation','Aumento']],
  Hunter:['Cazador',[253,'BeastMastery','Bestias'],[254,'Marksmanship','Puntería'],[255,'Survival','Supervivencia']],
  Mage:['Mago',[62,'Arcane','Arcano'],[63,'Fire','Fuego'],[64,'Frost','Escarcha']],
  Monk:['Monje',[268,'Brewmaster','Maestro cervecero'],[269,'Windwalker','Viajero del viento'],[270,'Mistweaver','Tejedor de niebla']],
  Paladin:['Paladín',[65,'Holy','Sagrado'],[66,'Protection','Protección'],[70,'Retribution','Reprensión']],
  Priest:['Sacerdote',[256,'Discipline','Disciplina'],[257,'Holy','Sagrado'],[258,'Shadow','Sombras']],
  Rogue:['Pícaro',[259,'Assassination','Asesinato'],[260,'Outlaw','Forajido'],[261,'Subtlety','Sutileza']],
  Shaman:['Chamán',[262,'Elemental','Elemental'],[263,'Enhancement','Mejora'],[264,'Restoration','Restauración']],
  Warlock:['Brujo',[265,'Affliction','Aflicción'],[266,'Demonology','Demonología'],[267,'Destruction','Destrucción']],
  Warrior:['Guerrero',[71,'Arms','Armas'],[72,'Fury','Furia'],[73,'Protection','Protección']]
}
const normalize = s => String(s || '').replace(/[\s_-]/g,'').toLowerCase()
export function specs(player) {
  const match=Object.keys(classes).find(key=>normalize(key)===normalize(player?.className))
  const options=[]
  let selected
  for (const key of match ? [match] : Object.keys(classes)) {
    const [label,...list]=classes[key]
    for (const [id,name,title] of list) {
      options.push([id,label+' · '+title])
      const value=normalize(player?.spec)
      if (value===String(id) || (match && [normalize(name),normalize(key+name)].includes(value))) selected=id
    }
  }
  return {options,selected}
}
